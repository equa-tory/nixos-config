# NixOS Progress

## Completed
- NixOS with Btrfs and systemd-boot
- NVIDIA drivers and PipeWire
- Modular configuration
- Flakes and GitHub
- Home Manager
- Helium, Codex, v2rayN installed
- Basic Torii Quickshell migration
- Writable wallpaper library

## Next
- Switch and live-test the v2rayN launcher, proxy and TUN after making an encrypted backup
- Fix missing fonts
- Migrate Hyprland configuration
- Quickshell autostart and keybindings
- Restore Torii theme integration
- Test clipboard history and notifications in a live session
- Restore optional Torii widgets
- Gaming and Fortnite
- Store cleanup configuration
- Disko and VM installation test

## Rules
- Migrate incrementally
- Keep nixpkgs pinned
- Never run the Arch installer
- Preserve NTFS partitions
- Commit each working stage
- Never commit secrets

## Hyprland and Zsh migration (prepared, not yet switched)
- Installed Hyprland 0.55.4 accepts Lua. The migrated config passes `Hyprland --verify-config`; a copy of the previous config is `home/hyprland/fallback.lua`. Home Manager backs up colliding files with the `.pre-torii` suffix. The switch is not activated until `sudo nixos-rebuild switch --flake ~/nixos-config#nixos`.
- Torii monitor placement, 240 Hz DP-2, US/Russian layouts, animations, decorations, window rules, most keybindings, Quickshell start/IPC shortcuts and wallpaper-driven Hyprland/prompt colors are configured. New monitors fall back to preferred mode. The monitor layout changes on the next Hyprland session.
- Hyprland 0.55.4 lacks Torii's `input.keyboard.key` event. Alt-Tab uses a modifier release bind that requires hands-on testing and may not commit in every release order; Torii's mouseguard is unavailable. The fullscreen-game submap and floating-window mode are deferred: their runtime Lua crashes `--verify-config` on this version. The hyprbars plugin is not configured or installed. Recording, OCR and minimize binds are deferred because their Torii helpers or dependencies are not migrated. Screenshot and clipboard support is described below. Default application, app-rule and other advanced Torii helpers remain unmigrated.
- A headless Hyprland test could not initialize its backend here; verifier success does not replace testing an actual session. Preserve a second TTY before first login; the previous configuration is available at `~/.config/hypr/hyprland.lua.pre-torii` after activation and as `~/.config/hypr/fallback.lua`. To use it once, start Hyprland with `--config ~/.config/hypr/fallback.lua`; to restore it persistently, update the Home Manager source to that fallback and rebuild.
- Zsh, Powerlevel10k, autosuggestions, syntax highlighting and shell utilities are declarative; `.p10k.zsh` is copied only if absent so the p10k wizard can edit it. SSH terminal fallback and proxy wrappers are retained. `codex-update` explains that Codex is flake-managed instead of running npm; translate service URL is opt-in via `TORII_TRANSLATE_URL`. Torii's UWSM tty autostart is omitted. Switch activates Zsh as equa's login shell; existing shells do not change automatically.
- Validation: Zsh syntax and interactive initialization, mock SSH TERM behavior and mock Codex proxy propagation passed. No actual SSH connection or external Codex/proxy request was made. Existing Quickshell theme and wallpaper files remain writable.

## Kitty, Neovim, history and desktop helpers (prepared, not yet switched)
- Zsh writes shared extended history to `${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history`. The conflicting inactive Home Manager history option was removed. Interactive shells create the directory; an existing history file remains in place.
- Kitty and Neovim configuration, including the original `lazy-lock.json`, are in `home/kitty` and `home/nvim` and are linked to the checkout so edits and lazy.nvim lockfile updates do not need a rebuild. Kitty uses NixOS's Zsh path. Wallpaper themes generate Kitty and Neovim colors. lazy.nvim downloads plugins and Tree-sitter parsers on first use; the copied lockfile pins plugin revisions.
- Neovim, build tools, formatters and language servers for Python, C#, C/C++, JavaScript/TypeScript, JSON, HTML, CSS and Lua are provided by Nix. Mason automatic installation is disabled for these servers and Neovim enables them from PATH.
- Hyprland starts the text and image cliphist watchers; Super+V opens the existing panel. Super+Shift+Q captures the focused monitor and Super+Shift+W captures a selection, saving to Pictures/Screenshots and copying to the clipboard. Notification sounds use Torii settings, respect do-not-disturb, and fall back to the packaged freedesktop sounds. Screen recording, OCR, QR and color picker dependencies remain outside this stage.
- Validation: the final NixOS system build and Hyprland config verification passed; an isolated interactive Zsh history persisted into a second session. Neovim restored every locked plugin revision and Pyright attached to a test project. Screenshot and sound helper behavior was exercised with mocks. Clipboard capture/paste, screenshots, sound playback, Kitty display, a real reboot and other language servers still need a live session test after switching. The current system was not switched.

## v2rayN reproducibility (prepared, not yet switched)
- `modules/proxy.nix` provides v2rayN with a launcher shared by the shell and application menu, pinned Nix Xray/sing-box and geoip/geosite data, the TUN kernel module, and `codex-proxy`. The launcher fixes v2rayN's local-data path at `~/.local/share/v2rayN`; portable builds previously used their own writable application directory. Both this directory and the older `~/v2rayN` are retained and have been restricted to mode 700. They contained equal profile/subscription counts, but have not been compared or merged.
- On next launch after switching, existing conflicting core and geographic files are preserved under `nix-previous` and replaced by Nix links. Existing sing-box `.srs` rule sets stay writable and must be backed up. TUN uses v2rayN's built-in authenticated sudo flow; no passwordless sudo is configured.
- [Backup, restore and operational details](docs/v2rayn.md) cover both profile trees, encrypted off-machine backups and what must be restored separately. No actual profile backup was created because v2rayN is still running; quit it and follow the procedure before switching.
- Validation: the full system build succeeded; the built menu entry resolves to the same launcher as the system command. Isolated tests verified fixed data paths, preserved profiles and old binaries, idempotent links, Codex proxy environment, and encrypted backup/restore. The existing Xray config validated against Nix's geo data and the running proxy reached an HTTPS test endpoint. Live menu launch after switch, sing-box/TUN authentication and routing, DNS, a reboot, and restoration of real profiles remain to be tested. No NixOS switch was performed.
