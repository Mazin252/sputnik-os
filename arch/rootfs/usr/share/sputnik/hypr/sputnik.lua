-- Sputnik OS Arch Reborn: Hyprland defaults (Hyprland 0.57 Lua configuration).
-- Values the Personalization Studio can change are read from ~/.config/sputnik/hypr.lua (a table).
local home = os.getenv("HOME")
local function load_table(path)
    local f = loadfile(path); if not f then return {} end
    local ok, t = pcall(f); return (ok and type(t) == "table") and t or {}
end
local P = load_table(home .. "/.config/sputnik/hypr.lua")
local function opt(k, d) if P[k] == nil then return d end return P[k] end

-- profile: full | balanced | ultra | safe. Blur on a software renderer costs ~250 ms a frame, so it is never allowed there.
local software  = os.getenv("SPUTNIK_SOFTWARE") == "1" or os.getenv("LIBGL_ALWAYS_SOFTWARE") == "1"
local safe_boot = os.getenv("SPUTNIK_SAFE_GRAPHICS") == "1"
local profile   = opt("profile", software and "ultra" or "balanced")
if profile == "lite" then profile = "ultra" end
if software and (profile == "full" or profile == "balanced") then profile = "ultra" end
if safe_boot then profile = "safe" end
local plain     = profile == "ultra" or profile == "safe"
local motion    = (profile == "safe" or software) and 0 or opt("motion", 1.0)      -- animation speed factor, 0 = off
if profile == "ultra" and motion > 0 then motion = motion * 1.35 end
local rounding  = opt("rounding", 18)
local blur_size = opt("blur_size", 8)
local blur_pass = math.max(1, opt("blur_passes", profile == "full" and 3 or 2))
local glass     = not plain

-- Scale 1 unless the panel really is high resolution. ("auto" trusts the reported physical size, which VMs get wrong.)
hl.monitor({ output = "", mode = opt("mode", "preferred"), position = "auto", scale = opt("scale", 1) })
if P.scale == nil then
    hl.on("monitor.added", function(m)
        if m and m.height >= 2000 and m.scale == 1 then
            hl.monitor({ output = m.name, mode = opt("mode", "preferred"), position = "auto", scale = m.height >= 2800 and 2 or 1.5 })
        end
    end)
end

hl.env("XCURSOR_SIZE", tostring(opt("cursor_size", 24)))
hl.env("GTK_CSD", "1")
-- app minimise buttons and the terminal's title bar (native/app-bridge.c); only programs started in the session get it
do local f = io.open("/usr/lib/sputnik/libapp-bridge.so", "r"); if f then f:close(); hl.env("LD_PRELOAD", "/usr/lib/sputnik/libapp-bridge.so") end end

hl.config({
    general = {
        gaps_in = 6, gaps_out = { top = 8, right = 12, bottom = 12, left = 12 },
        border_size = opt("border_size", 1),
        col = { active_border = opt("border_active", "rgba(ffffff30)"), inactive_border = opt("border_inactive", "rgba(ffffff18)") },
        resize_on_border = true, extend_border_grab_area = 8, hover_icon_on_border = true,
        layout = "dwindle",
        snap = { enabled = true, window_gap = 12, monitor_gap = 12 },
    },
    decoration = {
        rounding = plain and math.min(rounding, 12) or rounding, rounding_power = plain and 2 or 2.6,
        active_opacity = 1.0, inactive_opacity = 1.0,
        shadow = { enabled = opt("shadows", true) and not plain, range = profile == "full" and 30 or 14, render_power = 3,
                   offset = "0 10", color = string.format("rgba(020814%02x)", math.floor(math.min(1, 0.6 * opt("shadow_strength", 1)) * 255)),
                   color_inactive = string.format("rgba(020814%02x)", math.floor(math.min(1, 0.33 * opt("shadow_strength", 1)) * 255)) },
        blur = { enabled = glass, size = blur_size, passes = blur_pass, vibrancy = profile == "full" and 0.22 or 0, vibrancy_darkness = 0.1,
                 noise = profile == "full" and 0.012 or 0, contrast = 0.95, brightness = 0.92, new_optimizations = true, popups = profile == "full", popups_ignorealpha = 0.2 },
        dim_inactive = false,
    },
    animations = { enabled = motion > 0 },
    dwindle = { preserve_split = true },
    input = {
        -- English + Arabic, Alt + Shift switches (binds keep working: they follow the first layout)
        kb_layout = opt("kb_layout", "us,ara"), kb_options = opt("kb_options", "grp:alt_shift_toggle"), follow_mouse = 2, float_switch_override_focus = 0,
        numlock_by_default = true, touchpad = { natural_scroll = true, tap_to_click = true },
    },
    gestures = { workspace_swipe_distance = 320 },
    misc = {
        force_default_wallpaper = 0, disable_hyprland_logo = true, disable_splash_rendering = true, background_color = "rgb(000000)",
        focus_on_activate = true, animate_manual_resizes = false, animate_mouse_windowdragging = false,
        allow_session_lock_restore = true, key_press_enables_dpms = true, mouse_move_enables_dpms = true, vrr = 0, middle_click_paste = true,
        disable_watchdog_warning = true, disable_hyprland_guiutils_check = true, new_float_force_onscreen = true, float_force_onscreen = true,
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
    xwayland = { enabled = opt("xwayland", not plain), force_zero_scaling = true },
})

---------------------------------------------------------------- motion (Animation Engine 2.0)
-- Things that move or grow use springs (mass 1): stiffness = how fast, dampening = how soon it rests. The ratio
-- dampening / (2 * sqrt(stiffness)) decides the character: 1 = no overshoot, 0.75 = a hint of it. Fades use curves: opacity must
-- not overshoot. `motion` speeds everything up or down; a spring that is k times faster has k^2 stiffness and k dampening.
if motion > 0 then
    local function t(x) return x / motion end
    local function spring(name, ratio, ms)                     -- ms: about when it has settled to the eye
        local w = 4.2 / (ratio * ms / 1000) * motion
        hl.curve(name, { type = "spring", mass = 1, stiffness = w * w, dampening = 2 * ratio * w })
    end
    local bounce = opt("bounce", 1)                            -- 0 = calm (no overshoot) ... 1 = springy
    if plain then bounce = 0 end
    spring("pop",    1 - 0.26 * bounce, 300)                   -- windows and panels that open
    spring("travel", 1 - 0.18 * bounce, 320)                   -- snapping, maximising, restoring
    spring("slide",  1 - 0.08 * bounce, 340)                   -- workspaces
    hl.curve("leave",  { type = "bezier", points = { { 0.40, 0.0 }, { 0.70, 0.2 } } })   -- depart
    hl.curve("soft",   { type = "bezier", points = { { 0.33, 0.0 }, { 0.20, 1.0 } } })
    local pop = plain and "popin 96%" or "popin 90%"
    hl.animation({ leaf = "global",        enabled = true, speed = t(2.2), bezier = "soft" })
    hl.animation({ leaf = "windowsIn",     enabled = true, speed = t(3.0), spring = "pop", style = pop })
    hl.animation({ leaf = "windowsOut",    enabled = true, speed = t(1.6), bezier = "leave", style = pop })      -- 160 ms
    hl.animation({ leaf = "windowsMove",   enabled = true, speed = t(3.2), spring = "travel" })
    hl.animation({ leaf = "fadeIn",        enabled = true, speed = t(1.6), bezier = "soft" })
    hl.animation({ leaf = "fadeOut",       enabled = true, speed = t(1.5), bezier = "leave" })
    hl.animation({ leaf = "fadeSwitch",    enabled = true, speed = t(1.6), bezier = "soft" })
    hl.animation({ leaf = "fadeShadow",    enabled = true, speed = t(2.0), bezier = "soft" })
    hl.animation({ leaf = "layers",        enabled = true, speed = t(2.4), spring = "pop", style = "fade" })
    hl.animation({ leaf = "layersOut",     enabled = true, speed = t(1.3), bezier = "leave", style = "fade" })   -- 130 ms
    hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = t(1.4), bezier = "soft" })
    hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = t(1.3), bezier = "leave" })
    hl.animation({ leaf = "fadePopups",    enabled = true, speed = t(1.4), bezier = "soft" })
    hl.animation({ leaf = "border",        enabled = not plain, speed = t(2.0), bezier = "soft" })
    hl.animation({ leaf = "workspaces",    enabled = true, speed = t(3.2), spring = "slide", style = plain and "slide" or "slidefade 25%" })
    hl.animation({ leaf = "specialWorkspace", enabled = true, speed = t(2.4), spring = "slide", style = "slidefadevert 12%" })
    hl.animation({ leaf = "fadeDpms",      enabled = true, speed = t(4.0), bezier = "soft" })
end

---------------------------------------------------------------- glass (compositor blur behind shell surfaces)
if glass then
    -- desktop widgets only ever sit on the wallpaper, so they use the cached wallpaper blur (xray): almost free
    hl.layer_rule({ name = "glass-widgets", match = { namespace = "^sputnik-desktop$" }, blur = true, ignore_alpha = 0.12, xray = true })
    hl.layer_rule({ name = "glass-panels", match = { namespace = "^sputnik-(bar|dock|panel|popup|notify|osd)$" }, blur = true, ignore_alpha = 0.12, blur_popups = profile == "full", xray = profile == "balanced" })
    hl.layer_rule({ name = "glass-overlay", match = { namespace = "^sputnik-overlay$" }, blur = true, ignore_alpha = 0.02 })
end
-- always-visible surfaces animate themselves; popups are animated by the compositor, blur included
hl.layer_rule({ name = "shell-own-motion", match = { namespace = "^sputnik-(bar|dock|desktop|wallpaper|notify)$" }, no_anim = true })
hl.layer_rule({ name = "popup-motion", match = { namespace = "^sputnik-popup$" }, animation = "popin 94%" })
hl.layer_rule({ name = "snip-motion", match = { namespace = "^sputnik-snip$" }, no_anim = true })   -- shows a still picture of the screen: nothing may move
hl.layer_rule({ name = "overlay-motion", match = { namespace = "^sputnik-overlay$" }, animation = "fade" })

-- a maximised window has the whole screen: no gap, frame or round corner (the bar and the dock step aside by themselves)
if opt("max_full", true) then
    hl.workspace_rule({ workspace = "f[1]", gaps_out = 0, gaps_in = 0, border_size = 0, no_rounding = true, no_shadow = true })
end

---------------------------------------------------------------- windows
Sputnik = { minimized = {} }
local tiling = opt("tiling", false)
Sputnik.float_rule = hl.window_rule({ name = "float-by-default", match = { class = ".*" }, float = true, center = true })
Sputnik.float_rule:set_enabled(not tiling)
local function sized(name, class, w, h)
    hl.window_rule({ name = name, match = { class = class }, size = { "monitor_w*" .. w, "monitor_h*" .. h } })
end
sized("size-browser",  "^(firefox)$", 0.72, 0.78)
sized("size-files",    "^([Tt]hunar)$", 0.50, 0.60)
sized("size-terminal", "^(xfce4-terminal)$", 0.50, 0.56)
sized("size-text",     "^(org.xfce.mousepad|[Mm]ousepad)$", 0.46, 0.60)
sized("size-image",    "^([Rr]istretto|org.xfce.ristretto)$", 0.56, 0.66)
-- the file chooser of other programs remembers sizes larger than the screen, and its buttons were out of reach then
hl.window_rule({ name = "file-chooser", match = { class = "^(xdg-desktop-portal-gtk)$" }, size = { "min(960, monitor_w*0.86)", "min(620, monitor_h*0.74)" } })
hl.window_rule({ name = "terminal-glass", match = { class = "^(xfce4-terminal)$" }, opacity = "1.0 override 1.0 override" })
hl.window_rule({ name = "pip", match = { title = "^(Picture-in-Picture)$" }, pin = true, size = { "monitor_w*0.26", "monitor_h*0.26" }, move = { "monitor_w*0.72", "monitor_h*0.66" } })
hl.window_rule({ name = "fix-xwayland-drags", match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false }, no_focus = true })

-- Minimise: Hyprland has no minimised state, so the window moves to a hidden workspace and remembers where it was.
local function sel(w) return "address:" .. w.address end
local function tell(text) hl.dispatch(hl.dsp.event("sputnik:" .. text)) end      -- to the shell (Hypr.qml, onRawEvent "custom")
local function xy(v) return v.x or v[1], v.y or v[2] end
local function special(w) return w.workspace and w.workspace.special end
function Sputnik.minimize(w)
    w = w or hl.get_active_window(); if not w or Sputnik.minimized[w.address] then return end
    Sputnik.minimized[w.address] = w.workspace and w.workspace.name or "1"
    hl.dispatch(hl.dsp.window.move({ window = sel(w), workspace = "special:minimized", follow = false }))
end
-- An app's own minimise button (sent here by /usr/lib/sputnik/libapp-bridge.so: Hyprland itself ignores that request).
-- Only a window of the asking process is touched: the focused one if it is theirs, else their newest visible one.
function Sputnik.app_minimize(pid)
    if type(pid) ~= "number" then return end
    local a = hl.get_active_window()
    if a and a.pid == pid then return Sputnik.minimize(a) end
    local pick
    for _, w in ipairs(hl.get_windows()) do
        if w.pid == pid and w.mapped and not special(w) then pick = w end
    end
    if pick then Sputnik.minimize(pick) end
end
function Sputnik.restore(addr)
    local ws = Sputnik.minimized[addr]; Sputnik.minimized[addr] = nil
    local cur = hl.get_active_workspace()
    hl.dispatch(hl.dsp.window.move({ window = "address:" .. addr, workspace = ws or (cur and cur.name) or "1", follow = true }))
    hl.dispatch(hl.dsp.focus({ window = "address:" .. addr }))
    hl.dispatch(hl.dsp.window.alter_zorder({ window = "address:" .. addr, mode = "top" }))
end
function Sputnik.focus(addr)
    if Sputnik.minimized[addr] then return Sputnik.restore(addr) end
    hl.dispatch(hl.dsp.focus({ window = "address:" .. addr }))
    hl.dispatch(hl.dsp.window.alter_zorder({ window = "address:" .. addr, mode = "top" }))
end
function Sputnik.set_tiling(on)
    Sputnik.float_rule:set_enabled(not on)
    local ws = hl.get_active_workspace(); if not ws then return end
    for _, w in ipairs(hl.get_workspace_windows(ws)) do
        hl.dispatch(hl.dsp.window.float({ window = sel(w), action = on and "off" or "on" }))
    end
end

---------------------------------------------------------------- window states: normal, snapped, maximised, full screen
-- Sputnik.snapped[address] = { zone, x, y, w, h }: the zone it fills now and the place it goes back to.
Sputnik.snapped = {}
local GAP = 8
-- part of the work area: x, y, width, height as fractions
local zones = {
    left = { 0, 0, 1/2, 1 }, right = { 1/2, 0, 1/2, 1 }, top = { 0, 0, 1, 1/2 }, bottom = { 0, 1/2, 1, 1/2 },
    topleft = { 0, 0, 1/2, 1/2 }, topright = { 1/2, 0, 1/2, 1/2 }, bottomleft = { 0, 1/2, 1/2, 1/2 }, bottomright = { 1/2, 1/2, 1/2, 1/2 },
    third1 = { 0, 0, 1/3, 1 }, third2 = { 1/3, 0, 1/3, 1 }, third3 = { 2/3, 0, 1/3, 1 }, wide1 = { 0, 0, 2/3, 1 }, wide2 = { 1/3, 0, 2/3, 1 },
    middle = { 1/4, 0, 1/2, 1 }, quarter1 = { 0, 0, 1/4, 1 }, quarter4 = { 3/4, 0, 1/4, 1 },
}
-- the screen without the top bar and the dock, in layout pixels
local function work_area(m)
    local r, s = m.reserved or {}, m.scale or 1
    local l, t, ri, b = r.left or r[1] or 0, r.top or r[2] or 0, r.right or r[3] or 0, r.bottom or r[4] or 0
    local w, h = m.width / s, m.height / s
    if (m.transform or 0) % 2 == 1 then w, h = h, w end
    return m.x + l + GAP, m.y + t + GAP, w - l - ri - 2 * GAP, h - t - b - 2 * GAP
end
local function zone_box(m, zone)
    local z = zones[zone]; if not z or not m then return end
    local ax, ay, aw, ah = work_area(m)
    local x, y = ax + z[1] * aw, ay + z[2] * ah
    local w, h = z[3] * aw, z[4] * ah
    if z[1] > 0.001 then x = x + GAP / 2; w = w - GAP / 2 end
    if z[1] + z[3] < 0.999 then w = w - GAP / 2 end
    if z[2] > 0.001 then y = y + GAP / 2; h = h - GAP / 2 end
    if z[2] + z[4] < 0.999 then h = h - GAP / 2 end
    local f = math.floor
    return f(x + 0.5), f(y + 0.5), f(w + 0.5), f(h + 0.5)
end
local function place(w, x, y, ww, hh)
    hl.dispatch(hl.dsp.window.resize({ window = sel(w), x = ww, y = hh }))
    hl.dispatch(hl.dsp.window.move({ window = sel(w), x = x, y = y }))
end
local function full(w) return (w.fullscreen or 0) end        -- 0 normal, 1 maximised, 2 full screen
local function leave_full(w) if full(w) > 0 then hl.dispatch(hl.dsp.window.fullscreen({ window = sel(w), mode = full(w) == 1 and "maximized" or "fullscreen", action = "unset" })) end end
function Sputnik.snap(zone, w, m)
    w = w or hl.get_active_window(); if not w or special(w) then return end
    if zone == "maximize" then return Sputnik.maximize(w, true) end
    m = m or w.monitor or hl.get_active_monitor()
    local x, y, ww, hh = zone_box(m, zone); if not x then return end
    leave_full(w)
    if not w.floating then hl.dispatch(hl.dsp.window.float({ window = sel(w), action = "on" })) end
    local old = Sputnik.snapped[w.address]
    if not old then
        local ox, oy = xy(w.at); local ow, oh = xy(w.size)
        old = { x = ox, y = oy, w = ow, h = oh }
    end
    old.zone = zone; Sputnik.snapped[w.address] = old
    place(w, x, y, ww, hh)
    -- a program that cannot get that small keeps its own size: line it up with the outer edge and keep it on the screen
    local addr, z = w.address, zones[zone]
    hl.timer(function()
        local v = hl.get_window("address:" .. addr); if not v or (Sputnik.snapped[addr] or {}).zone ~= zone then return end
        local vw, vh = xy(v.size); local vx, vy = xy(v.at)
        if math.abs(vw - ww) < 3 and math.abs(vh - hh) < 3 and math.abs(vx - x) < 3 and math.abs(vy - y) < 3 then return end
        local ax, ay, aw, ah = work_area(m)
        local nx = (z[1] + z[3] > 0.999 and z[1] > 0.001) and x + ww - vw or x
        local ny = (z[2] + z[4] > 0.999 and z[2] > 0.001) and y + hh - vh or y
        nx = math.max(ax, math.min(nx, ax + aw - vw)); ny = math.max(ay, math.min(ny, ay + ah - vh))
        hl.dispatch(hl.dsp.window.move({ window = "address:" .. addr, x = math.floor(nx), y = math.floor(ny) }))
    end, { timeout = 60, type = "oneshot" })
end
function Sputnik.unsnap(w)
    local o = w and Sputnik.snapped[w.address]; if not o then return false end
    Sputnik.snapped[w.address] = nil
    place(w, o.x, o.y, o.w, o.h); return true
end
function Sputnik.maximize(w, on)
    w = w or hl.get_active_window(); if not w then return end
    local f = full(w)
    if f == 1 and not on then return leave_full(w) end
    if f ~= 1 then hl.dispatch(hl.dsp.window.fullscreen({ window = sel(w), mode = "maximized", action = "set" })) end
end
function Sputnik.fullscreen(w)
    w = w or hl.get_active_window(); if not w then return end
    hl.dispatch(hl.dsp.window.fullscreen({ window = sel(w), mode = "fullscreen", action = "toggle" }))
end
-- Super + arrows. The same side twice goes to the next screen, when there is one.
function Sputnik.snap_side(side)
    local w = hl.get_active_window(); if not w then return end
    local o = Sputnik.snapped[w.address]
    if o and o.zone == side then
        local ms = hl.get_monitors(); table.sort(ms, function(a, b) return a.x < b.x end)
        for i, m in ipairs(ms) do if w.monitor and m.id == w.monitor.id then
            local n = ms[i + (side == "left" and -1 or 1)]
            if n then return Sputnik.snap(side == "left" and "right" or "left", w, n) end
        end end
        return
    end
    Sputnik.snap(side, w)
end
function Sputnik.down()
    local w = hl.get_active_window(); if not w then return end
    if full(w) > 0 then return leave_full(w) end
    if not Sputnik.unsnap(w) then Sputnik.minimize(w) end
end
-- Show the desktop: everything on this workspace steps aside; the second time it comes back as it was.
local aside = {}
function Sputnik.show_desktop()
    local ws = hl.get_active_workspace(); if not ws then return end
    local open = {}
    for _, w in ipairs(hl.get_workspace_windows(ws)) do if w.mapped and not w.pinned then open[#open + 1] = w end end
    table.sort(open, function(a, b) return a.focus_history_id > b.focus_history_id end)      -- least recent first
    if #open > 0 then
        local l = {}
        for _, w in ipairs(open) do l[#l + 1] = w.address; Sputnik.minimize(w) end
        aside[ws.name] = l
    else
        for _, a in ipairs(aside[ws.name] or {}) do if Sputnik.minimized[a] then Sputnik.restore(a) end end
        aside[ws.name] = nil
    end
end
-- F11: programs that have a full screen mode of their own (it also hides their toolbars) get the key; all others are made full screen.
local own_f11 = { firefox = true, mpv = true, ["xfce4-terminal"] = true, mousepad = true, ["org.xfce.mousepad"] = true, ristretto = true, ["org.xfce.ristretto"] = true }
function Sputnik.f11()
    local w = hl.get_active_window(); if not w then return end
    if own_f11[w.class:lower()] then return hl.dispatch(hl.dsp.send_shortcut({ mods = "", key = "F11", window = sel(w) })) end
    Sputnik.fullscreen(w)
end

---------------------------------------------------------------- drag to an edge
-- Nothing runs while the mouse is idle: a press starts a timer, the release ends it.
local drag
local EDGE = 6
local function edge_zone()
    local c = hl.get_cursor_pos(); local m = hl.get_monitor_at_cursor(); if not c or not m then return end
    local s = m.scale or 1; local mw, mh = m.width / s, m.height / s
    local x, y = c.x - m.x, c.y - m.y
    local l, r, t, b = x <= EDGE, x >= mw - 1 - EDGE, y <= EDGE, y >= mh - 1 - EDGE
    if l then return y < mh / 4 and "topleft" or y > mh * 3 / 4 and "bottomleft" or "left", m end
    if r then return y < mh / 4 and "topright" or y > mh * 3 / 4 and "bottomright" or "right", m end
    if t then return "maximize", m end
end
local function drag_step()
    if not drag then return end
    local w = hl.get_window("address:" .. drag.address); if not w then drag = nil; return end
    local x, y = xy(w.at); local ww, hh = xy(w.size)
    if not drag.moving then
        if math.abs(ww - drag.w) > 1 or math.abs(hh - drag.h) > 1 then drag.resized = true end
        if drag.resized or (math.abs(x - drag.x) < 4 and math.abs(y - drag.y) < 4) then return end
        drag.moving = true
    end
    local zone, m = edge_zone(); local key = zone and (zone .. m.name) or ""
    if key == drag.shown then return end
    drag.shown, drag.zone, drag.monitor = key, zone, m
    if not zone then return tell("snap-hide") end
    local zx, zy, zw, zh
    if zone == "maximize" then zx, zy, zw, zh = work_area(m) else zx, zy, zw, zh = zone_box(m, zone) end
    tell(string.format("snap-show;%s;%d;%d;%d;%d", m.name, math.floor(zx - m.x), math.floor(zy - m.y), math.floor(zw), math.floor(zh)))
end
local ticker
function Sputnik.mouse_down()
    if not opt("edge_snap", true) then return end
    local w = hl.get_active_window(); if not w or not w.floating or special(w) or full(w) > 0 then drag = nil; return end
    local x, y = xy(w.at); local ww, hh = xy(w.size)
    drag = { address = w.address, x = x, y = y, w = ww, h = hh, shown = "" }
    if ticker then ticker:set_enabled(true) else ticker = hl.timer(drag_step, { timeout = 40, type = "repeat" }) end
end
function Sputnik.mouse_up()
    if ticker then ticker:set_enabled(false) end
    local d = drag; if not d then return end
    drag_step(); drag = nil
    if d.shown ~= "" then tell("snap-hide") end
    if not d.moving then return end
    local w = hl.get_window("address:" .. d.address); if not w then return end
    if d.zone then
        local o = Sputnik.snapped[w.address]
        if not o then Sputnik.snapped[w.address] = { x = d.x, y = d.y, w = d.w, h = d.h } end
        return Sputnik.snap(d.zone, w, d.monitor)
    end
    -- a snapped window that was pulled away gets its old size back, under the pointer
    local o = Sputnik.snapped[w.address]
    if o then
        Sputnik.snapped[w.address] = nil
        local c, x, y = hl.get_cursor_pos(), xy(w.at)
        place(w, math.floor(c.x - o.w * math.min(0.9, math.max(0.1, (c.x - x) / d.w))), y, o.w, o.h)
    end
end

---------------------------------------------------------------- Alt + Tab
-- The order is most recently used first. The shell only draws the list; this works without it. Alt let go = switch.
local tab
local function tab_end(cancel)
    local t = tab; tab = nil; if not t then return end
    t.timer:set_enabled(false); tell("switch-hide")
    if not cancel and t.list[t.at] then Sputnik.focus(t.list[t.at]) end
end
-- Alt + Shift also changes the keyboard layout, and for that xkb turns the Shift key into "next layout": a shortcut with both
-- arrives without Shift, and the layout has changed. So the key itself is looked at (bind_all below), and the layout is put back.
local function down(...) for _, c in ipairs({ ... }) do if hl.is_key_down(c) then return true end end return false end
local function shift_down() return down(50, 62) end            -- key codes: left and right Shift
local function alt_down() return down(64, 108) end
local alt_shift = opt("kb_options", "grp:alt_shift_toggle"):find("alt_shift", 1, true) and opt("kb_layout", "us,ara"):find(",", 1, true)
local function layout() for _, k in ipairs(hl.get_devices()) do if k.type == "keyboard" and k.main then return k.active_layout_index end end end
local relayout
local function keep_layout()                                   -- called while Alt and Shift are down: the layout has just changed
    local now = layout(); if not alt_shift or relayout or not now then return end
    local before = now == 0 and 1 or 0
    relayout = hl.timer(function()
        if shift_down() or alt_down() then return end
        relayout:set_enabled(false); relayout = nil
        if layout() ~= before then hl.exec_cmd("hyprctl -q switchxkblayout current " .. before) end
    end, { timeout = 30, type = "repeat" })
end
function Sputnik.switch(step)
    if not tab then
        local l = {}
        for _, w in ipairs(hl.get_windows()) do if w.mapped and w.accepts_input ~= false then l[#l + 1] = w end end
        if #l == 0 then return end
        table.sort(l, function(a, b)
            local x, y = Sputnik.minimized[a.address] and 1 or 0, Sputnik.minimized[b.address] and 1 or 0      -- minimised ones last
            if x ~= y then return x < y end
            return a.focus_history_id < b.focus_history_id
        end)
        local a = {}; for i, w in ipairs(l) do a[i] = w.address end
        -- with nothing focused (empty desktop) the first Tab picks the first window
        local cur = hl.get_active_window()
        tab = { list = a, at = (cur and cur.address == a[1]) and 1 or 0 }
        if tab.at == 0 and step < 0 then tab.at = 1 end
        tab.timer = hl.timer(function()
            if tab and not alt_down() then tab_end() end
        end, { timeout = 25, type = "repeat" })
        tab.at = (tab.at - 1 + step) % #a + 1
        return tell("switch-show;" .. tab.at .. ";" .. table.concat(a, ";"))
    end
    tab.at = (tab.at - 1 + step) % #tab.list + 1
    tell("switch-at;" .. tab.at)
end
-- the window the user was in before a panel took the keyboard
function Sputnik.front()
    local a = hl.get_active_window(); if a then return a end
    local ws, best = hl.get_active_workspace(), nil
    for _, w in ipairs(ws and hl.get_workspace_windows(ws) or {}) do if w.mapped and (not best or w.focus_history_id < best.focus_history_id) then best = w end end
    return best
end
-- Ctrl + V for the window in front (clipboard history); terminals use Ctrl + Shift + V
function Sputnik.paste()
    local w = Sputnik.front(); if not w then return end
    local term = w.class:lower():find("term") ~= nil
    hl.dispatch(hl.dsp.send_shortcut({ mods = term and "CTRL SHIFT" or "CTRL", key = "V", window = sel(w) }))
end
function Sputnik.switch_to(i) if tab and tab.list[i] then tab.at = i; tab_end() end end
function Sputnik.switch_cancel() tab_end(true) end

---------------------------------------------------------------- remembered sizes
-- The last normal size and place of each program's main window, in ~/.local/state/sputnik/windows.lua
local state_file = (os.getenv("XDG_STATE_HOME") or home .. "/.local/state") .. "/sputnik/windows.lua"
Sputnik.places = load_table(state_file)
local remember = opt("remember", true)
local function keep_place(w)
    if not remember or not w or not w.floating or special(w) or full(w) > 0 or w.class == "" then return end
    if w.title ~= "" and w.pinned then return end
    local o = Sputnik.snapped[w.address]
    local x, y = xy(w.at); local ww, hh = xy(w.size)
    if o then x, y, ww, hh = o.x, o.y, o.w, o.h end
    if ww < 320 or hh < 220 then return end                           -- dialogs
    Sputnik.places[w.class] = { x, y, ww, hh }
    local out, n = { "return {" }, 0
    for c, p in pairs(Sputnik.places) do n = n + 1; if n <= 80 then out[#out + 1] = string.format("  [%q] = { %d, %d, %d, %d },", c, p[1], p[2], p[3], p[4]) end end
    out[#out + 1] = "}\n"
    local f = io.open(state_file, "w"); if f then f:write(table.concat(out, "\n")); f:close() end
end
local function use_place(w)
    local p = remember and w and w.class and Sputnik.places[w.class]
    if not p or not w.floating or special(w) or full(w) > 0 then return end
    local n = 0
    for _, o in ipairs(hl.get_windows({ class = "^(" .. w.class:gsub("[%.%-%+]", "\\%0") .. ")$" })) do if o.address ~= w.address then n = n + 1 end end
    local ww, hh = xy(w.size); if ww < 320 or hh < 220 then return end
    if n > 0 and w.title ~= w.initial_title then return end
    local m = w.monitor or hl.get_active_monitor(); if not m then return end
    local ax, ay, aw, ah = work_area(m)
    local nw, nh = math.min(p[3], aw), math.min(p[4], ah)
    local x, y = p[1] + 34 * n, p[2] + 34 * n                          -- more windows of one program step down
    if x < ax or x + nw > ax + aw then x = ax + (aw - nw) / 2 + 20 * n end
    if y < ay or y + nh > ay + ah then y = ay + (ah - nh) / 2 end
    place(w, math.floor(x), math.floor(y), math.floor(nw), math.floor(nh))
end

hl.on("window.minimize", function(w, min) if min then Sputnik.minimize(w) else Sputnik.restore(w.address) end end)
hl.on("window.close", function(w) pcall(keep_place, w) end)
hl.on("window.destroy", function(w) if w then Sputnik.minimized[w.address] = nil; Sputnik.snapped[w.address] = nil end end)
-- a new window gets the keyboard, also when it was started from the dock or launchpad
hl.on("window.open", function(w)
    if not w then return end
    pcall(use_place, w)
    if w.accepts_input and not special(w) then hl.dispatch(hl.dsp.focus({ window = sel(w) })) end
end)
-- clicking a floating window raises it
hl.on("window.active", function(w) if w and w.floating then hl.dispatch(hl.dsp.window.alter_zorder({ window = sel(w), mode = "top" })) end end)

for _, w in ipairs(hl.get_windows()) do if w.workspace and w.workspace.name == "special:minimized" then Sputnik.minimized[w.address] = "1" end end
for i = 1, math.max(1, math.min(9, opt("workspaces", 4))) do hl.workspace_rule({ workspace = tostring(i), persistent = true }) end
-- Take workspace k of n away: its windows go to the one before it, all later ones move up.
function Sputnik.remove_workspace(k, n)
    local cur = hl.get_active_workspace()
    for i = k, n do
        local to = i == k and math.max(1, k - 1) or i - 1
        if to ~= i then
            local l = {}; for _, w in ipairs(hl.get_windows()) do if w.workspace and w.workspace.id == i then l[#l + 1] = w.address end end
            for _, a in ipairs(l) do hl.dispatch(hl.dsp.window.move({ window = "address:" .. a, workspace = tostring(to), follow = false })) end
        end
    end
    for a, ws in pairs(Sputnik.minimized) do local id = tonumber(ws); if id and id >= k and id > 1 then Sputnik.minimized[a] = tostring(id - 1) end end
    if cur and cur.id and cur.id >= k and cur.id > 1 then hl.dispatch(hl.dsp.focus({ workspace = cur.id - 1 })) end
end

---------------------------------------------------------------- keys (all optional: everything is reachable with the mouse)
-- The list with the default keys is keys.lua; here is what each one does.
-- straight to the shell, no helper program (see GlobalShortcut in shell.qml)
local function shell(name) return hl.dsp.global("sputnik:" .. name) end
local M = "SUPER"
local terminal = "env LANG=en_US.UTF-8 LANGUAGE=en LC_MESSAGES=en_US.UTF-8 xfce4-terminal"   -- always English (see Apps.qml)
local act = {
    launchpad = shell("launchpad"), search = shell("search"), clipboard = shell("clipboard"), quick = shell("quicksettings"), notify = shell("notifications"),
    showdesktop = function() Sputnik.show_desktop() end, lock = shell("lock"), power = shell("power"), wallpapers = shell("wallpapers"), shelf = shell("shelf"),
    recover = hl.dsp.exec_cmd("sputnik recover"),
    files = hl.dsp.exec_cmd("thunar"), settings = hl.dsp.exec_cmd("sputnik-app settings"), terminal = hl.dsp.exec_cmd(terminal), browser = hl.dsp.exec_cmd("firefox"),
    monitor = hl.dsp.exec_cmd("sputnik-app mission"),
    switch = function() Sputnik.switch(1) end, switchback = function() Sputnik.switch(-1) end, close = hl.dsp.window.close(),
    snapleft = function() Sputnik.snap_side("left") end, snapright = function() Sputnik.snap_side("right") end,
    maximize = function() Sputnik.maximize(nil, true) end, restore = function() Sputnik.down() end, snaplayouts = shell("snaplayouts"),
    minimize = function() Sputnik.minimize() end, fullscreen = function() Sputnik.f11() end, float = hl.dsp.window.float({ action = "toggle" }),
    overview = shell("overview"), wsprev = hl.dsp.focus({ workspace = "r-1" }), wsnext = hl.dsp.focus({ workspace = "r+1" }),
    toprev = hl.dsp.window.move({ workspace = "r-1" }), tonext = hl.dsp.window.move({ workspace = "r+1" }),
    shot = shell("screenshot-full"), shotwin = shell("screenshot-window"), shotarea = shell("snip"), record = shell("record"),
}
act.fullscreen2 = function() Sputnik.fullscreen() end
local mine, repeats = opt("keys", {}), { wsprev = true, wsnext = true }      -- not Alt + Shift + Tab: its release is missed and it would repeat by itself
local function norm(keys) local t = {}; for p in keys:upper():gmatch("[^%+%s]+") do t[#t + 1] = p end table.sort(t); return table.concat(t, "+") end
local all, by_keys = {}, {}
for _, k in ipairs(load_table((os.getenv("SPUTNIK_SHARE") or "/usr/share/sputnik") .. "/hypr/keys.lua")) do
    local what = act[k[1]] or act[k[1]:gsub("2$", "")]
    local b = { id = k[1], keys = mine[k[1]] or k[2], def = k[2], what = what, name = k[4] }
    if what and b.keys ~= "" then all[#all + 1] = b; by_keys[norm(b.keys)] = b end
end
local function bind(keys, b, what, extra)
    local o = { description = b.name, release = keys:find("SUPER_L", 1, true) ~= nil or nil, repeating = repeats[b.id] }
    for k, v in pairs(extra or {}) do o[k] = v end
    local ok, err = pcall(hl.bind, keys, what, o)
    if not ok then print("sputnik: shortcut " .. b.id .. " (" .. keys .. "): " .. tostring(err)) end
    return ok
end
for _, b in ipairs(all) do
    local what, n = b.what, norm(b.keys)
    if alt_shift and n:find("ALT", 1, true) and not n:find("SHIFT", 1, true) then
        local s = by_keys[norm(b.keys .. " + SHIFT")]
        if s then what = function() if shift_down() then keep_layout(); hl.dispatch(s.what) else hl.dispatch(b.what) end end end
    elseif alt_shift and n:find("ALT", 1, true) then
        local plain = b.keys:gsub("%s*%+%s*SHIFT", ""):gsub("^SHIFT%s*%+%s*", "")
        -- nothing uses the keys without Shift: look at them, and let the program have them too
        if not by_keys[norm(plain)] then bind(plain, b, function() if shift_down() then keep_layout(); hl.dispatch(b.what) end end, { non_consuming = true, repeating = false }) end
    end
    if not bind(b.keys, b, what) and b.keys ~= b.def then bind(b.def, b, what) end
end
-- while the Control Center waits for a new shortcut, no key does anything else
hl.define_submap("sputnik-capture", function() hl.bind("SUPER + CTRL + ALT + SHIFT + F12", hl.dsp.submap("reset")) end)
for k, d in pairs({ left = "left", right = "right", up = "up", down = "down" }) do
    hl.bind(M .. " + SHIFT + " .. k, hl.dsp.window.move({ direction = d }))
end
hl.bind("mouse:272", function() Sputnik.mouse_down() end, { non_consuming = true, ignore_mods = true })
hl.bind("mouse:272", function() Sputnik.mouse_up() end, { non_consuming = true, ignore_mods = true, release = true })
hl.bind(M .. " + mouse_down", hl.dsp.focus({ workspace = "r+1" }))
hl.bind(M .. " + mouse_up",   hl.dsp.focus({ workspace = "r-1" }))
for i = 1, 9 do
    hl.bind(M .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(M .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(M .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(M .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
local L = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), L)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), L)
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), L)
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), L)
for key, fn in pairs({ Play = "toggle", Pause = "toggle", Next = "next", Prev = "previous" }) do
    hl.bind("XF86Audio" .. key, shell("media-" .. fn), { locked = true })
end
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

---------------------------------------------------------------- session
hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd --all; systemctl --user reset-failed sputnik-shell sputnik-shell-safe; systemctl --user start sputnik-session.target sputnik-shell")
end)
