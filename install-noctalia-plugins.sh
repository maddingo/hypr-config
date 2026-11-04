#!/usr/bin/env bash
# Install and enable the Noctalia plugins this config expects.
#
# The plugin list is read from config-noctalia/config.toml ([plugins] enabled)
# so there is exactly one place to edit when it changes.
#
# Plugins are managed by the RUNNING shell -- `noctalia plugins` is author-side
# linting only, and everything real goes through `noctalia msg plugins`, which
# talks to the live instance over IPC. So this must run from inside a Hyprland
# session with Noctalia up, not from a TTY.
#
# Safe to re-run: enabling an already-enabled plugin is a no-op.

set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${NOCTALIA_CONFIG:-$SCRIPT_DIR/config-noctalia/config.toml}"

die() { printf '\033[31merror:\033[0m %s\n' "$*" >&2; exit 1; }
info() { printf '\033[36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33mwarn:\033[0m %s\n' "$*" >&2; }

command -v noctalia >/dev/null 2>&1 || die "noctalia is not on PATH"
[ -r "$CONFIG" ] || die "cannot read $CONFIG"

if ! noctalia msg status >/dev/null 2>&1; then
    die "noctalia is not running.
Plugin management goes through the live instance, so start a Hyprland session
(Noctalia is launched from config-hypr/config/autostart.lua) and re-run this
from a terminal inside it."
fi

# Pull the quoted entries out of the `enabled = [ ... ]` array in [plugins].
# Deliberately not a TOML parser: the block is a fixed shape we control.
mapfile -t PLUGINS < <(
    awk '
        /^\[plugins\]/      { in_section = 1; next }
        /^\[/               { in_section = 0 }
        in_section && /enabled[[:space:]]*=/ { in_array = 1 }
        in_array {
            while (match($0, /"[^"]+"/)) {
                print substr($0, RSTART + 1, RLENGTH - 2)
                $0 = substr($0, RSTART + RLENGTH)
            }
            if (/\]/) in_array = 0
        }
    ' "$CONFIG"
)

[ "${#PLUGINS[@]}" -gt 0 ] || die "no plugins listed under [plugins] enabled in $CONFIG"

info "Plugins required by $CONFIG:"
printf '      %s\n' "${PLUGINS[@]}"

# Refresh every configured source so newly-added plugins are actually fetchable.
# `source list` prints one source per line; take the first field as its name.
info "Refreshing plugin sources"
mapfile -t SOURCES < <(noctalia msg plugins source list 2>/dev/null | awk 'NF && $1 !~ /^-/ {print $1}')
if [ "${#SOURCES[@]}" -eq 0 ]; then
    warn "no plugin sources configured; add one with:
      noctalia msg plugins source add <name> <git-url>"
else
    for src in "${SOURCES[@]}"; do
        printf '      %-24s' "$src"
        if noctalia msg plugins update "$src" >/dev/null 2>&1; then
            printf 'ok\n'
        else
            printf 'FAILED\n'
        fi
    done
fi

info "Enabling plugins"
failed=()
for p in "${PLUGINS[@]}"; do
    printf '      %-36s' "$p"
    if out=$(noctalia msg plugins enable "$p" 2>&1); then
        printf 'ok\n'
    else
        printf 'FAILED\n'
        [ -n "$out" ] && printf '        %s\n' "$out"
        failed+=("$p")
    fi
done

echo
info "Installed plugins:"
noctalia msg plugins list 2>/dev/null | sed 's/^/      /'

if [ "${#failed[@]}" -gt 0 ]; then
    echo
    warn "could not enable: ${failed[*]}
If a plugin is missing from its source, its widget will show as an
'unrecognized widget type' warning from 'noctalia config validate'. Either add
the source that provides it, or remove its [widget.*] block from $CONFIG."
    exit 1
fi

info "All plugins enabled."
