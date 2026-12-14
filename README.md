# DeepMusic 5.0 — Definitive Edition candidate (ARM64)
Based on original 4.1. Preserves player UI, MP3 decoding, spectrum, playlists, history, search, controls and detached playback. Adds optional ALSA shared PCM configuration, stop, restore and diagnostic tools. No automatic system changes. ARM64 only, as in original workflow.

## Build
Upload repository contents including .github. Actions > DeepMusic 5.0 ARM64 Native > Run workflow. Download DeepMusic-5.0-R35S-R36S artifact. Original Debian 11 ARM64 build environment retained.

## Install
Stop previous player or reboot. Back up existing ports/deepmusic. Copy artifact ports and tools contents into corresponding directories on the same active ROM partition. Keep music and bgmusic intact. Refresh EmulationStation. Open Ports > DeepMusic.

## Shared audio test
First try original audio configuration. If concurrent audio fails, close games and stop player, run Tools > DeepMusic Audio Enable. Check deepmusic-audio-setup.log on ROM root. Tool selects first playback PCM and tests 48 kHz stereo dmix before replacing current user's ~/.asoundrc (backup retained). Existing custom ALSA config is temporarily replaced, not merged. Reboot or restart applications. Test DeepMusic plus DraStic, PPSSPP, RetroArch. Apps opening hw directly, using another user/config or incompatible ALSA libraries may still fail. No guarantee of hardware compatibility. If setup test fails, original config remains unchanged. If problems occur run DeepMusic Audio Restore and reboot. Tools must run as same user as player/emulators. If Tools and Ports are on separate cards, install tools beside active ports or adjust paths.

DeepMusic Stop uses original worker PID validation and graceful shutdown. DeepMusic Audio Diagnose writes deepmusic-audio-diagnostic.txt; run during conflict and send log. Do not delete backup manually. No source compilation or device testing performed in preparation environment.
