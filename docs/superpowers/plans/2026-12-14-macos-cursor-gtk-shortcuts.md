# macOS cursor, GTK theme and shortcuts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** macOS shortcuts, the apple_cursor cursor and the WhiteSur GTK theme, installable and removable through zml-cluj.

**Architecture:** Each part follows the repo's pattern: a source file in the repo, a marked block or file installed by `install.sh` (with a `--no-*` option), undone by `uninstall.sh`, applied live on this machine and mirrored to the repo.

**Tech Stack:** Bash, Hyprland Lua config (`o.rebind`, `hl.env`), gsettings, uwsm env.d, Omarchy theme-set hooks.

**Spec:** `docs/superpowers/specs/2026-12-14-macos-cursor-gtk-shortcuts-design.md`

## Global Constraints

- Commits as `zmlDev <zml@dev>`; live `~/.config` files identical to repo copies; push to `master`.
- No root, no AUR: downloads from GitHub into the user's home.
- Never edit `/usr/share/omarchy/`.
- Every install step must be safe to rerun (replace earlier block/file first).

## Review Focus

- Rerunning install.sh: no duplicated blocks, no re-download when already installed.
- Theme switch (`omarchy theme set clean-slate` / a dark theme): GTK theme comes back as WhiteSur-Light/Dark, cursor unchanged.
- `--keep-workspace-keys` awk filter must still produce a valid block with the new shortcuts.
- ⌘H with no focused window / special workspace: does nothing, no error.
- Uninstall on a machine installed with `--no-gtk --no-cursor`: no errors.

---

### Task 1: Shortcuts

**Files:**
- Modify: `hypr/bindings.lua` (inside the `zml-cluj` block, after the app switcher lines), `README.md` (keybindings row + shortcut table)
- Create: `hypr/hide-app.sh` → installed to `~/.local/share/zml-cluj/hide-app.sh`

**Interfaces:** Produces `hide-app.sh` (no args): minimizes every window with the active window's class on the active workspace via `omarchy-hyprland-window-minimize <address>`; exits 0 with no active window.

- [ ] **Step 1: Check the keys are free now**
  Run: `hyprctl binds -j | jq -r '.[] | "\(.modmask) \(.key)"' | grep -E '^(65 (3|4|5|code:1[234])|68 Q|64 H|72 ESCAPE)$'` → Expected: no output.
- [ ] **Step 2: Add bindings** (Omarchy forms from `default/hypr/bindings/utilities.lua`):
  `o.rebind("SUPER + SPACE", "Apps", { ipc = "omarchy.dock.apps" })`,
  `o.rebind("SUPER + ALT + SPACE", "Omarchy menu", { menu = "root" })`,
  `SUPER + SHIFT + code:12` → `omarchy-capture-screenshot fullscreen save`,
  `SUPER + SHIFT + code:13` → `omarchy-capture-screenshot region`,
  `SUPER + SHIFT + code:14` → `{ menu = "capture" }`,
  `SUPER + CTRL + Q` → `omarchy-system-lock` (check name with `omarchy system lock --help`),
  `SUPER + H` → `~/.local/share/zml-cluj/hide-app.sh`,
  `SUPER + ALT + ESCAPE` → kill the active window's pid (`hyprctl activewindow -j | jq .pid` → `kill -9`).
- [ ] **Step 3: install.sh** installs `hide-app.sh` (mode 755) before the bindings block; `uninstall.sh` removes it.
- [ ] **Step 4: Apply live** (rerun the bindings part of install), `hyprctl reload`, `hyprctl configerrors` → empty; Step 1's grep now lists all six; Super+Space opens Apps.
- [ ] **Step 5: Verify ⌘H** with two foot windows open: both go to the dock; with none focused, the script exits 0.
- [ ] **Step 6: Verify `--keep-workspace-keys`:** run the awk filter on `hypr/bindings.lua`, confirm the new lines remain.
- [ ] **Step 7: Diff live vs repo block, commit, push.**

### Task 2: Cursor

**Files:**
- Create: `uwsm/21-zml-cluj-cursor` (`export XCURSOR_THEME=macOS`, `export XCURSOR_SIZE=24`)
- Modify: `install.sh` (`--no-cursor`, `SET_CURSOR=1`, help text range, settings.env `cursor_theme`), `uninstall.sh`, `README.md`

- [ ] **Step 1:** Download `https://github.com/ful1e5/apple_cursor/releases/download/v2.0.1/macOS.tar.xz`, extract into `~/.local/share/icons/` (skip when `~/.local/share/icons/macOS` exists). Check: `ls ~/.local/share/icons/macOS/cursors | wc -l` > 0.
- [ ] **Step 2:** Set it: `gsettings set org.gnome.desktop.interface cursor-theme macOS`, `hyprctl eval 'hl.env("XCURSOR_THEME","macOS")'`, `hyprctl setcursor macOS 24`, install the env.d file.
- [ ] **Step 3:** Verify: pointer changes over the desktop and in Chrome; `gsettings get ... cursor-theme` → `'macOS'`.
- [ ] **Step 4:** Uninstall: rm env file, restore `cursor_theme` from settings.env (or reset), `hyprctl setcursor default 24`. Run `bash -n` on both scripts.
- [ ] **Step 5:** Mirror, README (What you get row, Options row, manual step), commit, push.

### Task 3: WhiteSur GTK theme

**Files:**
- Create: `hooks/whitesur-gtk.sh` (theme-set hook: mode from colors.toml → `WhiteSur-Light` / `WhiteSur-Dark`; sets `gtk-theme` only if that theme exists in `~/.themes`)
- Modify: `install.sh` (`--no-gtk`, settings.env `gtk_theme`), `uninstall.sh`, `README.md`

- [ ] **Step 1:** If `~/.themes/WhiteSur-Light` missing: `git clone --depth 1 https://github.com/vinceliuice/WhiteSur-gtk-theme.git` into a mktemp dir, run its `install.sh -c light -c dark` (into `~/.themes`), then `install.sh -l -c light` for the GTK4/libadwaita link (writes `~/.config/gtk-4.0/`). Back up `~/.config/gtk-4.0` first if present.
- [ ] **Step 2:** Install the hook to `~/.config/omarchy/hooks/theme-set.d/whitesur-gtk.sh` and run it once.
- [ ] **Step 3:** Verify: `gsettings get org.gnome.desktop.interface gtk-theme` → `'WhiteSur-Light'`; `omarchy theme set clean-slate` then back → still WhiteSur-Light; open Chrome's Save dialog and LocalSend to look.
- [ ] **Step 4:** Uninstall: remove hook, `install.sh -r`-equivalent removal of `~/.themes/WhiteSur-*` and the gtk-4.0 link (restore backup), set gtk-theme back to `Adwaita`. `bash -n` both scripts.
- [ ] **Step 5:** Mirror, README (row, option, manual step, note that Qt apps don't change), commit, push.
