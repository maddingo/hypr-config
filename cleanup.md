# Cleanup after the move to Lua + Noctalia

What can be removed now that Noctalia replaces waybar, rofi, swaync, swww,
wlogout, wallust, hypridle and hyprlock.

**Nothing here has been run.** Every command is listed for you to execute when
you are satisfied the new session works. Do the whole thing *after* a successful
Hyprland + Noctalia login, not before — several of these are what the old
session still depends on.

Verified on 2026-11-04 against this machine: Ubuntu 26.04.1 "resolute",
Hyprland 0.56.2, Noctalia 5.2.1.

> Order matters: do §1 (session units) first, then §2–§3 (packages), then §4
> (config dirs). §4 contains the one genuine trap.

---

## 1. Session units and stray processes

`swaync` and `hyprsunset` are still *enabled* as user units and would keep
starting alongside Noctalia, which provides both.

```sh
systemctl --user disable --now swaync.service hyprsunset.service
```

`hypridle.service` and `hyprpaper.service` are already **masked** — leave them
masked rather than unmasking to uninstall. (They were masked because they ship
globally enabled via `/etc/systemd/user/*.wants/`, so a user-scope `disable`
does not stick; masking is user-scope and survives package upgrades.)

`waybar.service` is `disabled` already. Nothing to do.

There is also a stray `hyprpaper` left over from an earlier session:

```sh
ps -eo pid,args | grep '[h]yprpaper'     # find it; do NOT use pkill -f here
kill <pid>
```

## 2. Manual builds in `/usr/local` — apt does not know about these

None of these came from a package, so `apt remove` will not touch them. They
must be deleted by hand, and `rofi` and `nwg-displays` additionally **shadow**
apt-installed copies at `/usr/bin`, so removing the local one changes which
binary runs rather than removing the tool.

| Binary | Size | Note |
|---|---|---|
| `/usr/local/bin/waybar` | 5.4 MB | git master build; there is no apt waybar at all |
| `/usr/local/bin/rofi` | 1.6 MB | rofi-wayland 1.7.8; **shadows** apt `rofi 2.0.0` |
| `/usr/local/bin/wallust` | 6.2 MB | colour generation — Noctalia does its own |
| `/usr/local/bin/awww`, `awww-daemon` | 8.7 MB | swww fork, the old wallpaper daemon |
| `/usr/local/bin/nwg-dock-hyprland` | 23.7 MB | + `/usr/local/share/nwg-dock-hyprland/` |
| `/usr/local/bin/nwg-displays` | 978 B | wrapper script; **shadows** apt `nwg-displays 0.3.26` |
| `/usr/local/bin/pokemon-colorscripts` | 59 B | → `/usr/local/opt/pokemon-colorscripts/` |
| `/usr/local/bin/quickshell`, `qs` | 234 MB | KooL's overview only — **not** used by Noctalia 5.x, see below |
| `/usr/local/share/rofi/themes/` | — | bundled themes from the rofi-wayland build |

```sh
sudo rm -f /usr/local/bin/{waybar,rofi,wallust,awww,awww-daemon,nwg-dock-hyprland,nwg-displays,pokemon-colorscripts,quickshell,qs}
sudo rm -rf /usr/local/share/nwg-dock-hyprland /usr/local/share/rofi /usr/local/opt/pokemon-colorscripts
```

Keep `/usr/local/bin/noctalia` and `/usr/local/share/noctalia/` — that is the
new setup.

**`quickshell` and `qs` are safe to remove, despite what you may read
elsewhere.** Noctalia 5.x is a standalone C++ binary built with meson/`just`,
not a Quickshell QML shell, and its plugins target the Luau API. Verified on
this machine: `ldd /usr/local/bin/noctalia` shows no Quickshell linkage and the
binary contains no `qs`/`quickshell` strings. Quickshell was used only by the
KooL dotfiles, for their overview:

```
configs/Startup_Apps.conf:36   exec-once = qs -c overview   # Quickshell Overview
configs/Startup_Apps.conf:62   exec-once = qs
```

Both lines went away with the `.conf` tree. (tux's `CLAUDE.md` calls Noctalia
"a Quickshell-based shell/panel" — that was true of older Noctalia and is wrong
for 5.x. Removing Quickshell does not affect the bar.)

## 3. apt packages

### 3a. Safe — verified to remove nothing else

`apt-get -s remove` on exactly this list removes exactly these 15 packages and
orphans two more (`libgtk4-layer-shell0`, `xcur2png`), which the follow-up
`autoremove` collects.

```sh
sudo apt remove rofi wlogout sway-notification-center cava hyprpaper yad \
  pamixer swappy cliphist hyprpicker hyprsunset hypridle hyprlock \
  nwg-look nwg-displays
sudo apt autoremove
```

Two judgement calls in that list:

- **`cliphist`** — Noctalia has its own clipboard history (`noctalia msg
  launcher clipboard`, bound to Super+V). Confirm that works before removing.
- **`nwg-look` / `nwg-displays`** — GTK theming and monitor layout. Noctalia
  does not replace `nwg-look`. `nwg-displays` should go regardless: it is the
  tool that kept corrupting `monitors.conf`, and the layout is now hand-written
  in `config-hypr/config/monitors.lua`.

### 3b. Do NOT blind-remove — these have dependents

| Package | Taken down with it | Verdict |
|---|---|---|
| **`swaybg`** | **`sway` 1.11-3 and `grimshot`** — verified by simulation | You have a full Sway install. Removing swaybg removes Sway. Leave it. |
| `grim`, `slurp` | ← `grimshot` | Keep. Noctalia's screenshot plugin needs them. |
| `wl-clipboard` | ← `cliphist`, `grimshot`, `swappy` | Keep. |
| `polkit-kde-agent-1` | ← `update-manager` (Recommends) | See §5. |
| `thunar` | ← `thunar-archive-plugin`, `thunar-volman` | Keep — it is `FILE_MANAGER` in `config/defaults.lua`. |

### 3c. Keep — general-purpose, not part of the old shell

`kitty` (the terminal, 125 references in the old config), `qt5ct`/`qt6ct`/
`qt-style-kvantum` (Qt app theming), `brightnessctl`, `playerctl`, `jq`,
`imagemagick`, `ffmpeg`, `btop`, `nvtop`, `fastfetch`, `qalculate-gtk`,
`blueman`, `network-manager-applet`, `xdg-desktop-portal-hyprland`.

**`network-manager-applet` must stay.** It is the only thing on this machine
that can prompt for a VPN password: Noctalia's NM secret agent serves Wi-Fi
(`802-11-wireless-security`, `802-1x`) and `wireguard`, but not the `vpn`
setting type used by the NM openvpn plugin. `config-hypr/config/autostart.lua`
runs it as `nm-applet --indicator`, and its duplicate tray icon is hidden with
`[widget.tray] hidden = [ "nm-applet" ]` in `config-noctalia/config.toml`, so it
costs nothing visually.

It would only become removable if every VPN were given stored credentials
(`password-flags=0`) — see the VPN section in `CLAUDE.md`. The Altibox VPN is
deliberately set to `password-flags=2` (prompt on every attempt) instead.

`blueman` is still a removal candidate — Noctalia's Bluetooth widget covers it.

### 3b. Do NOT blind-remove — these have dependents

| Package | Taken down with it | Verdict |
|---|---|---|
| **`swaybg`** | **`sway` 1.11-3 and `grimshot`** — verified by simulation | You have a full Sway install. Removing swaybg removes Sway. Leave it. |
| `grim`, `slurp` | ← `grimshot` | Keep. Noctalia's screenshot plugin needs them. |
| `wl-clipboard` | ← `cliphist`, `grimshot`, `swappy` | Keep. |
| `polkit-kde-agent-1` | ← `update-manager` (Recommends) | See §5. |
| `thunar` | ← `thunar-archive-plugin`, `thunar-volman` | Keep — it is `FILE_MANAGER` in `config/defaults.lua`. |

### 3c. Keep — general-purpose, not part of the old shell

`kitty` (the terminal, 125 references in the old config), `qt5ct`/`qt6ct`/
`qt-style-kvantum` (Qt app theming), `brightnessctl`, `playerctl`, `jq`,
`imagemagick`, `ffmpeg`, `btop`, `nvtop`, `fastfetch`, `qalculate-gtk`,
`blueman`, `network-manager-applet`, `xdg-desktop-portal-hyprland`.

**`network-manager-applet` can go, with one condition.** Noctalia's network
widget covers Wi-Fi fully (its secret agent serves `802-11-wireless-security`
and `802-1x`) and can list and activate VPNs. What it cannot do is supply
secrets for the `vpn` setting type used by the NM openvpn/openconnect plugins.

So nm-applet is only needed if a VPN requires an interactive credential prompt.
Give each VPN stored, agentless credentials instead — `vpn.user-name` set, and
`password-flags=0` with the password in `vpn.secrets` — and no agent is ever
asked. See the VPN section in `CLAUDE.md` for the exact commands and for the two
distinct error messages involved.

```sh
sudo apt remove network-manager-applet     # only after every VPN connects agentless
```

`blueman` is likewise a candidate — Noctalia's Bluetooth widget covers it.

### 3b. Do NOT blind-remove — these have dependents

| Package | Taken down with it | Verdict |
|---|---|---|
| **`swaybg`** | **`sway` 1.11-3 and `grimshot`** — verified by simulation | You have a full Sway install. Removing swaybg removes Sway. Leave it. |
| `grim`, `slurp` | ← `grimshot` | Keep. Noctalia's screenshot plugin needs them. |
| `wl-clipboard` | ← `cliphist`, `grimshot`, `swappy` | Keep. |
| `polkit-kde-agent-1` | ← `update-manager` (Recommends) | See §5. |
| `thunar` | ← `thunar-archive-plugin`, `thunar-volman` | Keep — it is `FILE_MANAGER` in `config/defaults.lua`. |

### 3c. Keep — general-purpose, not part of the old shell

`kitty` (the terminal, 125 references in the old config), `qt5ct`/`qt6ct`/
`qt-style-kvantum` (Qt app theming), `brightnessctl`, `playerctl`, `jq`,
`imagemagick`, `ffmpeg`, `btop`, `nvtop`, `fastfetch`, `qalculate-gtk`,
`blueman`, `network-manager-applet`, `xdg-desktop-portal-hyprland`.

**`network-manager-applet` must stay — do not remove it.** Confirmed 2026-11-04:
Noctalia's own NetworkManager secret agent only serves
`802-11-wireless-security`, `802-1x` and `wireguard`. It does **not** handle the
`vpn` setting type used by the NetworkManager openvpn/openconnect plugins, so
with Noctalia alone an OpenVPN connection fails with

```
vpn[...]: secrets: failed to request VPN secrets #3: No agents were available for this request.
```

and no password prompt appears at all. `nm-applet --indicator` is started from
`config-hypr/config/autostart.lua` for exactly this reason.

`blueman` is still a candidate for removal later — Noctalia's Bluetooth widget
does cover that.

## 4. Config and state directories

```sh
rm -rf ~/.config/wallust ~/.config/wlogout ~/.config/swaync ~/.config/cava
rm -rf ~/.config/quickshell      # KooL overview residue; Noctalia 5.x does not use it
rm -rf ~/.local/share/rofi/themes
rm  ~/.config/waybar          # a symlink into this repo; config-waybar/ is gone
```

**The trap: `~/.config/rofi` is not just rofi themes.** It holds the wallpaper
state the old setup used — seven `.current_wallpaper*` symlinks, one per
monitor, pointing into `~/Pictures/wallpapers`:

```
.current_wallpaper -> ~/Pictures/wallpapers/a_group_of_wooden_posts_in_water.jpg
.current_wallpaper_DP-8 / _DP-9 / _DP-10 / _DP-12 / _eDP-1 / _focused
```

Do **not** delete that directory until Noctalia is definitively driving the
wallpaper. The images themselves live in `~/Pictures/wallpapers` and are
referenced by `config-noctalia/config.toml` — keep them.

Also still present in the repo working tree, untracked and now unused:

```sh
rm -rf config-hypr/wallpaper_effects config-hypr/wallust config-hypr/.initial_startup_done
rm -rf config-waybar          # only gitignored leftovers remain after the branch switch
```

## 5. Polkit agents — pick one, you have three

Noctalia provides a polkit agent itself (`[shell] polkit_agent = true` in
`config-noctalia/config.toml`), which makes all of the following redundant:

- `polkit-kde-agent-1` 4:6.6.4 — installed; recommended by `update-manager`
- `xfce-polkit` 0.3 — installed, with a generated autostart unit
- a **stale** `polkit-gnome` autostart entry (`app-polkit\x2dgnome…@autostart.service`)
  for a package that is not installed — a leftover `.desktop` file
- `hyprpolkitagent` — **not installed**, despite 29 references in the old config

Verify Noctalia's agent actually prompts (run something needing authentication)
before removing the others, or you will be unable to authenticate at all.

```sh
systemctl --user list-unit-files | grep -i polkit    # see what is still generated
sudo apt remove xfce-polkit
# polkit-kde-agent-1 only after checking you are happy for apt to drop an
# update-manager recommendation
```

## 6. Unrelated residue, safe to do any time

Two duplicate hyprutils runtime libs — the older one is likely orphaned:

```sh
dpkg -l | grep libhyprutils     # 0.11.0-3 and 0.14.2-1ppa1 both present
```

Config-only (`rc` state) packages that can be purged independently of this
migration:

```sh
sudo apt purge gnome-shell-extension-desktop-icons-ng imagemagick-6-common
```

(There are also many `rc`-state old kernels — `linux-image-*-oem`,
`linux-modules-*` — unrelated to this work but worth an `apt autoremove --purge`
at some point.)

---

## Deliberately not removed

- **`hyprland`, `hyprland-data`, `hyprland-guiutils`, `hyprwayland-scanner`,
  `xdg-desktop-portal-hyprland`, `libhypr*`** — the compositor itself.
- **`sway` / `swaybg`** — separate from this stack; see §3b.
- **`config-waybar/` in git history** — the branch switch already removed the
  tracked files. `style/martin.css` and `configs/TOP-martin` were hand-written;
  they remain recoverable from the `lyse-pc` branch if you ever want them.
