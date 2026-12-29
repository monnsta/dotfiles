#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
. "$repo_root/install/lib/ui.sh"
. "$repo_root/install/lib/backup.sh"
ui_init

zjstatus_version=v0.25.0
zjstatus_url=https://github.com/dj95/zjstatus/releases/download/v0.25.0/zjstatus.wasm
zjstatus_sha256=282ceab219e56e1908c9fac33907241fe6c3e1ef7d85faab3e5f438cef87b8fe

[ -n "${HOME:-}" ] || {
    ui_error 'HOME is not set.'
    exit 1
}

plugin_root=$HOME/.local/share/zellij/plugins
plugin_path=$plugin_root/zjstatus.wasm
marker_path=$plugin_root/.dotfiles-zjstatus-managed

dry_run=0
remove_managed=0
backup_managed=0

while [ "$#" -gt 0 ]; do
    case "$1" in
        --dry-run) dry_run=1 ;;
        --remove-managed) remove_managed=1 ;;
        --backup) backup_managed=1 ;;
        *) ui_error "Usage: $0 [--dry-run] [--remove-managed] [--backup]"; exit 2 ;;
    esac
    shift
done

path_exists() {
    [ -e "$1" ] || [ -L "$1" ]
}

file_sha256() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{ print $1 }'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{ print $1 }'
    elif command -v sha256 >/dev/null 2>&1; then
        sha256 -q "$1"
    elif command -v openssl >/dev/null 2>&1; then
        openssl dgst -sha256 "$1" | awk '{ print $NF }'
    else
        ui_error 'Installing zjstatus requires sha256sum, shasum, sha256, or openssl.'
        return 1
    fi
}

artifact_is_current() {
    [ -f "$1" ] && [ ! -L "$1" ] || return 1
    [ "$(file_sha256 "$1")" = "$zjstatus_sha256" ]
}

marker_is_current() {
    [ -f "$marker_path" ] && [ ! -L "$marker_path" ] || return 1
    grep -Fqx "version=$zjstatus_version" "$marker_path" &&
        grep -Fqx "sha256=$zjstatus_sha256" "$marker_path"
}

if [ "$remove_managed" -eq 1 ]; then
    if ! marker_is_current; then
        ui_info 'No recognized dotfiles-managed zjstatus plugin is installed.'
        exit 0
    fi
    if ! artifact_is_current "$plugin_path"; then
        ui_warning "Kept modified or missing zjstatus plugin: $plugin_path"
        exit 0
    fi
    if [ "$dry_run" -eq 1 ]; then
        if [ "$backup_managed" -eq 1 ]; then
            ui_info "Would back up managed zjstatus plugin: $plugin_path"
            ui_info "Would back up ownership marker: $marker_path"
        else
            ui_info "Would remove managed zjstatus plugin: $plugin_path"
        fi
        exit 0
    fi
    if [ "$backup_managed" -eq 1 ]; then
        backup_move "$plugin_path" 'config/zellij/plugins/zjstatus.wasm'
        backup_move "$marker_path" 'config/zellij/plugins/.dotfiles-zjstatus-managed'
    else
        rm -f "$plugin_path" "$marker_path"
        ui_success "Removed managed zjstatus plugin: $plugin_path"
    fi
    rmdir "$plugin_root" 2>/dev/null || true
    exit 0
fi

if artifact_is_current "$plugin_path"; then
    if marker_is_current; then
        ui_success "zjstatus $zjstatus_version is already installed."
    else
        ui_info "The pinned zjstatus $zjstatus_version plugin already exists and is left unmanaged."
    fi
    exit 0
fi

if [ "$dry_run" -eq 1 ]; then
    ui_info "Dry run: install zjstatus $zjstatus_version to $plugin_path"
    ui_detail "Source: $zjstatus_url"
    ui_detail "SHA-256: $zjstatus_sha256"
    if path_exists "$plugin_path" || path_exists "$marker_path"; then
        if [ "$backup_managed" -eq 1 ]; then
            ui_detail 'Existing plugin files will be backed up before replacement.'
        else
            ui_warning 'Existing plugin files require --backup y before replacement.'
        fi
    fi
    exit 0
fi

if command -v curl >/dev/null 2>&1; then
    download_command=curl
elif command -v wget >/dev/null 2>&1; then
    download_command=wget
else
    ui_error 'Installing zjstatus requires curl or wget.'
    exit 1
fi

if path_exists "$plugin_path" || path_exists "$marker_path"; then
    [ "$backup_managed" -eq 1 ] || {
        ui_error "An unmanaged or modified zjstatus plugin already exists: $plugin_path"
        ui_detail 'Use --backup y to preserve it before installing the pinned plugin.'
        exit 1
    }
fi

work_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-zjstatus.XXXXXX")
trap 'rm -rf "$work_dir"' EXIT HUP INT TERM
download=$work_dir/zjstatus.wasm

ui_info "Downloading zjstatus $zjstatus_version."
if [ "$download_command" = curl ]; then
    curl -fL --retry 3 --output "$download" "$zjstatus_url"
else
    wget -O "$download" "$zjstatus_url"
fi

downloaded_sha256=$(file_sha256 "$download")
[ "$downloaded_sha256" = "$zjstatus_sha256" ] || {
    ui_error 'The downloaded zjstatus plugin failed its SHA-256 check.'
    exit 1
}

mkdir -p "$plugin_root"
if path_exists "$plugin_path"; then
    backup_move "$plugin_path" 'config/zellij/plugins/zjstatus.wasm'
fi
if path_exists "$marker_path"; then
    backup_move "$marker_path" 'config/zellij/plugins/.dotfiles-zjstatus-managed'
fi

cp "$download" "$plugin_path.tmp.$$"
mv "$plugin_path.tmp.$$" "$plugin_path"
{
    printf 'version=%s\n' "$zjstatus_version"
    printf 'sha256=%s\n' "$zjstatus_sha256"
} > "$marker_path.tmp.$$"
mv "$marker_path.tmp.$$" "$marker_path"

ui_success "Installed zjstatus $zjstatus_version: $plugin_path"
