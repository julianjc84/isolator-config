# DE Isolator

Isolates Linux desktop environment configs so multiple DEs don't interfere with each other. Two modes available:

| Mode | How it works | Best for |
|---|---|---|
| **Shared isolation** (recommended) | Keeps `~/.config/` shared; only symlink-swaps `dconf/` | Most users — no app config duplication |
| **Full isolation** | Redirects all of `~/.config/`, `~/.local/`, `~/.cache/` per-DE | Maximum isolation at the cost of duplicated app configs |

## Quick Start (Shared Isolation)

```bash
# 1. Install (run once, requires sudo)
sudo ./shared-config-isolation/install.sh

# 2. Seed your current DE's settings (run from within the DE)
./shared-config-isolation/seed.sh

# 3. Log out and select "<DE Name> (Shared Isolated)" at the login screen
```

## Quick Start (Full Isolation)

```bash
sudo ./full-config-isolation/install.sh
./full-config-isolation/seed.sh
# Log out and select "<DE Name> (Full Isolated)" at the login screen
```

## How Shared Isolation Works

`~/.config/` stays as the default config directory — apps like Brave, Thunderbird, VS Code, PulseAudio all use it normally with zero duplication.

Only `dconf/` is isolated — it's the one directory where multiple DEs (GNOME, Cinnamon, Budgie, XFCE, KDE) write conflicting settings into the same binary database. On login, `~/.config/dconf` gets symlinked to `~/.config-de-overrides/<de>/dconf/`.

Everything else stays shared. DE-specific dirs like `xfce4/`, `cinnamon/`, KDE's `k*` files, etc. are only written by their own DE and don't conflict.

Note: GTK2 themes (`~/.gtkrc-2.0`), icon overrides (`~/.icons`), and theme overrides (`~/.themes`) are shared between DEs in this mode. Use full isolation if these cause conflicts.

## How Full Isolation Works

Redirects all XDG directories to per-DE folders:

| Standard Path | Isolated Path |
|---|---|
| `~/.config/` | `~/.config-<de>/` |
| `~/.local/share/` | `~/.local-<de>/share/` |
| `~/.local/state/` | `~/.local-<de>/state/` |
| `~/.cache/` | `~/.cache-<de>/` |

Hardcoded `~/` paths (`.gtkrc-2.0`, `.icons`, `.themes`, `.Xresources`, `.xprofile`) are handled via per-DE symlink swapping.

## How Often Do I Need to Run install.sh?

**Once.** A pacman hook automatically regenerates isolated session files whenever a DE is installed, updated, or removed.

Re-run `install.sh` only if you update the de-isolator scripts themselves or want to switch between shared and full isolation modes.

## Seeding Settings

By default, a new isolated session starts mostly clean. To carry over existing settings:

1. Log into the DE normally (not the isolated version)
2. Run the appropriate `seed.sh`
3. Log out and switch to the "(Shared Isolated)" or "(Full Isolated)" session

Seeding only runs once per DE. To re-seed:

```bash
# Shared isolation
rm ~/.config-de-overrides/<de>/.de-isolator-initialized
./shared-config-isolation/seed.sh

# Full isolation
rm ~/.config-<de>/.de-isolator-initialized
./full-config-isolation/seed.sh
```

## Switching Modes

To switch from full to shared isolation (or vice versa), run the other mode's `install.sh`. Both modes install to the same system paths (`/usr/local/bin/de-isolator`, etc.), so the last one installed wins.

## What Gets Installed

| File | Purpose |
|---|---|
| `/usr/local/bin/de-isolator` | Session wrapper that sets up isolation |
| `/usr/local/bin/de-isolator-generate` | Generates isolated `.desktop` session files |
| `/etc/pacman.d/hooks/de-isolator.hook` | Pacman hook — auto-regenerates on DE install/update |

## Verification (Shared Isolation)

```bash
# XDG_CONFIG_HOME should NOT be set (or should be ~/.config/)
env | grep XDG_CONFIG_HOME

# DE-specific dirs should be symlinks
ls -la ~/.config/dconf
# → ~/.config/dconf -> ~/.config-de-overrides/gnome/dconf

# App configs should be regular dirs (shared)
ls -la ~/.config/BraveSoftware
# → regular directory, not a symlink
```

## Debugging

Session isolation events are logged to the systemd journal:

```bash
journalctl -t de-isolator --no-pager
```

## See Also

- [Mending Wall](https://github.com/lawmurray/mendingwall) — an alternative approach that uses a background daemon to monitor and save/restore dconf settings and config files per DE. Also offers menu tidying to show only native apps per DE. Available on the [AUR](https://aur.archlinux.org/packages/mendingwall) and [Flathub](https://flathub.org/en/apps/org.indii.mendingwall).

## License

This project is licensed under the [GNU General Public License v3.0](https://www.gnu.org/licenses/gpl-3.0.en.html). See [LICENSE](LICENSE) for details.

## Requirements

- Arch Linux (or pacman-based distro) for the auto-regeneration hook
- A display manager that reads session files (GDM, SDDM, LightDM, etc.)
- No restart needed — just log out and back in
