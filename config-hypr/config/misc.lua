hl.config({
    dwindle = {
        preserve_split = true,
    },
    scrolling = {
        -- Default width of new columns. 0.90 here, 0.95 on the CachyOS desks.
        column_width = 0.95,
        focus_fit_method = 0,
    },
    misc = {
        col = {
            splash = CACHYLGREEN,
        },
        middle_click_paste = false,
        -- Off because windows "disappear" unexpectedly: swallowing hides the
        -- terminal whenever it spawns a GUI app, and from the outside that is
        -- indistinguishable from the terminal having crashed. The Selenium case
        -- (chromedriver's Chrome is a descendant of the terminal, so a test run
        -- swallows it for its whole duration) was the worst of it, but it is not
        -- specific to tests -- any app launched from a shell does it.
        --
        -- `is_webdriver_window` in windowrules.lua fixed only the Selenium case
        -- and is now inert: its first line gates on `win.swallowing`, which is
        -- never set with this off. Left in place as the fix if this goes back
        -- to true. The regex below is kept for the same reason.
        enable_swallow = false,
        --swallow_regex = "(kitty|ghostty|[Kk]onsole|Alacritty|gnome-terminal|xfce[0-9]?-terminal)",
        vrr = 3,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
        -- Hyprland opens a new tiled window BEHIND an existing fullscreen one
        -- on the same workspace. At 0 nothing ever brings it forward: the
        -- window is mapped, correctly sized and tiled, but `visible: 0` -- it
        -- looks exactly like the app failed to start. 1 lets it take the
        -- fullscreen slot on focus.
        --
        -- The old .conf setup set this to 0 to stop Edge dropping out of
        -- fullscreen, which was the wrong fix -- the edge_tooltip rule's
        -- no_initial_focus in windowrules.lua already solved that, by denying
        -- focus to the toplevel that was taking the fullscreen state over.
        -- Don't set this back to 0. (Verified 2026-09-24: Outlook web holds
        -- fullscreen while tooltips spawn.)
        --
        -- NB the option was renamed; misc:new_window_takes_over_fullscreen
        -- does not exist in 0.56.2. `hyprctl getoption` distinguishes the three
        -- cases: a wrong name gives "no such option", a real one nothing has
        -- set gives "set: false", a real one in effect gives "set: true".
        on_focus_under_fullscreen = 1,
    },
    xwayland = {
        force_zero_scaling = true
    },
    ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
    },
})
