# Torii Quickshell migration

Run `quickshell -c torii` from the Hyprland session. Open its launcher, control panel and wallpaper picker using the notch or, respectively, `quickshell -c torii ipc call launcher toggle`, `quickshell -c torii ipc call control toggle` and `quickshell -c torii ipc call switcher toggle`. Add desired keybindings or autostart when the Hyprland configuration is migrated.

Home Manager seeds missing wallpapers in `~/Pictures/wallpapers` and `~/.config/torii/config.json` without overwriting existing files. Both are writable, as are theme state and wallpaper collections. QML and helper scripts are managed by Nix. The theme helper changes only Quickshell tokens and does not theme the rest of the desktop. Video thumbnails need ffmpeg; video playback uses Qt Multimedia.

The launcher exposes migrated shell functions only. Torii's Arch package management, boot, disk, Hyprland settings, Home Assistant and other integrations are not migrated. Clipboard history, calendar, notifications sounds, optional usage widgets and some menu actions still need helpers or session services. Bluetooth and battery require corresponding system services/hardware. Wallpaper shuffle uses a user systemd timer; login shuffle needs a future session hook.
