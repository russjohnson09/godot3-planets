#!/bin/sh
# Run the app with a preset or literal canvas size (layout previews
# on desktop). Each preset renders the device's REAL canvas size and
# lets Godot's screen stretch scale it to the window - the preview's
# layout, fonts included, is exactly what the device shows; only the
# window scale differs. Sets the env vars main.gd reads, then execs
# the Godot 3 binary on godot/planets_godot3.
#
# Presets:  phone      - reference phone (Moto G Stylus 5G 2024),
#                        portrait: canvas 1080x2400, 0.5x;
#                        moto-g-stylus aliases it
#
# Usage:
#   ./scripts/run-at-size.sh phone
#   ./scripts/run-at-size.sh phone --scale 0.75
#   ./scripts/run-at-size.sh moto-g-stylus --insets 0,105,0,60
#       (portrait camera cutout ~105px top + gesture bar ~60px bottom)
#   ./scripts/run-at-size.sh 540x960 -- <extra godot args>
#
# Binary: GODOT3 env var (same convention as test.sh), else the
# first of godot/godot3/godot-3 on PATH.
set -eu

size="${1:?usage: run-at-size.sh <phone|moto-g-stylus|WxH> [--scale N] [--insets l,t,r,b] [-- <godot args>]}"
shift

case "$size" in
    phone|moto-g-stylus) PLANETS_WINDOW="$size" ;;
    *)
        case "$size" in
            *x*) PLANETS_WINDOW="$size" ;;
            *) echo "error: '$size' is not a preset or WxH" >&2; exit 1 ;;
        esac ;;
esac
export PLANETS_WINDOW

while [ $# -gt 0 ]; do
    case "$1" in
        --scale) shift; export PLANETS_SCALE="${1:?--scale needs a number}" ;;
        --scale=*) export PLANETS_SCALE="${1#--scale=}" ;;
        --insets) shift; export PLANETS_SAFE_INSETS="${1:?--insets needs l,t,r,b}" ;;
        --insets=*) export PLANETS_SAFE_INSETS="${1#--insets=}" ;;
        --) shift; break ;;
        *) echo "error: unknown flag '$1'" >&2; exit 1 ;;
    esac
    shift
done

godot="${GODOT3:-}"
if [ -z "$godot" ]; then
    for name in godot godot3 godot-3; do
        if command -v "$name" >/dev/null 2>&1; then
            godot="$name"
            break
        fi
    done
fi
[ -n "$godot" ] || { echo "error: no Godot 3 binary - set GODOT3" >&2; exit 1; }

cd "$(dirname "$0")/.."
# shellcheck disable=SC2086
exec "$godot" --path godot/planets_godot3 "$@"
