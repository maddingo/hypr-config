-- Monitors. https://wiki.hypr.land/Configuring/Basics/Monitors/
--
-- Hand-maintained. Do NOT run nwg-displays against this setup: it only ever
-- writes connector names, it drops every monitor that is not connected at that
-- moment, and it has copied a mode the monitor cannot do (it once wrote the
-- laptop's 1920x1200@120 onto the BenQ, which maxes at 1080p60, and the screen
-- went dark).
--
-- MATCHING IS BY EDID DESCRIPTION, NOT CONNECTOR NAME. The two externals hang
-- off a single physical DisplayPort connector through an MST hub, so DP-8 /
-- DP-9 / DP-10 / DP-12 are virtual outputs whose numbering changes across
-- reboots and re-docks. eDP-1 is matched by connector name because that is
-- stable for an internal panel.
--
-- ONE FILE COVERS BOTH DESKS. A rule whose desc: matches nothing is simply
-- ignored, so the Lyse and home rules coexist and the connected subset wins.
-- (workspaces.lua cannot do this -- see the comment there.)
--
-- Descriptions come from:
--   hyprctl monitors -j | jq -r '.[] | "\(.name)\t\(.description)"'

-- Laptop panel. Anchored at x=274; every other monitor is positioned around
-- that anchor so the laptop origin never changes between desks.
hl.monitor({
    output   = "eDP-1",
    mode     = "1920x1200@120.0",
    position = "274x0",
    scale    = "1",
})

-- Lyse desk: two Lenovo P27h-10 to the right of the laptop. Same model twice,
-- so the serial in the description is the only disambiguator -- keep it.
hl.monitor({
    output   = "desc:Lenovo Group Limited LEN P27h-10 0x30583854",  -- middle
    mode     = "2560x1440@59.95",
    position = "2194x0",
    scale    = "1",
})
hl.monitor({
    output   = "desc:Lenovo Group Limited LEN P27h-10 0x30463657",  -- right
    mode     = "2560x1440@59.95",
    position = "4754x0",
    scale    = "1",
})

-- Lyse desk, Samsung pair: two Samsung LS27A600U to the right of the laptop,
-- same geometry as the Lenovo pair above. Same model twice, so again the serial
-- is the only disambiguator.
--
-- PHYSICAL ORDER IS THE REVERSE OF CONNECTOR ORDER. Verified 2026-11-23 with a
-- labelled window on each output: left-to-right is eDP-1, 0x...626, 0x...631 --
-- but 626 enumerates as the HIGHER DP-*. The catch-all at the bottom of this
-- file would place them with position=auto, which orders by connector and so
-- gets them backwards. Hence the explicit positions; do not revert to auto.
--
-- 75Hz is their top mode and both run it today. 2x 1440p75 at 8-bit needs
-- ~16 Gbit/s against ~17.3 usable on a 4-lane HBR2 MST link, so there is little
-- headroom -- if the link ever trains down, drop these to 59.95 first.
hl.monitor({
    output   = "desc:Samsung Electric Company LS27A600U H4ZT105626",  -- middle
    mode     = "2560x1440@75.0",
    position = "2194x0",
    scale    = "1",
})
hl.monitor({
    output   = "desc:Samsung Electric Company LS27A600U H4ZT105631",  -- right
    mode     = "2560x1440@75.0",
    position = "4754x0",
    scale    = "1",
})

-- Home desk: BenQ over HDMI, to the LEFT of the laptop (274 - 1920 = -1646).
-- The negative origin is deliberate -- it keeps eDP-1 at 274 so the Lyse rules
-- above stay valid. This panel has no 1200p and no 120Hz mode; Hyprland will
-- accept an unsupported mode without complaint and then show a black screen,
-- so check availableModes before changing it.
hl.monitor({
    output   = "desc:BNQ BenQ GL2250H 8AG02365019",
    mode     = "1920x1080@60",
    position = "-1646x0",
    scale    = "1",
})

-- Anything not listed above: enable at its own preferred mode rather than
-- inheriting someone else's.
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "1",
})
