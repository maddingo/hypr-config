
-- Picture-in-Picture
hl.window_rule({
    match             = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" },
    float             = true,
    keep_aspect_ratio = true,
    move              = "73% 72%",
    size              = "25% 25%",
    pin               = true,
})

-- Gaming
local gamingApps = "^(steam_app.*|gamescope)$"
local gamingWorkspace = "name:gaming"

hl.window_rule({ match = { content = "game" }, workspace = gamingWorkspace })
hl.window_rule({ match = { class = gamingApps }, workspace = gamingWorkspace })
hl.window_rule({ match = { class = "^(steam)$", title = "^(Friends List)$" }, float = true })
hl.window_rule({
    match = {
        class = "^(steam)$",
        title = "^(Launching\\.{3})$"
    },
    float     = true,
    center    = true,
    workspace = gamingWorkspace,
})
hl.window_rule({
    match = {
        class         = gamingApps,
        title         = "^(.+)$",
        initial_title = "negative:^(.*\\\\home\\\\.*)$",
    },
    size             = "monitor_w monitor_h",
    fullscreen_state = 2,
    content          = "game",
})
hl.window_rule({
    match = {
        class         = "^(steam_app.*)$",
        initial_title = "^$",
    },
    float            = true,
    center           = true,
    fullscreen       = false,
    fullscreen_state = 0,
})

-- Apps
local primaryWorkspace = 1

hl.window_rule({ match = { class = "^(.*\\.exe)$", float = true }, primaryWorkspace, center = true, fullscreen_state = 0 })
hl.window_rule({ match = { class = "^(vesktop|discord)$" }, primaryWorkspace })
hl.window_rule({ match = { class = "^(.*[Cc]alculator.*)$" }, float = true, size = "380 616" })
hl.window_rule({ match = { class = "^(org.kde.keditfiletype)$" }, float = true })
hl.window_rule({ match = { class = "^(org.kde.ark)$" }, size = "(monitor_w*0.40) (monitor_h*0.40)" })
--[[
hl.window_rule({
    match = {
        class = "^(org.kde.dolphin)$",
        title = "negative:^(Moving.*|Create New.*|Extract.*|Compress.*|Copying.*|Progress.*|Configure.*|Properties.*|Choose\\sApplication.*)$",
    },
    float = true,
    move = {
        "max(0, min(cursor_x - 650, monitor_w - 1320))",
        "max(0, min(cursor_y - 50, monitor_h - 820))"
    },
    size = "1300 800",
})
--]]
hl.window_rule({ match = { class = "^(org.kde.dolphin)$" }, float = true, center = true, size = "1200 600" })

-- Opacity Overrides
local terminals = "^(kitty|ghostty|[Kk]onsole|Alacritty|gnome-terminal|xfce[0-9]?-terminal)$"

hl.window_rule({ match = { class = "^(firefox|zen)$" }, opacity = "1.0 override" })
-- Note the trailing "?" on the suffix group: the actual window class is the
-- bare "microsoft-edge", and a group without "?" silently fails to match it.
-- That exact bug cost real time in the old .conf setup.
hl.window_rule({ match = { class = "^([Mm]icrosoft-edge(-stable|-beta|-dev|-unstable)?)$" }, opacity = "1.0 override" })
hl.window_rule({ match = { class = terminals }, opacity = "1.0 override" }) -- override opacity in favor of terminal settings for opacity
hl.window_rule({ match = { class = "^(mpv|org.kde.haruna|.*plex.*|org\\.kde\\.gwenview|.*vlc.*)$" }, opacity = "1.0 override" })

-- Float Utility Windows
local floatApps = {
    { class = "^(kvantummanager|qt[56]ct|nwg-look)$" },
    { class = "^(org.pulseaudio.pavucontrol|blueman-manager|nm-applet|nm-connection-editor)$" },
    { title = "^(Winetricks.*|Protontricks.*)$" },
}
for _, m in ipairs(floatApps) do hl.window_rule({ match = m, float = true }) end

hl.window_rule({ match = { float = true }, move = "50% 50%" })

-- Float Common Modals
local modalMatches = {
    -- NB "Authentication [Rr]equired": nm-applet's VPN password dialog titles it
    -- with a lowercase "required", so the capitalised-only form upstream ships
    -- never matched it. Same shape of bug as the microsoft-edge regex.
    { title = "^(Open|Authentication [Rr]equired|Add Folder to Workspace|Choose Files|Save As|Confirm to replace files|File Operation Progress)$" },
    { initial_title = "^(Open File)$" },
    { class = "^([Xx]dg-desktop-portal-gtk)$" },
    { title = "^(File Upload|Choose wallpaper|Library)(.*)$" },
    { class = "^(.*dialog.*)$" },
    { title = "^(.*dialog.*)$" },
    { class = "^(hyprland-share-picker)$"},
}
for _, m in ipairs(modalMatches) do hl.window_rule({ match = m, float = true }) end

-- The generic float centering rule above centers against the full monitor
-- box, not the bar-adjusted usable area, so a tall floating window (e.g. a
-- Save As dialog) can land with its top edge behind the noctalia bar. Nudge
-- it down if so. Excludes jetbrains-toolbox, which has its own handler below.
local function noctalia_bar_bottom()
    local bar_bottom = 0
    for _, layer in ipairs(hl.get_layers({ namespace = "noctalia-bar-default" })) do
        bar_bottom = math.max(bar_bottom, layer.y + layer.h)
    end
    return bar_bottom
end

hl.on("window.open", function(win)
    if win.class == "jetbrains-toolbox" then return end
    if not win.floating then return end

    hl.timer(function()
        local bar_bottom = noctalia_bar_bottom()
        if bar_bottom == 0 then return end

        if win.at.y < bar_bottom then
            hl.dispatch(hl.dsp.window.move({ x = win.at.x, y = bar_bottom + 8, window = "address:" .. win.address }))
        end
    end, { timeout = 50, type = "oneshot" })
end)

-- JetBrains Toolbox anchors its window to where it thinks the tray icon is.
-- Under XWayland it gets that wrong and asks for x = -440, off the left edge of
-- the whole layout, so the window maps invisibly on whatever workspace the
-- leftmost monitor happens to be showing, and looks like it never opened.
hl.window_rule({
    name  = "jetbrains-toolbox",
    match = { class = "^jetbrains-toolbox$" },

    float = true,
})

-- Place that window under the cursor, on the monitor whose tray icon was
-- clicked. A `move` rule can't express this: the Lua bridge takes plain
-- coordinates only, with no cursor or onscreen keyword, so a fixed position
-- would be wrong on whichever monitor you didn't click.
local function place_toolbox_at_cursor(win)
    local mon    = hl.get_monitor_at_cursor() or hl.get_active_monitor()
    local cursor = hl.get_cursor_pos()
    if not mon or not cursor then return nil end

    local function clamp(v, lo, hi)
        if hi < lo then return lo end
        return math.max(lo, math.min(v, hi))
    end

    -- Monitor width/height are physical pixels, window coordinates are logical.
    local margin = 10
    local mon_w  = mon.width / mon.scale
    local mon_h  = mon.height / mon.scale
    local top    = math.max(mon.y, noctalia_bar_bottom()) + margin

    -- Both offsets put the pointer INSIDE the popup. That is deliberate: with
    -- the popup placed below/beside the pointer, follow_mouse = 1 hands focus
    -- back to the window underneath on the first pixel of pointer drift, and
    -- Toolbox ends up visible but ignoring keystrokes. x already centres on the
    -- cursor; y must subtract, not add.
    local x = math.floor(clamp(cursor.x - win.size.x / 2, mon.x + margin, mon.x + mon_w - win.size.x - margin))
    local y = math.floor(clamp(cursor.y - margin,         top,            mon.y + mon_h - win.size.y - margin))

    -- Workspace first: a pixel move does not reassign the workspace, so if the
    -- pointer is on a different monitor than the one Toolbox opened on, the
    -- window keeps a workspace belonging to the other monitor and gets clipped.
    hl.dispatch(hl.dsp.window.move({ window = win, workspace = mon.active_workspace.id }))
    hl.dispatch(hl.dsp.window.move({ window = win, x = x, y = y }))

    -- Toolbox does not self-focus on open.
    pcall(function() hl.dispatch(hl.dsp.focus({ window = win })) end)

    return { x = x, y = y }
end

hl.on("window.open", function(win)
    if win.class ~= "jetbrains-toolbox" then return end

    local target = place_toolbox_at_cursor(win)
    if not target then return end

    -- Placing it once is not enough: Toolbox re-asserts its own off-screen
    -- position a moment after the window maps, so hold it in place briefly.
    -- Dragging the window yourself within that second will be undone too.
    local ticks = 0
    local timer
    timer = hl.timer(function()
        ticks = ticks + 1
        local ok = pcall(function()
            if win.mapped and (win.at.x ~= target.x or win.at.y ~= target.y) then
                hl.dispatch(hl.dsp.window.move({ window = win, x = target.x, y = target.y }))
            end
        end)
        if not ok or ticks >= 12 then timer:set_enabled(false) end
    end, { timeout = 100, type = "repeat" })
end)

-- Window swallowing hides the terminal that spawned a GUI app and brings it
-- back when the app exits (misc.enable_swallow / misc.swallow_regex in
-- misc.lua). That is right for `kitty -e chrome`, and wrong when a long-running
-- command in the terminal merely happens to spawn a browser: a Selenium run has
-- chromedriver launch Chrome as a descendant of the terminal, so the terminal --
-- including a live Claude Code session in it -- vanishes for the whole test run
-- and looks like it crashed.
--
-- `misc.swallow_exception_regex` cannot express this. Despite the wiki's
-- wording, it is matched against the title of the TERMINAL being swallowed, not
-- against the app doing the swallowing. Verified on 0.56.2 by launching
-- pavucontrol ("Volume Control") from a kitty titled SWALLOWTEST: `.*Volume.*`
-- and `.*pavucontrol.*` both still swallowed, `.*SWALLOWTEST.*` did not, and
-- `.*` exempts everything. A terminal running a test suite has no stable title
-- to key on, so the exception regex is the wrong lever here.
--
-- Detect the automation browser instead and undo the swallow. WebDriver always
-- adds `--enable-automation` and `--test-type=webdriver` to the browser it
-- launches; a browser you started yourself never has them. io.* is available in
-- Hyprland's Lua, so /proc is readable from here.
local function is_webdriver_window(win)
    local f = io.open("/proc/" .. tostring(win.pid) .. "/cmdline", "rb")
    if not f then return false end
    local cmdline = f:read("a") or ""
    f:close()
    return cmdline:find("--enable-automation", 1, true) ~= nil
        or cmdline:find("--test-type=webdriver", 1, true) ~= nil
end

hl.on("window.open", function(win)
    -- `swallowing` is already populated at window.open (checked), so this gates
    -- the /proc read down to the rare window that actually swallowed something.
    if not win.swallowing then return end
    if not is_webdriver_window(win) then return end

    hl.timer(function()
        pcall(function()
            if not win.mapped then return end

            -- `toggle_swallow` takes no arguments and acts on the last focused
            -- window; passing `window = ...` is accepted and silently does
            -- nothing. So focus has to be moved there and put back. That is
            -- harmless here because all three workspaces are on screen at once
            -- (see workspaces.lua) -- it never causes a workspace switch.
            local prev = hl.get_active_window()
            hl.dispatch(hl.dsp.focus({ window = win }))
            hl.dispatch(hl.dsp.window.toggle_swallow())
            if prev and prev.address ~= win.address then
                hl.dispatch(hl.dsp.focus({ window = prev }))
            end
        end)
    end, { timeout = 150, type = "oneshot" })
end)

-- Ignore maximize requests from all apps. You'll probably like this.
local suppressMaximizeRule = hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

-- Fix some dragging issues with XWayland
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Microsoft Edge renders its tooltips as real xdg toplevels with an EMPTY
-- class and an EMPTY title (Chrome uses anchored popups, which is why Chrome
-- behaves fine). They appear as `openwindow>>ADDR,2,,`, are roughly 52x28 to
-- 163x28, and live a few seconds. Two separate bugs came out of that:
--
--  1. Window "flickering" -- tiled, each tooltip was inserted into the layout
--     on the browser's own workspace and closed moments later, forcing two
--     reflows in quick succession. Floating them keeps them out of the layout.
--  2. Fullscreen dropping out immediately -- a tooltip inherited the
--     fullscreen state ON FOCUS and destroyed it on close, so Super+F on the
--     Outlook web app bounced straight back to windowed. `no_initial_focus`
--     denies focus to exactly this toplevel, and no focus means no takeover.
--     This is why misc.on_focus_under_fullscreen can stay at 1 (see misc.lua);
--     setting it to 0 was the wrong fix and caused a separate bug where a new
--     window opened behind a fullscreen one stayed invisible.
--
-- The `^$`/`^$` selector matches ANY empty-class/empty-title toplevel, not just
-- Edge's -- keep it on its own and do not widen it. It deliberately overlaps
-- tux's `fix-xwayland-drags` rule above, which matches the XWayland subset of
-- the same shape; both only ever deny focus, so stacking them is harmless.
hl.window_rule({ match = { class = "^$", title = "^$" }, tag = "+edge_tooltip" })
hl.window_rule({
    match             = { tag = "edge_tooltip" },
    float             = true,
    no_initial_focus  = true,
    -- Hyprland 0.56.2 takes a vec2 EXPRESSION here; the old windowrulev2
    -- `move cursor <x> <y>` keyword no longer exists. Do not combine this with
    -- `onscreen` -- that is accepted silently and then falls back to centring,
    -- so there is no edge clamping available alongside expressions.
    move              = "(cursor_x+12) (cursor_y+20)",
})
hl.window_rule({
    match       = { tag = "edge_tooltip" },
    no_anim     = true,
    no_dim      = true,
    no_shadow   = true,
    no_blur     = true,
    -- `no_border`/`no_rounding`/`no_decorations` are NOT valid fields in
    -- 0.56.2. These two are the working equivalents.
    border_size = 0,
    rounding    = 0,
})
