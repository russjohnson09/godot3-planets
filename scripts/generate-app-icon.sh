#!/bin/sh
# Regenerate the planet textures and the app-icon family with
# Pillow: godot/planets_godot3/assets/planets/*.png and
# assets/icons/*.png. Thin wrapper around the generator.
set -eu
cd "$(dirname "$0")/.."
exec python scripts/generate-planet-art.py "$@"
