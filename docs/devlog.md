# Devlog

What was built for Omarchy in zml-omarchy (zml-cluj until 2027-01-01), and why: raw material for a YouTube
video. Newest first. Every change gets an entry: what, why, what to show on
camera, commits.

## 2027-01-01 - Renamed from zml-cluj to zml-omarchy
- **What:** the repo, the state and share folders, the font and cursor files and the icon units are now called `zml-omarchy`. Plugin ids (`zml.snap` and so on) and `zml-perf.lua` stay.
- **Why:** the new name says what it is for. Done before the video is published, so the
  address shown in it is the final one.
- **How:** `migrate.sh` moves old data and renames old config blocks in place, keeping everything else byte for byte. `./install.sh` runs it, and `./uninstall.sh` runs it too, so an old install can still be undone.
- **To show on camera:** running `./install.sh` on an old install, and the new name in `~/.local/state/`.

## 2027-01-01 - App switcher: the chosen app gets the keyboard
- **Found while filming:** opened with the MX Master button and confirmed with Enter,
  the switcher brought the chosen window to the front, but typing still went to the
  old one. With Super+Tab it worked.
- **Why:** when the switcher closes, Hyprland focuses the previous window again. Our
  own "focus this one" sometimes came before that and was lost.
- **Fix:** the chosen window is focused once Hyprland says the switcher is gone.
- **To show on camera:** thumb button, Enter, and the name in the bar changes.

## 2027-01-01 - The installer works on a fresh Omarchy
- **Found while filming:** on a clean demo desktop `./install.sh` stopped at
  "plugin 'zml.app-switcher' is not known". On a computer where the plugins had
  been installed once, it never showed.
- **Why:** the running shell only knows the plugins it has already looked at, and
  the installer asked it to look again too late.
- **Fix:** ask before turning on the first plugin. Checked on a clean home:
  the install goes through to the end.
- **A second, rarer stop:** the installer and the running bar sometimes create the
  same blur file at the same moment, and the install ended there. That step is now
  tried again.
- **And a quiet one:** windows still tiled after the install. Omarchy keeps the old
  layout on a workspace with open windows, such as the one the installer runs in. That
  workspace is now switched too.
- **To show on camera:** the plain desktop turning into the Mac-style one while
  the installer runs.

## 2027-01-01 - Terminal: no stray characters after `tips`
- **Found while filming:** choosing a command in `tips` left `^[[0n` above it.
- **Why:** to put the command on the prompt, the script asks the terminal a
  question, and the answer came before bash was ready to read it, so it was printed.
- **Fix:** the prompt itself asks, when bash is ready. The first fix (hiding what is
  typed for a moment) left it hidden for the next command; a test caught it.
- **To show on camera:** `tips`, type "folder", Enter.

## 2027-01-01 - WhatsApp in the menu bar (optional)
- **Asked for:** install and configure OmaWhatsApp, then add it to the package.
- **What:** `./install.sh --whatsapp` adds the plugin and builds the `wacli` it
  needs (47 seconds here, and the same file bit for bit each time). Not on by
  default: it is someone else's code and an unofficial client.
- **Problem:** the QR code never appeared, only a harmless warning about storage.
  WhatsApp was refusing the plugin's `wacli` as outdated (405) and the app didn't
  show it. The installer now asks for a QR code itself before finishing.
- **Fix:** same source and patches, newer WhatsApp library, every version pinned.
- **To show on camera:** Super+Space, OmaWhatsApp, a quick reply from the bar.
  Use the plugin's demo (`omawhatsapp tui --demo`), not real chats or a real QR
  code.

## 2027-01-01 - Terminal: folders appear while you type a path
- **Asked for:** in `cd /home/.../omarchy`, see where you can go next.
- **What:** the folders (and files, for commands that take files) show up under
  the line, side by side. Tab or Down enters the list, arrows move, Enter opens,
  Esc closes. Plain bash, no extra program.
- **Chosen from a preview:** side by side, like the welcome; the other option
  was one under the other.
- **Problems on the way:**
  - Enter has two jobs: take the folder, or run the command. It is a two-part
    key whose first part decides what the second one does.
  - All tests passed, yet reading the code found four bugs: columns shifting
    when a folder was chosen, Right landing on the wrong one, `cd x/..` listing
    the wrong folder, Tab completing twice. Each now has a test.
  - The local model found a mistake in a test and said so instead of working
    around it.
- **Tighter columns (from the user's screenshot of `~/.config`):** one long name
  spread every column. Now the longest tenth is cut when the list doesn't fit.
- **Speed:** 2-5 ms per key; about 80 ms in a folder with 3500 files.
- **To show on camera:** `cd ~/.config/omarchy`, Tab through the list, Enter to go
  deeper, Enter again to go there. Then `cat ` to see files.

## 2027-01-01 - Terminal welcome: it follows the window
- **Reported by the user, with screenshots:** after making the window smaller,
  the folder row was broken ("W / ork") or shifted to the right.
- **Why:** the folders filled the whole width, and a terminal only re-wraps what
  was already printed.
- **Fix:** folders keep to a block in line with the commands, and until the
  first command runs the welcome is laid out again at every resize, keeping
  what you typed. After that, or after Ctrl+L, nothing is redrawn.
- **How:** bash can't redraw its own prompt from a resize signal, so the script
  asks the terminal a harmless question and its answer acts as a key press.
- **To show on camera:** type `cp -r`, don't press Enter, and drag the window
  narrow and wide.

## 2027-01-01 - Terminal welcome: name, IP and folders
- **Asked for:** the OS version, the local IP and the folders on opening, then
  the OS name bigger, in ASCII style.
- **Choosing the look:** the official Omarchy block logo was "too heavy"; five
  light fonts were drawn next to each other and thin rounded lines won.
- **Problems on the way:**
  - Asking Omarchy for its version took 45 ms, and looking through all 984
    installed packages 11 ms. Looking only for Omarchy's own takes 1 ms.
  - Folder columns didn't line up and no test noticed; now one does.
  - The local model reported a test that depended on the system language instead
    of bending the code to it.
- **To show on camera:** the heavy logo next to the thin one; open a terminal at
  home, then Super+Enter from a project: the folders change.
- **Before filming:** the local IP and folder names are on screen; `tips off`
  hides them.

## 2027-01-01 - Terminal: hints while typing, welcome and `tips`
- **Starting point:** "I open foot and... nothing." The terminal looked empty,
  but most of what was missing was already installed and just invisible.
- **Turning point 1:** a plain table of commands helped more than any new
  feature, so the table went into the terminal (welcome and `tips`).
- **Turning point 2:** what the user really wanted was to see, while typing,
  what a command does and its parameters, in very few words.
- **Rule:** only foot and what Omarchy ships. ble.sh, inshellisense and fish
  were looked at and dropped. Claude Code commands were dropped too: universal
  commands only.
- **Built:** hints under the line, a system line and six commands on opening,
  searchable `tips`, `hints off` / `tips off`, `--no-terminal`.
- **How it was made:** Claude wrote the design, the plan and the tests; the
  local model (muse1.5-coder-128k on the NAS, through `pi`) wrote the code in
  six tasks, 3 to 9 minutes each (the first wasn't timed); Claude reviewed and
  corrected it.
- **Problems on the way:**
  - The hint covered the line at the bottom of the window. Fix: make room first.
  - Tab and Up lost their place. Fix: the first press gives the keys back to bash.
  - One test was wrong, and the local model bent Backspace to satisfy it.
    Reading the code caught it; the passing tests didn't.
  - A damaged block in `~/.bashrc` could have cost the lines after it.
- **To show on camera:** an empty foot window, then the new one; type `c`, `cp`,
  `cp -r` slowly; drag the window narrow and wide; `tips`, type "folder", Enter.
  Before: `previews/2027-01-01-terminal-welcome.png` (mockup). After:
  `previews/2027-01-01-terminal-welcome-real.png`, in `docs/superpowers/`.
- **Commits:** `git log --oneline master..terminal-welcome`.
- **Known limits:** after a resize the hint is redrawn on the next key; pasted
  text gets its hint on the next key; no hints in tmux, Herdr or vi mode.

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
