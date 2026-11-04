# Cleanup after the move to Lua + Noctalia

What can be removed now that Noctalia replaces waybar, rofi, swaync, swww,
wlogout, wallust, hypridle and hyprlock.

**Nothing in the "remaining" sections has been run.** Every command is listed
for you to execute when you choose. Do it from a working Hyprland + Noctalia
session, not before.

Verified against this machine on **2026-11-04**: Ubuntu 26.04.1 "resolute",
Hyprland 0.56.2, Noctalia 5.2.1.

---

## 0. Already done — don't redo these

Removed via apt (15): `rofi`, `wlogout`, `sway-notification-center`, `cava`,
`hyprpaper`, `yad`, `pamixer`, `swappy`, `cliphist`, `hyprpicker`, `hyprsunset`,
`hypridle`, `hyprlock`, `nwg-look`, `nwg-displays`.

Removed from `/usr/local/bin` (manual builds, ~280 MB): `waybar`, `rofi`,
`wallust`, `awww`, `awww-daemon`, `nwg-dock-hyprland`, the `nwg-displays`
wrapper, `pokemon-colorscripts`, **`quickshell` and `qs`**.

`~/.config/waybar` unlinked. `~/.config/hypr` and `~/.config/noctalia` are now
symlinks into this repo.

> `/usr/local/bin` still holds `core2md`, `dump_syms*`, `minidump*`, `eyaml`,
> `tsc` and friends. Those are **unrelated development tools** — nothing to do
> with this migration. Leave them.

## 1. Sway stack — removable now that Sway is not wanted

`swaybg` could not be removed earlier because `sway` depended on it. With Sway
going too, the whole group drops. Simulated: removes exactly these three, then
`autoremove` collects `libwlroots-0.19`, `swaybg` and `wmenu`.

```sh
sudo apt remove sway grimshot blueman
sudo apt autoremove
```

- `grimshot` — Sway's screenshot helper; Noctalia has its own.
- `blueman` — Noctalia's Bluetooth widget talks to `org.bluez` directly.
  **Test a pair/connect first**, then remove.

## 2. Polkit agents — three installed, none of them needed

Noctalia provides the polkit agent (`[shell] polkit_agent = true`, confirmed
live in `noctalia config export merged`). These are all redundant:

| Package | Decision |
|---|---|
| `policykit-1-gnome` 0.105 | **KEEP** — deliberately, see below |
| `polkit-kde-agent-1` 4:6.6.4 | removable; a Recommends of `update-manager`, so apt will mention that |
| `xfce-polkit` 0.3 | removable; has a generated autostart unit |

```sh
pkexec true          # verify Noctalia's agent prompts BEFORE removing anything
sudo apt remove xfce-polkit polkit-kde-agent-1
```

**Do the `pkexec` check first.** If Noctalia's agent is not working you would be
left unable to authenticate for anything.

### Why `policykit-1-gnome` stays

Kept on purpose, as insurance for falling back to a GNOME/Ubuntu session.
`gdm3`, `gnome-shell` and `ubuntu-desktop-minimal` are all still installed here,
so that fallback is real.

Two things worth knowing about that choice:

- It is almost certainly **not required** by GNOME — GNOME Shell ships its own
  built-in polkit agent, so a GNOME session authenticates fine without this
  package. (Stated from general knowledge: the agent lives in gnome-shell's
  compiled JS resources, and I could not confirm it from the filesystem on this
  box.) `unity-control-center`, which *is* installed, lists it as a dependency
  alternative — that is a more concrete reason to keep it.
- It is **inert under Hyprland**, so it costs nothing here. Its
  `/etc/xdg/autostart` entry only fires via `xdg-desktop-autostart.target`,
  which GNOME starts and this session does not:

  ```
  xdg-desktop-autostart.target   inactive
  app-polkit\x2dgnome-…@autostart.service   inactive
  polkit agent processes running: 0
  ```

  So it cannot race or conflict with Noctalia's polkit agent.

## 3. Leftover files and directories

```sh
sudo rm -rf /usr/local/share/nwg-dock-hyprland /usr/local/opt/pokemon-colorscripts
rm -rf ~/.config/wallust ~/.config/wlogout ~/.config/swaync ~/.config/cava
rm -rf ~/.config/quickshell          # KooL overview residue; Noctalia 5.x never used it
rm -rf ~/.local/share/rofi ~/.cache/wallust
rm -rf ~/.config/rofi                # see note below
```

`~/.config/rofi` **was** unsafe to delete while the old setup ran, because it
doubled as the wallpaper state store — seven `.current_wallpaper*` symlinks, one
per monitor. That no longer applies: Noctalia owns the wallpaper now
(`[wallpaper.*]` in `config-noctalia/config.toml`) and nothing in the new config
reads those links. The images themselves live in `~/Pictures/wallpapers` and
must stay.

`~/.config/alacritty` is a real directory and Alacritty is not installed. Either
install it, or link it (`./link-config.sh`) so `config-alacritty/` is used, or
remove the directory — but it is not costing anything.

## 4. Masked units and purgeable residue

`hypridle.service` and `hyprpaper.service` are still masked from the old setup.
Their packages are gone, so the masks are now inert; drop them if you want a
clean `systemctl --user list-unit-files`:

```sh
systemctl --user unmask hypridle.service hyprpaper.service
```

A `waybar.service` unit file also lingers (`disabled`) with no waybar installed.

Masked on 2026-11-04 as part of this cleanup:

| Unit | Why |
|---|---|
| `foot-server.service` + `.socket` | `TERMINAL` is kitty; this preloads a terminal you do not launch. **Masked, not disabled** — `systemctl --user disable` reported it is enabled in *global* scope and would come back at next login. It is also socket-activated, so the `.socket` has to be masked too. **Superseded by removing the `foot` package outright — see below.** |
| `spice-vdagent.service` | SPICE guest agent; `systemd-detect-virt` reports `none`, so it has no purpose on bare metal. |
| `pulseaudio.service` | superseded by `pipewire-pulse.service`, which is active and owns `/run/user/1001/pulse/native`. |

**Deliberately NOT masked**, because they are wanted by the fallback sessions
(`ubuntu.desktop`, `unity.desktop`, `cinnamon*.desktop` are all installed):

- `org.freedesktop.IBus.session.GNOME.service` — `WantedBy=gnome-session.target`;
  masking it breaks input methods in a GNOME session.
- `unity7.service`, `appmenu-gtk-module.service` — Unity is installed and has an
  xsession entry.
- `obex.service` — Bluetooth file transfer, used by any session.

All four are already *inactive* under Hyprland, so they cost nothing as they are.

### Removing `foot` itself

The masks above only stop the preload server. To drop the terminal as well:

```sh
sudo apt remove foot
systemctl --user unmask foot-server.service foot-server.socket   # masks are dangling once the unit files are gone
```

`foot` has no installed reverse-dependencies, so this removes only `foot` plus
`libfcft4t64`. Note that `ncurses-term` keeps providing the `foot` terminfo
entry, which is what you want if you ever SSH *into* this box from a foot
terminal elsewhere.

> **Watch the `autoremove` prompt.** There are already **28 orphaned
> KDE Frameworks / Kirigami packages** queued from earlier removals
> (`libkf6*`, `libkirigami*`), unrelated to foot. `sudo apt autoremove` will
> sweep those up at the same time. That is fine — just do not be alarmed that
> removing a terminal appears to uninstall half of KDE.

Config-only (`rc` state) packages — safe to purge any time:

```sh
sudo apt purge hypridle hyprlock hyprpaper hyprsunset sway-notification-center \
  wlogout gnome-shell-extension-desktop-icons-ng imagemagick-6-common
```

There are also many `rc` old kernels (`linux-image-*-oem`, `linux-modules-*`),
unrelated to this work — `sudo apt autoremove --purge` when convenient.

## 5. Optional — freed up once `grimshot` goes

`grimshot` is the **only** remaining dependent of `grim`, `slurp` and
`wl-clipboard`. Noctalia calls none of them — verified: the binary invokes only
`xdg-open`, and does screenshots, clipboard, volume and brightness natively via
Wayland/PipeWire.

Even so, I would keep them:

- `wl-clipboard` — `wl-copy`/`wl-paste` are broadly useful in terminal work.
- `grim` / `slurp` — the `noctalia/screen_recorder` plugin is not installed yet,
  so its dependencies are unverified.

## 6. Keep — do not remove

| Package | Why |
|---|---|
| **`network-manager-applet`** | **The VPN secret agent.** Noctalia's agent serves only `802-11-wireless-security`, `802-1x` and `wireguard` — not the `vpn` setting type. Without it, VPN activation fails with "No agents were available" and no prompt appears. Started from `config/autostart.lua`; see `CLAUDE.md`. |
| `nm-connection-editor`, `network-manager-gnome` | editing VPN/network profiles |
| `hyprland`, `hyprland-data`, `libhypr*`, `xdg-desktop-portal-hyprland` | the compositor |
| `kitty` | `TERMINAL` in `config/defaults.lua` |
| `thunar` | `FILE_MANAGER` in `config/defaults.lua` |
| `qt5ct`, `qt6ct`, `qt-style-kvantum` | Qt application theming |
| `brightnessctl`, `playerctl`, `pavucontrol` | general-purpose; Noctalia does not need them but they are harmless |
| `fastfetch`, `btop`, `nvtop`, `jq`, `imagemagick`, `ffmpeg` | general tools |

`libgtk-layer-shell-dev` is only needed to *build* waybar/wlogout and can go;
the runtime `libgtk-layer-shell0` is harmless either way.

---

## Recoverable, not deleted

The old KooL `.conf` tree, all ~150 shell scripts, `config-waybar/` (including
the hand-written `style/martin.css` and `configs/TOP-martin`), and the
minimal/Swiss `hyprlock.conf` all remain on the **`lyse-pc` branch**.
`git show lyse-pc:<path>` retrieves any of them.
