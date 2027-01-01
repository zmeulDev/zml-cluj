# zml-omarchy

A macOS-style look and feel for [Omarchy](https://omarchy.org/): a light theme, flat squircle app icons, a menu-bar-style top bar, a Super+Tab app switcher, open-app dots under the dock, and floating windows.

Tested on Omarchy 4.6.0.

![Desktop with the Glass Coast theme, floating windows and the dock](screenshots/desktop.jpg)

| Super+Tab app switcher | Dock with open-app dots |
|---|---|
| ![App switcher](screenshots/switcher-closeup.png) | ![Dock](screenshots/dock.png) |

| Right-click desktop menu |
|---|
| ![Desktop menu](screenshots/desktop-menu.png) |

**Window tiling:** a window tiled to the left half, and a second one dragged to the bottom-right corner, where the outline shows the quarter it will fill.

![Window tiling: a window on the left half, another dragged to the bottom-right corner with its outline](screenshots/tiling.jpg)

**Notification Center:** click the date and time in the menu bar; notifications are stacked per app as glass cards, with the calendar below.

![Notification Center: a Herdr notification, a WhatsApp stack and the month's calendar as glass cards under the menu bar](screenshots/notification-center.png)

More: [app switcher over the full desktop](screenshots/app-switcher.jpg), [desktop menu over the full desktop](screenshots/desktop-menu.jpg).

| Glass Coast palette | Clean Slate palette |
|---|---|
| ![Glass Coast theme preview](screenshots/theme-glass-coast.png) | ![Clean Slate theme preview](screenshots/theme-clean-slate.png) |

---

## What you get

| Part | What it does |
|---|---|
| **Glass Coast theme** | Light macOS-like palette (`#F5F5F7` background, `#1D1D1F` text, blue accent) with a desert photo as the default wallpaper and four coastal/landscape ones. |
| **Clean Slate theme** | Optional minimalist light theme: off-white, charcoal and a slate-blue accent. |
| **Squircle icons** | Every app icon from Omarchy's Papercraft set redrawn as a white glyph on a flat, colored, rounded-square tile. |
| **Menu bar** | Omarchy menu at top left, the focused app's name in bold beside it, status icons on the right, clock at the far right (`Wed 9 Dec  21:17`), glassy background, no workspace numbers. |
| **App switcher** | Hold Super, tap Tab to cycle open apps (most recent first), release Super to switch. Shift+Tab goes back, Esc cancels. |
| **Dock dots** | A dot under every dock app with open windows, and a wider accent pill under the focused app. Icons are drawn at macOS's icon-grid size (206 of 256 px) to leave room for the dots under them. |
| **Desktop menu** | Right-click the desktop for a menu: New Terminal, Open Files, New Browser Window, Change Wallpaper…, Themes…, Take Screenshot…, Omarchy Menu…, About This Computer. In English or Romanian, following Omarchy's language. |
| **Dock** | Bottom, glassy, always visible. If the dock doesn't come back after the screen turns off (an Omarchy shell glitch when the monitor disconnects while locked), a small guard restarts the shell once you unlock. |
| **Windows** | Floating by default (like macOS) with rounded corners. |
| **Notification Center** | Click the date and time in the menu bar: your notifications slide in from the right as glass cards, stacked per app and kept until you clear them, with the month's calendar below. Click one to go to its app (opening it if needed); Clear All clears an app's stack. |
| **Screen corners** | The top two corners of the screen rounded in black, like a MacBook display and the macOS menu bar, with Apple's continuous curve. Hidden when a window is full screen. |
| **Window tiling** | Like macOS Sequoia: drag a window to the left or right edge for half the screen, to a corner for a quarter, to the top edge to fill the screen; an outline shows where it goes, at once if you hold Option (Alt). Ctrl+Alt shortcuts, and a Window menu when you click the app name in the menu bar. |
| **Font** | [Inter](https://rsms.me/inter/), the open font closest to macOS's SF Pro, at macOS's 13px: apps, menus, popups, the menu bar app name and the clock. Terminals keep JetBrains Mono. |
| **Terminal** | In foot, a few words under the line you type: what the command does and its most used parameters (`cp -r` shows "folders too"). While you type a path, the folders and files that can come next appear too: Tab or Down enters the list, arrows move, Enter opens, Esc closes. New windows open with Omarchy's name and version in thin line art, the local IP, memory, disk, CPU temperature and uptime, the folders you're in, and six handy commands. `tips` searches the whole list; `tips off` and `hints off` turn each part off. Plain bash, nothing extra to install. |
| **Cursor** | [apple_cursor](https://github.com/ful1e5/apple_cursor), an open-source cursor drawn after macOS's, at size 24. |
| **GTK theme** | [WhiteSur](https://github.com/vinceliuice/WhiteSur-gtk-theme) for GTK windows and dialogs (Open/Save in Chrome, Disks…), light or dark with the Omarchy theme. Qt apps (Folio, Plain…), Flutter apps (LocalSend) and libadwaita apps (Papers) keep their own look. |
| **Text size 13** | Makes the dock icons 39px (the dock's size follows the text size). |
| **Mouse** | Adaptive pointer acceleration and click-to-focus, like macOS: a window comes forward only when you click it, while scrolling still goes to the window under the cursor. The cursor never jumps on its own. |
| **MX Master 3S** (optional) | With `--mx-master`, the gesture button under the thumb works like in Logi Options+ on a Mac: click for the app switcher, hold and move for the app library, minimize, and the previous or next workspace (through Solaar). |
| **WhatsApp** (optional) | With `--whatsapp`, [OmaWhatsApp](https://github.com/MoizIbnYousaf/Omarchy-Whatsapp) in the menu bar: chats, quick replies and notifications in your theme. An unofficial client; read [whatsapp/README.md](whatsapp/README.md) first. |
| **Keybindings** | Super+Tab / Super+Shift+Tab open the app switcher, and the macOS shortcuts below work with Super as Cmd. Super+number workspace keys are removed. |

## Requirements

- Omarchy 4.x (Hyprland with the Lua config, and the Quickshell-based Omarchy shell)
- `jq`, `python3`, `curl` and ImageMagick (`magick`). All ship with Omarchy.
- Internet access during install, to download the wallpapers

## Installation

```bash
git clone https://github.com/zmeulDev/zml-omarchy.git
cd zml-omarchy
./install.sh
```

### Options

| Option | Effect |
|---|---|
| `--dry-run` | Run a dry run: no changes will be made. |
| `--theme clean-slate` | Switch to Clean Slate instead of Glass Coast (both are installed either way). |
| `--no-text-size` | Keep your current text size. |
| `--no-floating` | Keep your current window layout (tiling). |
| `--keep-workspace-keys` | Keep the Super+number workspace keybindings. |
| `--no-bar` | Leave your top bar layout alone. |
| `--whitesur` | Use macOS Big Sur-style [WhiteSur](https://github.com/vinceliuice/WhiteSur-icon-theme) icons in the dock and apps instead of Squircle (see below). |
| `--no-mouse` | Leave your mouse settings alone. |
| `--no-font` | Keep your current interface font. |
| `--no-cursor` | Keep your current cursor. |
| `--no-gtk` | Keep your current GTK theme. |
| `--mx-master` | Install Solaar and set up the Logitech MX Master 3S gesture button and gestures (see below). Asks for your password. |
| `--whatsapp` | Add OmaWhatsApp and build the `wacli` it needs, one that WhatsApp accepts (a minute or so; asks for your password). |
| `--no-snap` | Leave out window tiling (the `zml.snap` plugin and its Ctrl+Alt shortcuts). |
| `--no-frame` | Leave out the rounded screen corners (the `zml.frame` plugin). |
| `--no-notification-center` | Leave out Notification Center (the `zml.notification-center` plugin); a click on the clock opens the calendar instead. |
| `--no-terminal` | Leave out the terminal hints, the welcome and `tips`. |

The installer backs up everything it changes first: `~/.config/omarchy/shell.json`,
`~/.config/hypr/bindings.lua`, `looknfeel.lua` and `hyprland.lua`, `~/.bashrc`, any plugins with the same names, and your theme,
icon, layout, corner and text-size settings. The backup goes to
`~/.local/state/zml-omarchy/backup-<timestamp>/`, and `~/.local/state/zml-omarchy/latest`
points at the newest one. Running it again is safe.

## Renamed from zml-cluj

This repo was called `zml-cluj` until 2027-01-01. Old GitHub links redirect to the new name. Running `./install.sh` once moves an old install to the new name: data, config blocks, font and cursor files and the icon units are renamed, and nothing else is changed.

---

## What the installer does (Step-by-Step)

If you'd rather do it by hand, these are the same steps the script performs:

1. **Themes**: Copy `colors.toml` and wallpapers from `themes/<name>/` to `~/.config/omarchy/themes/<name>/`. Download the wallpapers listed in `wallpapers.txt`.
2. **Icons**: Run `python3 icons/make_squircle.py` to generate the squircle icon set in `~/.config/omarchy/icons/squircle/`.
3. **Plugins**: Copy `plugins/zml.*` to `~/.config/omarchy/plugins/` and enable them via `omarchy plugin enable`.
4. **Bar**: Set the glassy background and `bar.layout.left` to `omarchy.menu` and `zml.active-window` in `~/.config/omarchy/shell.json`. Move other widgets to `right` and set `zml.clock` last. Remove `omarchy.workspaces`.
5. **Dock**: Set position to `bottom`, background to `glassy`, and visibility to `always` via `omarchy dock`.
6. **Keybindings**:
    - Copy `hypr/hide-app.sh` to `~/.local/share/zml-omarchy/hide-app.sh` (executable).
    - Append `hypr/bindings.lua` and `hypr/snap-bindings.lua` to `~/.config/hypr/bindings.lua`.
    - Run `hyprctl reload`.
    - Append `hypr/looknfeel.lua` to `~/.config/hypr/looknfeel.lua`.
    - Copy `hypr/zml-perf.lua` to `~/.config/hypr/` and add `require("hypr.zml-perf")` to `~/.config/hypr/hyprland.lua`.
    - Append `hypr/input.lua` to `~/.config/hypr/input.lua`.
    - Install Inter font and set `font-name` to `Inter 9` via `gsettings`.
    - Copy `uwsm/20-zml-omarchy-font` to `~/.config/uwsm/env.d/`.
    - Extract `macOS` cursor to `~/.local/share/icons/`, set via `gsettings`, copy `uwsm/21-zml-omarchy-cursor` to `~/.config/uwsm/env.d/`, and run `hyprctl setcursor macOS 24`.
    - Extract WhiteSur themes to `~/.themes/`, copy `hooks/whitesur-gtk.sh` to `~/.config/omarchy/hooks/theme-set.d/`, and run it.
7. **Windows & Text**: Run `omarchy hyprland corners rounded`, `omarchy hyprland workspace layout default floating`, and `omarchy display text size 13`.
8. **Apply**: Run `omarchy theme set glass-coast`, `omarchy icons set squircle`, and `omarchy restart shell`.

---

## Using it

- **Switch apps**: Hold Super and tap Tab. Release Super to go to the selected app. Tap Tab again to move right, Shift+Tab to move left. Esc cancels. Clicking an icon or pressing Enter also switches.
- **Desktop menu**: Right-click the bare desktop. Use the arrow keys and Enter, or click. Esc or a click elsewhere closes it. Double-clicking the desktop does nothing; the wallpaper and theme pickers are in the menu.
- **Move or resize a floating window**: Hold Super and drag with the left mouse button to move it, or the right button to resize it.
- **Tile windows**: Drag a window by its title bar (or with Super) to an edge and pause: an outline shows where it will go, and letting go puts it there. Left or right edge: half the screen; a corner: a quarter; the top edge: the whole screen. Hold Option (Alt) while dragging and the outline shows at once, with no pause, as on the Mac. Drag a tiled window away and it gets its old size back.
- **macOS shortcuts**: Super+Tab / Super+Shift+Tab open the app switcher. The shortcuts below work with Super as Cmd. Super+number workspace keys are removed.

| Keys | Does |
|---|---|
| Super+Space | Search apps, like Spotlight |
| Super+Alt+Space | Omarchy menu (was Super+Space) |
| Super+Shift+3 | Screenshot of the whole screen, saved |
| Super+Shift+4 | Screenshot of a region |
| Super+Shift+5 | Capture menu (screenshots and screen recording) |
| Super+Ctrl+Q | Lock the screen |
| Super+H | Hide the app: its windows on this workspace go to the dock |
| Super+Alt+Esc | Force quit the focused app |

- **Change theme**: `omarchy theme set clean-slate` or `omarchy theme set glass-coast`. The icons keep their own colors in every theme.

## WhiteSur icons (optional)

With `--whitesur`, the installer:

1. Downloads [WhiteSur](https://github.com/vinceliuice/WhiteSur-icon-theme) and installs it for your user only (`~/.local/share/icons`, about 200 MB, no root needed).
2. Builds an Omarchy icon set with `icons/make_whitesur.py` and switches to it (`omarchy icons set whitesur`). Only system apps get WhiteSur icons: Omarchy's own apps (Files → Finder, Write, Calculator, cliamp → music player, Agent → brain, Game Vibes…) and system utilities (disks, printers). Every other app (Chrome, Spotify, Slack…) keeps the icon its developer made. The dock's Browser and Terminal show the default browser's and terminal's own icons; run the script again after changing either default. Every icon in the set, WhiteSur's or the app's own, is drawn at the same visible size (206 of 256 px, like macOS), so all dock icons line up and leave room for the dots. A systemd user unit (`zml-omarchy-icons.path`) watches the application directories and redraws the set about ten seconds after an app is installed or removed, so a new app's icon joins it on its own. `./uninstall.sh` removes the unit.
3. Installs `hooks/whitesur-icons.sh` as a `theme-set` hook. It makes GTK and Qt apps use WhiteSur-light (light themes) or WhiteSur-dark (dark themes). Omarchy sets Adwaita on every theme switch, so the hook puts WhiteSur back each time.

Switch between icon sets at any time with `omarchy icons set squircle` or `omarchy icons set whitesur`. To pick different WhiteSur icons for system apps, edit `SYSTEM` in `icons/make_whitesur.py`, then run it again and `omarchy icons set whitesur`.

## Mouse and the MX Master 3S

`hypr/input.lua` sets the mouse to behave like on a Mac: adaptive acceleration (the pointer goes further the faster you move), and click-to-focus (`follow_mouse = 2`), so moving over a window doesn't bring it forward, but the scroll wheel still scrolls whatever is under the cursor. The scroll direction stays classic (`natural_scroll = false`); set it to `true` in `~/.config/hypr/input.lua` for macOS's "natural" direction. The cursor also never moves by itself (`cursor.no_warps = true`): Hyprland otherwise jumps it to the center of the window that takes focus, for example after you minimize a window.

With `--mx-master`, the installer also:

1. installs [Solaar](https://github.com/pwr-Solaar/Solaar) (`omarchy pkg add solaar`),
2. puts the gesture button in Solaar's "Mouse Gestures" mode for every MX Master 3S, including ones paired later or turned off right now (`solaar/mx-master.py on` edits `~/.config/solaar/config.yaml`),
3. copies `solaar/rules.yaml` to `~/.config/solaar/`,
4. starts Solaar hidden at login (`hypr/autostart.lua`, appended to `~/.config/hypr/autostart.lua`).

| Gesture button | Does |
|---|---|
| Click | App switcher. Click again to move along, click an app or press Enter to switch, Esc cancels. |
| Hold, move up | App library (`omarchy-menu toggle apps`), like Launchpad. |
| Hold, move down | Minimize the window to the dock. |
| Hold, move left / right | Previous / next workspace, like switching Spaces. |

Change what each does in `~/.config/solaar/rules.yaml`, then restart Solaar (`pkill solaar; solaar --window=hide &`). The other buttons need nothing extra: back and forward, the thumb wheel (sideways scrolling) and the button behind the wheel (switches the wheel between clicks and free spin) work as they come.

## Font

macOS uses SF Pro at 13 points, which on a non-Retina screen is 13 pixels. SF Pro's license only allows it on Apple devices, so zml-omarchy uses [Inter](https://rsms.me/inter/), the open font closest to it, at the same size:

- **Apps (GTK, Chrome's interface):** `Inter 9`. Omarchy's text size 13 scales GTK text by 1.09, so 9pt comes out at about 13px.
- **Shell menus, popups, the app switcher, the menu bar app name and the clock:** Inter, through `OMARCHY_MENU_FONT` (`uwsm/20-zml-omarchy-font`, read at login). The clock is `zml.clock`, a copy of Omarchy's clock that uses this font.
- **Terminals and the rest of the bar:** the Omarchy shell draws its bar in the `monospace` font (JetBrains Mono), and has no setting to change that without changing terminals too, so the other bar widgets keep it.

Restart Chrome and other open apps to see the new font in them.

## Animations and blur

`hypr/looknfeel.lua` makes window animations shorter and firmer, closer to macOS (windows open in about 220 ms instead of 330, close in 100 ms). `hypr/zml-perf.lua` renders blur in one pass instead of two, which looks nearly the same at about half the GPU cost: worth it on integrated graphics driving a large or high-refresh display. It also floats Chrome and other Chromium browsers from their first frame: Omarchy opens them tiled, so on a floating workspace they flashed full-screen and then jumped into place. Change the speeds (tenths of a second) in `~/.config/hypr/looknfeel.lua`.

## Customizing

- **Icon tile colors:** edit `EXPLICIT` in `icons/make_squircle.py` (for example `"folio": "blue"`), then run `python3 icons/make_squircle.py && omarchy icons set squircle`. Apps not listed get a color picked from their name.
- **Dock size:** run `omarchy display text size <9-20>`. Dock icons are 3px bigger for each step (12 gives 36px, 13 gives 39px, 14 gives 42px). This also changes all text, the bar and the terminal font.
- **Gap between dock icons and dots:** `centerFromEdge` in `plugins/zml.dock-dots/DockDots.qml`. A smaller value moves the dots further from the icons.
- **Clock format:** `omarchy bar set zml.clock format "ddd d MMM  h:mm AP"` for a 12-hour clock.
- **Workspace numbers back on the bar:** `omarchy bar put omarchy.workspaces --after omarchy.menu`.

After editing a plugin's files, run `omarchy restart shell` to load the change.

## Uninstall

```bash
./uninstall.sh                # restores the backup from the latest install
./uninstall.sh --keep-themes  # same, but keeps the two themes
```

This removes the plugins, the icon set, the keybinding, mouse and terminal blocks (your other changes to `~/.bashrc` stay) and the MX Master gesture button rule (the solaar package stays installed). It then restores your previous `shell.json` (bar and dock), theme, icon set, window layout, corners and text size.

## How it works, and known limits

- **The menu bar app name** comes from `zml.active-window`, a copy of Omarchy's built-in active-window bar widget changed to show the app's name (from its desktop entry) in bold. Hover over it to see the full window title.
- **The app switcher** (`zml.app-switcher`) is a shell overlay plugin. Super+Tab runs `omarchy-shell shell summon zml.app-switcher '{\"step\":1}'`. A second press while it's open moves the selection. It lists apps rather than windows, grouped by window class in focus-history order from `hyprctl clients -j`. Minimized windows are brought back. If you tap Super+Tab very quickly, the panel can appear after Super is already released and stay open. Press Esc or Super to close it.
- **The dock dots** (`zml.dock-dots`) leave Omarchy's dock untouched. They are drawn in a thin strip along the dock's screen edge that clicks pass straight through. To group windows into apps the same way the dock does, the plugin imports the dock's own `/usr/share/omarchy/shell/plugins/dock/DockModel.js`. It copies the dock's sizing, so **an Omarchy update that changes the dock's size or spacing can misalign the dots** until `DockDots.qml` is updated. If you drag a non-pinned app to a new spot in the dock, the dots catch up after you pin it or restart the shell.
- **The desktop menu** (`zml.desktop-menu`) puts a clear layer between the wallpaper and the windows, so it only gets clicks on the bare desktop. Because it covers Omarchy's own desktop clicks, the double-click shortcuts for the wallpaper and theme pickers are turned off; the menu's Change Wallpaper… and Themes… items replace them. Menu items are listed in `entries` in `DesktopMenu.qml`, and their labels are in `i18n/en.json` and `i18n/ro.json`.
- **Why not a modified dock?** Omarchy gives user plugins a restricted interface. A cloned dock can't read the dock settings, launch apps through the app library, or save pins. That's why the dots are a separate overlay.

## Repository layout

```
install.sh / uninstall.sh
migrate.sh            moves an old zml-cluj install to the zml-omarchy name
themes/glass-coast/   colors.toml, wallpapers.txt (sources), backgrounds/0-desert.jpg (default wallpaper)
themes/clean-slate/   colors.toml, wallpapers.txt (sources)
icons/make_squircle.py   builds the Squircle icon set from Omarchy's Papercraft templates
icons/make_whitesur.py   builds the WhiteSur icon set (--whitesur)
hooks/whitesur-icons.sh  keeps WhiteSur as the GTK/Qt icon theme across theme switches
hooks/whitesur-gtk.sh    keeps WhiteSur as the GTK theme across theme switches
plugins/zml.active-window/   menu-bar app name widget
plugins/zml.clock/           Omarchy's clock in the menu font
plugins/zml.app-switcher/    Super+Tab app switcher overlay
plugins/zml.dock-dots/       open-app dots under the dock
plugins/zml.desktop-menu/    right-click menu on the desktop
hypr/bindings.lua            keybinding block appended to ~/.config/hypr/bindings.lua
hypr/hide-app.sh             Super+H: minimizes the focused app's windows
hypr/dock-guard.lua          monitor.added block appended to ~/.config/hypr/autostart.lua
hypr/dock-guard.sh           restarts the shell after unlock if the dock went missing
hypr/looknfeel.lua           animation block appended to ~/.config/hypr/looknfeel.lua
hypr/zml-perf.lua            lighter blur and Chrome floating from its first frame
terminal/init.bash           loads the four parts below in foot windows
terminal/welcome.bash        name, system values, folders and commands shown when a window opens
terminal/hints.bash          explains the command under the line you type
terminal/paths.bash          the folders and files listed while you type a path
terminal/tips.bash           the searchable list
terminal/commands.tsv        the commands, parameters and shortcuts they show; add yours here
terminal/bashrc.block        the block appended to ~/.bashrc
terminal/tests/              run each *.test.sh with bash
whatsapp/                    OmaWhatsApp and the build of its wacli (--whatsapp)
uwsm/20-zml-omarchy-font        OMARCHY_MENU_FONT=Inter for the shell's menus and zml widgets
uwsm/21-zml-omarchy-cursor      XCURSOR_THEME=macOS for every app
hypr/input.lua               mouse block appended to ~/.config/hypr/input.lua
hypr/autostart.lua           Solaar autostart block (--mx-master)
solaar/rules.yaml            MX Master 3S gesture button and gestures (--mx-master)
solaar/mx-master.py          turns gesture mode on or off in Solaar's settings
```

## Credits

- **Wallpapers:** the default Glass Coast wallpaper (`themes/glass-coast/backgrounds/0-desert.jpg`) is the repository author's own photo. The others are photographs from [wallhaven.cc](https://wallhaven.cc). They aren't stored in this repository; the installer downloads them from the URLs in `themes/*/wallpapers.txt`. Their copyright stays with their authors.
- **WhiteSur icons** are by vinceliuice ([WhiteSur-icon-theme](https://github.com/vinceliuice/WhiteSur-icon-theme), GPL-3.0). They are downloaded at install time, not stored here.
- **OmaWhatsApp** is by MoizIbnYousaf ([Omarchy-Whatsapp](https://github.com/MoizIbnYousaf/Omarchy-Whatsapp), MIT) and **wacli** by [openclaw](https://github.com/openclaw/wacli) (MIT). Both are downloaded at install time, not stored here. Not affiliated with WhatsApp.
- **Icon glyphs** come from Omarchy's own Papercraft icon set and are generated on your machine. The `zml.active-window` and `zml.clock` widgets are adapted from Omarchy's built-in ones. Both are Omarchy's work, under Omarchy's license.
- Not affiliated with Apple. "macOS-style" only describes the look.
"
