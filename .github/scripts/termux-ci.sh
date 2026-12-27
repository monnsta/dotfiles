#!/bin/sh
set -eu

termux_home=/data/data/com.termux/files/home
termux_prefix=/data/data/com.termux/files/usr
termux_version=0.118.3
tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT HUP INT TERM

termux_apk=$tmp_dir/termux.apk
curl -fL --retry 3 --output "$termux_apk" "https://github.com/termux/termux-app/releases/download/v${termux_version}/termux-app_v${termux_version}%2Bgithub-debug_x86_64.apk"
adb install "$termux_apk"
adb shell am start -W -n com.termux/.app.TermuxActivity

wait_for_termux_shell() {
    attempt=0
    while [ "$attempt" -lt 90 ]; do
        if adb shell run-as com.termux "$termux_prefix/bin/sh" -c exit >/dev/null 2>&1; then
            return 0
        fi
        attempt=$((attempt + 1))
        sleep 2
    done
    return 1
}

if ! wait_for_termux_shell; then
    adb shell am force-stop com.termux
    sleep 2
    adb shell am start -W -n com.termux/.app.TermuxActivity
    if ! wait_for_termux_shell; then
        printf 'Termux bootstrap did not create %s/bin/sh. Filesystem and app logs follow:\n' "$termux_prefix" >&2
        adb shell run-as com.termux /system/bin/ls -la "$termux_home" >&2 || true
        adb shell run-as com.termux /system/bin/ls -la "$termux_prefix" >&2 || true
        adb logcat -d -t 1000 | grep -Ei 'termux|bootstrap|AndroidRuntime|fatal exception|denied' >&2 || true
        exit 1
    fi
fi

termux_env() {
    adb shell run-as com.termux "$termux_prefix/bin/env" \
        "HOME=$termux_home" \
        "PREFIX=$termux_prefix" \
        "TMPDIR=$termux_prefix/tmp" \
        "PATH=$termux_prefix/bin:/system/bin" \
        "TERMUX_VERSION=$termux_version" \
        "DEBIAN_FRONTEND=noninteractive" \
        "NO_COLOR=1" \
        "$@"
}

printf 'deb https://packages.termux.dev/apt/termux-main stable main\n' > "$tmp_dir/sources.list"
adb exec-in run-as com.termux "$termux_prefix/bin/tee" "$termux_prefix/etc/apt/sources.list" < "$tmp_dir/sources.list" >/dev/null
termux_env "$termux_prefix/bin/mkdir" -p "$termux_prefix/etc/dpkg/dpkg.cfg.d"
printf '%s\n' 'force-confdef' 'force-confold' > "$tmp_dir/dpkg-options"
adb exec-in run-as com.termux "$termux_prefix/bin/tee" "$termux_prefix/etc/dpkg/dpkg.cfg.d/99-ci-noninteractive" < "$tmp_dir/dpkg-options" >/dev/null

termux_env "$termux_prefix/bin/apt-get" update
termux_env "$termux_prefix/bin/apt-get" \
    -o Dpkg::Options::=--force-confdef \
    -o Dpkg::Options::=--force-confold \
    install -y git python

git archive --format=tar HEAD | gzip -c > "$tmp_dir/dotfiles.tar.gz"
repo_dir=$termux_home/dotfiles
adb exec-in run-as com.termux "$termux_prefix/bin/mkdir" -p "$repo_dir"
adb exec-in run-as com.termux "$termux_prefix/bin/tar" -xz -C "$repo_dir" < "$tmp_dir/dotfiles.tar.gz"

termux_env "$termux_prefix/bin/sh" "$repo_dir/install/tests/run.sh"

output=$(termux_env "$termux_prefix/bin/sh" "$repo_dir/dotfiles" install --task environment.preflight --dry-run --non-interactive)
printf '%s\n' "$output"
printf '%s\n' "$output" | grep -F 'Platform: termux'
printf '%s\n' "$output" | grep -F 'Package manager: pkg'
