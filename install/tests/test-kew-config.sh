#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd -P)

layout=$repo_root/config/kew/layouts/current.layout
termux_config=$repo_root/platform/termux/config/kew/kewrc

test_assert_file "$layout"
test_assert_contains "$layout" 'version=15'
test_assert_contains "$layout" 'component=error_row'
test_assert_contains "$layout" 'component=footer'
test_assert_contains "$layout" 'component=side_cover'
test_assert_contains "$layout" 'component=now_playing_and_artist'
test_assert_contains "$layout" 'component=timestamped_lyrics'
test_assert_contains "$layout" 'component=vis_and_progress_bar'
test_assert_contains "$layout" 'height=fixed:7'
test_assert_not_contains "$layout" 'component=visualizer'
test_assert_not_contains "$layout" 'component=playback_status'

test_assert_file "$termux_config"
test_assert_contains "$termux_config" 'mouseEnabled=1'
test_assert_contains "$termux_config" 'chromaPath='
test_assert_contains "$termux_config" 'chromaDevice='
test_assert_contains "$termux_config" 'bind = c, cycleVisualization'
test_assert_contains "$termux_config" 'bind = z, toggleCrossfade'
test_assert_contains "$termux_config" 'bind = Shift+d, crossfadequick'
test_assert_contains "$termux_config" 'bind = Shift+f, crossfademedium'
test_assert_contains "$termux_config" 'bind = Shift+g, crossfadeslow'

printf 'Kew configuration tests passed.\n'
