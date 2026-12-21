# macOS-style screen corners (zml.frame) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Round the top two corners of every screen in black, the way a MacBook display and macOS's menu bar look.

**Architecture:** A Quickshell `service` plugin, `zml.frame`. Per screen, it opens a click-through Overlay layer window that draws two filled shapes: the area outside a continuous (superellipse) curve in each top corner. The curve points come from a pure `.pragma library` JS file tested with node. `install.sh` and `uninstall.sh` handle the plugin the way they already handle `zml.snap`.

**Tech Stack:** QML (Quickshell, QtQuick.Shapes), ES5 `.pragma library` JS, node:test, bash.

**Spec:** `docs/superpowers/specs/2026-12-21-macos-screen-corners-design.md`

## Global Constraints

- Only the top-left and top-right corners. No band, no bottom corners, no reserved space (`ExclusionMode.Ignore`).
- Fill is pure black `#000000`, fully opaque.
- Click-through: `mask: Region {}`, no keyboard focus.
- Every theme and both bar backgrounds. No theme check.
- Hidden on a monitor whose active workspace has a fullscreen window.
- Nothing under `/usr/share/omarchy` is touched.
- Plugin id `zml.frame`, layer namespace `zml-frame`.
- Installed and enabled by default. `--no-frame` skips it and removes an earlier copy. `uninstall.sh` disables and removes it.
- Credit Estilo Mac Frame (MIT, MarcianoDeHolanda) in a comment in `Frame.qml`.

## Review Focus

- A second monitor with a different scale: the corners must sit at that screen's own top corners, not on the first screen (one window per screen, through `Variants` over `Quickshell.screens`).
- A monitor plugged in or out while running: corners follow (`Variants` does this; check it by hand in Task 2).
- Fullscreen on one monitor only: the corners hide there and stay on the other.
- The curve has to meet the screen edges exactly, with no 1px seam against the bar: the first and last points must be on the edges (pinned by a test in Task 1).
- `omarchy restart shell` must not leave stale corner windows behind (checked by hand in Task 2 with `hyprctl layers`).

---

### Task 1: Corner curve geometry

**Files:**
- Create: `plugins/zml.frame/Corner.js`
- Create: `plugins/zml.frame/tests/loadLib.mjs` (copy of `plugins/zml.snap/tests/loadLib.mjs`, unchanged)
- Test: `plugins/zml.frame/tests/corner.test.mjs`

**Interfaces:**
- Produces: `cornerPoints(extent: number, segments: number, exponent: number) -> Array<{x: number, y: number}>`. These are the points of the top-left corner's filled shape, in local coordinates, starting at `(0, 0)`, then `(extent, 0)`, then along the curve to `(0, extent)`. The shape closes back to `(0, 0)`. Also produces `var EXTENT = 15`, `var SEGMENTS = 32` and `var EXPONENT = 5`.
- Produces: `mirrorX(points, width: number) -> Array<{x, y}>`, which returns the points with `x` replaced by `width - x`. The top-right corner uses it.

The curve is a superellipse quadrant centered at `(extent, extent)`: for `t` from 0 to π/2 in `segments` steps, `x = extent - extent * cos(t)^(2/exponent)` and `y = extent - extent * sin(t)^(2/exponent)`. Walk `t` from π/2 down to 0 so the curve runs from `(extent, 0)` to `(0, extent)`. Exponent 5 with extent 15 gives about the look of Apple's 10 pt continuous corner.

- [ ] **Step 1: Write the failing tests** in `corner.test.mjs`:
  - `starts at the screen corner and ends on both edges`: `pts = cornerPoints(15, 32, 5)`. Then `pts[0]` deepEquals `{x:0,y:0}`, `pts[1]` deepEquals `{x:15,y:0}`, and the last point deepEquals `{x:0,y:15}` (round each to 1e-9).
  - `has segments + 2 points`: `cornerPoints(15, 32, 5).length === 34`.
  - `curve stays inside the corner square and bulges past a circle`: every point has `0 <= x <= 15` and `0 <= y <= 15`. The middle curve point (`pts[17]`, t = π/4) is closer to `(0,0)` than the circle's 45° point `15 - 15*Math.SQRT1_2`. That is the continuous-corner look.
  - `x is monotonic along the curve`: from index 1 to the end, `x` never increases.
  - `mirrorX flips around the width`: `mirrorX([{x:0,y:0},{x:15,y:3}], 100)` deepEquals `[{x:100,y:0},{x:85,y:3}]`.
  - `bad input gives no shape`: `cornerPoints(0, 32, 5)` and `cornerPoints(NaN, 32, 5)` deepEqual `[]`.
- [ ] **Step 2: Run them and see them fail.** Run: `node --test plugins/zml.frame/tests/`. Expected: FAIL (Corner.js not found).
- [ ] **Step 3: Implement `Corner.js`** (`.pragma library`, ES5, header comment in the style of `Zones.js`).
- [ ] **Step 4: Run the tests and see them pass.** Run: `node --test plugins/zml.frame/tests/ plugins/zml.snap/tests/`. Expected: all pass.
- [ ] **Step 5: Commit**: `git add plugins/zml.frame && git commit -m "zml.frame: continuous corner geometry"`.

### Task 2: The corners on screen

**Files:**
- Create: `plugins/zml.frame/manifest.json`
- Create: `plugins/zml.frame/Frame.qml`

**Interfaces:**
- Consumes: `Corner.cornerPoints`, `Corner.mirrorX`, `Corner.EXTENT`, `Corner.SEGMENTS`, `Corner.EXPONENT`.

Manifest: `schemaVersion` 1, `id` `zml.frame`, `name` "Screen corners", `version` "1.0.0", `author` "zml", `description` "Rounded top screen corners, like a MacBook display and the macOS menu bar", `kinds` `["service"]`, `entryPoints.service` `"Frame.qml"`.

`Frame.qml` follows Estilo Mac Frame's structure (`Item` root with `property var shell` and `property var manifest`, `Variants` over `Quickshell.screens`), with only these parts:
- one `PanelWindow` per screen: anchored on the top, left and right edges, `implicitHeight: Corner.EXTENT`, color transparent, `ExclusionMode.Ignore`, `WlrLayershell.layer: WlrLayer.Overlay`, namespace `zml-frame`, no keyboard focus, `mask: Region {}`;
- `visible: !(Hyprland.monitorFor(modelData)?.activeWorkspace?.hasFullscreen ?? false)`;
- one `Shape` with `preferredRendererType: Shape.CurveRenderer` and two `ShapePath`s, each with `fillColor: "#000000"` and `strokeWidth: -1`. Each one is a `PathPolyline` with `path` set to the points mapped to `Qt.point`: the top-left one from `cornerPoints`, the top-right one from `mirrorX(cornerPoints(...), width)`.

- [ ] **Step 1: Validate.** Run: `omarchy plugin validate plugins/zml.frame`. Expected: no errors.
- [ ] **Step 2: Load it live.** Copy the plugin to `~/.config/omarchy/plugins/zml.frame`, then run `omarchy-shell -q shell rescanPlugins` and `omarchy plugin enable zml.frame`. Expected: `hyprctl layers -j` lists `zml-frame` once per monitor, at width × 15 on the top edge.
- [ ] **Step 3: Look at it.** Run: `grim -g "0,0 120x60" "$SCRATCH/tl.png" (any scratch folder)` and the same for the top-right 120×60 region. Read both images. Expected: a smooth black corner joined to the bar, with no seam or jaggies. If it looks off, tune `EXTENT` or `EXPONENT` in `Corner.js` (and its test values), then commit the change.
- [ ] **Step 4: Fullscreen and restart.** Make a window fullscreen (Super+F in Omarchy) and check that the `zml-frame` layer is gone from `hyprctl layers` on that monitor. Leave fullscreen: it comes back. Run `omarchy restart shell`: exactly one `zml-frame` per monitor afterwards. Click a menu-bar item in the very corner region (the Omarchy menu at top left): it still opens.
- [ ] **Step 5: Commit**: `git add plugins/zml.frame && git commit -m "zml.frame: rounded black top screen corners"`.

### Task 3: Install, uninstall, README

**Files:**
- Modify: `install.sh` (usage comment near line 21, option defaults near line 41, option parsing near line 56, plugin loop near line 163, enable near line 182)
- Modify: `uninstall.sh:31` (plugin id list)
- Modify: `README.md` ("What you get" table, Options table, step 3 of "What the installer does")

- [ ] **Step 1: install.sh.** Add `--no-frame` with `SET_FRAME=1` (`--no-frame) SET_FRAME=0 ;;`) and the usage line `#   --no-frame            Skip the rounded top screen corners (zml.frame)`. In the plugin loop, give `zml.frame` the same skip-and-remove branch as `zml.snap`, keyed on `SET_FRAME`. After the snap enable, add `if (( SET_FRAME )); then omarchy-shell -q shell rescanPlugins >/dev/null 2>&1 || true; omarchy plugin enable zml.frame; fi`.
- [ ] **Step 2: uninstall.sh.** Add `zml.frame` to the plugin id list on line 31.
- [ ] **Step 3: README.** Add the row `| **Screen corners** | The top two corners of the screen rounded in black, like a MacBook display and the macOS menu bar. |` after **Windows**. Add the option row `| `--no-frame` | Leave out the rounded screen corners (the `zml.frame` plugin). |`. In step 3 of the installer steps, add `omarchy plugin enable zml.frame`.
- [ ] **Step 4: Check.** Run `bash -n install.sh uninstall.sh` (expected: no output). Run `./install.sh --no-frame` and expect no `zml-frame` layer in `hyprctl layers`. Run `./install.sh` again and expect one per monitor.
- [ ] **Step 5: Commit**: `git add install.sh uninstall.sh README.md && git commit -m "Install zml.frame: rounded top screen corners (--no-frame to skip)"`.
