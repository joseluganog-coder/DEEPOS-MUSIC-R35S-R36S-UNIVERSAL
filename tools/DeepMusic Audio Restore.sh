#!/bin/bash
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
exec > "$ROOT/deepmusic-audio-restore.log" 2>&1
bash "$ROOT/tools/DeepMusic Stop.sh" || exit 1
CONF="$HOME/.asoundrc"
BACK="$HOME/.asoundrc.deepmusic-backup"
FLAG="$HOME/.deepmusic-audio-enabled"
[ -f "$FLAG" ] || exit 0
grep -q '^# DeepMusic 5.0 shared playback$' "$CONF" || { echo 'Configuration changed externally; refusing to overwrite'; exit 1; }
if [ -e "$BACK" ] || [ -L "$BACK" ]; then mv -f "$BACK" "$CONF"; else rm -f "$CONF"; fi
rm -f "$FLAG"
echo 'Original audio configuration restored.'
