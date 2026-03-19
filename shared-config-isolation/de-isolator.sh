#!/bin/bash
# DE Config Isolator - Shared Isolation Mode
# Keeps ~/.config/ as default (apps use it normally)
# Only isolates dconf/ — the one directory where multiple DEs write
# conflicting settings into the same database
#
# Called as: de-isolator.sh <de-name> <original session command...>

DE="$1"
shift

# Sanitize: lowercase, take first name if multiple (e.g. "Budgie:GNOME" → "budgie")
DE=$(echo "$DE" | tr '[:upper:]' '[:lower:]' | cut -d':' -f1 | tr -cd 'a-z0-9-')

if [ -z "$DE" ]; then
    DE="unknown"
fi

OVERRIDES_DIR="$HOME/.config-de-overrides/$DE"

mkdir -p "$OVERRIDES_DIR"

# ---------------------------------------------------------------------------
# Swap dconf/ in ~/.config/ to the per-DE override version
# ---------------------------------------------------------------------------
swap_dconf() {
    local config_path="$HOME/.config/dconf"
    local override_path="$OVERRIDES_DIR/dconf"

    # First run: if real dconf dir exists and no override yet, copy it as seed
    if [ -d "$config_path" ] && [ ! -L "$config_path" ] && [ ! -e "$override_path" ]; then
        cp -a "$config_path" "$override_path"
    fi

    # Create empty override if nothing exists
    if [ ! -e "$override_path" ]; then
        mkdir -p "$override_path"
    fi

    # Back up real dir if it's not already a symlink
    # Always update the backup so changes from non-isolated sessions are preserved
    if [ -d "$config_path" ] && [ ! -L "$config_path" ]; then
        local backup="$HOME/.config-de-overrides/dconf-original"
        rm -rf "$backup"
        mv "$config_path" "$backup"
    fi

    # Remove existing symlink or leftover, then link to override
    rm -f "$config_path" 2>/dev/null
    ln -sf "$override_path" "$config_path"
}

swap_dconf

# Log for debugging (via journal so it doesn't grow unbounded)
echo "[de-isolator:shared] $DE → overrides:$OVERRIDES_DIR" | systemd-cat -t de-isolator -p info 2>/dev/null

exec "$@"
