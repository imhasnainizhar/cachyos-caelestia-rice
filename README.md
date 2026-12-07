# CachyOS · Hyprland 0.57 · Caelestia rice (Call of Duty theme)

Hasnain's desktop setup for his CachyOS laptop: **CachyOS + Hyprland 0.57.2 (Lua config, uwsm) + Caelestia shell + Quickshell 0.3**,
with a **Call of Duty** look: CoD wallpapers, CoD-red Plymouth boot splash, Limine splash and a noctalia-greeter login screen that follows the desktop colours.

## Folder map

| Path in repo | Goes to | What it is |
|---|---|---|
| `home/.config/hypr/` | `~/.config/hypr/` | Hyprland Lua config (Caelestia dots), colour scheme, variables |
| `home/.config/caelestia/` | `~/.config/caelestia/` | Caelestia user config: `hypr-user.lua`, `hypr-vars.lua`, `hypr-windows.lua`, `hypr-omarchy-binds.lua`, `hypr-dock.lua`, `dock-mode`, `shell.json`, per-monitor settings |
| `home/.config/quickshell/caelestia/` | `~/.config/quickshell/caelestia/` | Patched Caelestia shell (bar, capture menu, drawers) |
| `home/.config/quickshell/overview/` | `~/.config/quickshell/overview/` | Spaces overview (Super+Tab / 4-finger swipe) |
| `home/.config/quickshell/dock/` | `~/.config/quickshell/dock/` | Per-workspace autohide macOS-style dock |
| `home/.config/quickshell/snap/` | `~/.config/quickshell/snap/` | Snap-layout picker (hover the maximize button) |
| `home/.local/bin/` | `~/.local/bin/` | Custom scripts: `hypr-minimize`, `hypr-winctl`, `caelestia-capture`, `caelestia-shell-guard`, `caelestia-shell-run`, `caelestia-apps-sync`, `caelestia-dock`, `caelestia-dock-sync`, `wallpaper-rotate`, `live-wallpaper`, Spotify helpers and more |
| `home/.config/systemd/user/` | `~/.config/systemd/user/` | `caelestia-shell`, `qs-overview`, `qs-dock`, `qs-snap`, `caelestia-dock-sync` (path + service), `wallpaper-rotate` (timer), `notify-sound` |
| `home/.config/fish/` | `~/.config/fish/` | fish config (CachyOS config + Caelestia terminal colours) and fish universal variables (Pure prompt) |
| `home/.config/kitty/` | `~/.config/kitty/` | kitty terminal + Caelestia colours |
| `home/.config/gtk-3.0/`, `home/.config/gtk-4.0/` | `~/.config/gtk-3.0/`, `~/.config/gtk-4.0/` | GTK theme settings and CSS |
| `home/.config/nwg-dock-hyprland/` | `~/.config/nwg-dock-hyprland/` | Old nwg dock style/pins (dock-mode is `quickshell`) |
| `home/.config/uwsm/` | `~/.config/uwsm/` | Session environment (cursor theme, Qt platform theme) |
| `home/rice-replicate/` | `~/rice-replicate/` | `README.txt`, `KEYBINDS.md` (full shortcut sheet), `rollback-to-noctalia.sh` |
| `system/` | system paths (see below) | greetd, noctalia-greeter, resume hook, sudoers snippets, Plymouth/Limine theme info |
| `WALLPAPERS.md` | — | List of the wallpapers, which are not in the repo |

Starship is not installed on this laptop; the fish prompt is the Pure prompt (settings in `fish_variables`).

## Key features

- **Minimize gesture**: 3-finger swipe down minimizes the focused window; Super+Shift+M or the dock restores it (`hypr-minimize`).
- **Spaces overview**: Super+Tab or 4-finger swipe up/down opens a Quickshell overview of all workspaces, including dimmed minimized windows.
- **Capture menu**: screenshot / screen recording menu in the bar, styled like the other bar menus.
- **Dock**: autohide macOS-style per-workspace Quickshell dock at the bottom; it stays hidden over full-screen apps and slides up when the pointer hits the bottom edge.
- **Edge-to-edge fullscreen**: maximized / full-screen apps fill the whole screen (3-finger swipe up toggles maximize).
- **Keybinds**: Omarchy-style shortcuts on top of Caelestia, tap Super for the launcher. Full list in [`home/rice-replicate/KEYBINDS.md`](home/rice-replicate/KEYBINDS.md).
- **Wallpapers**: random Call of Duty wallpaper every 30 minutes (`wallpaper-rotate.timer`).
- **Login screen**: greetd + noctalia-greeter, colours synced from the desktop; **resume hook** turns displays back on after sleep.

## Install

```bash
git clone https://github.com/<your-username>/cachyos-caelestia-rice.git
cd cachyos-caelestia-rice
./install.sh --dry-run     # see what would change
./install.sh               # copy user files into ~ (backs up changed files to ~/.rice-backup-<date>), enable user services
./install.sh --system      # also install the system files (login screen, resume hook; asks for sudo)
```

Then log out and back in (or `hyprctl reload` and restart the user services).

### System files (`system/`)

| Repo file | System path |
|---|---|
| `system/etc/greetd/config.toml` | `/etc/greetd/config.toml` |
| `system/var/lib/noctalia-greeter/greeter.toml`, `sync.toml` | `/var/lib/noctalia-greeter/` |
| `system/usr/lib/systemd/system-sleep/50-caelestia-resume` | `/usr/lib/systemd/system-sleep/50-caelestia-resume` |
| `system/etc/plymouthd.conf` | `/etc/plymouth/plymouthd.conf` (theme `cod-red`) |
| `system/boot/limine-snippet.conf` | theme part of `/boot/limine.conf` (wallpaper `boot():/limine-splash.png`) |
| `system/etc/sudoers.d/50-caelestia-brave-theme`, `51-caelestia-papirus` | `/etc/sudoers.d/` (replace the user name; check with `visudo -cf`) |

### Roll back

`~/rice-replicate/rollback-to-noctalia.sh` returns to the stock CachyOS Noctalia setup, if the `.bak-replicate-20261207` backups still exist.

## Publishing

`./publish.sh` logs in to GitHub with `gh` if needed, sets the commit email to your GitHub noreply address, creates the private repo `cachyos-caelestia-rice` and pushes `main`.
