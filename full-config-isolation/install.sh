#!/bin/bash
# Install DE Isolator system-wide
set -e

echo "Installing DE Isolator..."

# Install the session wrapper
install -m755 "$(dirname "$0")/de-isolator.sh" /usr/local/bin/de-isolator

# Install the session generator
install -m755 "$(dirname "$0")/generate-isolated-sessions.sh" /usr/local/bin/de-isolator-generate

# Install the pacman hook
install -Dm644 "$(dirname "$0")/de-isolator.hook" /etc/pacman.d/hooks/de-isolator.hook

# Run the generator now to create sessions for currently installed DEs
/usr/local/bin/de-isolator-generate

echo ""
echo "Installed:"
echo "  /usr/local/bin/de-isolator              — session wrapper"
echo "  /usr/local/bin/de-isolator-generate      — session file generator"
echo "  /etc/pacman.d/hooks/de-isolator.hook     — auto-runs on DE install/update"
echo ""
echo "At GDM login, select the '(Full Isolated)' sessions."
echo "Each DE's config goes to ~/.config-<de-name>/"
