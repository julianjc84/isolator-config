#!/bin/bash
# DE Config Isolator - Session Wrapper
# Detects the DE dynamically and isolates its config directories
# Called as: de-isolator.sh <de-name> <original session command...>
#
# The DE name is passed as the first argument by the generated .desktop file
# so there is zero hardcoding — the generator reads it from DesktopNames=

DE="$1"
shift

# Sanitize: lowercase, take first name if multiple (e.g. "Budgie:GNOME" → "budgie")
DE=$(echo "$DE" | tr '[:upper:]' '[:lower:]' | cut -d':' -f1 | tr -cd 'a-z0-9-')

# Safety fallback
if [ -z "$DE" ]; then
    DE="unknown"
fi

ISOLATED_CONFIG="$HOME/.config-$DE"
ISOLATED_LOCAL="$HOME/.local-$DE"
ISOLATED_CACHE="$HOME/.cache-$DE"

# Create isolated dirs
mkdir -p "$ISOLATED_CONFIG" "$ISOLATED_LOCAL/share" "$ISOLATED_LOCAL/state" "$ISOLATED_CACHE"

# First run: just mark as initialized, create basic defaults
# Use seed.sh to manually seed from an existing DE profile
if [ ! -f "$ISOLATED_CONFIG/.de-isolator-initialized" ]; then
    # Only copy essentials so the DE can start
    for item in user-dirs.dirs user-dirs.locale fontconfig; do
        src="$HOME/.config/$item"
        [ -e "$src" ] && cp -rn "$src" "$ISOLATED_CONFIG/" 2>/dev/null
    done
    touch "$ISOLATED_CONFIG/.de-isolator-initialized"
fi

# Set XDG directories (apps respecting XDG spec will use these)
export XDG_CONFIG_HOME="$ISOLATED_CONFIG"
export XDG_DATA_HOME="$ISOLATED_LOCAL/share"
export XDG_STATE_HOME="$ISOLATED_LOCAL/state"
export XDG_CACHE_HOME="$ISOLATED_CACHE"

# ---------------------------------------------------------------------------
# Hardcoded path handling
# Some apps/configs ignore XDG vars and use fixed paths in ~/
# We handle these with per-DE copies using symlinks
# ---------------------------------------------------------------------------

ISOLATOR_STATE="$HOME/.de-isolator-state"
mkdir -p "$ISOLATOR_STATE"

# Paths that are hardcoded by various apps but should be per-DE
# Files (created empty with touch if missing)
HARDCODED_FILES=(
    ".gtkrc-2.0"           # GTK2 theme config
    ".Xresources"          # X11 display settings
    ".xprofile"            # X11 session profile
)
# Directories (created with mkdir if missing)
HARDCODED_DIRS=(
    ".icons"               # Icon theme overrides
    ".themes"              # GTK theme overrides
)

swap_hardcoded() {
    local name="$1"
    local is_dir="$2"
    local target="$HOME/$name"
    local de_version="$ISOLATOR_STATE/${DE}--${name//\//__}"

    # First run: if real file exists and no DE copy yet, copy it as seed
    if [ -e "$target" ] && [ ! -L "$target" ] && [ ! -e "$de_version" ]; then
        cp -a "$target" "$de_version"
    fi

    # Create empty DE version if nothing exists
    if [ ! -e "$de_version" ]; then
        if [ "$is_dir" = "1" ]; then
            mkdir -p "$de_version"
        else
            touch "$de_version"
        fi
    fi

    # Back up the current real file/dir (if not already a symlink)
    # Always update the backup so changes from non-isolated sessions are preserved
    if [ -e "$target" ] && [ ! -L "$target" ]; then
        local backup="$ISOLATOR_STATE/original--${name//\//__}"
        rm -rf "$backup"
        mv "$target" "$backup"
    fi

    # Remove existing symlink or file/dir, then link to DE-specific version
    rm -rf "$target" 2>/dev/null
    ln -sf "$de_version" "$target"
}

for path in "${HARDCODED_FILES[@]}"; do
    swap_hardcoded "$path" 0
done
for path in "${HARDCODED_DIRS[@]}"; do
    swap_hardcoded "$path" 1
done

# Log for debugging (via journal so it doesn't grow unbounded)
echo "[de-isolator] $DE → config:$ISOLATED_CONFIG" | systemd-cat -t de-isolator -p info 2>/dev/null

exec "$@"
