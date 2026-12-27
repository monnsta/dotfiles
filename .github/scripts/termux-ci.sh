#!/bin/sh
set -eu

termux_home=/data/data/com.termux/files/home
termux_prefix=/data/data/com.termux/files/usr
termux_version=0.118.3
repo_name=$(basename "$PWD")
repo_parent=$(dirname "$PWD")
tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT HUP INT TERM

termux_apk=$tmp_dir/termux.apk
curl -fL --retry 3 --output "$termux_apk" "https://github.com/termux/termux-app/releases/download/v${termux_version}/termux-app_v${termux_version}%2Bgithub-debug_x86_64.apk"
adb install "$termux_apk"
adb shell am start -n com.termux/.app.TermuxActivity

attempt=0
while [ "$attempt" -lt 60 ]; do
    if adb shell run-as com.termux "$termux_prefix/bin/sh" -c exit >/dev/null 2>&1; then
        break
    fi
    attempt=$((attempt + 1))
    sleep 2
done
adb shell run-as com.termux "$termux_prefix/bin/sh" -c exit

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
termux_env "$termux_prefix/bin/apt-get" update
termux_env "$termux_prefix/bin/apt-get" \
    -o Dpkg::Options::=--force-confdef \
    -o Dpkg::Options::=--force-confold \
    install -y git python

tar -czf "$tmp_dir/dotfiles.tar.gz" --exclude="$repo_name/.git" -C "$repo_parent" "$repo_name"
adb exec-in run-as com.termux "$termux_prefix/bin/tar" -xz -C "$termux_home" < "$tmp_dir/dotfiles.tar.gz"

repo_dir=$termux_home/$repo_name
termux_env "$termux_prefix/bin/sh" "$repo_dir/install/tests/run.sh"

output=$(termux_env "$termux_prefix/bin/sh" "$repo_dir/dotfiles" install --task environment.preflight --dry-run --non-interactive)
printf '%s\n' "$output"
printf '%s\n' "$output" | grep -F 'Platform: termux'
printf '%s\n' "$output" | grep -F 'Package manager: pkg'
