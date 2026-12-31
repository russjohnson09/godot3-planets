#!/bin/sh
# Regenerate the TTS clips inside the pinned Dockerfile.tts image:
# builds the image if needed, then runs tools/tts/generate.sh with
# the Godot project mounted at /work. The oggs + .import sidecars
# land in assets/audio/tts/ ready to commit.
set -eu

# Git Bash path conversion would rewrite container paths like /work.
export MSYS_NO_PATHCONV=1

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# Docker Desktop wants a Windows-style mount source (D:/...) - pwd -W
# gives one under MSYS; on POSIX it just echoes the path back.
ROOT_HOST="$(cd "$ROOT" && (pwd -W 2>/dev/null || pwd))"
IMAGE="${TTS_IMAGE:-planets-tts}"

docker build -f "$ROOT/Dockerfile.tts" -t "$IMAGE" "$ROOT"
docker run --rm -v "$ROOT_HOST/godot/planets_godot3:/work" "$IMAGE"
