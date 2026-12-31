#!/bin/sh
# Recapture the deterministic Planet Learner screenshots for the
# reference phone. This is THE script agents run after any UI change
# (AGENTS.md); it runs inside Dockerfile.visual in CI (visual.yml)
# and via scripts/capture-screenshots-docker.sh on a dev machine.
#
#   ./capture-screenshots.sh         baseline dir: screenshots/phone/
#                                    (committed; only meaningful
#                                    inside the pinned image)
#   ./capture-screenshots.sh --local disposable previews under
#                                    screenshots/local/ (gitignored)
#                                    - for eyeballing a layout or
#                                    letting an AI read the PNGs.
#                                    A native host's GPU/FreeType
#                                    output is NOT byte-stable, so
#                                    never commit local output.
#
# The only captured target is the reference Android phone (Moto G
# Stylus 5G 2024 - see docs/technical/deploy_targets/android/
# ANDROID.MD): its real portrait canvas 1080x2400 with the
# camera-cutout/gesture-bar insets faked via PLANETS_SAFE_INSETS.
set -eu
cd "$(dirname "$0")/../godot/planets_godot3"

# Fixed footer stamps for captures: version.txt/release_date.txt
# are generated at export time (untracked, "dev" locally), so without
# these the baseline diff breaks whenever a real build's stamps leak
# into a capture - or renders a different string per machine.
echo "1.0.0" > version.txt
echo "2027-01-01" > release_date.txt

LOCAL=0
if [ "${1:-}" = "--local" ]; then
    LOCAL=1
fi
BASE=res://screenshots
[ "$LOCAL" = "1" ] && BASE=res://screenshots/local

# xvfb only exists where it's needed (Linux/container); on Windows
# the window presents natively. Godot 3 never exits the editor scan
# on its own - timeout kills it, exit 124 is OK.
HAS_XVFB=0
command -v xvfb-run >/dev/null 2>&1 && HAS_XVFB=1

# llvmpipe tiles rasterization across threads and a few edge pixels
# can land differently run-to-run; single-threaded rendering is
# byte-stable, which is what the baseline diff requires.
export LP_NUM_THREADS=1

# run_capture <xvfb screen WxHxD> <env assignments...>
run_capture() {
    screen="$1"; shift
    if [ "$HAS_XVFB" = "1" ]; then
        xvfb-run -a -s "-screen 0 $screen" env "$@"
    else
        env "$@"
    fi
}

# The editor scan regenerates the .import/ cache - needed on a cold
# checkout or after adding assets, minutes on a slow host. Skip it
# when the cache is already populated (CAPTURE_RESCAN=1 forces it,
# e.g. after adding a new asset that imports wrong).
if [ -z "$(ls -A .import 2>/dev/null)" ] || [ "${CAPTURE_RESCAN:-}" = "1" ]; then
    if [ "$HAS_XVFB" = "1" ]; then
        xvfb-run -a timeout -k 10 120 godot -e --no-window --path . || [ $? -eq 124 ]
    else
        timeout -k 10 120 godot -e --no-window --path . || [ $? -eq 124 ]
    fi
    [ -n "$(ls -A .import)" ]
fi

# Do NOT pass --rendering-driver: the Windows build is GLES2-only and
# a mismatched driver flag silently demotes the positional scene arg
# to a plain run (the main scene opens and the capture never runs).
# project.godot pins GLES2 anyway.

# The reference phone, portrait: real 1080x2400 canvas (the device
# panel is 2400x1080); PLANETS_SAFE_INSETS fakes its punch-hole
# camera cutout (~105px top) and gesture bar (~60px bottom) so the
# baselines cover the same system-UI zones the app ships into.
# SCALE=0.5 keeps the physical window monitor-sized (540x1200) -
# no display is 2400px tall - while the PNGs still render at the
# full canvas size.
run_capture "800x1400x24" \
    PLANETS_SCREENSHOT_SIZE=1080x2400 \
    PLANETS_SCREENSHOT_SCALE=0.5 \
    PLANETS_SCREENSHOT_DIR=$BASE/phone \
    PLANETS_SAFE_INSETS=0,105,0,60 \
    godot --audio-driver Dummy --path . \
    tools/capture_screenshots.tscn

echo "captured under $(echo "$BASE" | sed 's|res://|godot/planets_godot3/|')/phone/"
