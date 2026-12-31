#!/bin/sh
# Run the headless Godot 3 smoke tests. Import must have run once
# (see import.sh) so the asset .stex/.fontdata binaries exist.
set -eu
cd "$(dirname "$0")"

GODOT3="${GODOT3:-godot3}"
for script in res://tests/test_planet_data.gd res://tests/test_questions.gd res://tests/test_main_launcher.gd; do
	echo "--- $script ---"
	"$GODOT3" --path . -s "$script" --audio-driver Dummy "$@"
done
