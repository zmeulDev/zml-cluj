# macOS-style Notification Center (zml.notification-center) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Clicking the menu bar clock slides in a macOS-style Notification Center: per-app stacks of glass cards built from Omarchy's notification history, kept until cleared.

**Architecture:** A Quickshell `service` plugin, `zml.notification-center`. All logic lives in one pure `.pragma library` file, `Model.js`, tested with node: parsing, the kept copy, filtering, grouping, relative time and what a click does. `Center.qml` reads Omarchy's files, owns the state file, the IPC and the full-screen layer, and draws the cards with `Card.qml`. `zml.clock`'s left click calls the plugin's IPC when the plugin is installed.

**Tech Stack:** QML (Quickshell), ES5 `.pragma library` JS, node:test, Hyprland Lua `layer_rule`, bash.

**Spec:** `docs/superpowers/specs/2026-12-21-macos-notification-center-design.md`. Look preview: `docs/superpowers/previews/2026-12-21-notification-center.jpg`. The preview still shows a calendar card, but the calendar was dropped.

## Global Constraints

- Read-only: `~/.local/state/omarchy/notifications/history.json` and `live.json`. Nothing under `/usr/share/omarchy` is changed.
- The plugin's own state is `~/.local/state/zml-cluj/notification-center.json`, mode 600, holding `{ "version": 1, "kept": [rows], "cleared": { key: ts } }`.
- Kept copy: newest 100 rows (`KEEP_LIMIT = 100`).
- Left out: `groupKey` starting with `toast:`; no `summary` and no `body`; `closed_reason` of `activated` or `dismissed`; cleared keys.
- Groups are by `app`, case-insensitive. Groups are ordered by their newest row, and rows within a group newest first.
- Card: icon about 34 px, title bold, time on the right, body up to 4 lines. Radius about 18 px. Column width 356 px. No panel background.
- Open and close: a slide from the right plus a fade, about 250 ms, with the curve (0.22, 1, 0.36, 1).
- IPC target `zml.notification-center` with `toggle`, `open`, `close`. Layer namespace `zml-notification-center`.
- Strings in `i18n/en.json` and `i18n/ro.json`, through `Translations`, as `zml.desktop-menu` does.
- `--no-notification-center` skips the plugin and removes an earlier copy. `uninstall.sh` removes it.
- Credit Estilo Mac Notifications (MIT, MarcianoDeHolanda) in a comment in `Center.qml`.

## Review Focus

- Omarchy rewrites `history.json` while the panel is open: the list updates without flicker, and the panel does not close.
- A row cleared in the panel, after a shell restart: it stays cleared, even while Omarchy's history still has it (pinned by a test in Task 1).
- A malformed or huge `history.json` or state file: the panel opens empty instead of failing, and the state file is rewritten cleanly (pinned by a test in Task 1).
- An `execArgv` that is not a clean JSON array of strings, or starts with `-`: it never runs (pinned by a test in Task 2).
- Two monitors: the panel opens on the focused monitor and a click elsewhere closes it (checked by hand in Task 3; only one monitor is available here).

---

### Task 1: Rows, the kept copy, groups

**Files:**
- Create: `plugins/zml.notification-center/Model.js`
- Create: `plugins/zml.notification-center/tests/loadLib.mjs` (copy of `plugins/zml.snap/tests/loadLib.mjs`)
- Test: `plugins/zml.notification-center/tests/model.test.mjs`

**Interfaces (produces):**
- `KEEP_LIMIT = 100`
- `parseRows(text: string) -> Array<row>`: a JSON array of objects, or `[]` for anything else (bad JSON, not an array, text over 2,000,000 characters). Keeps the first 100 objects that have a string `key` matching `/^[A-Za-z0-9_-]{1,120}$/` and a finite `ts`.
- `parseState(text: string) -> { kept: Array<row>, cleared: Object<key, ts> }`: anything malformed becomes `{ kept: [], cleared: {} }`. `kept` goes through the same rules as `parseRows`.
- `merge(state, live: Array<row>, history: Array<row>) -> state`: returns a new state. `kept` = the union of `live`, `history` and `state.kept`, deduplicated by `key` with the live row winning, then the history row, then the kept one. Rows whose key is in `cleared` are dropped. The result is sorted by `ts` descending and cut to `KEEP_LIMIT`. `cleared` keeps only the keys still present in `live` or `history`.
- `clear(state, keys: Array<string>, now: number) -> state`: adds each key to `cleared` with value `now` and removes it from `kept`.
- `visible(rows) -> Array<row>`: applies the "left out" rules from Global Constraints.
- `groups(rows) -> Array<{ id: string, app: string, rows: Array<row> }>`: `id` is `"app:" + app.toLowerCase()`, or `"key:" + key` when `app` is empty. Groups are ordered by their newest row, and rows within a group newest first.

- [ ] **Step 1: Write the failing tests** in `model.test.mjs`. Use rows like `{ key: "a1", app: "WhatsApp", summary: "Ana", body: "Hi", groupKey: "app:whatsapp", ts: 100, closed_reason: "expired" }`. One test for each of these:
  - `parseRows rejects junk`: `"{"`, `"{}"`, `"null"` and a 2,000,001-character string all give `[]`; a row with key `"bad key!"` is dropped.
  - `merge keeps rows Omarchy has dropped`: a state with kept `a1` merged with an empty history still has `a1`.
  - `merge prefers live over history over kept`: the same key with different `summary` values in each; the live summary wins.
  - `merge caps at 100 newest`: 120 rows with `ts` 1..120 give 100 rows, the first with `ts` 120 and the last with `ts` 21.
  - `cleared rows never come back while Omarchy still has them`: `clear(state, ["a1"], 500)`, then `merge` with `a1` still in history: `a1` is not in `kept`, and `cleared.a1 === 500`.
  - `cleared keys are forgotten once Omarchy forgets them`: `merge` with `a1` cleared but absent from live and history: `cleared` has no `a1`.
  - `parseState survives a corrupt file`: `parseState("garbage")` deepEquals `{ kept: [], cleared: {} }`.
  - `visible leaves out toasts, empty rows, clicked and closed banners`: rows with `groupKey "toast:x"`, empty summary and body, `closed_reason "activated"` and `"dismissed"` are dropped; `"expired"` and a row with no `closed_reason` (live) stay.
  - `groups by app, case-insensitive, newest group first`: rows from `WhatsApp` (ts 300, 100) and `whatsapp` (ts 200), and `Proton Mail` (ts 250). The result is 2 groups, ids `app:whatsapp` then `app:proton mail`; the WhatsApp rows come in ts order 300, 200, 100.
  - `a row with no app gets its own group`: two rows with `app: ""` give two groups.
- [ ] **Step 2: Run the tests and see them fail.** Run: `node --test plugins/zml.notification-center/tests/`. Expected: FAIL because `Model.js` is missing.
- [ ] **Step 3: Implement these functions in `Model.js`** (ES5, `.pragma library`, a header comment in the style of `zml.snap/Zones.js`).
- [ ] **Step 4: Run the tests and see them pass.** Run: `node --test plugins/zml.notification-center/tests/`. Expected: all pass.
- [ ] **Step 5: Commit**: `git commit -m "zml.notification-center: rows, kept copy and groups"`.

### Task 2: Relative time and what a click does

**Files:**
- Modify: `plugins/zml.notification-center/Model.js`
- Test: `plugins/zml.notification-center/tests/model.test.mjs`

**Interfaces (produces):**
- `relativeTime(ts: number, now: number, nowDate: Date) -> { kind: "now"|"minutes"|"hours"|"yesterday"|"weekday"|"date", value: number }`. The rules: under 60 s is `now`; under 60 min is `minutes` (floor); same local day is `hours` (floor, at least 1); the previous local day is `yesterday`; within the last 6 days is `weekday` (`value` = `getDay()`); otherwise `date` (`value` = `ts`). QML turns it into text.
- `parseExecArgv(value) -> Array<string>|null`: the same rules as Omarchy's `Security.parseExecArgv`. That means a JSON array (or an array) of 1 to 32 strings, each at most 4096 characters with no NUL, where the first is non-empty and does not start with `-`. Anything else is `null`.
- `screenshotImage(row) -> string`: the png path from an `omasnap` row's `execActions` entry `{argv: ["xdg-open", "/abs/path.png"]}`, or `""`.
- `hostOf(source) -> string`: the lower-cased `source` when it looks like a hostname (`/^[a-z0-9-]+(\.[a-z0-9-]+)+$/i`, at most 253 characters), else `""`.
- `clickAction(row, windows: Array<{address, pid, wmClass, focusOrder}>) -> { kind: "exec"|"open"|"focus"|"url"|"app"|"none", argv?, path?, address?, url?, app? }`. It picks the first of these that applies:
  1. a valid `execArgv` gives `exec`;
  2. a screenshot image gives `open`;
  3. a window whose `pid` equals `senderPid` (when non-zero) gives `focus`;
  4. the window with the lowest `focusOrder` whose `wmClass` contains `source` or `app` (lower-cased, when non-empty) gives `focus`;
  5. `hostOf(source)` gives `url` with `"https://" + host + "/"`;
  6. a `link` starting with `https://` or `http://` gives `url`;
  7. a non-empty `app` gives `app`;
  8. otherwise `none`.

- [ ] **Step 1: Write the failing tests**, one for each of these:
  - `relativeTime` with now = 2026-12-21 20:44 local: `-30 s` is `now`; `-5 min` is `{minutes, 5}`; `-2 h` is `{hours, 2}`; yesterday at 23:00 is `yesterday`; 3 days back is `{weekday, 5}` (Friday; 2026-12-21 is a Monday); 10 days back is `date`.
  - `parseExecArgv accepts a clean argv only`: `'["omarchy-update"]'` gives `["omarchy-update"]`; `'["-rf"]'`, `'[]'`, `'"ls"'`, `'[1]'`, `'["a\\u0000b"]'` and 33 elements all give `null`.
  - `screenshotImage finds the png`: a matching `omasnap` row gives the path; an `app: "other"` row gives `""`.
  - `clickAction` order: an `execArgv` wins over a matching window; a `senderPid` match gives that window's address; a class match picks the lowest `focusOrder`; `source: "web.whatsapp.com"` with no window gives `url "https://web.whatsapp.com/"`; a bare `app: "Herdr"` gives `{kind: "app", app: "Herdr"}`; an empty row gives `none`; `link: "javascript:alert(1)"` is never a `url`.
- [ ] **Step 2: Run the tests and see them fail.** Run: `node --test plugins/zml.notification-center/tests/`. Expected: the new tests fail with "is not a function".
- [ ] **Step 3: Implement them in `Model.js`.**
- [ ] **Step 4: Run the tests and see them pass.** Run: `node --test plugins/zml.notification-center/tests/`. Expected: all pass.
- [ ] **Step 5: Commit**: `git commit -m "zml.notification-center: relative time and click actions"`.

### Task 3: The panel

**Files:**
- Create: `plugins/zml.notification-center/manifest.json`. It has `id` `zml.notification-center`, `name` "Notification Center", `kinds` `["service"]`, `entryPoints.service` `"Center.qml"`, `keepLoaded` true, and `author` "zml".
- Create: `plugins/zml.notification-center/Center.qml`
- Create: `plugins/zml.notification-center/Card.qml`
- Create: `plugins/zml.notification-center/i18n/en.json`, `i18n/ro.json`

**Interfaces:**
- Consumes everything in Task 1 and Task 2.
- Produces the IPC `omarchy-shell zml.notification-center toggle|open|close`.
- i18n keys and their English text: `now` "now", `minutes` "%1m", `hours` "%1h", `yesterday` "Yesterday", `showLess` "Show less", `clear` "Clear", `empty` "No Notifications". In Romanian: "acum", "%1 min", "%1 h", "Ieri", "Arată mai puțin", "Șterge", "Nicio notificare". Weekday and date text come from `Qt.locale(I18n.formatLocale)`.

`Center.qml` has these parts:
- **Reading the files.** Two `FileView`s with `watchChanges` on Omarchy's `history.json` and `live.json`, plus one `FileView` for the state file. On any change: `state = merge(state, live, history)`, written back only when it changed. After the first write, `chmod 600` the state file with `Quickshell.execDetached`.
- **The window.** One `PanelWindow` with the namespace above, `WlrLayer.Overlay`, keyboard focus `OnDemand`, anchored on all four edges, `ExclusionMode.Ignore`, and a transparent background. It is visible only while open or animating. Its `screen` is set at open time to the focused monitor's screen.
- **Closing.** A full-window `MouseArea` closes the panel on any press outside the cards. Esc closes it, as does a Hyprland raw event `fullscreen` with data `1`.
- **The column.** A right-aligned `Flickable` column, 356 px wide, with a 10 px right margin, starting 8 px below the bar's reserved height. Each group is drawn as follows:
  - a single row is one `Card`;
  - a group of several, collapsed, is its newest `Card` with two edge rectangles peeking 7 px and 14 px below it (inset 12 px and 24 px, lighter alpha); a click expands it;
  - an expanded group has a header row with the app name, a "Show less" pill and a round × (which clears the group), then all its cards.
  - When nothing is visible, one small card shows `empty`.
- **Clicking a card.** It runs `clickAction` with the windows from `Hyprland.toplevels` (`lastIpcObject.pid`, `.class`, `.focusHistoryID`):
  - `exec`: `execDetached(argv)`;
  - `open`: `execDetached(["xdg-open", path])`;
  - `focus`: `hyprctl dispatch "hl.dsp.focus({ window = \"address:<addr>\" })"`, with the address checked against `/^0x[0-9a-f]+$/i` first (as `zml.snap/Bridge.js` does);
  - `url`: `Qt.openUrlExternally`;
  - `app`: `execDetached(["omarchy-hyprland-focus-app", app])`.

  Then it clears that row and closes the panel.
- **Animation.** On open and close, the column slides in from `x + width + 20` and fades, as in Global Constraints.
- **Credit.** The credit comment from Global Constraints.

`Card.qml` takes `row`, `iconSource`, `fallbackGlyph`, `timeText` and `showClose`, and emits `activated()` and `closeClicked()`. It is a glass rectangle (`Commons.Color.popups.background` with alpha 0.72, radius 18, a 0.5 px border at alpha 0.12) with:
- the icon on the left: the desktop entry icon from `DesktopEntries.heuristicLookup(app)` through `Quickshell.iconPath(icon, true)`, else `appIcon` when it starts with `/`, else a 34 px rounded tile in `Commons.Color.accent` with the `glyph` or the app's first letter in white;
- the title in bold and the time at the right;
- the body below, at most 4 lines with `elide`;
- the × at the top-left (-7, -7), shown on hover.

- [ ] **Step 1: Validate.** Run: `omarchy plugin validate plugins/zml.notification-center`. Expected: no errors.
- [ ] **Step 2: Load it live.** Copy the plugin to `~/.config/omarchy/plugins/`, run `omarchy-shell -q shell rescanPlugins` and `omarchy plugin enable zml.notification-center`, then `omarchy restart shell`. (Disable/enable alone keeps the old QML cached; see the zml.frame ledger.) Send test notifications with `notify-send -a WhatsApp Ana "Ajungi la 8?"`, `notify-send -a WhatsApp Radu "Prezentarea"` and `notify-send -a Herdr Herdr "Build finished"`, then wait for them to expire.
- [ ] **Step 3: Look at it.** Run `omarchy-shell zml.notification-center open`, then `grim -g "<right 400x700 of the screen>"` into the scratchpad, and read the image. Expected: a WhatsApp stack with its edges showing, a Herdr card, glass cards, no panel background, the relative times, and the cards matching the preview's look. Check a click on the stack expands it (`hyprctl dispatch` cannot click: use `ydotool` if present, otherwise ask the user to click once and describe what they see). Check Esc closes it. Fix spacing against the preview and commit the fixes.
- [ ] **Step 4: Persistence.** Clear one card, run `omarchy restart shell`, then open the panel: the cleared card stays gone. Check that `stat -c %a ~/.local/state/zml-cluj/notification-center.json` gives `600`.
- [ ] **Step 5: Commit**: `git commit -m "zml.notification-center: the panel"`.

### Task 4: Clock, blur, install

**Files:**
- Modify: `plugins/zml.clock/BarWidget.qml`. In the `onPressed` left-click branch: when `notificationCenter.loaded` is true, run `Quickshell.execDetached(["omarchy-shell", "zml.notification-center", "toggle"])`; otherwise `root.togglePanel()`. `notificationCenter` is a `FileView` on `~/.config/omarchy/plugins/zml.notification-center/manifest.json` with `watchChanges` and `printErrors: false`. Add `import Quickshell` and `import Quickshell.Io` if they are missing.
- Modify: `hypr/looknfeel.lua`. Inside the zml-cluj block, add `hl.layer_rule({ match = { namespace = "^zml-notification-center$" }, blur = true, ignore_alpha = 0.3, no_anim = true })`. `no_anim` is there because the QML does the slide.
- Modify: `install.sh`: `--no-notification-center` with `SET_NC=1`, the usage line, the skip-and-remove branch in the plugin loop next to the snap and frame branches, and an enable block next to the others.
- Modify: `uninstall.sh`: add `zml.notification-center` to the plugin id list.
- Modify: `README.md`:
  - a "What you get" row: `| **Notification Center** | Click the date and time in the menu bar: your notifications slide in from the right as glass cards, stacked per app, kept until you clear them. |`;
  - the option row;
  - the manual enable step;
  - a screenshot `screenshots/notification-center.png` (a grim capture of the open panel, right 420×700 of the screen).

- [ ] **Step 1: Check the clock by hand.** Restart the shell. Expected: a left click on the clock opens the panel and a second click closes it. Run `omarchy plugin disable zml.notification-center`, move the plugin folder away, and restart the shell: the left click opens the calendar again. Put the folder back.
- [ ] **Step 2: Check the blur.** Run `hyprctl reload`, open the panel and take a screenshot. Expected: the wallpaper is blurred behind the cards.
- [ ] **Step 3: Check the installer.** Run `bash -n install.sh uninstall.sh`. Then run the plugin section alone with `omarchy` stubbed, as for zml.frame, for `SET_NC=1` and `0`. Expected: enabled in one case, removed in the other. Then run the full `./install.sh`; the user allowed this. Expected: exit 0, and `zml.notification-center` enabled.
- [ ] **Step 4: Run all tests.** Run: `node --test plugins/*/tests/`. Expected: all pass.
- [ ] **Step 5: Commit**: `git commit -m "Install zml.notification-center; the clock opens it"`.
