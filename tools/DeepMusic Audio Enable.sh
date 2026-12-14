#!/bin/bash
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
exec > "$ROOT/deepmusic-audio-setup.log" 2>&1
# Stop player before changing PCM routing.
bash "$ROOT/tools/DeepMusic Stop.sh" || exit 1
CONF="$HOME/.asoundrc"
BACK="$HOME/.asoundrc.deepmusic-backup"
FLAG="$HOME/.deepmusic-audio-enabled"
if [ -e "$FLAG" ]; then echo 'Already enabled'; exit 0; fi
if [ -e "$BACK" ] || [ -L "$BACK" ]; then echo 'Backup already exists; restore first'; exit 1; fi
# Select first playback PCM; override with DEEPMUSIC_PCM=card,device if needed.
PCM=${DEEPMUSIC_PCM:-$(awk '/playback/ {split($1,a,"-"); printf "%d,%d",a[1],a[2]; exit}' /proc/asound/pcm)}
[[ "$PCM" =~ ^[0-9]+,[0-9]+$ ]] || { echo 'No playback PCM found'; exit 1; }
TMP=$(mktemp "$HOME/.deepmusic-asound.XXXXXX")
trap 'rm -f "$TMP"' EXIT
cat > "$TMP" <<CFG
# DeepMusic 5.0 shared playback
pcm.deepmusic_mix {
 type dmix
 ipc_key 567821
 ipc_key_add_uid false
 ipc_perm 0666
 slave {
  pcm "hw:$PCM"
  rate 48000
  channels 2
  format S16_LE
  period_size 1024
  buffer_size 4096
 }
}
pcm.!default {
 type plug
 slave.pcm "deepmusic_mix"
}
CFG
# Test candidate without modifying the active configuration.
if command -v aplay >/dev/null; then
 TEST=$(mktemp)
 printf '</usr/share/alsa/alsa.conf>\n' > "$TEST"
 cat "$TMP" >> "$TEST"
 if ! ALSA_CONFIG_PATH="$TEST" aplay -q -D default -t raw -f S16_LE -c 2 -r 48000 -d 1 /dev/zero; then rm -f "$TEST"; echo 'PCM test failed; no changes made'; exit 1; fi
 rm -f "$TEST"
else echo 'aplay unavailable; no changes made'; exit 1; fi
if [ -e "$CONF" ] || [ -L "$CONF" ]; then cp -a "$CONF" "$BACK"; fi
mv -f "$TMP" "$CONF"
touch "$FLAG"
echo "Shared PCM enabled: $PCM; restart applications."
