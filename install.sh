#!/usr/bin/env bash
# Install Hasnain's CachyOS + Hyprland + Caelestia (CoD) rice.
#   ./install.sh            copy user files into $HOME (existing files are backed up), enable user services
#   ./install.sh --dry-run  show what would happen
#   ./install.sh --system   also install the system files (login screen, resume hook; needs sudo)
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.rice-backup-$STAMP"
DRY=0; SYSTEM=0
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    --system) SYSTEM=1 ;;
    -h|--help) sed -n 2,5p "$0"; exit 0 ;;
    *) echo "unknown option: $a"; exit 1 ;;
  esac
done
run() { if [ "$DRY" = 1 ]; then echo "[dry-run] $*"; else "$@"; fi; }

echo "== Packages you need (CachyOS / Arch) =="
echo "  repo: hyprland uwsm quickshell caelestia-shell caelestia-cli fish kitty greetd noctalia-greeter plymouth limine"
echo "  repo: papirus-icon-theme grim slurp wl-clipboard jq python qtengine"
echo "  AUR : nwg-dock-hyprland papirus-folders swappy"

echo "== Backing up anything that would be overwritten to $BACKUP =="
( cd "$REPO/home" && find . -type f -print0 ) | while IFS= read -r -d "" f; do
  f="${f#./}"
  if [ -e "$HOME/$f" ] && ! cmp -s "$REPO/home/$f" "$HOME/$f"; then
    run mkdir -p "$BACKUP/$(dirname "$f")"
    run cp -a "$HOME/$f" "$BACKUP/$f"
    echo "  backup: ~/$f"
  fi
done

echo "== Copying user files =="
run rsync -a --exclude=".git/" "$REPO/home/" "$HOME/"
( cd "$REPO/home/.local/bin" && for b in *; do [ -f "$b" ] && run chmod +x "$HOME/.local/bin/$b"; done )

echo "== User services =="
run systemctl --user daemon-reload
for u in caelestia-shell.service qs-overview.service qs-dock.service qs-snap.service \
         caelestia-dock-sync.path notify-sound.service wallpaper-rotate.timer; do
  if [ -f "$HOME/.config/systemd/user/$u" ]; then
    run systemctl --user enable "$u" || echo "  could not enable $u"
  fi
done

if [ "$SYSTEM" = 1 ]; then
  echo "== System files (sudo) =="
  for f in etc/greetd/config.toml var/lib/noctalia-greeter/greeter.toml var/lib/noctalia-greeter/sync.toml \
           usr/lib/systemd/system-sleep/50-caelestia-resume; do
    if [ -e "/$f" ]; then run sudo cp -a "/$f" "/$f.rice-backup-$STAMP"; fi
    run sudo install -Dm644 "$REPO/system/$f" "/$f"
    echo "  installed /$f"
  done
  echo "  sudoers: check system/etc/sudoers.d/* and install with visudo -cf, replacing the user name."
  echo "  Plymouth theme name: $(grep -h "^Theme" "$REPO/system/etc/plymouthd.conf"). Limine theme: system/boot/limine-snippet.conf"
else
  echo "== System files skipped (login screen, resume hook). Re-run with --system to install them. =="
fi

echo
echo "Done. Backups (if any): $BACKUP"
echo "Log out and back in, or run: hyprctl reload && systemctl --user restart caelestia-shell qs-overview qs-dock qs-snap"
echo "Wallpapers are not in this repo; see WALLPAPERS.md."
