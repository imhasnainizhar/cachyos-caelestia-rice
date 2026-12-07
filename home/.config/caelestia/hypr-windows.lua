-- =====================================================================
-- Hasnain's window features (added 2026-12-07, loaded from hypr-user.lua)
--   * touchpad gestures (3-finger ws swipe, 4-finger overview, 3-finger up
--     maximize, 3-finger DOWN = minimize the focused window; SUPER+SHIFT+M restores)
--   * hyprbars title bars with minimize / maximize / close on FLOATING
--     windows that don't draw their own buttons
--   * per-workspace "floating mode" (SUPER+SHIFT+F) + snap layouts
--     (hover the green maximize button, or SUPER+SHIFT+arrows)
--   * Alt+Tab only on floating workspaces
--
-- Minimize scheme (used by the dock too):
--   window gets tag  "minimized-from-<wsid>"  and moves to  special:minimized
--   restore with:    hyprctl eval 'HF.restore("0xADDRESS")'   (jumps to its workspace)
--                    hyprctl eval 'HF.restore("0xADDRESS", true)' (no focus / no view change)
--   or               ~/.local/bin/hypr-winctl restore 0xADDRESS
-- Floating workspaces are stored in ~/.local/state/caelestia/floating-workspaces
-- =====================================================================

local HOME   = os.getenv("HOME")
local scheme = (function()
    local ok, s = pcall(require, "scheme.current")
    return ok and s or {}
end)()

HF = HF or {}
HF.maxed  = HF.maxed or {}      -- address -> {x,y,w,h} before our maximize
HF.minstack = HF.minstack or {} -- addresses, most recent last

local BAR_H      = 28
local BTN_SIZE   = 14
local BAR_PAD    = 10
local BTN_PAD    = 8
local OUTER_GAP  = 10
local INNER_GAP  = 8
local STATE_DIR  = HOME .. "/.local/state/caelestia"
local STATE_FILE = STATE_DIR .. "/floating-workspaces"

-- Apps that draw their own close/max/min buttons (no hyprbars bar for them).
-- "exact" = whole window class (case-insensitive), "prefix" = class starts with.
local CSD = {
    exact = {
        "google-chrome", "chromium", "brave-browser", "firefox", "zen", "librewolf",
        "com.mitchellh.ghostty", "com.saivert.pwvucontrol", "org.pulseaudio.pavucontrol",
        "nautilus", "code", "code-oss", "cursor", "org.quickshell", "xdg-desktop-portal-gtk",
        "nwg-look", "io.missioncenter.missioncenter",
    },
    prefix = { "org.gnome.", "org.freedesktop.impl.portal.", "polkit-", "hyprland-" },
}
local CSD_SET = {}
for _, n in ipairs(CSD.exact) do CSD_SET[n:lower()] = true end
local function re_esc(s) return (s:gsub("%.", "\\.")) end
local CSD_REGEX = (function()
    local parts = {}
    for _, n in ipairs(CSD.exact) do parts[#parts + 1] = "(?i:" .. re_esc(n) .. ")" end
    for _, n in ipairs(CSD.prefix) do parts[#parts + 1] = re_esc(n) .. ".*" end
    return "^(" .. table.concat(parts, "|") .. ")$"
end)()

-- ---------------------------------------------------------------- helpers
local function sel(w)
    if type(w) == "string" then
        if w:match("^address:") then return w end
        if not w:match("^0x") then w = "0x" .. w end
        return "address:" .. w
    end
    local a = tostring(w.address or "")
    if not a:match("^0x") then a = "0x" .. a end
    return "address:" .. a
end

local function addr_of(w)
    return sel(w):gsub("^address:", "")
end

local function get_win(x)
    if x == nil or x == "" then return hl.get_active_window() end
    if type(x) == "table" then return x end
    return hl.get_window(sel(x))
end

local function tags_of(w)
    local t = w and w.tags
    if type(t) == "string" then
        local out = {}
        for tag in t:gmatch("[^,%s]+") do out[#out + 1] = tag end
        return out
    end
    return t or {}
end

local function has_tag(w, name)
    for _, t in ipairs(tags_of(w)) do
        local clean = t:gsub("%*$", "")
        if clean == name then return true end
    end
    return false
end

local function min_tag(w)
    for _, t in ipairs(tags_of(w)) do
        local id = t:gsub("%*$", ""):match("^minimized%-from%-(%-?%d+)$")
        if id then return tonumber(id), t:gsub("%*$", "") end
    end
end

local function is_csd(w)
    local c = (w.class or ""):lower()
    if CSD_SET[c] then return true end
    for _, p in ipairs(CSD.prefix) do
        if c:sub(1, #p) == p:lower() then return true end
    end
    return false
end

local function is_popup(w)
    return has_tag(w, "xwl_popup") or (w.title or ""):match("^Picture.in.[Pp]icture$") ~= nil
end

function HF.has_bar(w)
    return HF.bars_loaded and w and w.floating and (w.fullscreen or 0) == 0
        and not is_csd(w) and not is_popup(w) and not w.pinned
end

local function ws_id(w)
    local ws = w and w.workspace
    if not ws or ws.special then return nil end
    return ws.id
end

local function notify(msg)
    hl.exec_cmd("notify-send -a Hyprland -u low -t 1500 " .. string.format("%q", msg))
end

-- usable area (logical px) of the monitor a window is on
local function area_for(w)
    local m = (w and w.monitor) or hl.get_active_monitor()
    local r = m.reserved or {}
    local W = (m.mode and m.mode.width) or m.width
    local H = (m.mode and m.mode.height) or m.height
    local x = m.x + (r.left or 0) + OUTER_GAP
    local y = m.y + (r.top or 0) + OUTER_GAP
    return { x = x, y = y, w = W - (r.left or 0) - (r.right or 0) - 2 * OUTER_GAP,
             h = H - (r.top or 0) - (r.bottom or 0) - 2 * OUTER_GAP }
end

local function zone_box(w, fx, fy, fw, fh)
    local a = area_for(w)
    local x, y = a.x + fx * a.w, a.y + fy * a.h
    local bw, bh = fw * a.w, fh * a.h
    local g = INNER_GAP / 2
    if fx > 0.001 then x = x + g; bw = bw - g end
    if fx + fw < 0.999 then bw = bw - g end
    if fy > 0.001 then y = y + g; bh = bh - g end
    if fy + fh < 0.999 then bh = bh - g end
    -- keep the title bar inside the zone
    if not is_csd(w) and not is_popup(w) and HF.bars_loaded then
        y = y + BAR_H; bh = bh - BAR_H
    end
    return { x = math.floor(x), y = math.floor(y), w = math.floor(bw), h = math.floor(bh) }
end

local function unfullscreen(w)
    local mode = (w.fullscreen == 1) and "maximized" or "fullscreen"
    hl.dispatch(hl.dsp.window.fullscreen({ mode = mode, action = "unset", window = sel(w) }))
end

local function place(w, b)
    hl.dispatch(hl.dsp.window.resize({ x = b.w, y = b.h, relative = false, window = sel(w) }))
    hl.dispatch(hl.dsp.window.move({ x = b.x, y = b.y, relative = false, window = sel(w) }))
end

local function near(a, b) return math.abs(a - b) <= 6 end

-- ------------------------------------------------- floating workspaces
local function load_state()
    local s = {}
    local f = io.open(STATE_FILE, "r")
    if f then
        for line in f:lines() do
            local n = tonumber(line)
            if n then s[n] = true end
        end
        f:close()
    end
    return s
end

local function save_state()
    os.execute("mkdir -p '" .. STATE_DIR .. "'")
    local f = io.open(STATE_FILE, "w")
    if not f then return end
    local ids = {}
    for id in pairs(HF.fws) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do f:write(id, "\n") end
    f:close()
end

HF.fws = load_state()

function HF.is_floating_ws(id)
    if id == nil then
        local ws = hl.get_active_workspace()
        id = ws and not ws.special and ws.id
    end
    return id and HF.fws[id] == true or false
end

local function float_into_ws(w, keep_geometry, geo)
    if w.floating or (w.fullscreen or 0) ~= 0 or is_popup(w) then return end
    local at, size = w.at, w.size
    if geo then at, size = { x = geo.x, y = geo.y }, { x = geo.w, y = geo.h } end
    hl.dispatch(hl.dsp.window.float({ action = "on", window = sel(w) }))
    hl.dispatch(hl.dsp.window.tag({ tag = "+floatws", window = sel(w) }))
    if keep_geometry and at and size then
        local b = { x = at.x, y = at.y, w = size.x, h = size.y }
        if not is_csd(w) and HF.bars_loaded then b.y = b.y + BAR_H; b.h = b.h - BAR_H end
        place(w, b)
    else
        local n = 0
        for _, o in ipairs(hl.get_windows()) do
            if o.floating and ws_id(o) == ws_id(w) and o.address ~= w.address then n = n + 1 end
        end
        local b = zone_box(w, 0.2, 0.12, 0.6, 0.72)
        b.x = b.x + (n % 6) * 32; b.y = b.y + (n % 6) * 32
        place(w, b)
    end
end

local function unfloat_from_ws(w)
    if w.floating and has_tag(w, "floatws") then
        hl.dispatch(hl.dsp.window.float({ action = "off", window = sel(w) }))
    end
    if has_tag(w, "floatws") then
        hl.dispatch(hl.dsp.window.tag({ tag = "-floatws", window = sel(w) }))
    end
    HF.maxed[addr_of(w)] = nil
end

function HF.toggle_floating_ws(id)
    if id == nil then
        local ws = hl.get_active_workspace()
        if not ws or ws.special then return end
        id = ws.id
    end
    if HF.fws[id] then
        HF.fws[id] = nil
        for _, w in ipairs(hl.get_windows()) do
            if ws_id(w) == id then unfloat_from_ws(w) end
        end
        notify("Workspace " .. id .. ": tiling")
    else
        HF.fws[id] = true
        -- remember every tile's box first: floating one window re-tiles the rest
        local list = {}
        for _, w in ipairs(hl.get_windows()) do
            if ws_id(w) == id and w.at and w.size then
                list[#list + 1] = { w = w, geo = { x = w.at.x, y = w.at.y, w = w.size.x, h = w.size.y } }
            end
        end
        for _, e in ipairs(list) do float_into_ws(e.w, true, e.geo) end
        notify("Workspace " .. id .. ": floating")
    end
    save_state()
end

local function sync_window(w)
    if not w or not w.mapped then return end
    local id = ws_id(w)
    if not id then return end -- special workspaces (minimized, music...) untouched
    if HF.fws[id] then
        if not w.floating then float_into_ws(w, false) end
    elseif has_tag(w, "floatws") then
        unfloat_from_ws(w)
    end
end

hl.on("window.open", function(w)
    if w and HF.is_floating_ws(ws_id(w)) then sync_window(w) end
end)
hl.on("window.move_to_workspace", function(w)
    if not w then return end
    local a = sel(w)
    hl.timer(function() sync_window(hl.get_window(a)) end, { timeout = 60, type = "oneshot" })
end)

-- ------------------------------------------------------------ snapping
function HF.snap(target, fx, fy, fw, fh)
    local w = get_win(target)
    if not w then return end
    if (w.fullscreen or 0) ~= 0 then
        unfullscreen(w)
    end
    if not w.floating then
        hl.dispatch(hl.dsp.window.float({ action = "on", window = sel(w) }))
        w = get_win(sel(w)) or w
    end
    local a = addr_of(w)
    local full = fx <= 0.001 and fy <= 0.001 and fw >= 0.999 and fh >= 0.999
    if full then
        if not HF.maxed[a] and w.at and w.size then
            HF.maxed[a] = { x = w.at.x, y = w.at.y, w = w.size.x, h = w.size.y }
        end
    else
        HF.maxed[a] = nil
    end
    place(w, zone_box(w, fx, fy, fw, fh))
    hl.dispatch(hl.dsp.window.bring_to_top())
end

local function is_max(w)
    local b = zone_box(w, 0, 0, 1, 1)
    return w.at and w.size and near(w.at.x, b.x) and near(w.at.y, b.y)
        and near(w.size.x, b.w) and near(w.size.y, b.h)
end

-- maximize / restore that keeps the title bar (floating windows)
function HF.toggle_max(target)
    local w = get_win(target)
    if not w then return end
    if not w.floating then
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = sel(w) }))
        return
    end
    if (w.fullscreen or 0) ~= 0 then
        unfullscreen(w)
        return
    end
    local a = addr_of(w)
    if is_max(w) then
        local p = HF.maxed[a]
        if not p then
            local b = zone_box(w, 0.2, 0.12, 0.6, 0.72)
            p = { x = b.x, y = b.y, w = b.w, h = b.h }
        end
        HF.maxed[a] = nil
        place(w, p)
    else
        HF.snap(w, 0, 0, 1, 1)
    end
end

-- ------------------------------------------------- minimize / restore
-- State file (one line per minimized window, newest last):  <address>\t<origin ws>\t<epoch>
-- Written here so every minimize path (gesture, title-bar button, hypr-minimize) is recorded;
-- ~/.local/bin/hypr-minimize prunes lines whose window is no longer in special:minimized.
local MIN_STATE = STATE_DIR .. "/minimized"
local function min_state_read()
    local out = {}
    local f = io.open(MIN_STATE, "r")
    if not f then return out end
    for line in f:lines() do
        local a, ws, t = line:match("^(0x%x+)\t(%-?%d+)\t(%d+)")
        if a then out[#out + 1] = { a = a, ws = tonumber(ws), t = tonumber(t) } end
    end
    f:close()
    return out
end
local function min_state_write(list)
    os.execute("mkdir -p  .. STATE_DIR .. ")
    local f = io.open(MIN_STATE, "w")
    if not f then return end
    for _, e in ipairs(list) do f:write(string.format("%s\t%d\t%d\n", e.a, e.ws, e.t)) end
    f:close()
end
local function min_state_remove(a)
    local list, out = min_state_read(), {}
    for _, e in ipairs(list) do if e.a ~= a then out[#out + 1] = e end end
    min_state_write(out)
end
local function min_state_add(a, ws)
    local list, out = min_state_read(), {}
    for _, e in ipairs(list) do if e.a ~= a then out[#out + 1] = e end end
    out[#out + 1] = { a = a, ws = ws, t = os.time() }
    min_state_write(out)
end

function HF.minimize(target)
    local w = get_win(target)
    if not w then return end
    local id = ws_id(w)
    if not id then return end
    local old_id, old_tag = min_tag(w)
    if old_tag then hl.dispatch(hl.dsp.window.tag({ tag = "-" .. old_tag, window = sel(w) })) end
    hl.dispatch(hl.dsp.window.tag({ tag = "+minimized-from-" .. id, window = sel(w) }))
    hl.dispatch(hl.dsp.window.move({ workspace = "special:minimized", follow = false, window = sel(w) }))
    local a = addr_of(w)
    for i = #HF.minstack, 1, -1 do if HF.minstack[i] == a then table.remove(HF.minstack, i) end end
    HF.minstack[#HF.minstack + 1] = a
    min_state_add(a, id)
end

function HF.restore(target, no_focus)
    local w
    if target == nil or target == "" then
        while #HF.minstack > 0 and not w do
            local a = table.remove(HF.minstack)
            local c = hl.get_window(sel(a))
            if c and c.workspace and c.workspace.name == "special:minimized" then w = c end
        end
        if not w then
            for _, c in ipairs(hl.get_windows()) do
                if c.workspace and c.workspace.name == "special:minimized" then w = c end
            end
        end
    else
        w = get_win(target)
        -- only windows that are actually minimized can be restored
        if w and not (w.workspace and w.workspace.name == "special:minimized") then return end
    end
    if not w then return end
    local id, tag = min_tag(w)
    if not id then
        local ws = hl.get_active_workspace()
        id = (ws and not ws.special) and ws.id or 1
    end
    hl.dispatch(hl.dsp.window.move({ workspace = id, follow = false, window = sel(w) }))
    if tag then hl.dispatch(hl.dsp.window.tag({ tag = "-" .. tag, window = sel(w) })) end
    if not no_focus then
        local active = hl.get_active_workspace()
        if not active or active.id ~= id then hl.dispatch(hl.dsp.focus({ workspace = id })) end
        hl.dispatch(hl.dsp.focus({ window = sel(w) }))
        hl.dispatch(hl.dsp.window.bring_to_top())
    end
    local a = addr_of(w)
    for i = #HF.minstack, 1, -1 do if HF.minstack[i] == a then table.remove(HF.minstack, i) end end
    min_state_remove(a)
end

-- title bar buttons act on the window whose bar was clicked (focused)
function HF.btn_close() hl.dispatch(hl.dsp.window.close()) end
function HF.btn_max() HF.toggle_max() end
function HF.btn_min() HF.minimize() end

-- ------------------------------------------------- window under cursor
function HF.window_at_cursor()
    local c = HF.fake_cursor or hl.get_cursor_pos() -- fake_cursor: test hook
    if not c then return nil end
    local mon = HF.fake_mon or hl.get_monitor_at_cursor() or hl.get_active_monitor()
    local ws = mon and mon.active_workspace
    local sp = mon and mon.active_special_workspace
    local best, best_rank, best_hist
    for _, w in ipairs(hl.get_windows()) do
        local wws = w.workspace
        local on = wws and ((sp and wws.name == sp.name) or (not sp and ws and wws.id == ws.id))
        if on and w.mapped and not w.hidden and w.at and w.size then
            local top = w.at.y - (HF.has_bar(w) and BAR_H or 0)
            if c.x >= w.at.x and c.x <= w.at.x + w.size.x and c.y >= top and c.y <= w.at.y + w.size.y then
                local rank = ((w.fullscreen or 0) ~= 0 and 3) or (w.floating and 2) or 1
                if w.pinned then rank = 4 end
                local hist = w.focus_history_id or 999
                if not best or rank > best_rank or (rank == best_rank and hist < best_hist) then
                    best, best_rank, best_hist = w, rank, hist
                end
            end
        end
    end
    return best
end

-- 3 fingers up: maximize / restore the hovered window
function HF.gesture_up()
    local w = HF.window_at_cursor()
    if not w then return end
    if w.floating and (w.fullscreen or 0) == 0 then
        HF.toggle_max(w)
    else
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle", window = sel(w) }))
    end
end

-- 3 fingers down: MINIMIZE the focused window (falls back to the hovered one). Never closes.
function HF.gesture_down()
    local w = hl.get_active_window()
    if not (w and ws_id(w)) then w = HF.window_at_cursor() end
    if not w then return end
    HF.minimize(w)
end

-- ------------------------------------------------------------ gestures
for _, g in ipairs({ { 4, "horizontal" }, { 3, "up" }, { 3, "down" }, { 4, "down" } }) do
    pcall(hl.gesture, { fingers = g[1], direction = g[2], action = "unset" })
end
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 4, direction = "up",   action = function() hl.exec_cmd("qs ipc -c overview call overview open") end })
hl.gesture({ fingers = 4, direction = "down", action = function() hl.exec_cmd("qs ipc -c overview call overview close") end })
hl.gesture({ fingers = 3, direction = "up",   action = function() HF.gesture_up() end })
hl.gesture({ fingers = 3, direction = "down", action = function() HF.gesture_down() end })

-- ------------------------------------------------------------ keybinds
local function rebind(key, fn)
    pcall(hl.unbind, key)
    pcall(hl.unbind, key:gsub("(%a+)$", function(k) return k:lower() end))
    hl.bind(key, fn)
end

rebind("SUPER + SHIFT + F", function() HF.toggle_floating_ws() end)
-- SUPER+SHIFT+M: restore the last window minimized FROM THE CURRENT workspace
-- (was Caelestia volume-mute; the XF86AudioMute key still mutes)
rebind("SUPER + SHIFT + M", function()
    hl.exec_cmd(HOME .. "/.local/bin/hypr-minimize restore-last")
end)

-- Alt+Tab: only on floating workspaces
local function alt_tab(next_)
    return function()
        if not HF.is_floating_ws() then return end
        hl.dispatch(hl.dsp.window.cycle_next({ next = next_ }))
        hl.dispatch(hl.dsp.window.bring_to_top())
    end
end
pcall(hl.unbind, "ALT + TAB"); pcall(hl.unbind, "SHIFT + ALT + TAB")
hl.bind("ALT + TAB", alt_tab(true), { repeating = true })
hl.bind("SHIFT + ALT + TAB", alt_tab(false), { repeating = true })

-- SUPER+SHIFT+arrows: snap when the window floats, move when it is tiled
local snaps = {
    left  = { 0, 0, 0.5, 1 },
    right = { 0.5, 0, 0.5, 1 },
}
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    pcall(hl.unbind, "SUPER + SHIFT + " .. dir)
    hl.bind("SUPER + SHIFT + " .. dir, function()
        local w = hl.get_active_window()
        if not (w and w.floating) then
            hl.dispatch(hl.dsp.window.move({ direction = dir }))
        elseif dir == "up" then
            if not is_max(w) then HF.snap(w, 0, 0, 1, 1) end
        elseif dir == "down" then
            if is_max(w) then HF.toggle_max(w) else HF.snap(w, 0.2, 0.12, 0.6, 0.72) end
        else
            HF.snap(w, table.unpack(snaps[dir]))
        end
    end)
end

-- ------------------------------------------------------------ hyprbars
HF.bars_loaded = false
pcall(function() hl.plugin.load("/usr/lib/libhyprbars.so") end)

if hl.plugin and hl.plugin.hyprbars then
    HF.bars_loaded = true
    local function c(hex, a) return "rgba(" .. (hex or "231f1d") .. (a or "ff") .. ")" end
    hl.config({
        plugin = {
            hyprbars = {
                enabled                    = true,
                bar_height                 = BAR_H,
                bar_color                  = c(scheme.surfaceContainer, "f2"),
                bar_blur                   = true,
                bar_title_enabled          = true,
                bar_text_size              = 10,
                bar_text_font              = "Sans",
                bar_text_align             = "center",
                bar_buttons_alignment      = "right",
                bar_part_of_window         = true,
                bar_precedence_over_border = true,
                bar_padding                = BAR_PAD,
                bar_button_padding         = BTN_PAD,
                icon_on_hover              = true,
                inactive_button_color      = c(scheme.outlineVariant, "ff"),
                on_double_click            = "hyprctl eval 'HF.btn_max()'",
                col                        = { text = c(scheme.onSurface, "ff") },
            },
        },
    })
    -- buttons are listed right -> left
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(ff5f57)", fg_color = "rgb(4d0000)", size = BTN_SIZE, icon = "󰅖", action = "hyprctl eval 'HF.btn_close()'" })
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(28c840)", fg_color = "rgb(003300)", size = BTN_SIZE, icon = "󰊓", action = "hyprctl eval 'HF.btn_max()'" })
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(febc2e)", fg_color = "rgb(4d3300)", size = BTN_SIZE, icon = "󰖰", action = "hyprctl eval 'HF.btn_min()'" })

    -- bars only on floating windows that don't draw their own buttons
    hl.window_rule({ name = "hf-nobar-tiled", match = { float = false }, ["hyprbars:no_bar"] = true })
    hl.window_rule({ name = "hf-nobar-csd",   match = { class = CSD_REGEX }, ["hyprbars:no_bar"] = true })
    hl.window_rule({ name = "hf-nobar-popup", match = { tag = "xwl_popup" }, ["hyprbars:no_bar"] = true })
    hl.window_rule({ name = "hf-nobar-pip",   match = { title = "Picture(-| )in(-| )[Pp]icture" }, ["hyprbars:no_bar"] = true })
    hl.window_rule({ name = "hf-nobar-pin",   match = { pin = true }, ["hyprbars:no_bar"] = true })
end

-- ---------------------------------------- hover the maximize button -> picker
-- maximize is the 2nd button from the right
local function max_button_center(w)
    local right = w.at.x + w.size.x
    local cx = right - BAR_PAD - BTN_SIZE - BTN_PAD - BTN_SIZE / 2
    local cy = w.at.y - BAR_H / 2
    return cx, cy
end

HF.hover = { addr = nil, ticks = 0, shown = false }
if HF.hover_timer then pcall(function() HF.hover_timer:set_enabled(false) end) end
HF.tick_count = 0
function HF.hover_tick()
    HF.tick_count = HF.tick_count + 1
    if not HF.bars_loaded then return end
    local c = HF.fake_cursor or hl.get_cursor_pos() -- fake_cursor: test hook
    if not c then return end
    local hit
    local mon = HF.fake_mon or hl.get_monitor_at_cursor()
    local ws = mon and mon.active_workspace
    if ws then
        for _, w in ipairs(hl.get_windows()) do
            if w.floating and w.workspace and w.workspace.id == ws.id and w.at and w.size and HF.has_bar(w) then
                local cx, cy = max_button_center(w)
                if math.abs(c.x - cx) <= BTN_SIZE / 2 + 4 and math.abs(c.y - cy) <= BAR_H / 2 then
                    if not hit or (w.focus_history_id or 999) < (hit.focus_history_id or 999) then hit = w end
                end
            end
        end
    end
    -- make sure the hit window is really the top one under the cursor
    if hit then
        local top = HF.window_at_cursor()
        if top and top.address ~= hit.address then hit = nil end
    end
    local h = HF.hover
    if not hit then
        h.addr, h.ticks, h.shown = nil, 0, false
        return
    end
    if h.addr ~= hit.address then
        h.addr, h.ticks, h.shown = hit.address, 0, false
    end
    h.ticks = h.ticks + 1
    if not h.shown and h.ticks >= 4 then -- ~320 ms
        h.shown = true
        local cx, cy = max_button_center(hit)
        hl.exec_cmd(string.format("qs ipc -c snap call picker open %s %d %d %s",
            addr_of(hit), math.floor(cx), math.floor(cy + BAR_H / 2), scheme.primary or "ebbca8"))
    end
end
HF.hover_timer = hl.timer(function() HF.hover_tick() end, { timeout = 80, type = "repeat" })

hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user start qs-snap.service")
end)
