local mainMod = "SUPER"
local noctCall = "noctalia msg "
-- No UWSM on Ubuntu (it is an Arch-ecosystem tool and is not packaged for
-- noble/resolute), so launches are bare. On the CachyOS machines this is
-- "uwsm app -- ".
local launchPrefix = ""

---------------------------
---- WINDOW MANAGEMENT ----
---------------------------

hl.bind(mainMod .. " + Escape",      hl.dsp.exec_cmd("hyprctl kill"))
hl.bind(mainMod .. " + Q",           hl.dsp.window.close())
hl.bind(mainMod .. " + ALT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + D",           hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind(mainMod .. " + F",           hl.dsp.window.fullscreen())
-- togglesplit is on SUPER+ALT+J here, not SUPER+J: this machine uses SUPER+J
-- for IntelliJ (see LAUNCHER below), matching the other desks.
hl.bind(mainMod .. " + ALT + J",     hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + L",           hl.dsp.exec_cmd(noctCall .. "session lock"))
--hl.bind(mainMod .. " + ALT + C",     hl.dsp.exec_cmd(noctCall .. "sessionMenu toggle"))

-- Cycle Windows Monocle Layout
hl.bind(mainMod .. " + Page_Down",   hl.dsp.window.cycle_next({ tiled = true }))
hl.bind(mainMod .. " + Page_Up",     hl.dsp.window.cycle_next({ tiled = true }))

-- Change focus
hl.bind(mainMod .. " + Left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + Right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + Up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + Down",  hl.dsp.focus({ direction = "down" }))
hl.bind("ALT + Tab",           hl.dsp.window.cycle_next())
hl.bind(mainMod .. " + Tab",   hl.dsp.exec_cmd(noctCall .. "plugin maddingo/hypr-layout-switcher:poller all cycle"))

-- Move active window around current workspace
hl.bind(mainMod .. " + SHIFT + Right", hl.dsp.window.move({ direction = "r" }))
hl.bind(mainMod .. " + SHIFT + Left",  hl.dsp.window.move({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + Up",    hl.dsp.window.move({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + Down",  hl.dsp.window.move({ direction = "d" }))
-- NOTE: tux also binds SUPER+CTRL+SHIFT+Left/Right to window.move({workspace =
-- "r-1"/"r+1"}). Deliberately absent here -- a numeric-relative move from
-- workspace 3 creates workspace 4. Use SUPER+SHIFT+1/2/3 instead. This is the
-- same reason the old .conf setup unbound SUPER+SHIFT+bracketleft/right.

-- Move & Resize with mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag())
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize())

------------------
---- LAUNCHER ----
------------------

hl.bind(mainMod .. " + Return",     hl.dsp.exec_cmd(launchPrefix .. TERMINAL))
hl.bind(mainMod .. " + E",          hl.dsp.exec_cmd(launchPrefix .. FILE_MANAGER))
hl.bind(mainMod .. " + T",          hl.dsp.exec_cmd(launchPrefix .. EDITOR))
hl.bind(mainMod .. " + C",          hl.dsp.exec_cmd(launchPrefix .. CALCULATOR))
hl.bind(mainMod .. " + W",          hl.dsp.exec_cmd(launchPrefix .. BROWSER))
hl.bind(mainMod .. " + K",          hl.dsp.exec_cmd(launchPrefix .. PASSWORDMGR))
hl.bind(mainMod .. " + J",          hl.dsp.exec_cmd(launchPrefix .. IDEA))
-- Toolbox does not self-focus and places its own popup off-screen; the
-- placement fix lives in config/windowrules.lua.
hl.bind(mainMod .. " + SHIFT + J",  hl.dsp.exec_cmd(launchPrefix .. TOOLBOX))
hl.bind("CONTROL + SHIFT + Escape", hl.dsp.exec_cmd(launchPrefix .. TERMINAL .. " -e btop"))
hl.bind(mainMod .. " + Z",          hl.dsp.exec_cmd(noctCall .. "settings toggle"))
hl.bind(mainMod .. " + X",          hl.dsp.exec_cmd(noctCall .. "panel-toggle control-center"))
hl.bind(mainMod .. " + Space",      hl.dsp.exec_cmd(noctCall .. "panel-toggle launcher"))
hl.bind(mainMod .. " + period",     hl.dsp.exec_cmd(noctCall .. "panel-toggle launcher /emo"))

---------------------------
---- HARDWARE CONTROLS ----
---------------------------

-- Audio
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(noctCall .. "volume-up"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(noctCall .. "volume-down"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd(noctCall .. "volume-mute"), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd(noctCall .. "mic-mute"),    { locked = true, repeating = true })

-- Media
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd(noctCall .. "media play"),     { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(noctCall .. "media pause"),    { locked = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd(noctCall .. "media next"),     { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd(noctCall .. "media previous"), { locked = true })

-- Brightness
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(noctCall .. "brightness-up"),   { repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(noctCall .. "brightness-down"), { repeating = true })

-------------------
---- UTILITIES ----
-------------------

-- Screen Capture -- screenshots, annotation and recording all come from the
-- alexander/screen-toolkit plugin.
--
-- The CLI form matters and is easy to get wrong: Noctalia 5.x takes
--   noctalia msg plugin <author/id:entry> <target> <event> [payload]
-- (same shape as the hypr-layout-switcher bind above). The shorter
-- `plugin:screen-toolkit <event>` form these binds used until 2026-11-10 is
-- rejected by the CLI itself with `error: unknown command`, so nothing ever
-- reached the plugin and the entire block was silently dead. Verify a change
-- here by running the command in a terminal -- a working one prints
-- `ok: dispatched 1`, and the plugin logs the event to ~/.cache/noctalia/noctalia.log.
local toolkit = noctCall .. "plugin alexander/screen-toolkit:service all "

hl.bind(mainMod .. " + P",     hl.dsp.exec_cmd(toolkit .. "colorPicker"))
hl.bind("Print",               hl.dsp.exec_cmd(toolkit .. "annotate"))
hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd(toolkit .. "annotateWindow"))
hl.bind(mainMod .. " + R",     hl.dsp.exec_cmd(toolkit .. "toggle"))

-- Screen recording. screen-toolkit picks its backend at dispatch time and
-- falls back gpu-screen-recorder -> wl-screenrec -> wf-recorder; only
-- wf-recorder is installed here, which is enough for both region and
-- fullscreen (region additionally needs slurp -- also installed). The log line
-- `screen-toolkit: recorders: <gsr>|<wl-screenrec>|<wf-recorder>` reports what
-- it found. The official noctalia/screen_recorder plugin is enabled but inert:
-- it only speaks gpu-screen-recorder, which Ubuntu does not package.
--
-- There is no record-toggle event, so stop is its own bind. Stopping opens the
-- toolkit's result panel to save/copy/discard the clip.
hl.bind(mainMod .. " + SHIFT + Print",   hl.dsp.exec_cmd(toolkit .. "recordMp4"))
hl.bind(mainMod .. " + ALT + Print",     hl.dsp.exec_cmd(toolkit .. "recordFullscreenMp4"))
hl.bind(mainMod .. " + CONTROL + Print", hl.dsp.exec_cmd(toolkit .. "recordStop"))

hl.bind(mainMod .. " + B",     hl.dsp.exec_cmd(noctCall .. "panel-toggle blackbartblues/keymap:panel"))

-- Theming and Wallpaper
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd(noctCall .. "wallpaper toggle"))

-- Clipboard
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(noctCall .. "launcher clipboard"))

--------------------
---- WORKSPACES ----
--------------------

-- EXACTLY THREE WORKSPACES, one per monitor -- see config/workspaces.lua.
--
-- Hyprland has no "number of workspaces" setting: workspaces are created on
-- demand by whatever dispatches to them. The old .conf setup needed 25 `unbind`
-- lines to undo the 4..0 binds that upstream had already made. Here we simply
-- never make them, which is the whole fix.
--
-- Anything that could reach a fourth workspace is therefore absent on purpose.
-- Read the comments before adding a bind back.
for i = 1, 3 do
    hl.bind(mainMod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i, follow = true }))
    hl.bind(mainMod .. " + ALT + " .. i,   hl.dsp.window.move({ workspace = i, follow = false }))
end

-- Relative focus, "e" = existing only. Safe: it visits workspaces that already
-- exist and never creates one. (tux uses "r+1"/"r-1" here, which can.)
hl.bind(mainMod .. " + CONTROL + Right", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + CONTROL + Left",  hl.dsp.focus({ workspace = "e-1" }))
-- NOTE: tux binds SUPER+CTRL+Down to focus({ workspace = "empty" }) and
-- SUPER+CTRL+ALT+Left/Right to window.move({ workspace = "r-1"/"r+1" }).
-- All three are omitted here: "empty" jumps to the first free workspace, which
-- on a three-workspace machine means creating a fourth.

-- Scroll through existing workspaces. Verified safe (2026-09-24): "e+1"/"e-1"
-- only ever visit workspaces that already exist.
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Special workspace (scratchpad). Special workspaces are a separate namespace
-- and do not count against the three numbered ones.
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special" }))
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special())

-----------------------
---- NOTIFICATIONS ----
-----------------------

hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(noctCall .. "notifications toggleHistory"))
