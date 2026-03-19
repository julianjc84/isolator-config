#!/bin/bash
# Install DE Isolator (shared-isolation mode) system-wide
set -e

echo "Installing DE Isolator (shared-isolation mode)..."

# Install the session wrapper
install -m755 "$(dirname "$0")/de-isolator.sh" /usr/local/bin/de-isolator

# Install the session generator
install -m755 "$(dirname "$0")/generate-isolated-sessions.sh" /usr/local/bin/de-isolator-generate

# Install the pacman hook
install -Dm644 "$(dirname "$0")/de-isolator.hook" /etc/pacman.d/hooks/de-isolator.hook

# Run the generator now to create sessions for currently installed DEs
/usr/local/bin/de-isolator-generate

echo ""
echo "Installed (shared-isolation mode):"
echo "  /usr/local/bin/de-isolator              — session wrapper (selective symlink swapping)"
echo "  /usr/local/bin/de-isolator-generate      — session file generator"
echo "  /etc/pacman.d/hooks/de-isolator.hook     — auto-runs on DE install/update"
echo ""
echo "At GDM login, select the '(Shared Isolated)' sessions."
echo "DE-specific configs go to ~/.config-de-overrides/<de>/"
echo "Everything else stays shared in ~/.config/"
