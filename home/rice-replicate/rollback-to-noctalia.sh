#!/usr/bin/env bash
# Roll back from Caelestia to the stock CachyOS Noctalia setup (created 2026-12-07).
set -u
B=.bak-replicate-20261207
systemctl --user disable --now caelestia-shell.service qs-overview.service wallpaper-rotate.timer notify-sound.service caelestia-dock-sync.path
rm -rf ~/.config/hypr.caelestia-off && mv ~/.config/hypr ~/.config/hypr.caelestia-off && cp -a ~/.config/hypr$B ~/.config/hypr
cp -a ~/.config/uwsm/env$B ~/.config/uwsm/env
cp -a ~/.config/gtk-3.0/gtk.css$B ~/.config/gtk-3.0/gtk.css; cp -a ~/.config/gtk-4.0/gtk.css$B ~/.config/gtk-4.0/gtk.css
cp -a ~/.config/kitty/kitty.conf$B ~/.config/kitty/kitty.conf
for p in $(pgrep -x nwg-dock-hyprland); do kill $p; done
hyprctl reload
setsid -f noctalia >/dev/null 2>&1
echo "Rolled back. Log out and back in for the env changes."
