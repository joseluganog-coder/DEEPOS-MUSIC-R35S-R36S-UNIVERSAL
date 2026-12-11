# DeepMusic 4.0 Universal (experimental)
SDL2 interface from 3.0; new libmpg123 PCM decoder + SDL2 queued ALSA audio. Real 24-band spectrum from decoded PCM (Goertzel), approximate, not a calibrated analyzer. No global mixer writes. Volume is digital. Existing playlist/history/search/repeat/shuffle retained. R3 toggles spectrum; keyboard V. ArkOS mapped SDL controllers supported, raw joystick fallback uses GA36 indices and may require adjustment. R2 playlists, L2 pause, L/R tracks. Volume change restarts current track, as in previous version. No album art/EQ yet.

## Build
Upload all files including hidden .github to a GitHub repository. Actions > DeepMusic 4.0 Universal > Run workflow. Two independent artifacts. ARM64 built against Debian 11 glibc 2.31; requires compatible ArkOS system SDL2 (>=2.0.6), ALSA and libc. ARM32 built against Debian 13. Not tested on physical devices.

## GA36
Stop old DeepMusic, run DeepAudio Recovery if muted, shut down. Back up /opt/musicplayer and /roms/music/.deepos. Copy artifact ROOTFS/opt/musicplayer files into existing directory (delete old launch.sh, worker.sh, deepmusic.bin first); keep music and playlists. Copy ROMS marker if missing. Old lib/modules are not used by new launcher. Existing menu remains. Ensure binaries executable (chmod +x if needed).

## R35S/R36S ArkOS
Extract artifact ports folder contents into active ROM partition ports directory (EASYROMS or second card). DeepMusic.sh and deepmusic directory must be siblings. MP3s are scanned recursively in both bgmusic (TLPlayer library) and music beside ports. The music folder is created automatically and retains DeepMusic playlists and state; bgmusic is not modified. Refresh EmulationStation, open Ports > DeepMusic. Exiting stops audio to avoid conflicts with games. No PortMaster integration yet. No kernel or system config changes. If launch fails inspect music/deepmusic-ui.log and music/music-log.txt. Test first track, automatic transition, pause, skip, exit, game sound. If audio fails, stop and revert; do not change system mixer blindly.

## 4.1 R35S
GO-Super raw mapping from es_input.cfg. A play, B back/minimize, X favorite, Y choose playlist (five fixed slots), START settings, SELECT search, L3 shuffle, R3 spectrum. Left stick vertical navigation; right stick vertical volume, horizontal seek 10 seconds. Audio detached with setsid; stop via START menu. Concurrent emulator audio depends on ALSA mixing. Source build required. No hardware test yet.
