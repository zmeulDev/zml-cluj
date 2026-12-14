# macOS cursor, GTK theme and shortcuts — design

## Intent
Make the desktop feel like a Mac without thinking: the hand does on this machine
what it does on a Mac, and the eye sees the same cursor and dialogs. Behaviour
features (Mission Control, hot corners, Quick Look) are out: the user doesn't use them.

## Goals
- macOS-style cursor everywhere.
- macOS-style GTK windows (WhiteSur GTK), surviving Omarchy theme switches.
- macOS keyboard shortcuts (⌘ = Super).

## Non-goals
- Traffic-light window buttons (hyprbars), Mission Control, hot corners, Quick Look.
- Restyling Qt apps (Folio, Plain, Omaview…): GTK themes don't reach them.

## Approaches
- **Chosen: follow the repo's pattern.** Download from GitHub without root (as the
  WhiteSur icons already are), one install.sh option each, marked config blocks,
  undone by uninstall.sh.
- AUR packages (apple_cursor, whitesur-gtk-theme-git): need a password and an AUR
  helper; rejected.

## Design
### Cursor
- apple_cursor (light variant, "macOS") from its GitHub release into
  `~/.local/share/icons`, size 24.
- Set via Hyprland (`XCURSOR_THEME`, `hyprctl setcursor`), gsettings `cursor-theme`,
  and a uwsm env.d file.
- `--no-cursor` skips it; uninstall restores the previous cursor.

### GTK theme
- WhiteSur GTK (vinceliuice) light and dark into `~/.themes`, including the
  GTK4/libadwaita files.
- Hook after `theme-set` re-applies WhiteSur-Light / WhiteSur-Dark over Omarchy's
  Adwaita, matching the theme's mode (like `hooks/whitesur-icons.sh`).
- Reach: GTK file dialogs (Chrome, myArc), LocalSend, Disks, Papers, Gliff, Aether.
- `--no-gtk` skips it; uninstall restores Adwaita and removes the hook.

### Shortcuts (zml-cluj block in bindings.lua)
| Key | Action |
|---|---|
| ⌘Space | App search (swap with Omarchy menu, user-approved) |
| ⌘⌥Space | Omarchy menu |
| ⌘⇧3 | Full-screen screenshot, saved |
| ⌘⇧4 | Region screenshot |
| ⌘⇧5 | Capture/record menu |
| ⌃⌘Q | Lock |
| ⌘H | Minimize all windows of the focused app on this workspace to the dock |
| ⌥⌘Esc | Force-quit the focused window |

All keys are free (workspace number keys already removed). README gets the table.

## Left to the builder
Exact release asset names, the capture-menu command, and how the force-quit kills
the process.
