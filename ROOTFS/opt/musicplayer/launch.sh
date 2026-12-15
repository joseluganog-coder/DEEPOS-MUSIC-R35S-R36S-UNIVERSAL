#!/bin/sh
BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
export DEEPMUSIC_BASE="$BASE" DEEPMUSIC_LAUNCH="$BASE/launch.sh"
MUSIC=${DEEPMUSIC_MUSIC:-/roms/music}
export DEEPMUSIC_MUSIC="$MUSIC"
mkdir -p "$MUSIC" || exit 1
cd "$MUSIC" || exit 1
STATE="$MUSIC/.deepos"
mkdir -p "$STATE" || exit 1
LOG="$MUSIC/music-log.txt"
PID="$STATE/pid"
export LD_LIBRARY_PATH="$BASE/runtime${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

stop() {
 if read -r p < "$PID" 2>/dev/null; then
  case "$p" in ''|*[!0-9]*) ;; *)
   if tr '\000' ' ' < /proc/$p/cmdline 2>/dev/null | grep -Fq "$BASE/worker.sh"; then
    kill -TERM "$p" 2>/dev/null
    n=0
    while [ -r /proc/$p/cmdline ] && tr '\000' ' ' < /proc/$p/cmdline 2>/dev/null | grep -Fq "$BASE/worker.sh"; do
     n=$((n+1)); [ "$n" -lt 50 ] || return 1
     sleep 0.2
    done
   fi;; esac
 fi
 rm -f "$PID"
}
start() {
 stop || return 1
 mv "$STATE/queue.new" "$STATE/queue" || return 1
 cd "$MUSIC" || exit 1
 nohup setsid /bin/sh "$BASE/worker.sh" "$@" </dev/null >"$LOG" 2>&1 9>&- &
 echo $! > "$PID"
}
case "$1" in */00-DeepMusic.music) ;; *)
 exec 9>/tmp/deepmusic-launch-$(id -u).lock || exit 1
 flock -x 9 || exit 1;; esac
case "$1" in
 */00-DeepMusic.music) export SDL_VIDEODRIVER=kmsdrm SDL_RENDER_DRIVER=software; if [ -z "${DEEPMUSIC_ARKOS:-}" ]; then export SDL_KMSDRM_DEVICE_INDEX=1; fi; if [ -n "${DEEPMUSIC_ARKOS:-}" ]; then "$BASE/deepmusic.bin" > "$MUSIC/deepmusic-ui.log" 2>&1; rc=$?; exit "$rc"; else exec "$BASE/deepmusic.bin" > "$MUSIC/deepmusic-ui.log" 2>&1; fi;;
 */STOP.music) stop;;
 */PAUSE.music|*/RESUME.music|*/NEXT.music|*/PREVIOUS.music|*/VOLUME-UP.music|*/VOLUME-DOWN.music)
 case "${1##*/}" in PAUSE*) cmd=PAUSE;; RESUME*) cmd=RESUME;; NEXT*) cmd=NEXT;; PREVIOUS*) cmd=PREVIOUS;; VOLUME-UP*) cmd=UP;; *) cmd=DOWN;; esac
 printf '%s\n' "$cmd" > "$STATE/command";;
 */SHUFFLE.music) { find "$MUSIC" -type f -iname '*.mp3'; if [ -n "${DEEPMUSIC_EXTRA:-}" ] && [ -d "$DEEPMUSIC_EXTRA" ]; then find "$DEEPMUSIC_EXTRA" -type f -iname '*.mp3'; fi; } | shuf > "$STATE/queue.new"; start;;
 */ADD-*.music) slot=${1##*/ADD-}; slot=${slot%.music}; case "$slot" in 1|2|3) if [ -s "$STATE/current" ]; then cat "$STATE/current" >> "$MUSIC/Playlist-$slot.m3u"; fi;; esac;;
 */CLEAR-*.music) slot=${1##*/CLEAR-}; slot=${slot%.music}; case "$slot" in 1|2|3) : > "$MUSIC/Playlist-$slot.m3u";; esac;;
 *.m3u|*.M3U) sed 's/\r$//; /^#/d; /^$/d' "$1" > "$STATE/queue.new"; idx=$(cat "$STATE/start-index" 2>/dev/null); rm -f "$STATE/start-index"; start "${idx:-1}";;
 *.mp3|*.MP3|*.flac|*.FLAC|*.m4a|*.M4A|*.ogg|*.OGG|*.wav|*.WAV) printf '%s\n' "$1" > "$STATE/queue.new"; start;;
esac
