#!/bin/sh
BASE=${DEEPMUSIC_BASE:?}
S="$DEEPMUSIC_MUSIC/.deepos"
child=
failures=0
cleanup(){ if [ -n "$child" ]; then kill -CONT "$child" 2>/dev/null; kill "$child" 2>/dev/null; wait "$child" 2>/dev/null; fi; child=; rm -f "$S/spectrum"; echo STOP > "$S/status"; }
trap 'cleanup; exit 0' TERM INT HUP
rm -f "$S/command" "$S/seek"
idx=${1:-1}; case "$idx" in ''|*[!0-9]*) idx=1;; esac; volume=$(cat "$S/volume" 2>/dev/null); case "$volume" in ''|*[!0-9]*) volume=12000;; esac
count=$(wc -l < "$S/queue"); [ "$count" -gt 0 ] || { cleanup; exit 1; }
[ "$idx" -ge 1 ] && [ "$idx" -le "$count" ] || idx=1
[ -s "$S/mode" ] || echo ALL > "$S/mode"
while :; do
 count=$(wc -l < "$S/queue"); [ "$count" -gt 0 ] || { cleanup; exit 1; }
 track=$(sed -n "${idx}p" "$S/queue"); case "$track" in /*) ;; *) track=$DEEPMUSIC_MUSIC/$track;; esac
 printf '%s\n' "$track" > "$S/current";
 { printf '%s\n' "$track"; cat "$S/history.m3u" 2>/dev/null; } | awk '!seen[$0]++' | head -n 100 > "$S/history.tmp"
 mv "$S/history.tmp" "$S/history.m3u"; echo "$volume" > "$S/volume"
 [ -f "$track" ] || { echo "Missing: $track"; cleanup; exit 1; }
 python3 "$BASE/vlc_audio.py" "$volume" "$track" & child=$!
 echo PLAYING > "$S/status"; step=1; manual=0
 while kill -0 "$child" 2>/dev/null; do
  if [ -f "$S/command" ]; then
   cmd=$(cat "$S/command"); rm -f "$S/command"
   case "$cmd" in
    STOP) cleanup; exit 0;; PAUSE) kill -USR1 "$child"; echo PAUSED > "$S/status";; RESUME) kill -USR2 "$child"; echo PLAYING > "$S/status";;
    RESTART) manual=1; step=0; break;;
    NEXT) manual=1; break;; PREVIOUS) manual=1; step=-1; break;;
    SEEKBACK) echo -10 > "$S/seek";;
    SEEKFORWARD) echo 10 > "$S/seek";;
    UP) volume=$((volume+3000)); [ "$volume" -le 32768 ] || volume=32768; echo "$volume" > "$S/volume";;
    DOWN) volume=$((volume-3000)); [ "$volume" -ge 0 ] || volume=0; echo "$volume" > "$S/volume";;
   esac
  fi
  sleep 0.5
 done
 if [ "$manual" = 1 ]; then kill -CONT "$child" 2>/dev/null; kill "$child" 2>/dev/null; wait "$child" 2>/dev/null; else
  wait "$child"; rc=$?; child=;  :
  if [ "$rc" -ne 0 ]; then
   failures=$((failures+1)); echo "Audio engine exit=$rc attempt=$failures track=$track"
   if [ "$failures" -lt 4 ]; then echo RETRY > "$S/status"; sleep 1; continue; fi
   echo "Audio failed after 4 attempts"; cleanup; exit 1
  fi
 fi
 failures=0
  :
 sleep 0.5
 child=
 mode=$(cat "$S/mode" 2>/dev/null)
 if [ "$manual" = 0 ] && [ "$mode" = ONE ]; then step=0; fi
 if [ "$step" = 1 ] && [ "$(cat "$S/shuffle" 2>/dev/null)" = 1 ] && [ "$count" -gt 1 ] && [ "$mode" != OFF ]; then old=$idx; while [ "$idx" = "$old" ]; do idx=$(shuf -i "1-$count" -n 1); done; else idx=$((idx+step)); fi
 if [ "$idx" -gt "$count" ]; then [ "$mode" = OFF ] && [ "$manual" = 0 ] && { cleanup; exit 0; }; idx=1; fi
 [ "$idx" -ge 1 ] || idx=$count
 done
