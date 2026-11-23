-- Environment variables.
--
-- On the CachyOS machines this file is empty because UWSM exports the session
-- environment. UWSM is not packaged for Ubuntu, so everything it would have
-- provided has to be set here instead. Carried over from the old KooL
-- configs/ENVariables.conf, minus the parts that did not apply:
--
--   * the NVIDIA block (LIBVA_DRIVER_NAME, __GLX_VENDOR_LIBRARY_NAME,
--     NVD_BACKEND) -- this machine is AMD (Radeon 840M/860M, 1002:1114).
--     Setting them made no difference but was actively misleading.
--   * DOTS_VERSION -- a KooL dotfiles marker, nothing reads it any more.

-- Session identity. Portals and xdg-desktop-portal-hyprland key off these.
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE",    "wayland")

-- Toolkits
hl.env("GDK_BACKEND",                "wayland,x11,*")
hl.env("CLUTTER_BACKEND",            "wayland")
hl.env("QT_QPA_PLATFORM",            "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME",       "qt6ct")
hl.env("QT_STYLE_OVERRIDE",          "Fusion")
hl.env("QT_QUICK_CONTROLS_STYLE",    "Basic")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("MOZ_ENABLE_WAYLAND",          "1")
-- auto picks Wayland when possible, X11 otherwise
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- All monitors here run at scale 1, so these stay at 1 deliberately.
hl.env("GDK_SCALE",       "1")
hl.env("QT_SCALE_FACTOR", "1")

-- Cursor. The theme lives in ~/.icons/Bibata-Modern-Ice (user-local, not /usr/share).
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("HYPRCURSOR_SIZE",  "24")
hl.env("XCURSOR_THEME",    "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE",     "24")

hl.env("GSK_RENDERER", "ngl")

-- Nøytraliser gtk-nocsd for denne sesjonen.
--
-- libgtk-nocsd0 (avhengighet av unity-session) legger inn
-- /usr/lib/environment.d/50-gtk-nocsd.conf, som setter
-- LD_PRELOAD=libgtk-nocsd.so.0 for hele systemd --user-instansen. Snaps kjører
-- mot sin egen medfølgende glibc (core20), som mangler GLIBC_2.33/2.34, så
-- loaderen klarer ikke laste systemets libgtk-nocsd.so.0 og launcheren dør før
-- appen starter -- f.eks. `code` (VS Code snap).
--
-- Tom verdi, ikke unset: hl.env kan bare sette. glibc sin loader ignorerer en
-- tom LD_PRELOAD, så effekten er den samme.
--
-- Dette er trygt å gjøre sesjons-lokalt fordi Linger=no for brukeren -- systemd
-- --user stopper ved utlogging og leser environment.d på nytt neste gang, så en
-- Unity-sesjon får fortsatt gtk-nocsd. Og fordi autostart.lua kjører
-- dbus-update-activation-environment fra "hyprland.start" (etter at konfigen er
-- ferdig parset) arver også D-Bus-aktiverte apper denne, ikke bare direkte barn
-- av Hyprland.
--
-- Taper vi noe? Under Hyprland praktisk talt ingenting: gtk-nocsd er et
-- X11-triks mot GTK sine client-side decorations, og Wayland-native GTK-apper
-- bryr seg ikke. Kun GTK-apper via XWayland kan merke det.
hl.env("LD_PRELOAD", "")
