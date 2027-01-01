# Devlog

What was built for Omarchy in zml-cluj, and why: raw material for a YouTube
video. Newest first. Every change gets an entry: what, why, what to show on
camera, commits.

## 2027-01-01 - Terminal: welcome and `tips` (design)
- **Starting point:** "I open foot and... nothing." The terminal looked empty,
  but most of what was missing was already installed and just invisible.
- **Looked at:** two community dropdown/tab plugins, Omarchy's Quake console,
  Herdr, the foot wiki and the Claude Code docs.
- **Turning point:** a plain table of commands helped more than any new
  feature, so the table goes into the terminal.
- **Design:** system line, six commands on opening, searchable `tips`.
- **To show:** an empty foot window, then the same window with the welcome.
  Mockup: `docs/superpowers/previews/2027-01-01-terminal-welcome.png`.
- **Changed in review:** the first mockup listed Claude Code commands. Dropped:
  this is for everyone on Omarchy, so only universal commands stay.
- **Status:** design approved, not built yet.

## Earlier work, from the git history
Dates and commits are from git. The "why" and the shots for these still need
to be filled in; designs for some are in `docs/superpowers/specs/`.

### 2026-12-09
- Initial commit: zml-cluj Omarchy customizations (`ce05153`)
- Add screenshots to the README (`1ea553f`)
- Add theme palette previews to the README (`e5d5cc3`)
- Add the right-click desktop menu screenshot (`91b70f8`)

### 2026-12-14
- Add macOS-like mouse settings and MX Master 3S gesture button (`4f0fd02`)
- Add MX Master 3S gestures, for every paired MX Master 3S (`81cda27`)
- Use Inter at macOS sizes for the interface (`f775325`)
- Design: macOS cursor, GTK theme and shortcuts (`c0138b7`)
- Plan: macOS cursor, GTK theme and shortcuts (`91e4992`)
- Add macOS shortcuts: Cmd+Space apps, Cmd+Shift+3/4/5, Ctrl+Cmd+Q, Cmd+H, Alt+Cmd+Esc (`b50fbe5`)
- Add the macOS cursor (apple_cursor) (`a6abfa2`)
- Add the WhiteSur GTK theme, kept across theme switches (`38a6f27`)
- Guard force quit against pid <= 1; uninstall gives GTK the current theme's Adwaita (`263eeb7`)
- Dock guard: restart the shell after unlock if the dock went missing (`693f796`)
- Glass Coast: a desert photo as the default wallpaper (`81065cd`)
- Active window: measure the label with TextMetrics, fixing a binding loop (`c3ba751`)
- Dock dots: center the dots between the icons and the shelf's edge (`acbfff6`)
- Dock dots: 3 px dots that clear round icons like Chrome's (`30238ed`)
- Draw every icon at 206 of 256 px and make the dock dots bigger (`ccf28fb`)
- Ignore Python bytecode caches (`8923f50`)
- Redraw the WhiteSur icon set when an app is installed or removed (`ac0f32a`)

### 2026-12-15
- Mouse: stop the cursor jumping when a window is minimized (`68317e5`)

### 2026-12-21
- Design: macOS-style window tiling (zml.snap) (`5101d6a`)
- Plan: macOS-style window tiling (zml.snap) (`59d5670`)
- zml.snap: zone geometry and hit tests (`599a7de`)
- zml.snap: pre-tile memory and Lua bridge (`860a29f`)
- zml.snap: Ctrl+Alt shortcuts for halves, fill, center and arrangements (`68acdaa`)
- zml.snap: drag windows to edges and corners, with an outline preview (`fed6895`)
- zml.snap: Window menu from the app name in the bar (`4516bcf`)
- Install zml.snap: macOS-style window tiling (--no-snap to skip) (`61182be`)
- zml.snap: fixes from review (`74bad99`)
- zml.snap: detect window drags through window.active (`673c331`)
- zml.snap: fix the remaining minor issues (`3beff4b`)
- README: window tiling screenshot; outline in the theme's accent color (`b03a656`)
- zml.snap: Alt during a drag; Chrome with the system title bar (`b58f3f0`)
- README: Option (Alt) + drag shows the tiling outline at once (`c7af0fc`)
- Design: macOS-style screen corners (zml.frame) (`207d7f3`)
- Plan: macOS-style screen corners (zml.frame) (`065fd34`)
- zml.frame: continuous corner geometry (`cdcd012`)
- zml.frame: rounded black top screen corners (`7b45ee0`)
- Install zml.frame: rounded top screen corners (--no-frame to skip) (`295486e`)
- zml.frame: keep the corners for maximized windows (`6968de9`)
- Design: macOS-style Notification Center (zml.notification-center) (`a5f9bd9`)
- Design: Notification Center without the calendar widget (`3722c0a`)
- Plan: macOS-style Notification Center (zml.notification-center) (`aa2cc02`)
- zml.notification-center: rows, kept copy and groups (`ae81e63`)
- zml.notification-center: relative time and click actions (`bd93fcd`)
- zml.notification-center: the panel (`b71d5c4`)
- Install zml.notification-center; the clock opens it (`69db2e8`)
- zml.notification-center: fixes from review (`a1a758c`)
- zml.notification-center: launch apps on click, exact class first, calendar weeks (`7475017`)
- zml.notification-center: calendar, Clear All, and the small fixes (`68e341a`)
- Weeks start on Monday in both calendars (`4650926`)

### 2026-12-26
- Add dry‑run support, backup, logging, and documentation updates (`4d872ff`)
- all good (`191e1c0`)

### 2026-12-28
- Fix: ensure all configuration steps are skipped during dry run and update zone test assertions (`bf07b7b`)
- Docs: Overhaul README.md for better readability (`c2ff784`)
- Fix: install.sh dry-run and real-install bugs (`4d870d7`)
- Fix: honour --whitesur and --no-cursor in install.sh (`6d0ebe6`)
- install.sh: validate --theme value immediately after parsing (`c5dc9b3`)
