# macOS-style screen corners (zml.frame) — design

## Intent
Make the desktop feel like a real Mac, not a cheap copy: the top two corners
of the screen are rounded and black, the way a MacBook's display is cut and
the way macOS draws the menu bar's corners. Inspired by
[Estilo Mac Frame](https://github.com/MarcianoDeHolanda/omarchy-estilo-mac-frame)
(`notta.estilo-mac-esquinas`, MIT), but only the part macOS actually has.

First of three projects borrowed from the Estilo Mac plugins, in this order:
screen corners, then a Notification Center, then the dock. Each gets its own
design.

## Goals
- Top-left and top-right screen corners rounded and black, over the menu bar,
  on every monitor.
- A smooth, anti-aliased curve in Apple's continuous-corner (squircle) shape,
  not a plain circular arc.
- Works with any Omarchy theme and either bar background.
- Hidden on a workspace with a fullscreen window.

## Non-goals
- The Estilo Mac colored band down the sides and bottom, and its rounded inner
  corners: macOS has nothing like it.
- Bottom corners.
- Reserving screen space: windows, tiling (`zml.snap`) and the dock stay
  exactly where they are.

## Anti-goals
- Anything that looks drawn-on: jagged edges, a tint that doesn't match the
  screen edge, a visible seam with the bar.
- Catching clicks: the corners are click-through.
- Touching anything under `/usr/share/omarchy`.

## Constraints
- Omarchy 4.6, Quickshell shell plugin in `~/.config/omarchy/plugins/`.
- Bar at the top (28 px here), dock at the bottom; monitors of any scale.

## Approaches
1. **Shell plugin with a layer-shell overlay** (picked): a `service` plugin
   draws two small corner shapes on an Overlay layer with an empty input mask,
   per screen. Same mechanism as Estilo Mac Frame, so it's proven on this
   Omarchy, and it follows monitors and fullscreen live.
2. Hyprland shader (`decoration:screen_shader`) masking the corners: no extra
   windows, but only one screen shader can be set, so it would replace (or be
   replaced by) any other the user turns on.
3. Copy Estilo Mac Frame as-is: the side and bottom band isn't Mac, and it's
   locked to the Estilo Mac theme.

## Decided
- Plugin `plugins/zml.frame/`, kind `service`, installed and enabled by
  `install.sh` by default, `--no-frame` skips it, `uninstall.sh` disables and
  removes it.
- Pure black corners (the physical edge of the screen), radius about 10 px
  (logical), continuous-corner curve.
- README row and a short note on what it is.

## Left to the builder
- Exact radius after a look on screen (MacBook Pro's display corners are the
  reference), and the curve's exact points.
- Whether to also hide on the lock screen (the session lock covers layers
  anyway).
