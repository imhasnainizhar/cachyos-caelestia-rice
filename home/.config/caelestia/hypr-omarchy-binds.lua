-- =====================================================================
-- Omarchy-style keyboard shortcuts (added 2026-12-08, loaded from hypr-user.lua AFTER
-- hypr-windows.lua so these win over Caelestia defaults).  Cheat sheet: ~/rice-replicate/KEYBINDS.md
-- Source: github.com/basecamp/omarchy default/hypr/bindings (+ config/hypr/bindings.conf for apps).
-- Only workspaces 1-3 are mapped.  Caelestia's own binds that are NOT listed here stay as they were.
-- Deliberately kept as-is: Super tap = launcher, Super+Tab = overview, Super+Alt+W (live wallpaper),
-- Ctrl+Super+Shift+R / Ctrl+Super+Alt+R (shell kill/restart), Super+Shift+M (restore minimized).
-- =====================================================================
local HOME = os.getenv("HOME")

-- unbind both spellings Caelestia/Hyprland use for the last key ("Left" vs "left")
local function unb(key)
    pcall(hl.unbind, key)
    pcall(hl.unbind, (key:gsub("(%a+)$", function(k) return k:lower() end)))
    pcall(hl.unbind, (key:gsub("(%a+)$", function(k) return k:sub(1, 1):upper() .. k:sub(2):lower() end)))
end
local function map(key, action, opts)
    unb(key)
    if opts then hl.bind(key, action, opts) else hl.bind(key, action) end
end
local function run(key, cmd, opts) map(key, hl.dsp.exec_cmd(cmd), opts) end
local locked, repeat_locked = { locked = true }, { locked = true, repeating = true }

-- ---- Apps (Omarchy: Super+Return terminal, Super+Shift+B browser, ...) ----
run("SUPER + RETURN",               "uwsm app -- kitty")
run("SUPER + SHIFT + RETURN",       "uwsm app -- brave")
run("SUPER + SHIFT + B",            "uwsm app -- brave")
run("SUPER + SHIFT + ALT + B",      "uwsm app -- brave --incognito")
run("SUPER + E",                    "uwsm app -- thunar")                  -- file manager (Omarchy: Super+Shift+F, taken here by the floating-workspace toggle)
run("SUPER + ALT + M",              "uwsm app -- spotify")                 -- Spotify opens on workspace 3; Super+M jumps there
run("SUPER + SHIFT + A",            "uwsm app -- claude-desktop")          -- Omarchy: ChatGPT slot -> Claude
run("SUPER + SHIFT + ALT + A",      "uwsm app -- brave --app=https://grok.com")
run("SUPER + CTRL + T",             "uwsm app -- kitty --class btop -e btop")  -- Omarchy: Activity
run("SUPER + CTRL + A",             "uwsm app -- pwvucontrol")             -- Omarchy: Audio controls
run("SUPER + CTRL + W",             "uwsm app -- kitty --class nmtui -e nmtui") -- Omarchy: Wifi controls
run("SUPER + CTRL + B",             "uwsm app -- kitty --class bluetooth -e bluetoothctl") -- Omarchy: Bluetooth controls
run("SUPER + CTRL + K",             "uwsm app -- kitty --class keybinds -e less -R " .. HOME .. "/rice-replicate/KEYBINDS.md")

-- ---- Menus / launcher ----
map("SUPER + SPACE",  hl.dsp.global("caelestia:launcher"))   -- Omarchy: launch apps
map("SUPER + ESCAPE", hl.dsp.global("caelestia:session"))    -- Omarchy: system menu
map("SUPER + CTRL + L", hl.dsp.global("caelestia:lock"))     -- lock (Super+L already locks via Caelestia)

-- ---- Window control ----
-- Close = Super+Q (Caelestia).  Omarchy's Super+W stays "Chrome" here (see KEYBINDS.md clashes).
map("SUPER + T",      hl.dsp.window.float())                                     -- toggle floating (Omarchy)
map("SUPER + J",      hl.dsp.layout("togglesplit"))                              -- toggle split (dwindle)
map("SUPER + CTRL + F", hl.dsp.window.fullscreen_state({ internal = 0, client = 2 })) -- tiled full screen
-- Super+F fullscreen and Super+Alt+F "full width" are already Caelestia defaults.
map("SUPER + O", function()                                                      -- pop out (float + pin + centre)
    local a = hl.get_active_window()
    if not a then return end
    local sel = "address:" .. a.address
    if a.pinned then
        hl.dispatch(hl.dsp.window.pin({ action = "off", window = sel }))
        hl.dispatch(hl.dsp.window.float({ action = "off", window = sel }))
    else
        if not a.floating then hl.dispatch(hl.dsp.window.float({ action = "on", window = sel })) end
        hl.dispatch(hl.dsp.window.pin({ action = "on", window = sel }))
        hl.dispatch(hl.dsp.window.center())
    end
end)
map("SUPER + G",       hl.dsp.group.toggle())                                    -- window groups (Omarchy)
map("SUPER + ALT + G", hl.dsp.window.move({ out_of_group = true }))

-- Focus (Super+arrows), move (Super+Shift+arrows), resize (Super+- / = and Super+Alt+arrows),
-- Super+mouse drag/resize and Super+scroll workspaces are already Caelestia defaults.

-- ---- Workspaces 1-3 ----
for i = 1, 9 do
    map("SUPER + SHIFT + " .. i,         hl.dsp.window.move({ workspace = i, follow = true }))   -- move window + follow (Omarchy)
    map("SUPER + SHIFT + ALT + " .. i,   hl.dsp.window.move({ workspace = i, follow = false }))  -- move silently (Omarchy)
end
map("SUPER + CTRL + TAB", hl.dsp.focus({ workspace = "previous" }))              -- former workspace (Omarchy)
-- Scratchpad: Super+S toggle, Super+Alt+S send window  (Caelestia "special" workspace, same as Omarchy)

-- ---- Clipboard (Omarchy universal copy / paste / cut) ----
map("SUPER + C", hl.dsp.send_shortcut({ mods = "CTRL",  key = "Insert" }))       -- universal copy
map("SUPER + V", hl.dsp.send_shortcut({ mods = "SHIFT", key = "Insert" }))       -- universal paste
map("SUPER + X", hl.dsp.send_shortcut({ mods = "CTRL",  key = "X" }))            -- universal cut
run("SUPER + CTRL + V", "pkill fuzzel || caelestia clipboard")                   -- clipboard manager (history)

-- ---- Captures ----
-- Print = screenshot, Super+Shift+S = region freeze, Super+Shift+Alt+S = region (Caelestia defaults)
run("SUPER + PRINT", "hyprpicker -a")                                            -- colour picker (Omarchy); Super+Shift+C also works
run("ALT + PRINT",   "caelestia record")                                         -- screen recording (Omarchy)

-- ---- Info (12-hour clock) ----
run("SUPER + CTRL + ALT + T", [[notify-send -u low "$(date +'%A %I:%M %p  ·  %d %B %Y')"]])
run("SUPER + CTRL + ALT + B", [[notify-send -u low "Battery $(cat /sys/class/power_supply/BAT0/capacity)% ($(cat /sys/class/power_supply/BAT0/status))"]])

-- ---- Media / brightness (Caelestia already handles the normal keys + OSD) ----
run("ALT + XF86AudioRaiseVolume",  "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 1%+", repeat_locked)
run("ALT + XF86AudioLowerVolume",  "wpctl set-volume @DEFAULT_AUDIO_SINK@ 1%-", repeat_locked)
run("ALT + XF86MonBrightnessUp",   "brightnessctl set +1%", repeat_locked)
run("ALT + XF86MonBrightnessDown", "brightnessctl -n5% set 1%-", repeat_locked)
run("SHIFT + XF86MonBrightnessUp",   "brightnessctl set 100%", locked)
run("SHIFT + XF86MonBrightnessDown", "brightnessctl set 5%", locked)
