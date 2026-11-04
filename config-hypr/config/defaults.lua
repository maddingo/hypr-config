-- Hyprland default apps.
-- Consumed as globals by config/keybinds.lua, which is require()d after this
-- file (alphabetical order in hyprland.lua makes that work -- an implicit
-- dependency worth knowing about before reordering anything there).

TERMINAL     = "kitty"
FILE_MANAGER = "thunar"            -- tux uses dolphin; not installed here
BROWSER      = "microsoft-edge"    -- tux uses vivaldi; not installed here
EDITOR       = "gnome-text-editor --new-window"
CALCULATOR   = "gnome-calculator"
PASSWORDMGR  = "1password"
IDEA         = "$HOME/bin/idea"
TOOLBOX      = "$HOME/opt/jetbrains-toolbox/bin/jetbrains-toolbox"
