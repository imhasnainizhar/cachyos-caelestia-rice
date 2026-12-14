-- ===== Hasnain's Hyprland user config (replicated from LinuxPc 2026-12-07) =====
-- Laptop panel: HP EliteBook 840 G9, eDP-1 1920x1200@60 (native), scale 1.0
-- (was 1.25 until 2026-12-07; Hasnain asked for 25% smaller scaling)
hl.monitor({
    output   = "eDP-1",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
    xwayland = { force_zero_scaling = true },
})

-- Qt apps follow the Caelestia colours (qtengine)
hl.env("QT_QPA_PLATFORMTHEME", "qtengine")
hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- The shell runs as a systemd user service (caelestia-shell.service), restarted on crash.
hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user start caelestia-shell.service qs-overview.service")
end)

-- ===== Workspace overview (Super+Tab) =====
pcall(function() hl.unbind("SUPER + TAB") end)
pcall(function() hl.unbind("SUPER + SHIFT + TAB") end)
hl.bind("SUPER + TAB", hl.dsp.exec_cmd("qs ipc -c overview call overview cycle"))
hl.bind("SUPER + SHIFT + TAB", hl.dsp.exec_cmd("qs ipc -c overview call overview cycleBack"))

-- ===== Rice: animations (round 3: snappy, 200-400ms; speed unit = 100ms) =====
hl.curve("rice_snap",      { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.0 } } })
hl.curve("rice_overshoot", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.curve("rice_out",       { type = "bezier", points = { { 0.3, 0.0 }, { 0.8, 0.15 } } })
hl.curve("rice_smooth",    { type = "bezier", points = { { 0.25, 1.0 }, { 0.5, 1.0 } } })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 3.5, bezier = "rice_overshoot", style = "popin 80%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 2.5, bezier = "rice_out",       style = "popin 85%" })
hl.animation({ leaf = "windowsMove",      enabled = true, speed = 3,   bezier = "rice_snap" })
hl.animation({ leaf = "workspaces",       enabled = true, speed = 3.5, bezier = "rice_snap",      style = "slidefade 15%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3,   bezier = "rice_snap",      style = "slidefadevert 15%" })
hl.animation({ leaf = "layersIn",         enabled = true, speed = 3,   bezier = "rice_snap",      style = "fade" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 2,   bezier = "rice_out",       style = "fade" })
hl.animation({ leaf = "fadeLayers",       enabled = true, speed = 3,   bezier = "rice_smooth" })
hl.animation({ leaf = "fade",             enabled = true, speed = 3,   bezier = "rice_smooth" })
hl.animation({ leaf = "fadeDim",          enabled = true, speed = 4,   bezier = "rice_smooth" })
hl.animation({ leaf = "border",           enabled = true, speed = 4,   bezier = "rice_smooth" })


-- Dim inactive windows slightly
hl.config({
    decoration = {
        dim_inactive = true,
        dim_strength = 0.06,
    },
})

-- ===== Live wallpaper (mpvpaper) + rotation + sounds (round 3) =====
-- live-wallpaper on|off|toggle|next ; wallpaper-rotate on|off|now ; desktop-sounds on|off
hl.layer_rule({ name = "mpvpaper", match = { namespace = "^mpvpaper$" }, no_anim = true })

pcall(function() hl.unbind("SUPER + ALT + W") end)
hl.bind("SUPER + ALT + W", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/live-wallpaper toggle"))

-- pause the live wallpaper while something is fullscreen (and resume after)
local function live_sync()
    hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/live-wallpaper sync")
end
hl.on("window.fullscreen", live_sync)
hl.on("workspace.active", live_sync)
hl.on("window.destroy", live_sync)

hl.on("hyprland.start", function()
    hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/live-wallpaper restore")
end)

-- ===== Dock: nwg-dock-hyprland (autohide, no exclusive zone) =====
hl.layer_rule({
    name         = "nwg-dock",
    match        = { namespace = "^(nwg-dock|nwg-dock-hyprland|gtk-layer-shell)$" },
    blur         = true,
    ignore_alpha = 0.2,
    animation    = "slide",
    above_lock   = false,
})

hl.on("hyprland.start", function()
    hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/caelestia-dock")
end)

-- (Workspace 3 / Spotify pinning, autostart and Super+M removed 2026-12-14: Spotify no longer auto-starts or gets a dedicated workspace.)

-- ===== Flatpak apps visible in the launcher (added 2026-12-07) =====
hl.env("XDG_DATA_DIRS", os.getenv("HOME") .. "/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:/usr/local/share:/usr/share")

-- ===== Chrome (Flatpak) is the default browser; Super+W opens it =====
hl.env("BROWSER", "google-chrome")
pcall(function() hl.unbind("SUPER + W") end)
hl.bind("SUPER + W", hl.dsp.exec_cmd("uwsm app -- flatpak run com.google.Chrome"))

-- ===== Resize tiled windows by dragging the borders/gaps between them =====
-- (Caelestia's base config leaves resize_on_border at its default: off)
hl.config({
    general = {
        resize_on_border        = true,
        extend_border_grab_area = 15,
        hover_icon_on_border    = true,
    },
})

-- ===== Gestures, floating workspaces, title bars, snap layouts, Alt+Tab =====
-- see ~/.config/caelestia/hypr-windows.lua
do
    local ok, err = pcall(dofile, os.getenv("HOME") .. "/.config/caelestia/hypr-windows.lua")
    if not ok then hl.exec_cmd("notify-send -u critical 'hypr-windows.lua' " .. string.format("%q", tostring(err))) end
end

-- ===== Dock hook (owned by the dock setup; file may not exist) =====
pcall(dofile, os.getenv("HOME") .. "/.config/caelestia/hypr-dock.lua")

-- ===== Omarchy-style keyboard shortcuts (cheat sheet: ~/rice-replicate/KEYBINDS.md) =====
do
    local ok, err = pcall(dofile, os.getenv("HOME") .. "/.config/caelestia/hypr-omarchy-binds.lua")
    if not ok then hl.exec_cmd("notify-send -u critical hypr-omarchy-binds.lua " .. string.format("%q", tostring(err))) end
end

-- ===== Ctrl+Shift+Esc opens Mission Center (btop moved to Ctrl+Shift+Alt+Esc) =====
pcall(function() hl.unbind("CONTROL + SHIFT + Escape") end)
hl.bind("CONTROL + SHIFT + Escape", hl.dsp.exec_cmd("uwsm app -- missioncenter"))
hl.bind("CONTROL + SHIFT + ALT + Escape", hl.dsp.exec_cmd("uwsm app -- kitty -e btop"))

-- ===== Maximize = real fullscreen, edge to edge (added 2026-12-08) =====
-- Hyprland "maximized" (state 1) stops at the bar/dock reserved area and keeps gaps.
-- Internal fullscreen (state 2) covers the whole monitor, no border/rounding.
--   * an app's own maximize button -> Hyprland sets maximized (1) -> hook promotes it to
--     internal 2 with client 1 (the app still sees itself as maximized, so its
--     restore button / un-maximize still works)
--   * 3-finger swipe up -> toggles the same internal-2 fullscreen
do
    local function wsel(w)
        local a = tostring(w.address or "")
        if not a:match("^0x") then a = "0x" .. a end
        return "address:" .. a
    end
    local busy = false

    -- internal 2, client 1
    local function go_full(w)
        busy = true
        hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 2, client = 1, action = "set", window = wsel(w) }))
        busy = false
    end
    -- fully back to normal (internal 0, client 0)
    local function go_normal(w)
        busy = true
        hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, action = "set", window = wsel(w) }))
        busy = false
    end

    -- app maximize request (or anything that makes a window "maximized") -> real fullscreen
    hl.on("window.fullscreen", function(w)
        if busy or not w then return end
        if (w.fullscreen or 0) == 1 then go_full(w) end
    end)

    -- 3-finger up: toggle real fullscreen (up again = restore). 3-finger down stays minimize.
    function HF.gesture_up()
        local w = HF.window_at_cursor() or hl.get_active_window()
        if not w then return end
        if (w.fullscreen or 0) ~= 0 then go_normal(w) else go_full(w) end
    end

    -- hyprbars green button / double-click on the bar: same fullscreen toggle
    function HF.toggle_max(target)
        local w
        if target == nil then w = hl.get_active_window()
        elseif type(target) == "table" and target.address and not target.class and target.at == nil then
            w = hl.get_window(wsel(target))
        elseif type(target) == "string" then
            w = hl.get_window(target:match("^address:") and target or wsel({ address = target }))
        else w = target end
        if not w then return end
        if (w.fullscreen or 0) ~= 0 then go_normal(w) else go_full(w) end
    end
end

-- Apps that draw their own close/min/max buttons never get a hyprbars title bar
-- only when hyprbars is loaded (otherwise Hyprland shows "unknown field hyprbars:no_bar") (2026-12-14)
if HF and HF.bars_loaded then
    hl.window_rule({ name = "maxfs-nobar-csd-extra",
        match = { class = "(?i:^(spotify|equibop|discord|vesktop|legcord|armcord|org\\.gnome\\..*|org\\.kde\\..*|.*nautilus.*|code|cursor|codium|thunar|nemo|kitty-.*)$)" },
        ["hyprbars:no_bar"] = true })
end

-- ===== Spaces stay alive while empty so 3-finger swipe can reach them (2026-12-08) =====
pcall(dofile, os.getenv("HOME") .. "/.config/caelestia/hypr-spaces.lua")

-- Super tap opens launcher via direct IPC (global shortcut path unreliable) (Grok Bot 2026-12-14)
pcall(function() hl.unbind("SUPER + SUPER_L") end)
hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd("sh -c \"date +%T >> /tmp/superkey.log; qs -c caelestia ipc call drawers toggle launcher\""), { release = true })
