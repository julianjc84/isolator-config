#!/bin/bash
# ============================================================================
# DE Isolator - Seed Script (Shared Isolation Mode)
# ============================================================================
#
# What does this do?
#   Copies your current dconf/ database into the per-DE overrides directory
#   (~/.config-de-overrides/<de>/dconf/). This is the only directory that
#   genuinely conflicts between DEs — everything else is safely shared.
#
# When to run?
#   Run this ONCE while logged into the DE you want to save.
#   For example: log into GNOME, run this script, and your GNOME dconf
#   settings are saved.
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

detect_current_de() {
    local de="${XDG_CURRENT_DESKTOP:-}"
    de=$(echo "$de" | cut -d':' -f1 | cut -d';' -f1)
    echo "$de"
}

get_installed_des() {
    local des=()
    for dir in "$SESSIONS_DIR" "$XSESSIONS_DIR"; do
        [ -d "$dir" ] || continue
        for session in "$dir"/*.desktop; do
            [ -f "$session" ] || continue
            grep -q "X-DE-Isolator=true" "$session" 2>/dev/null && continue
            local dn=$(grep "^DesktopNames=" "$session" | head -1 | sed 's/^DesktopNames=//')
            dn=$(echo "$dn" | cut -d':' -f1 | cut -d';' -f1)
            [ -n "$dn" ] && des+=("$dn")
        done
    done
    printf '%s\n' "${des[@]}" | sort -u
}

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

sanitize() {
    echo "$1" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9-'
}

# ============================================================================
# Main
# ============================================================================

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
OVERRIDES_DIR="$HOME/.config-de-overrides/$CURRENT_LOWER"

echo ""
echo "  ┌──────────────────────────────────────────────────────────────┐"
echo "  │         DE Isolator — Settings Seed (Shared Mode)            │"
echo "  │                                                              │"
echo "  │  This tool saves your current dconf database so it works     │"
echo "  │  correctly with isolated sessions at the login screen.       │"
echo "  │                                                              │"
echo "  │  Only dconf/ is isolated — everything else stays shared.     │"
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
    target="$HOME/.config-de-overrides/$de_lower"
    info=$(get_de_info "$de")
    friendly=$(echo "$info" | cut -d'|' -f1)
    desc=$(echo "$info" | cut -d'|' -f2)
    version=$(get_de_version "$de")

    if [ -f "$target/.de-isolator-initialized" ]; then
        status="✓ Seeded"
    else
        status="○ Not seeded"
    fi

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
    echo "      Overrides folder: ~/.config-de-overrides/$de_lower/"
    echo "      Status: $status"
    echo ""
done <<< "$INSTALLED_DES"

echo "  ──────────────────────────────────────────────────────────────"
echo ""

# Check if already seeded
if [ -f "$OVERRIDES_DIR/.de-isolator-initialized" ]; then
    echo "  $CURRENT_FRIENDLY is already seeded!"
    echo ""
    echo "  Your dconf settings are saved at: $OVERRIDES_DIR/dconf/"
    echo "  Seeding can only be done once to protect your settings."
    echo ""
    echo "  To force a re-seed (this will overwrite saved settings):"
    echo "    rm $OVERRIDES_DIR/.de-isolator-initialized"
    echo "    Then run this script again."
    echo ""
    exit 0
fi

echo "  What happens next:"
echo "    1. Your dconf/ database will be copied from ~/.config/dconf/"
echo "       into ~/.config-de-overrides/$CURRENT_LOWER/dconf/"
echo "    2. When you pick '$CURRENT_FRIENDLY (Isolated)' at the login"
echo "       screen, dconf/ will be swapped via symlink"
echo "    3. All other configs remain shared between DEs"
echo ""

# Show what will be copied
if [ -d "$HOME/.config/dconf" ]; then
    dconf_size=$(du -sh "$HOME/.config/dconf" 2>/dev/null | cut -f1)
    echo "  Found: ~/.config/dconf/ ($dconf_size)"
else
    echo "  Note: ~/.config/dconf/ not found — will start with empty dconf"
fi
echo ""

read -p "  Save $CURRENT_FRIENDLY dconf settings now? (y/N) " confirm

if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
    echo ""
    echo "  Cancelled. No changes were made."
    echo ""
    exit 0
fi

echo ""
echo "  Copying dconf settings..."
mkdir -p "$OVERRIDES_DIR"

if [ -d "$HOME/.config/dconf" ]; then
    cp -rn "$HOME/.config/dconf" "$OVERRIDES_DIR/" 2>/dev/null
    echo "    Copied: dconf/"
else
    mkdir -p "$OVERRIDES_DIR/dconf"
    echo "    Created: empty dconf/"
fi

touch "$OVERRIDES_DIR/.de-isolator-initialized"

echo ""
echo "  ✓ Done! $CURRENT_FRIENDLY dconf settings saved to:"
echo "    $OVERRIDES_DIR/dconf/"
echo ""
echo "  Next steps:"
echo "    • Log out and select '$CURRENT_FRIENDLY (Isolated)' at the login screen"
echo "    • Your DE settings (wallpaper, keybindings, theme) will be there"
echo "    • App configs (browsers, email, etc.) remain shared — no duplication"
echo ""
echo "  Note: GTK2 themes (~/.gtkrc-2.0), icon overrides (~/.icons), and"
echo "  theme overrides (~/.themes) are shared between DEs in this mode."
echo "  Use full-isolation mode if these cause conflicts."
echo ""
