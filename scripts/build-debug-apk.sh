#!/bin/sh
# Build a debug-signed APK that installs SIDE-BY-SIDE with a release
# install: package/unique_name is suffixed with .debug and the label
# is prefixed with "Debug " so Android treats it as a different app
# and the debug/release signing keys never conflict. export_presets.cfg
# is restored when the script exits, however it ends.
#
# Needs: Godot 3.6 on PATH (or GODOT3), matching export templates in
# %APPDATA%/Godot/templates, and the Android SDK + a debug keystore
# wired in editor settings.
set -eu
cd "$(dirname "$0")/../godot/planets_godot3"

GODOT_BIN="${GODOT3:-godot}"
OUT="dist/planet-learner-debug.apk"

cp export_presets.cfg export_presets.cfg.bak
trap 'mv export_presets.cfg.bak export_presets.cfg' EXIT

sed -i \
    's|package/unique_name="dev.planets.learner"|package/unique_name="dev.planets.learner.debug"|;
     s|package/name="Planet Learner"|package/name="Debug Planet Learner"|' \
    export_presets.cfg

mkdir -p dist
"$GODOT_BIN" --no-window --path . --export-debug "Android" "$OUT"
echo "wrote $OUT (package dev.planets.learner.debug)"
