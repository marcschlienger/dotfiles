#!/bin/sh
# Apply the app settings init.lua cannot express. Needs Remote Control
# enabled in the app. Usage: apply-settings.sh [client-label]
# With no label, rex picks the client when exactly one is connected.
set -eu

dir=$(cd "$(dirname "$0")" && pwd)
client=${1:-${REX_CLIENT:-}}

do_action() {
	if [ -n "$client" ]; then
		rex -C "$client" do "$@"
	else
		rex do "$@"
	fi
}

# Typography
do_action client.setting.terminal.typography.font value="FiraCode Nerd Font Mono"
do_action client.setting.terminal.typography.size value=14
do_action client.setting.terminal.advanced_fonts.ligatures value=true

# Themes: follow the system appearance with separate light and dark palettes.
do_action client.theme.import path="$dir/themes/Ef Maris Light"
do_action client.theme.import path="$dir/themes/Ef Maris Dark"
do_action client.setting.themes.light.palette value="Ef Maris Light"
do_action client.setting.themes.dark.palette value="Ef Maris Dark"
do_action client.setting.interface.appearance.scheme value=auto

# Cursor: block, blinking every two seconds without stopping, with a trail.
do_action client.setting.terminal.cursor.style value=block
do_action client.setting.terminal.cursor.blink value=custom
do_action client.setting.terminal.cursor.interval value=2000
do_action client.setting.terminal.cursor.shaders value=true
do_action client.setting.terminal.cursor.shader value=comet

# Selection and keyboard
do_action client.setting.terminal.selection.copy_on_select value=true
do_action client.setting.terminal.keyboard.option value=left_sends_alt

# Space around terminal text, in points.
do_action client.setting.interface.pane_padding.horizontal value=8
do_action client.setting.interface.pane_padding.vertical value=8
