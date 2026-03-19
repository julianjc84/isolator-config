#!/bin/bash
# ============================================================================
# DE Isolator - Seed Script
# ============================================================================
#
# What does this do?
#   When you use DE Isolator, each Desktop Environment (DE) gets its own
#   settings folder. This script copies your CURRENT settings into the
#   correct folder so you don't lose your setup.
#
# When to run?
#   Run this ONCE while logged into the DE you want to save.
#   For example: log into GNOME, run this script, and your GNOME settings
#   are saved. When you later pick "GNOME (Isolated)" at the login screen,
#   everything looks exactly as you left it.
#
# Can I run it again?
#   No — it only runs once per DE to prevent accidentally overwriting
#   your settings. If you really need to re-seed, the script tells you how.
#
# ============================================================================

SESSIONS_DIR="/usr/share/wayland-sessions"
XSESSIONS_DIR="/usr/share/xsessions"

# Friendly names and descriptions for known Desktop Environments
get_de_info() {
    case "$1" in
        GNOME)        echo "GNOME|A modern, clean desktop (used by Ubuntu, Fedora)" ;;
        KDE)          echo "KDE Plasma|A feature-rich, customizable desktop (Windows-like)" ;;
        X-Cinnamon)   echo "Cinnamon|Traditional desktop from Linux Mint (Windows-like)" ;;
        XFCE)         echo "XFCE|A lightweight, fast desktop" ;;
        Budgie)       echo "Budgie|A simple, elegant desktop (from Solus)" ;;
        MATE)         echo "MATE|A classic GNOME 2 desktop" ;;
        LXQt)         echo "LXQt|An ultra-lightweight Qt desktop" ;;
        Hyprland)     echo "Hyprland|A tiling Wayland compositor (keyboard-driven)" ;;
        sway)         echo "Sway|An i3-compatible tiling Wayland compositor" ;;
        labwc)        echo "LabWC|A lightweight Wayland compositor (Openbox-like)" ;;
        Deepin)       echo "Deepin|A beautiful desktop from Deepin Linux" ;;
        Enlightenment) echo "Enlightenment|A unique, highly animated desktop" ;;
        COSMIC)       echo "COSMIC|A modern desktop from System76 (Pop!_OS)" ;;
        *)            echo "$1|Desktop Environment" ;;
    esac
}

# Detect what Desktop Environment is currently running
detect_current_de() {
    local de="${XDG_CURRENT_DESKTOP:-}"
    # Some DEs report multiple names (e.g. "Budgie:GNOME")
    # We take the first one as it's the primary DE
    de=$(echo "$de" | cut -d':' -f1 | cut -d';' -f1)
    echo "$de"
}

# Get installed DEs by reading session files
get_installed_des() {
    local des=()
    for dir in "$SESSIONS_DIR" "$XSESSIONS_DIR"; do
        [ -d "$dir" ] || continue
        for session in "$dir"/*.desktop; do
            [ -f "$session" ] || continue
            # Skip our generated isolated files
            grep -q "X-DE-Isolator=true" "$session" 2>/dev/null && continue
            # Read the DesktopNames field — this identifies which DE the session belongs to
            local dn=$(grep "^DesktopNames=" "$session" | head -1 | sed 's/^DesktopNames=//')
            # Take only the primary name (before : or ;)
            dn=$(echo "$dn" | cut -d':' -f1 | cut -d';' -f1)
            [ -n "$dn" ] && des+=("$dn")
        done
    done
    # Remove duplicates
    printf '%s\n' "${des[@]}" | sort -u
}

# Get the version of a DE (if available)
get_de_version() {
    case "$1" in
        GNOME)        gnome-shell --version 2>/dev/null | awk '{print $NF}' ;;
        KDE)          plasmashell --version 2>/dev/null | awk '{print $NF}' ;;
        X-Cinnamon)   cinnamon --version 2>/dev/null | awk '{print $NF}' ;;
        XFCE)         xfce4-session --version 2>/dev/null | head -1 | awk '{print $NF}' ;;
        Budgie)       budgie-desktop --version 2>/dev/null | awk '{print $NF}' ;;
        MATE)         mate-session --version 2>/dev/null | awk '{print $NF}' ;;
        labwc)        labwc --version 2>/dev/null | awk '{print $NF}' ;;
        *)            echo "" ;;
    esac
}

# Convert DE name to a safe directory name (e.g. "X-Cinnamon" → "x-cinnamon")
sanitize() {
    echo "$1" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9-'
}

# ============================================================================
# Main
# ============================================================================

mkdir -p "$HOME/.de-isolator-state"

CURRENT_DE=$(detect_current_de)

if [ -z "$CURRENT_DE" ]; then
    echo ""
    echo "  ERROR: Could not detect which Desktop Environment you are using."
    echo ""
    echo "  This script needs to be run from within a graphical desktop session."
    echo "  If you are in a TTY (text terminal), log into a desktop first."
    echo ""
    exit 1
fi

CURRENT_INFO=$(get_de_info "$CURRENT_DE")
CURRENT_FRIENDLY=$(echo "$CURRENT_INFO" | cut -d'|' -f1)
CURRENT_DESC=$(echo "$CURRENT_INFO" | cut -d'|' -f2)
CURRENT_VERSION=$(get_de_version "$CURRENT_DE")
CURRENT_LOWER=$(sanitize "$CURRENT_DE")
CURRENT_TARGET="$HOME/.config-$CURRENT_LOWER"

echo ""
echo "  ┌──────────────────────────────────────────────────────────────┐"
echo "  │              DE Isolator — Settings Seed Tool                │"
echo "  │                                                              │"
echo "  │  This tool saves your current desktop settings so they       │"
echo "  │  work correctly with isolated sessions at the login screen.  │"
echo "  └──────────────────────────────────────────────────────────────┘"
echo ""
echo "  You are currently logged into:"
if [ -n "$CURRENT_VERSION" ]; then
    echo "    → $CURRENT_FRIENDLY $CURRENT_VERSION"
else
    echo "    → $CURRENT_FRIENDLY"
fi
echo "      $CURRENT_DESC"
echo ""
echo "  ──────────────────────────────────────────────────────────────"
echo "  Installed Desktop Environments:"
echo "  ──────────────────────────────────────────────────────────────"
echo ""

INSTALLED_DES=$(get_installed_des)
while IFS= read -r de; do
    [ -z "$de" ] && continue
    de_lower=$(sanitize "$de")
    target="$HOME/.config-$de_lower"
    info=$(get_de_info "$de")
    friendly=$(echo "$info" | cut -d'|' -f1)
    desc=$(echo "$info" | cut -d'|' -f2)
    version=$(get_de_version "$de")

    # Status indicator
    if [ -f "$target/.de-isolator-initialized" ]; then
        status="✓ Seeded"
    else
        status="○ Not seeded"
    fi

    # Highlight current DE
    if [ "$de" = "$CURRENT_DE" ]; then
        marker=" ← you are here"
    else
        marker=""
    fi

    if [ -n "$version" ]; then
        echo "    $friendly $version$marker"
    else
        echo "    $friendly$marker"
    fi
    echo "      $desc"
    echo "      Settings folder: ~/.config-$de_lower/"
    echo "      Status: $status"
    echo ""
done <<< "$INSTALLED_DES"

echo "  ──────────────────────────────────────────────────────────────"
echo ""

# Check if already seeded
if [ -f "$CURRENT_TARGET/.de-isolator-initialized" ]; then
    echo "  $CURRENT_FRIENDLY is already seeded!"
    echo ""
    echo "  Your settings are saved at: $CURRENT_TARGET/"
    echo "  Seeding can only be done once to protect your settings."
    echo ""
    echo "  To force a re-seed (this will overwrite saved settings):"
    echo "    rm $CURRENT_TARGET/.de-isolator-initialized"
    echo "    Then run this script again."
    echo ""
    exit 0
fi

echo "  What happens next:"
echo "    1. Your current settings from ~/.config/ will be copied"
echo "       into ~/.config-$CURRENT_LOWER/"
echo "    2. When you pick '$CURRENT_FRIENDLY (Isolated)' at the login"
echo "       screen, it will use these saved settings"
echo "    3. Other Desktop Environments will start fresh with their"
echo "       own clean settings (no mixing between DEs)"
echo ""
read -p "  Save $CURRENT_FRIENDLY settings now? (y/N) " confirm

if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
    echo ""
    echo "  Cancelled. No changes were made."
    echo ""
    exit 0
fi

echo ""
echo "  Copying settings..."
mkdir -p "$CURRENT_TARGET"
cp -a "$HOME/.config/." "$CURRENT_TARGET/" 2>/dev/null

# Clean up runtime files that shouldn't be copied
find "$CURRENT_TARGET" \( \
    -name '*.lock' -o \
    -name '*.socket' -o \
    -name '.org.chromium.*' \
    \) -delete 2>/dev/null
rm -rf "$CURRENT_TARGET/pulse/native" \
    "$CURRENT_TARGET/pipewire/native" \
    "$CURRENT_TARGET/dbus-1" \
    "$CURRENT_TARGET/at-spi2" \
    2>/dev/null
find "$CURRENT_TARGET" -maxdepth 1 \( -name 'gvfs-*' -o -name 'ipc-*' \) -exec rm -rf {} + 2>/dev/null

touch "$CURRENT_TARGET/.de-isolator-initialized"

echo ""
echo "  ✓ Done! $CURRENT_FRIENDLY settings saved to:"
echo "    $CURRENT_TARGET/"
echo ""
echo "  Next steps:"
echo "    • Log out and select '$CURRENT_FRIENDLY (Isolated)' at the login screen"
echo "    • Your settings (wallpaper, keybindings, theme) will be there"
echo "    • Try other DEs — they each get their own separate settings"
echo ""
