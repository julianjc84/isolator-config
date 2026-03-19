#!/bin/bash
# Scans all session .desktop files and generates isolated wrapper versions
# Runs automatically via pacman hook when DEs are installed/updated

WRAPPER="/usr/local/bin/de-isolator"
WAYLAND_DIR="/usr/share/wayland-sessions"
X11_DIR="/usr/share/xsessions"
MARKER="X-DE-Isolator=true"

# Normalize variant names to canonical DE name
# e.g. "cinnamon2d" → "cinnamon", "gnome-classic" → "gnome"
normalize_de() {
    case "$1" in
        cinnamon2d|cinnamon-wayland)  echo "cinnamon" ;;
        gnome-classic|gnome-wayland)  echo "gnome" ;;
        plasma-wayland|plasma-x11)    echo "kde" ;;
        *)                            echo "$1" ;;
    esac
}

# Track which DEs already have an isolated session (global across all directories)
declare -A SEEN_DES

generate_wrapper() {
    local src_dir="$1"

    [ -d "$src_dir" ] || return

    for session in "$src_dir"/*.desktop; do
        [ -f "$session" ] || continue
        filename=$(basename "$session")

        # Skip files we already generated
        grep -q "$MARKER" "$session" 2>/dev/null && continue

        # Read original Exec line
        exec_line=$(grep "^Exec=" "$session" | head -1 | sed 's/^Exec=//')
        [ -z "$exec_line" ] && continue

        # Read original Name (first Name= line without locale)
        name=$(grep "^Name=" "$session" | head -1 | sed 's/^Name=//')

        # Get DE identity from DesktopNames field — this is the key
        # e.g. "GNOME", "KDE", "X-Cinnamon", "XFCE", "Budgie:GNOME", "labwc;wlroots"
        # Take only the primary name (first entry before : or ;)
        de_name=$(grep "^DesktopNames=" "$session" | head -1 | sed 's/^DesktopNames=//' | cut -d':' -f1 | cut -d';' -f1)

        # Fallback: derive from filename if no DesktopNames
        if [ -z "$de_name" ]; then
            de_name=$(echo "$filename" | sed 's/\.desktop$//' | sed 's/-wayland//')
        fi

        # Normalize variants to canonical name
        de_name=$(normalize_de "$de_name")

        # Remove duplicate — another session for this DE already generated an isolated file
        if [ -n "${SEEN_DES[$de_name]}" ]; then
            rm -f "$src_dir/isolated-${filename}"
            echo "  Removed duplicate: isolated-${filename} (already have isolated session for ${de_name})"
            continue
        fi
        SEEN_DES[$de_name]=1

        # Read optional fields
        tryexec=$(grep "^TryExec=" "$session" | head -1)
        desktopnames_line=$(grep "^DesktopNames=" "$session" | head -1)
        registers=$(grep "^X-GDM-SessionRegisters=" "$session" | head -1)
        headless=$(grep "^X-GDM-CanRunHeadless=" "$session" | head -1)

        # If source has no DesktopNames, infer one from the DE name
        if [ -z "$desktopnames_line" ]; then
            desktopnames_line="DesktopNames=${de_name}"
        fi

        # Lowercase DE name for directory paths
        de_lower=$(echo "$de_name" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9-')

        # Generate isolated version
        # Pass de_name as first arg to wrapper — wrapper uses it for directory naming
        isolated_file="$src_dir/isolated-${filename}"

        {
            echo "[Desktop Entry]"
            echo "Name=${name} (Shared Isolated)"
            echo "Comment=Isolated config session — DE-specific settings in ~/.config-de-overrides/${de_lower}/"
            echo "Exec=${WRAPPER} ${de_name} ${exec_line}"
            [ -n "$tryexec" ] && echo "$tryexec"
            echo "Type=Application"
            echo "$desktopnames_line"
            [ -n "$registers" ] && echo "$registers"
            [ -n "$headless" ] && echo "$headless"
            echo "$MARKER"
        } > "$isolated_file"

        echo "  Generated: isolated-${filename} (DE: ${de_name})"
    done

    # Clean up orphaned isolated files (original was removed)
    for isolated in "$src_dir"/isolated-*.desktop; do
        [ -f "$isolated" ] || continue
        original="$src_dir/$(basename "$isolated" | sed 's/^isolated-//')"
        if [ ! -f "$original" ]; then
            rm "$isolated"
            echo "  Removed orphan: $(basename "$isolated")"
        fi
    done
}

echo "DE Isolator: Generating isolated session files..."
generate_wrapper "$WAYLAND_DIR"
generate_wrapper "$X11_DIR"
echo "DE Isolator: Done."
