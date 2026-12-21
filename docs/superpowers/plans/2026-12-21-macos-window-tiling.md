# macOS-style window tiling (zml.snap) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A `zml.snap` Omarchy shell plugin that tiles floating windows like macOS Sequoia: drag to edges and corners, `Ctrl+Alt` shortcuts, and a Window menu opened from the app name in the bar.

**Architecture:** One service plugin. Hyprland's Lua runtime runs a small drag sensor that only reports cursor positions near monitor edges. All the logic (zones, hit tests, the pre-tile memory, Lua generation) lives in pure `.pragma library` JS files, tested with `node --test`. `Service.qml` wires them to Hyprland (`hyprctl eval`), shell IPC (`omarchy-shell zml.snap …`), the outline preview and the Window menu. `zml.active-window` opens the menu over IPC, and falls back to its old click if `zml.snap` isn't there.

**Tech Stack:** Quickshell/QML (Omarchy shell 4.6: `qs.Commons`, `qs.Ui`, `ShellIpc`, `OverlayWindow`, `PanelWindow`), Hyprland Lua (`hl.*`, stubs in `/usr/share/hypr/stubs/hl.meta.lua`), Node 26 `node:test`, bash.

**Spec:** `docs/superpowers/specs/2026-12-21-macos-window-tiling-design.md`

## Global Constraints

- Never edit anything under `/usr/share/omarchy`; don't override Omarchy's hyprbars config or buttons.
- Plugin id `zml.snap`, folder `plugins/zml.snap/`, IPC target `zml.snap`, author `zml`, like the other `zml.*` plugins.
- Keys: `Ctrl+Alt+←/→/↑/↓` halves, `Ctrl+Alt+F` Fill, `Ctrl+Alt+C` Center, `Ctrl+Alt+Shift+←` Left & Right, `Ctrl+Alt+Shift+→` Right & Left, `Ctrl+Alt+R` Return to Previous Size.
- Preview appears after ~300 ms near an edge; immediately while `Alt` is held. Bottom edge does nothing.
- Zones clear the bar (Hyprland `reserved`) and the dock, with `gaps_out` at the edges and Hyprland's window gap (2 × `gaps_in`) between zones.
- A window tiled by Hyprland is floated and placed; its memory says "was tiled" and Return to Previous Size tiles it again.
- Hand resize → forget the memory. A nudge under the drag threshold keeps it tiled. A real drag out restores the saved size.
- Menu, English and Romanian, look of `zml.desktop-menu`; left-click on the app name opens it; middle/right click still close the window.
- Code taken from omarchy-snap (MIT, © 2026 Pedro Barcellos) keeps that notice in the file it lands in.
- `install.sh --no-snap` skips the plugin and its bindings; `uninstall.sh` removes both.

## Review Focus

1. **Second monitor, scaled or rotated** (origin x=3440, scale 1.5, transform 1): zones must land on that monitor, in logical pixels. Test in Task 1.
2. **Center on a window larger than the usable area:** capped to the area, not off screen. Test in Task 1.
3. **Maximized or fullscreen window sent to a zone:** that state is cleared first, or the resize does nothing. Test in Task 2.
4. **Window closed or minimized between opening the menu and choosing:** nothing happens, no error. `arrangeTargets` returns `[]` for a missing active window (Task 1); the Service checks the client exists before acting (Task 3 manual check).
5. **Dragging a window that was never tiled and dropping it away from an edge:** it keeps its size. `lookup` returns `null` for an unknown window (Task 2).

## File Structure

| File | Responsibility |
|---|---|
| `plugins/zml.snap/manifest.json` | `kinds: ["service"]`, entry `Service.qml` |
| `plugins/zml.snap/Zones.js` | usable area, zone rects, pointer hit test, arrangement targets |
| `plugins/zml.snap/Memory.js` | pre-tile memory (immutable) |
| `plugins/zml.snap/Bridge.js` | address validation, Lua for place / restore / sensor (MIT notice) |
| `plugins/zml.snap/Service.qml` | Hyprland snapshot, IPC, drag events, delay timer, loaders |
| `plugins/zml.snap/DragPreview.qml` | click-through outline |
| `plugins/zml.snap/WindowMenu.qml` | menu with submenu, keys, shortcut labels |
| `plugins/zml.snap/i18n/en.json`, `ro.json` | menu strings |
| `plugins/zml.snap/tests/*.test.mjs`, `tests/loadLib.mjs` | node tests |
| `plugins/zml.active-window/ActiveWindow.qml` | left click → menu over IPC |
| `hypr/snap-bindings.lua` | `-- >>> zml-cluj snap >>>` block |
| `install.sh`, `uninstall.sh`, `README.md` | integration |

---

### Task 1: Zone geometry (`Zones.js`)

**Files:**
- Create: `plugins/zml.snap/Zones.js`, `plugins/zml.snap/tests/loadLib.mjs`, `plugins/zml.snap/tests/zones.test.mjs`

**Interfaces:**
- Produces:
  - `ZONE_IDS = ["left","right","top","bottom","top-left","top-right","bottom-left","bottom-right","fill","center"]`
  - `usableArea(monitor, dockHeight, gapsOut) -> {x,y,width,height}`: `monitor` is a `hyprctl -j monitors` entry. Logical size = `width/scale`, `height/scale`, swapped when `transform % 2 == 1`. Subtract `reserved` `[left, top, right, bottom]`, then `dockHeight` from the bottom, then inset by `gapsOut`. Global coordinates (`monitor.x/y` added). Floor all values.
  - `zoneRect(zoneId, area, gap, current) -> {x,y,width,height} | null`. Halves split at `floor((W - gap)/2)` for the first part; the second part gets the rest. Quarters combine both splits. `fill` = area. `center` = `current` `{width,height}` capped to the area and centred with floor. Unknown id → `null`.
  - `classifyPointer(lx, ly, width, height, opts) -> zoneId | ""`: local logical coordinates; `opts = {edge: 18, corner: 120}` by default. Corner size = `min(corner, floor(min(w,h)/3))`. Near the left or right edge and within corner size of the top or bottom → that quarter. Near the top edge and within corner size of the left or right → that top quarter. Left/right edge → half. Top edge → `fill`. Bottom edge (not in a corner) → `""`.
  - `arrangeZones(kind) -> zoneId[]`: `left-right` → `["left","right"]`, `right-left` → `["right","left"]`, `top-bottom` → `["top","bottom"]`, `quarters` → the four quarters in reading order. Unknown → `[]`.
  - `arrangeTargets(clients, activeAddress, count) -> address[]`: the active window first, then windows on the same `workspace.id` and `monitor` sorted by `focusHistoryID` ascending. Skip `hidden`, `mapped === false`, and any tag starting with `omarchy-minimized`. At most `count`. `[]` if the active window isn't in `clients`.
- `tests/loadLib.mjs` exports `loadLib(filename)`. It strips `.pragma library`, evaluates the file with `new Function`, and returns its top-level `var`/`function` names, the way omarchy-snap's `tests/loadPragmaLib.mjs` does. Write your own; don't copy it.

- [ ] **Step 1: Write the failing tests** in `tests/zones.test.mjs`. Use `mon = {x:0,y:0,width:3440,height:1440,scale:1,transform:0,reserved:[0,28,0,0]}`, `area = usableArea(mon, 60, 10)`, `gap = 10`:
  - `area` deep-equals `{x:10,y:38,width:3420,height:1332}`
  - `zoneRect("left")` → `{x:10,y:38,width:1705,height:1332}`; `"right"` → `{x:1725,y:38,width:1705,height:1332}`
  - `"top"` → `{x:10,y:38,width:3420,height:661}`; `"bottom"` → `{x:10,y:709,width:3420,height:661}`
  - `"top-left"` → `{x:10,y:38,width:1705,height:661}`; `"bottom-right"` → `{x:1725,y:709,width:1705,height:661}`
  - `"fill"` deep-equals `area`; `"center"` with `{width:1099,height:1121}` → `{x:1170,y:143,width:1099,height:1121}`
  - Review Focus 2: `"center"` with `{width:5000,height:2000}` → equals `area`
  - Review Focus 1: `usableArea({x:3440,y:0,width:3840,height:2160,scale:1.5,transform:1,reserved:[0,28,0,0]}, 60, 10)` → `{x:3450,y:38,width:1420,height:2452}`
  - `classifyPointer` on 3440×1440: `(0,500)`→`left`, `(3439,500)`→`right`, `(1700,0)`→`fill`, `(0,50)`→`top-left`, `(50,0)`→`top-left`, `(3439,1430)`→`bottom-right`, `(1700,1439)`→`""`, `(500,500)`→`""`
  - `arrangeZones("quarters")` → `["top-left","top-right","bottom-left","bottom-right"]`; `arrangeZones("x")` → `[]`
  - `arrangeTargets`: with active `0xa` (ws 1, mon 0) and others `0xb` (ws 1, mon 0, fh 2), `0xc` (ws 1, mon 0, fh 1), `0xd` (ws 2), `0xe` (ws 1, tags `["omarchy-minimized-from-1"]`), `count 4` → `["0xa","0xc","0xb"]`; `count 2` → `["0xa","0xc"]`. Review Focus 4: active `0xz` (absent) → `[]`.

- [ ] **Step 2: Run them and confirm they fail**
  Run: `node --test plugins/zml.snap/tests/`
  Expected: FAIL (`Zones.js` missing).

- [ ] **Step 3: Implement `Zones.js`** (`.pragma library`, ES5: `var` and `function` only, so QML can import it) with the signatures above.

- [ ] **Step 4: Run the tests**
  Run: `node --test plugins/zml.snap/tests/`
  Expected: all pass.

- [ ] **Step 5: Commit**
  `git add plugins/zml.snap/Zones.js plugins/zml.snap/tests && git commit -m "zml.snap: zone geometry and hit tests"`

### Task 2: Memory and Lua bridge (`Memory.js`, `Bridge.js`)

**Files:**
- Create: `plugins/zml.snap/Memory.js`, `plugins/zml.snap/Bridge.js`, `plugins/zml.snap/tests/memory.test.mjs`, `plugins/zml.snap/tests/bridge.test.mjs`

**Interfaces:**
- Consumes: `loadLib` (Task 1).
- Produces, `Memory.js` (every function returns a new object and never mutates its input):
  - `empty() -> {}`
  - `remember(mem, address, saved, placed) -> mem`. `saved = {tiled: bool, at: [x,y], size: [w,h]}`; `placed = {x,y,width,height}`. An existing entry keeps its `saved` and takes the new `placed`.
  - `lookup(mem, address, client) -> {saved, placed} | null`. Returns `null` when there's no entry, or when `client.size` differs from `placed` by more than 2 px in either dimension (a hand resize).
  - `forget(mem, address) -> mem`
- Produces, `Bridge.js` (top-of-file MIT notice for the parts taken from omarchy-snap):
  - `normalizeAddress(addr) -> "0x…" lowercase | ""`. Accepts a bare hex string; anything else gives `""`.
  - `buildPlaceLua(address, rect) -> string`: `hl.dispatch(…)` calls joined by `"; "`, in this order: fullscreen `maximized` unset, fullscreen `fullscreen` unset, `float({ action = "on" })`, `resize({ x, y, relative = false })`, `move({ x, y, relative = false })`, `alter_zorder top`, `focus`. Each call targets `window = "address:<addr>"`. Returns `""` for an invalid address.
  - `buildRestoreLua(address, saved, at) -> string`. If `saved.tiled`: `float({ action = "off" })` then focus. Otherwise resize to `saved.size`, then move to `at` if given (drag-out: keep where it was dropped) or else to `saved.at`, then focus.
  - `buildCloseLua(address) -> string`
  - `buildSensorLua(opts) -> string` / `buildUnsensorLua() -> string`: see Task 4. Stubs returning `""` are fine here.
- Event names that Task 4 relies on: custom events with the prefix `zml_snap:`.

- [ ] **Step 1: Write the failing tests**
  - memory: calling `remember` twice keeps the first `saved` and the second `placed`. `lookup` with `client.size = [placed.width+1, placed.height]` returns the entry. With `+40` it returns `null`. `forget` → `lookup` returns `null`. Review Focus 5: `lookup` on an unknown address → `null`.
  - bridge: `normalizeAddress("5633B372AE00")` → `"0x5633b372ae00"`. `normalizeAddress("0x1; os.execute('x')")` → `""`. `buildPlaceLua("0x1; x", rect)` → `""`.
  - bridge, Review Focus 3: `buildPlaceLua("0xabc", {x:10,y:38,width:1705,height:1332})` contains, in order, `mode = "maximized", action = "unset"`, `mode = "fullscreen", action = "unset"`, `action = "on"`, `x = 1705, y = 1332, relative = false`, `x = 10, y = 38, relative = false`, all with `window = "address:0xabc"`.
  - bridge: `buildRestoreLua("0xabc", {tiled:true})` contains `action = "off"`. `buildRestoreLua("0xabc", {tiled:false, at:[5,6], size:[800,600]}, [100,200])` contains `x = 800, y = 600` and `x = 100, y = 200`.

- [ ] **Step 2: Run them and confirm they fail:** `node --test plugins/zml.snap/tests/` → FAIL.

- [ ] **Step 3: Implement `Memory.js` and `Bridge.js`** (`.pragma library`, ES5) with the signatures above. Round every number with `Math.round`; non-finite numbers become 0.

- [ ] **Step 4: Run the tests:** `node --test plugins/zml.snap/tests/` → all pass.

- [ ] **Step 5: Commit:** `git add plugins/zml.snap && git commit -m "zml.snap: pre-tile memory and Lua bridge"`

### Task 3: Service, keyboard shortcuts

**Files:**
- Create: `plugins/zml.snap/manifest.json`, `plugins/zml.snap/Service.qml`, `hypr/snap-bindings.lua`

**Interfaces:**
- Consumes: `Zones.*`, `Memory.*`, `Bridge.buildPlaceLua/buildRestoreLua/buildCloseLua/normalizeAddress`.
- Produces:
  - `manifest.json`: `schemaVersion 1`, `id "zml.snap"`, `name "Window tiling"`, `version "1.0.0"`, `author "zml"`, `description "macOS-style window tiling: drag to edges, Ctrl+Alt shortcuts, Window menu"`, `kinds ["service"]`, `entryPoints {"service": "Service.qml"}`, `keepLoaded true`.
  - `ShellIpc { target: "zml.snap" }` with `tile(zone: string): void`, `arrange(kind: string): void`, `restore(): void`, `minimize(): void`, `close(): void`, `windowMenu(x: string, monitor: string): void` (the last is a no-op until Task 5).
  - Service functions used by Tasks 4 and 5: `tileWindow(address, zoneId)`, `arrangeFrom(address, kind)`, `restoreWindow(address, at)`, `canRestore(address) -> bool`, and the properties `monitors`, `clients`, `memory`.
- Snapshot: before each action, run one `hyprctl -j monitors`, `clients`, `activewindow` and `getoption general:gaps_in` / `general:gaps_out` (a `Process`, the way omarchy-snap's `Service.qml` `snapshotProc` does), then act in its callback.
- Dock height: the dock's visible shelf height. Compute it the way omarchy-snap's `dockInsetsForMonitor` (`Service.qml`) does, and use 0 when the dock isn't at the bottom or isn't `always`. Titlebar offset: your call (spec).
- `tileWindow`: if the client isn't found, return. Otherwise remember `{tiled: !client.floating, at, size}` with the placed rect, then execute `buildPlaceLua`. `gap = 2 × gaps_in`.
- `restoreWindow`: `lookup`; if `null`, forget and return. Otherwise execute `buildRestoreLua` and forget. On `closewindow` (`Hyprland.rawEvent`): forget.
- Minimize: `Quickshell.execDetached(["omarchy-hyprland-window-minimize", address])`.
- `hypr/snap-bindings.lua`: wrapped in `-- >>> zml-cluj snap >>>` / `-- <<< zml-cluj snap <<<`, with one `o.bind` per key from Global Constraints, calling e.g. `omarchy-shell -q zml.snap tile left` and `omarchy-shell -q zml.snap arrange left-right`.

- [ ] **Step 1: Write manifest, Service.qml and snap-bindings.lua** as above.
- [ ] **Step 2: Load it live:** `cp -a plugins/zml.snap ~/.config/omarchy/plugins/ && omarchy plugin validate ~/.config/omarchy/plugins/zml.snap && omarchy plugin enable zml.snap`
  Expected: validate OK; `omarchy plugin list` shows `zml.snap` enabled; `journalctl --user -u omarchy-shell -n 50` (or the shell's log) shows no QML errors.
- [ ] **Step 3: Check each action by hand** (focus a floating foot window first):
  `omarchy-shell zml.snap tile left`: `hyprctl activewindow -j | jq '.at,.size'` gives the left rect from Task 1 for this monitor (allow ±titlebar). Then `tile fill`, `tile center`, `restore` (back to the old size and place), `arrange left-right` with two windows, `minimize`.
  Super+T a window into tiling, then `tile right`: it floats on the right. `restore`: it's tiled again.
  Review Focus 4: `tile left` with no focused window → nothing happens and no error in the log.
  Resize a tiled window by hand with Super+right-drag, then `restore` → nothing happens.
- [ ] **Step 4: Add the bindings and check the keys:** append `hypr/snap-bindings.lua` to `~/.config/hypr/bindings.lua`, run `hyprctl reload` and `hyprctl configerrors` (empty), then press each key.
- [ ] **Step 5: Commit:** `git add plugins/zml.snap hypr/snap-bindings.lua && git commit -m "zml.snap: Ctrl+Alt shortcuts for halves, fill, center and arrangements"`

### Task 4: Drag to edges with preview

**Files:**
- Modify: `plugins/zml.snap/Bridge.js`, `plugins/zml.snap/Service.qml`, `plugins/zml.snap/tests/bridge.test.mjs`
- Create: `plugins/zml.snap/DragPreview.qml`

**Interfaces:**
- Consumes: `Zones.classifyPointer/usableArea/zoneRect`, `Service.tileWindow/restoreWindow`, `Memory.lookup`.
- Produces: the sensor Lua and its events, all `hl.dispatch(hl.dsp.event("zml_snap:" .. msg))`:
  - `press:<addr>`: left button pressed on a **floating**, non-fullscreen window (`mouse:272` bind with `non_consuming = true, transparent = true, ignore_mods = true`, as in omarchy-snap's `buildInstallDragWatcherLua`)
  - `edge:<addr>:<monitorName>:<lx>:<ly>:<alt>`: while dragging (moved ≥ 6 px, size unchanged), the cursor is within `edge` px of any monitor edge, in local logical coordinates; `alt` is `0` or `1`. Sent only when the position changes by ≥ 4 px or `alt` changes.
  - `away:<addr>`: the cursor left the edge band
  - `release:<addr>:<dragged 0|1>`
  - The timer (`hl.timer`, 33 ms) runs only while the button is held. The state lives in `_G.__zml_snap_sensor`. Reinstalling first removes the old one. `buildUnsensorLua` removes it.
  - Alt: track it with non-consuming `ALT_L`/`ALT_R` press and release binds in the same Lua (`hl` has no modifier query). If that doesn't work in practice, send `alt = 0` always and report it. Don't invent another mechanism.
- Service: on `edge`, `zone = classifyPointer(...)`. A new zone restarts a 300 ms `Timer`, or shows it at once when `alt = 1`. When it fires, `dragPreview = {monitorName, zoneId, rect}`. `away` or an empty zone hides the preview. On `release`: a preview is shown → `tileWindow(addr, zoneId)`. Otherwise, if `dragged = 1` and `lookup` finds the window → `restoreWindow(addr, client.at)`. Install the sensor on load and on `configreloaded`; uninstall it in `Component.onDestruction`.
- `DragPreview.qml`: a `PanelWindow` on the monitor, `WlrLayer.Top`, `mask: Region {}` (click-through), `exclusionMode: ExclusionMode.Ignore`. A `Rectangle` at the rect in local coordinates, `radius: Style.cornerRadius`, border 2 px in `Commons.Color.menu.selectedBackground` at alpha 0.85, fill the same colour at alpha 0.12. Opacity and scale animated with `Style.duration(140)`. A thin outline, never a solid panel.

- [ ] **Step 1: Write the failing test:** `buildSensorLua({edge: 18})` contains `"zml_snap:"`, `non_consuming = true`, `__zml_snap_sensor`, and `18`; `buildUnsensorLua()` contains `__zml_snap_sensor = nil`.
- [ ] **Step 2: Run:** `node --test plugins/zml.snap/tests/` → FAIL.
- [ ] **Step 3: Implement `buildSensorLua` / `buildUnsensorLua`**, then the Service handling and `DragPreview.qml`.
- [ ] **Step 4: Run:** `node --test plugins/zml.snap/tests/` → all pass. Then copy the plugin to `~/.config/omarchy/plugins/zml.snap` (the shell reloads it) and check by hand, titlebar drag and Super+drag:
  - a slow drag to the left edge → the outline after ~300 ms → release → left half
  - a fast drag past the edge with no stop → no outline, no tile
  - Alt held → the outline at once
  - all four corners → quarters; the top → fill; the bottom edge → nothing
  - drag a tiled window out → it gets its old size where it was dropped
  - Review Focus 5: drag an untiled window around → its size never changes
  - `hyprctl eval 'return tostring(_G.__zml_snap_sensor ~= nil)'` → `true`; after `omarchy plugin disable zml.snap` → `false`
- [ ] **Step 5: Commit:** `git add plugins/zml.snap && git commit -m "zml.snap: drag windows to edges and corners, with an outline preview"`

### Task 5: Window menu and the app name click

**Files:**
- Create: `plugins/zml.snap/WindowMenu.qml`, `plugins/zml.snap/i18n/en.json`, `plugins/zml.snap/i18n/ro.json`
- Modify: `plugins/zml.snap/Service.qml`, `plugins/zml.active-window/ActiveWindow.qml`

**Interfaces:**
- Consumes: `Service.tileWindow/arrangeFrom/restoreWindow/canRestore`, `Bridge.buildCloseLua`, IPC `windowMenu(x, monitor)`.
- `windowMenu(x, monitor)` records the active window's address and opens the menu on `monitor` (the focused monitor if empty) at screen x `x`, just under the bar (`reserved` top). It closes on Esc, a click outside, or a chosen item. Actions apply to the recorded address.
- Entries, top level: `minimize`, `fill ⌃⌥F`, `center ⌃⌥C`, `moveResize ▸`, separator, `closeWindow`. Submenu: `left ⌃⌥←`, `right ⌃⌥→`, `top ⌃⌥↑`, `bottom ⌃⌥↓` | `topLeft`, `topRight`, `bottomLeft`, `bottomRight` | `leftRight ⌃⌥⇧←`, `rightLeft ⌃⌥⇧→`, `topBottom`, `quarters` | `restore ⌃⌥R` (dimmed and not selectable when `canRestore` is false).
- Look: copy `zml.desktop-menu/DesktopMenu.qml`'s `OverlayWindow` + `BorderSurface` + highlight and animation. `PopupMenuRow` has no shortcut label or disabled state, so draw your own row that matches it: label left, shortcut right in a dimmer colour, `▸` for the submenu. Keys: Up/Down move, Right/Enter on Move & Resize opens the submenu, Left closes it, Enter runs, Esc closes. Hovering Move & Resize opens the submenu beside the menu (flipped left at the screen edge).
- Strings (`en` / `ro`): minimize Minimize / Minimizează · fill Fill / Umple · center Center / Centrează · moveResize Move & Resize / Mută și redimensionează · closeWindow Close Window / Închide fereastra · left Left / Stânga · right Right / Dreapta · top Top / Sus · bottom Bottom / Jos · topLeft Top Left / Stânga sus · topRight Top Right / Dreapta sus · bottomLeft Bottom Left / Stânga jos · bottomRight Bottom Right / Dreapta jos · leftRight Left & Right / Stânga și dreapta · rightLeft Right & Left / Dreapta și stânga · topBottom Top & Bottom / Sus și jos · quarters Quarters / Sferturi · restore Return to Previous Size / Revino la mărimea anterioară
- `ActiveWindow.qml`: a left click runs a `Process` with `["omarchy-shell", "zml.snap", "windowMenu", String(Math.round(<widget's left x in screen coordinates>)), <this bar's screen name>]`. If it exits non-zero (`Target not found.` exits 1 when `zml.snap` isn't loaded), call `toplevel.activate()` as before. Leave middle and right click unchanged.

- [ ] **Step 1: Write the i18n files, `WindowMenu.qml` and the Service hook-up.**
- [ ] **Step 2: Change the left click in `ActiveWindow.qml`.**
- [ ] **Step 3: Check by hand:** copy both plugins to `~/.config/omarchy/plugins/`. Click the app name: the menu opens under it. Each item acts on that window. Restore is dimmed until something is tiled. Keyboard navigation works. Esc and a click outside close it. `omarchy language ro` (then back) shows Romanian. Review Focus 4: open the menu, close the window with Super+W, choose Fill → nothing happens and no error.
  `omarchy plugin disable zml.snap` → the left click on the app name brings the window forward, as before. `omarchy plugin enable zml.snap` again.
- [ ] **Step 4: Commit:** `git add plugins/zml.snap plugins/zml.active-window && git commit -m "zml.snap: Window menu from the app name in the bar"`

### Task 6: Install, uninstall, README

**Files:**
- Modify: `install.sh`, `uninstall.sh`, `README.md`

**Interfaces:**
- Consumes: `plugins/zml.snap`, `hypr/snap-bindings.lua`.
- `install.sh`: a `SET_SNAP=1` flag and a `--no-snap` option (`#` help line: `--no-snap  Skip macOS-style window tiling (zml.snap)`). The plugin copy loop skips `zml.snap` when `SET_SNAP=0`. When on: `omarchy plugin enable zml.snap`. In the keybindings section, remove any old `zml-cluj snap` block, then append `hypr/snap-bindings.lua` when on. Rerunning with `--no-snap` after an install without it must remove both the plugin (`omarchy plugin disable zml.snap; rm -rf …/plugins/zml.snap`) and the block.
- `uninstall.sh`: add `zml.snap` to the plugin loop; delete the `-- >>> zml-cluj snap >>>` block from `$BINDINGS`.
- `README.md`: a **Window tiling** row in "What you get"; `--no-snap` in the options table; the steps in "What the installer does"; a "Tile windows" bullet in "Using it" with the key table and the menu.

- [ ] **Step 1: Make the changes.**
- [ ] **Step 2: Check:** `bash -n install.sh uninstall.sh` (no output). `./install.sh --help` lists `--no-snap`. Run `./install.sh` → `omarchy plugin list` shows `zml.snap` enabled, and `grep -c 'zml-cluj snap' ~/.config/hypr/bindings.lua` → `2`. Run `./install.sh --no-snap` → the plugin is gone and the count is `0`. Run `./install.sh` again to finish in the installed state.
- [ ] **Step 3: Run all tests:** `node --test plugins/zml.snap/tests/` → all pass.
- [ ] **Step 4: Commit:** `git add install.sh uninstall.sh README.md && git commit -m "Install zml.snap: macOS-style window tiling (--no-snap to skip)"`
