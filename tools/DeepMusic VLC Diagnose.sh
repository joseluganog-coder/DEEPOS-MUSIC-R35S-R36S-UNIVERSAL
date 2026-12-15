#!/bin/sh
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 1
{ date; id; uname -a; command -v python3; command -v cvlc; command -v vlc; aplay -L; cat /proc/asound/pcm; cat /proc/asound/card*/pcm*p/sub*/status; cat "$HOME/.asoundrc"; cat "$ROOT/music/music-log.txt"; } > "$ROOT/deepmusic-vlc-diagnostic.txt" 2>&1
sync
