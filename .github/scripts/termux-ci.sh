#!/bin/sh
set -eu

termux_home=/data/data/com.termux/files/home
termux_prefix=/data/data/com.termux/files/usr
termux_version=0.118.3
tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT HUP INT TERM

run_limited() {
    label=$1
    limit=$2
    shift 2

    printf '\n==> %s (limit: %ss)\n' "$label" "$limit" >&2
    if timeout --signal=TERM --kill-after=10s "${limit}s" "$@"; then
        return 0
    else
        status=$?
    fi

    if [ "$status" -eq 124 ] || [ "$status" -eq 137 ]; then
        printf 'Timed out while: %s\n' "$label" >&2
    fi
    return "$status"
}

run_adb() {
    label=$1
    limit=$2
    shift 2

    if run_limited "$label" "$limit" adb "$@"; then
        return 0
    else
        status=$?
    fi

    if [ "$status" -eq 124 ] || [ "$status" -eq 137 ]; then
        printf 'Recent Android logcat follows:\n' >&2
        timeout --signal=TERM --kill-after=5s 30s adb logcat -d -t 500 2>/dev/null |
            grep -Ei 'termux|bootstrap|AndroidRuntime|fatal exception|denied|apt|dpkg' >&2 || true
    fi
    return "$status"
}

run_termux() {
    label=$1
    limit=$2
    shift 2

    run_adb "$label" "$limit" shell run-as com.termux "$termux_prefix/bin/env" \
        "HOME=$termux_home" \
        "PREFIX=$termux_prefix" \
        "TMPDIR=$termux_prefix/tmp" \
        "PATH=$termux_prefix/bin:/system/bin" \
        "TERMUX_VERSION=$termux_version" \
        "DEBIAN_FRONTEND=noninteractive" \
        "NO_COLOR=1" \
        "$@"
}

termux_apk=$tmp_dir/termux.apk
run_limited "Download Termux APK" 180 curl -fL --retry 3 --output "$termux_apk" "https://github.com/termux/termux-app/releases/download/v${termux_version}/termux-app_v${termux_version}%2Bgithub-debug_x86_64.apk"
run_adb "Install Termux APK" 180 install "$termux_apk"
run_adb "Launch Termux for first-run bootstrap" 60 shell am start -W -n com.termux/.app.TermuxActivity

wait_for_termux_shell() {
    attempt=0
    while [ "$attempt" -lt 90 ]; do
        if timeout --signal=TERM --kill-after=3s 3s adb shell run-as com.termux "$termux_prefix/bin/sh" -c exit >/dev/null 2>&1; then
            return 0
        fi
        attempt=$((attempt + 1))
        if [ $((attempt % 15)) -eq 0 ]; then
            printf 'Termux bootstrap still running (attempt %s/90)\n' "$attempt" >&2
        fi
        sleep 2
    done
    return 1
}

if ! wait_for_termux_shell; then
    run_adb "Restart Termux bootstrap" 30 shell am force-stop com.termux
    sleep 2
    run_adb "Relaunch Termux bootstrap" 60 shell am start -W -n com.termux/.app.TermuxActivity
    if ! wait_for_termux_shell; then
        printf 'Termux bootstrap did not create %s/bin/sh. Filesystem and app logs follow:\n' "$termux_prefix" >&2
        run_adb "Inspect Termux home" 30 shell run-as com.termux /system/bin/ls -la "$termux_home" >&2 || true
        run_adb "Inspect Termux prefix" 30 shell run-as com.termux /system/bin/ls -la "$termux_prefix" >&2 || true
        timeout --signal=TERM --kill-after=5s 30s adb logcat -d -t 1000 |
            grep -Ei 'termux|bootstrap|AndroidRuntime|fatal exception|denied' >&2 || true
        exit 1
    fi
fi

printf 'deb https://packages.termux.dev/apt/termux-main stable main\n' > "$tmp_dir/sources.list"
run_adb "Configure the Termux package repository" 60 exec-in run-as com.termux "$termux_prefix/bin/tee" "$termux_prefix/etc/apt/sources.list" < "$tmp_dir/sources.list" >/dev/null
run_termux "Prepare non-interactive dpkg configuration" 60 "$termux_prefix/bin/mkdir" -p "$termux_prefix/etc/dpkg/dpkg.cfg.d"
printf '%s\n' 'force-confdef' 'force-confold' > "$tmp_dir/dpkg-options"
run_adb "Write non-interactive dpkg options" 60 exec-in run-as com.termux "$termux_prefix/bin/tee" "$termux_prefix/etc/dpkg/dpkg.cfg.d/99-ci-noninteractive" < "$tmp_dir/dpkg-options" >/dev/null

run_termux "Update Termux package indexes" 180 "$termux_prefix/bin/apt-get" update
run_termux "Install only the test runtime (without GUI/build recommendations)" 480 "$termux_prefix/bin/apt-get" \
    -o Dpkg::Options::=--force-confdef \
    -o Dpkg::Options::=--force-confold \
    install -y --no-install-recommends git python

run_limited "Create repository archive" 60 sh -c 'git archive --format=tar HEAD | gzip -c > "$1"' sh "$tmp_dir/dotfiles.tar.gz"
repo_dir=$termux_home/dotfiles
archive_path=$termux_prefix/tmp/dotfiles-ci.tar.gz
run_termux "Prepare the Termux archive directory" 30 "$termux_prefix/bin/mkdir" -p "$termux_prefix/tmp"
run_termux "Create the Termux checkout directory" 60 "$termux_prefix/bin/mkdir" -p "$repo_dir"
staging_path=/data/local/tmp/dotfiles-ci.tar.gz
run_adb "Transfer repository archive to Android temporary storage" 180 push "$tmp_dir/dotfiles.tar.gz" "$staging_path"
run_termux "Copy repository archive into Termux" 60 "$termux_prefix/bin/cp" "$staging_path" "$archive_path"
run_adb "Remove Android staging archive" 30 shell rm -f "$staging_path"
expected_size=$(wc -c < "$tmp_dir/dotfiles.tar.gz")
actual_size=$(run_termux "Check transferred repository archive size" 30 "$termux_prefix/bin/wc" -c "$archive_path")
set -- $actual_size
actual_size=${1:-}
if [ "$actual_size" != "$expected_size" ]; then
    printf "Transferred archive size mismatch: expected %s bytes, got %s bytes.\\n" "$expected_size" "${actual_size:-unknown}" >&2
    exit 1
fi
run_termux "Verify transferred repository archive" 30 "$termux_prefix/bin/test" -s "$archive_path"
run_termux "Verify test runner is present in archive" 30 "$termux_prefix/bin/tar" -tzf "$archive_path" install/tests/run.sh >/dev/null
run_termux "Extract repository archive" 180 "$termux_prefix/bin/tar" -xzf "$archive_path" -C "$repo_dir"
run_termux "Remove transferred repository archive" 30 "$termux_prefix/bin/rm" -f "$archive_path"
run_termux "Verify the extracted test runner" 30 "$termux_prefix/bin/test" -f "$repo_dir/install/tests/run.sh"

run_termux "Run the registered installer test suites" 600 "$termux_prefix/bin/sh" "$repo_dir/install/tests/run.sh"

output=$(run_termux "Verify Termux platform and package-manager detection" 120 "$termux_prefix/bin/sh" "$repo_dir/dotfiles" install --task environment.preflight --dry-run --non-interactive)
printf '%s\n' "$output"
printf '%s\n' "$output" | grep -F 'Platform: termux'
printf '%s\n' "$output" | grep -F 'Package manager: pkg'
