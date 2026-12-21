# macOS-style window tiling (zml.snap) — design

## Intent
Arrange floating windows the way macOS Sequoia does: drag a window to an edge or
corner, use a keyboard shortcut, or pick from a Window menu. The user tried
[omarchy-snap](https://github.com/barcellos-pedro/omarchy-snap) (Windows Snap-like)
and removed it because it felt too much like Windows. This is the Mac version,
written in this repo's style.

## Goals
- Drag a window to an edge or corner to tile it, with a quiet outline preview.
- Dragging a tiled window away gives back the size it had before.
- `Ctrl+Alt` (Ctrl+Option) shortcuts for halves, Fill, Center, two-window
  arrangement and Return to Previous Size.
- A macOS-style Window menu opened by left-clicking the app name in the top bar.

## Non-goals
- Everything Windows-only in omarchy-snap: Snap Assist and its thumbnails, Snap
  Groups, the top-edge Snap Bar, the Super+Z layout flyout, 70/30 and three-column
  presets, ultrawide presets.
- Changing Super+arrows (focus), Omarchy's titlebar buttons, or tiling mode.
- Changing what right-click on the app name does today (closes the window): noted
  to the user, left as is.

## Anti-goals
- Anything that looks like Windows: solid zone panels, a layout picker grid.
- A preview that shows up while the user only meant to move a window a bit.
- Breaking on an Omarchy update: nothing under `/usr/share/omarchy` is touched,
  and Omarchy's titlebar config is not overridden.

## Constraints
- Omarchy 4.6, Hyprland with the Lua config, windows floating by default, hyprbars
  titlebars (draggable), Omarchy shell (Quickshell) plugins in
  `~/.config/omarchy/plugins/`.
- Dock is at the bottom and always visible; the bar is at the top. Zones must clear
  both, with Hyprland's own gaps.
- Free keys (checked with `hyprctl binds`): `Ctrl+Alt+arrows`, `Ctrl+Alt+F/C/R`,
  `Ctrl+Alt+Shift+arrows`. `Fn` is not visible to Linux, so macOS's `Fn+Ctrl`
  becomes `Ctrl+Alt`, as in Rectangle on the Mac.
- omarchy-snap is MIT licensed: ideas and code taken from it keep its copyright
  notice.

## Approaches
1. Fork omarchy-snap and cut it down: reuses its tested drag watcher and geometry,
   but leaves two thirds to delete and a structure shaped around Windows Snap.
2. **Chosen: a new `zml.snap` plugin in the repo's style**, borrowing only
   omarchy-snap's good ideas (the drag watcher inside Hyprland's Lua runtime,
   strict window-address checks before building Lua, zone math that clears the bar
   and the dock). About a fifth of the original's size; installed and removed like
   the other `zml.*` plugins.
3. Keyboard only (Hyprland bindings plus a script): smallest, but drops dragging,
   the heart of the Mac feature.

## Design

### Zones
| Zone | Rect (in the monitor's usable area) |
|---|---|
| Left / Right | half width, full height |
| Top / Bottom | full width, half height |
| Top Left, Top Right, Bottom Left, Bottom Right | quarters |
| Fill | the whole usable area |
| Center | the window's current size (capped to the usable area), centred |

Usable area = monitor in logical pixels (scale and rotation applied) minus Hyprland's
reserved space (bar) and the dock, then `gaps_out` at the edges and `gaps_in`
between neighbouring zones, so tiled windows sit like tiled windows do today.

### Dragging
- Works for any drag of a floating window: titlebar or `Super`+left-drag.
- Hit areas: left and right edges → halves; the four corners → quarters; the top
  edge (just under the bar) → Fill. The bottom edge does nothing (the dock is there).
- Like macOS, the outline shows after the pointer rests near the edge for a short
  moment (~300 ms), so a quick move past an edge does nothing. Holding `Alt` while
  dragging shows it at once.
- The preview is a thin rounded outline with a faint tint, in the theme's accent
  colour, using the shell's corner radius and animations. Click-through.
- Releasing over a zone tiles the window there; releasing elsewhere does nothing.
- A tiled window that is dragged out of its zone goes back to its pre-tile size
  (macOS does this as the drag starts; dropping at the new place with the old size
  is acceptable if resizing mid-drag is not possible in Hyprland).

### Tiled (Hyprland-tiled) windows
- *(User's decision)* The shortcuts and the Window menu work on a window the user
  tiled on purpose (titlebar tile button, Super+T, or a tiling workspace): it is made
  floating and placed in the zone, as on a Mac, where every window can be arranged.
  A maximized or fullscreen window is taken out of that state first.
- Its pre-tile memory records that it was tiled; Return to Previous Size tiles it
  again instead of restoring a floating rect.
- Dragging still only previews and tiles floating windows (a tiled window being
  dragged is Hyprland moving it in the tiling layout).

### Pre-tile memory
- The first tile of a window saves its floating position and size (or that it was
  tiled); tiling it again keeps that first saved state. Return to Previous Size
  restores it and forgets it.
- Memory lives in the plugin (lost on shell restart; acceptable). Closed windows
  are forgotten.
- *(Designer's call)* A tiled window stops counting as tiled when it is resized by
  hand (Super+right-drag or a resize key): the memory is forgotten, it keeps its new
  size, and Return to Previous Size goes dimmed, as on macOS. A move shorter than the
  drag threshold (a nudge) leaves it tiled; any real drag out restores the old size.

### Shortcuts (zml-cluj block in `hypr/bindings.lua`)
| Key | Action |
|---|---|
| `Ctrl+Alt+←` / `→` / `↑` / `↓` | Left / Right / Top / Bottom half |
| `Ctrl+Alt+F` | Fill |
| `Ctrl+Alt+C` | Center |
| `Ctrl+Alt+Shift+←` | Left & Right (active window left, previous window right) |
| `Ctrl+Alt+Shift+→` | Right & Left |
| `Ctrl+Alt+R` | Return to Previous Size |

Bindings call the plugin over `omarchy-shell` IPC. README gets the table.

### Window menu (left-click on the app name in the bar)
In `zml.active-window`, left-click opens the menu under the app name (it used to
only activate the already focused window). Middle and right click keep closing the
window.

```
Minimize
Fill                       ⌃⌥F
Center                     ⌃⌥C
Move & Resize            ▸   Left ⌃⌥← · Right ⌃⌥→ · Top ⌃⌥↑ · Bottom ⌃⌥↓
──────────                   ──────────
Close Window                 Top Left · Top Right · Bottom Left · Bottom Right
                             ──────────
                             Left & Right ⌃⌥⇧← · Right & Left ⌃⌥⇧→
                             Top & Bottom · Quarters
                             ──────────
                             Return to Previous Size ⌃⌥R   (dimmed when nothing saved)
```
- Same look as `zml.desktop-menu` (theme colours, Inter, rounded card, highlight),
  arrow keys and Enter, Esc or a click outside closes it. Shortcuts shown right
  aligned, as macOS symbols.
- English and Romanian, following Omarchy's language, like the desktop menu.
- The actions act on the window that was focused when the menu opened.
- Arrangements use most-recently-focused order on the active workspace and monitor:
  Left & Right / Top & Bottom use the active window and the one before it; Quarters
  uses the last four (fewer windows fill the first quarters). Minimized windows are
  skipped.
- Minimize uses `omarchy-hyprland-window-minimize`.
- *(Designer's call)* The menu belongs to `zml.snap`; `zml.active-window` summons it.
  Without `zml.snap` (after `--no-snap`, or once it is removed) the left click does
  what it did before (activates the window), so the bar widget needs no other change.

### Repo integration
- New `plugins/zml.snap/` (service with the IPC handlers, drag watcher, preview;
  pure JS for zone math and Lua building, with tests runnable by `node`).
- `install.sh` copies and enables it like the other plugins; `--no-snap` skips the
  plugin and its bindings. `uninstall.sh` disables and removes it and removes the
  drag watcher from Hyprland.
- README: a row in "What you get", the shortcuts, and a "Using it" line.

## Left to the builder
- How the bar widget summons the menu from `zml.snap`, and how a submenu is drawn.
- Exact hit-area sizes, the rest delay, the outline's thickness and tint.
- Whether the drag watcher reuses omarchy-snap's Lua (with its MIT notice) or is
  rewritten.
- How Hyprland's gaps and the hyprbars titlebar height enter the rect maths.
