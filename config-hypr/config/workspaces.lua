-- Workspaces: exactly three, one per monitor.
--
-- WHY THIS FILE EXISTS AT ALL (the tux/lappi branches have no equivalent):
-- this machine moves between two desks, and the old workspaces.conf could not
-- describe both at once. Duplicate `workspace` rules for the same number MERGE,
-- last-wins per property, and a rule naming a DISCONNECTED monitor still
-- clobbers an earlier rule naming a connected one -- in either order, with no
-- fallback. So the two desk blocks had to be mutually exclusive, with one
-- commented out, and switching desks meant editing the file.
--
-- Lua lifts that restriction: we look at what is actually connected and emit
-- only the matching desk's rules, so nothing is ever clobbered and there is
-- nothing to comment out.
--
-- THE THREE-WORKSPACE INVARIANT is enforced here plus in config/keybinds.lua,
-- which simply never binds 4..0. Hyprland has no "number of workspaces"
-- setting -- workspaces are created on demand by whatever dispatches to them,
-- so rules alone are not enough. Every connected monitor must have a rule
-- below, or Hyprland invents one for it and the invariant breaks silently.
--
-- Check what actually resolved with:  hyprctl workspacerules

local DESKS = {
    {
        name  = "lyse",
        -- Two Lenovo P27h-10 + the laptop. Same model twice, so the serial is
        -- the only disambiguator.
        probe = "LEN P27h%-10",
        rules = {
            { workspace = "1", monitor = "desc:Lenovo Group Limited LEN P27h-10 0x30583854", layout = "scrolling", default = true }, -- middle
            { workspace = "2", monitor = "desc:Lenovo Group Limited LEN P27h-10 0x30463657", layout = "dwindle",   default = true }, -- right
            { workspace = "3", monitor = "eDP-1",                                            layout = "scrolling", default = true }, -- laptop
        },
    },
    {
        name  = "lyse-samsung",
        -- Same desk as "lyse", different panels: two Samsung LS27A600U replaced
        -- the Lenovo pair. Kept as a separate entry rather than editing the one
        -- above so the Lenovos still work if they come back.
        --
        -- Beware: the serials run the OPPOSITE way round to the connectors --
        -- 0x...626 is the MIDDLE screen (it enumerates as the higher DP-*).
        -- See the comment in monitors.lua, which pins the positions to match.
        probe = "LS27A600U",
        rules = {
            { workspace = "1", monitor = "desc:Samsung Electric Company LS27A600U H4ZT105626", layout = "scrolling", default = true }, -- middle
            { workspace = "2", monitor = "desc:Samsung Electric Company LS27A600U H4ZT105631", layout = "dwindle",   default = true }, -- right
            { workspace = "3", monitor = "eDP-1",                                              layout = "scrolling", default = true }, -- laptop
        },
    },
    {
        name  = "home",
        -- BenQ GL2250H + the laptop.
        probe = "BenQ GL2250H",
        rules = {
            { workspace = "1", monitor = "desc:BNQ BenQ GL2250H 8AG02365019", layout = "scrolling", default = true }, -- BenQ
            { workspace = "2", monitor = "eDP-1",                             layout = "dwindle"                   }, -- laptop
            { workspace = "3", monitor = "eDP-1",                             layout = "dwindle",   default = true }, -- laptop
        },
    },
}

-- Laptop-only: docked nowhere, or an unknown external. Without this, a monitor
-- with no rule gets a workspace created on demand and we silently end up with
-- four.
local FALLBACK = {
    { workspace = "1", monitor = "eDP-1", layout = "scrolling", default = true },
    { workspace = "2", monitor = "eDP-1", layout = "dwindle"                   },
    { workspace = "3", monitor = "eDP-1", layout = "dwindle"                   },
}

local function detect_desk()
    local ok, monitors = pcall(hl.get_monitors)
    if not ok or type(monitors) ~= "table" or #monitors == 0 then
        -- Called too early (outputs not enumerated yet) or the API moved.
        return nil, nil
    end
    for _, desk in ipairs(DESKS) do
        for _, mon in ipairs(monitors) do
            if type(mon.description) == "string" and mon.description:find(desk.probe) then
                return desk.rules, desk.name
            end
        end
    end
    return FALLBACK, "laptop-only"
end

local applied_desk = nil

local function apply_rules(rules)
    for _, r in ipairs(rules) do
        hl.workspace_rule(r)
    end
end

-- Make the live placement agree with the rules.
--
-- `hyprctl reload` applies rules but does not re-home workspaces that already
-- exist, so the moves have to be dispatched by hand. There are two cases, and
-- conflating them is what used to leave a fourth workspace on an external at
-- every boot:
--
--   * the workspace EXISTS -> move it to its monitor.
--   * it does NOT exist    -> `workspace.move` is a silent no-op (it reports
--     success and does nothing), so the monitor is left with no workspace it
--     may claim and Hyprland invents the next free one -- ws4. Focusing the
--     workspace creates it, and the rule then places it on the right monitor.
--
-- Monitors are enumerated one at a time during startup, so this runs on every
-- monitor event, not only when the desk changes. At boot the first event sees
-- the laptop alone, matches no desk probe and applies FALLBACK; the externals
-- then arrive under rules that still point at eDP-1, and only a reconcile per
-- event puts them right.
local function reconcile(rules)
    local existing = {}
    local ok_ws, wss = pcall(hl.get_workspaces)
    if ok_ws and type(wss) == "table" then
        for _, w in ipairs(wss) do existing[tostring(w.id)] = true end
    end

    -- Creating a workspace focuses it, so remember where focus was. Only a
    -- workspace this config owns is worth restoring: restoring a stray ws4
    -- would recreate the very thing being cleaned up.
    local wanted = {}
    for _, r in ipairs(rules) do wanted[r.workspace] = true end

    local restore
    local ok_mon, mons = pcall(hl.get_monitors)
    if ok_mon and type(mons) == "table" then
        for _, m in ipairs(mons) do
            if m.focused then
                local ok_id, id = pcall(function() return m.active_workspace.id end)
                if ok_id and id ~= nil and wanted[tostring(id)] then restore = tostring(id) end
            end
        end
    end

    for _, r in ipairs(rules) do
        pcall(function()
            if existing[r.workspace] then
                hl.dispatch(hl.dsp.workspace.move({ workspace = r.workspace, monitor = r.monitor }))
            else
                hl.dispatch(hl.dsp.focus({ workspace = r.workspace }))
            end
        end)
    end

    -- An emptied workspace is auto-destroyed once it loses focus, so a stray
    -- ws4 disappears of its own accord as soon as focus lands elsewhere.
    if restore then
        pcall(function() hl.dispatch(hl.dsp.focus({ workspace = restore })) end)
    end
end

local function apply_desk(reason)
    local rules, name = detect_desk()
    if rules == nil then
        return false
    end
    -- Re-emitting identical rules is pointless churn; reconciling is not.
    -- Returning early for the whole function here was the bug: the second and
    -- third monitors of a desk arrive without changing the desk name, and each
    -- of them still needs its workspace created and placed.
    if name ~= applied_desk then
        apply_rules(rules)
        applied_desk = name
    end
    reconcile(rules)
    return true
end

-- Parse-time pass. If outputs are not up yet this is a no-op and the
-- hyprland.start handler below does the real work; emitting the Lyse desk
-- statically here would be wrong at the home desk, so we deliberately emit
-- nothing rather than guess.
apply_desk("config-parse")

-- Everything is wrapped so that a signature change in a future Hyprland cannot
-- take the whole config down with it -- a broken workspace binding is an
-- annoyance, a config that fails to parse is a black screen.
local function safe_apply(reason)
    local ok, err = pcall(apply_desk, reason)
    if not ok then
        -- Surfaces in the Hyprland log; a notification daemon may not be up
        -- yet when monitor events fire during startup.
        print("workspaces.lua: " .. reason .. ": " .. tostring(err))
    end
end

hl.on("hyprland.start",  function() safe_apply("start")          end)
hl.on("monitor.added",   function() safe_apply("monitor.added")   end)
hl.on("monitor.removed", function() safe_apply("monitor.removed") end)
