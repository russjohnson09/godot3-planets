#!/bin/sh
# Regenerate the TTS clips + .import sidecars end to end:
#
#   1. build_clips.py: planets.gd -> JSON -> piper -> ffmpeg -> ogg
#   2. editor scan: build .import sidecars + .import/ cache
#   3. force loop=false in the sidecars, delete the stale .oggstr
#      cache (Godot reimports on source-file hash, not sidecar
#      edits - rescanning alone would keep the looping cache)
#   4. rescan so the cache matches the corrected sidecars
#
# `--editor --quit` is NOT usable for the scans: it aborts the
# import scan thread (it won the race on Windows, loses under
# Docker). Instead run the editor and wait for the .oggstr files
# to actually appear, then kill it.
#
# Runs inside the Dockerfile.tts image (/work = mounted project)
# and locally under git-bash (GODOT3/PIPER/TTS_VOICE env vars or
# the Windows defaults in build_clips.py).
set -eu

cd "$(dirname "$0")/../.."
GODOT="${GODOT3:-C:/Godot_v3.6-stable_win64.exe/Godot_v3.6-stable_win64.exe}"
PY="${TTS_PYTHON:-$(command -v python3 || command -v python)}"

# Run the editor until every assets/audio/tts/<id>.ogg has a
# matching .import/<id>.ogg-*.oggstr cache file, then kill it.
# Killing the editor mid-run is safe - imports are already flushed.
scan_imports() {
    "$GODOT" --editor --path . >/dev/null 2>&1 &
    scan_pid=$!
    tries=0
    while [ $tries -lt 180 ]; do
        missing=0
        for ogg in assets/audio/tts/*.ogg; do
            id=$(basename "$ogg" .ogg)
            ls ".import/${id}.ogg-"*.oggstr >/dev/null 2>&1 || missing=1
        done
        [ "$missing" -eq 0 ] && break
        sleep 1
        tries=$((tries + 1))
    done
    # Give the last written file a moment to finish flushing.
    sleep 2
    kill "$scan_pid" 2>/dev/null || true
    wait "$scan_pid" 2>/dev/null || true
    [ "$missing" -eq 0 ] || {
        echo "generate: import scan timed out - .oggstr still missing" >&2
        exit 1
    }
}

"$PY" tools/tts/build_clips.py

scan_imports

sed -i 's/^loop=true$/loop=false/' assets/audio/tts/*.import
for ogg in assets/audio/tts/*.ogg; do
    id=$(basename "$ogg" .ogg)
    rm -f ".import/${id}.ogg-"*.oggstr ".import/${id}.ogg-"*.md5
done

scan_imports

echo "generate: done - clips + sidecars in assets/audio/tts/"
