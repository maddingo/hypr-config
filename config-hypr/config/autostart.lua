-- Auto-start.
--
-- The CachyOS machines leave this to XDG autostart because UWSM manages the
-- session. There is no UWSM here, so everything is launched explicitly.
--
-- NOTE: this file is require()d BEFORE config/defaults.lua (hyprland.lua loads
-- alphabetically), so TOOLBOX is still nil while this file executes. It
-- resolves correctly anyway because the handler below is a closure -- globals
-- are looked up when "hyprland.start" fires, long after the whole config has
-- been parsed. Don't "fix" this by inlining the path.

hl.on("hyprland.start", function()
    -- Hand the session environment to the user systemd/D-Bus instance, so
    -- portals and anything D-Bus-activated inherit WAYLAND_DISPLAY et al.
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")

    -- The shell: bar, launcher, notifications, clipboard, wallpaper, lock,
    -- idle/DPMS, polkit agent. Replaces waybar + rofi + swaync + swww +
    -- wlogout + hypridle/hyprlock from the old setup.
    hl.exec_cmd("noctalia")

    -- NOTE: no gnome-keyring-daemon here. It was an exec-once in the old
    -- configs/Startup_Apps.conf, but on this machine the enabled
    -- gnome-keyring-daemon.service user unit already starts it ~30 minutes
    -- before Hyprland (at login), and that process owns org.freedesktop.secrets.
    -- Launching it from here was a verified no-op: `--start` finds the running
    -- daemon and exits.

    -- NetworkManager secret agent -- the thing that pops up the password box.
    -- Noctalia's own NM secret agent only serves 802-11-wireless-security,
    -- 802-1x and wireguard; it does NOT serve the "vpn" setting type used by
    -- the NM openvpn/openconnect plugins, so without this, activating a VPN
    -- fails with "No agents were available for this request" and NOTHING
    -- appears on screen.
    --
    -- This is only needed because the VPN here is set to prompt on every
    -- attempt (password-flags = 2, NM_SETTING_SECRET_FLAG_NOT_SAVED). A VPN
    -- with stored credentials (password-flags = 0) needs no agent at all.
    --
    -- --indicator gives it an AppIndicator tray icon, which is wanted here:
    -- it sits alongside Noctalia's own network widget. (Noctalia's
    -- [widget.tray] "hidden" list can suppress it by StatusNotifierItem Id
    -- -- "nm-applet" -- but we deliberately do NOT do that. Note dropping
    -- --indicator is not a way to hide it either: Ubuntu's nm-applet is built
    -- with Ayatana AppIndicator and registers a tray item regardless.)
    hl.exec_cmd("nm-applet --indicator")

    -- Lets root-owned GUI tools (gparted and friends) talk to the X server.
    hl.exec_cmd("xhost +SI:localuser:root")

    -- JetBrains Toolbox. tux hardcodes a version-pinned path under ~/opt;
    -- this one is the stable unversioned symlink used on this machine.
    hl.exec_cmd(TOOLBOX)
end)
