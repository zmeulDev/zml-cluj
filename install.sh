#!/usr/bin/env bash
# zml-cluj: a macOS-style setup for Omarchy.
# Installs the Glass Coast (and Clean Slate) themes, the Squircle icon set,
# a macOS-style menu bar, a Super+Tab app switcher, open-app dots under the
# dock, and the matching dock, window, mouse and keybinding settings.
#
# Usage: ./install.sh [options]
#   --theme <glass-coast|clean-slate>  Theme to switch to (default: glass-coast)
#   --no-text-size        Keep the current text size (default sets 13)
#   --no-floating         Keep the current window layout (default: floating)
#   --keep-workspace-keys Keep Super+number workspace bindings
#   --no-bar              Leave the top bar layout alone
#   --whitesur            Use macOS Big Sur-style WhiteSur icons instead of
#                         Squircle (downloads WhiteSur from GitHub, ~200 MB)
#   --no-mouse            Leave the mouse settings alone
#   --no-font             Keep the current interface font (default: Inter)
#   --no-cursor           Keep the current cursor (default: macOS cursor)
#   --no-gtk              Keep the current GTK theme (default: WhiteSur)
#   --mx-master           Install Solaar and set up the Logitech MX Master 3S
#                         gesture button like Logi Options+ (needs sudo)
#   --no-snap             Skip macOS-style window tiling (zml.snap)
#   --no-frame            Skip the rounded top screen corners (zml.frame)
#   --no-notification-center
#                         Skip Notification Center (zml.notification-center)
#   -h, --help            Show this help
#
# Everything it changes is backed up first to
# ~/.local/state/zml-cluj/backup-<timestamp>/ (see uninstall.sh).

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEME="glass-coast"
SET_TEXT_SIZE=1
SET_FLOATING=1
KEEP_WORKSPACE_KEYS=0
SET_BAR=1
WHITESUR=0
SET_MOUSE=1
SET_FONT=1
SET_CURSOR=1
SET_GTK=1
MX_MASTER=0
SET_SNAP=1
SET_FRAME=1
SET_NC=1

while (( $# )); do
  case "$1" in
    --theme) THEME="${2:?--theme needs a value}"; shift ;;
    --no-text-size) SET_TEXT_SIZE=0 ;;
    --no-floating) SET_FLOATING=0 ;;
    --keep-workspace-keys) KEEP_WORKSPACE_KEYS=1 ;;
    --no-bar) SET_BAR=0 ;;
    --whitesur) WHITESUR=1 ;;
    --no-mouse) SET_MOUSE=0 ;;
    --no-font) SET_FONT=0 ;;
    --no-cursor) SET_CURSOR=0 ;;
    --no-gtk) SET_GTK=0 ;;
    --mx-master) MX_MASTER=1 ;;
    --no-snap) SET_SNAP=0 ;;
    --no-frame) SET_FRAME=0 ;;
    --no-notification-center) SET_NC=0 ;;
    -h|--help) sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }

# --- Checks -------------------------------------------------------------------
for cmd in omarchy omarchy-shell hyprctl jq python3 curl magick; do
  command -v "$cmd" >/dev/null || { echo "Missing required command: $cmd" >&2; exit 1; }
done
[[ -d $REPO/themes/$THEME ]] || { echo "Unknown theme: $THEME (glass-coast or clean-slate)" >&2; exit 1; }
OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
[[ -d $OMARCHY_PATH/icons/papercraft ]] || { echo "Omarchy's Papercraft icons not found in $OMARCHY_PATH/icons" >&2; exit 1; }
[[ -f $OMARCHY_PATH/shell/plugins/dock/DockModel.js ]] || warn "Omarchy's dock model not found; the dock dots plugin may not load."

CONFIG="$HOME/.config/omarchy"
SHELL_JSON="$CONFIG/shell.json"
BINDINGS="$HOME/.config/hypr/bindings.lua"
BACKUP="$HOME/.local/state/zml-cluj/backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP"

# --- Backups --------------------------------------------------------------------
say "Backing up current settings to $BACKUP"
[[ -f $SHELL_JSON ]] && cp -a "$SHELL_JSON" "$BACKUP/shell.json"
[[ -f $BINDINGS ]] && cp -a "$BINDINGS" "$BACKUP/bindings.lua"
[[ -f $HOME/.config/hypr/looknfeel.lua ]] && cp -a "$HOME/.config/hypr/looknfeel.lua" "$BACKUP/looknfeel.lua"
[[ -f $HOME/.config/hypr/hyprland.lua ]] && cp -a "$HOME/.config/hypr/hyprland.lua" "$BACKUP/hyprland.lua"
[[ -f $HOME/.config/hypr/input.lua ]] && cp -a "$HOME/.config/hypr/input.lua" "$BACKUP/input.lua"
[[ -f $HOME/.config/hypr/autostart.lua ]] && cp -a "$HOME/.config/hypr/autostart.lua" "$BACKUP/autostart.lua"
[[ -f $HOME/.config/solaar/rules.yaml ]] && cp -a "$HOME/.config/solaar/rules.yaml" "$BACKUP/solaar-rules.yaml"
{
  echo "theme=$(omarchy theme current 2>/dev/null || true)"
  echo "icons=$(omarchy icons current 2>/dev/null || true)"
  echo "layout=$(omarchy hyprland workspace layout default 2>/dev/null || true)"
  echo "corners=$(omarchy hyprland corners 2>/dev/null || true)"
  echo "text_size=$(omarchy display text size 2>/dev/null | sed -n 's/^text size: \([0-9]*\).*/\1/p')"
  echo "font_name=$(gsettings get org.gnome.desktop.interface font-name 2>/dev/null || true)"
  echo "document_font_name=$(gsettings get org.gnome.desktop.interface document-font-name 2>/dev/null || true)"
  echo "cursor_theme=$(gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null || true)"
} >"$BACKUP/settings.env"
ln -sfn "$BACKUP" "$HOME/.local/state/zml-cluj/latest"

# --- Themes ----------------------------------------------------------------------
install_theme() {
  local slug="$1" dir="$CONFIG/themes/$1"
  say "Installing theme $slug"
  mkdir -p "$dir/backgrounds"
  cp "$REPO/themes/$slug/colors.toml" "$dir/colors.toml"
  # Wallpapers kept in the repo (the default comes first by name), then the downloaded ones.
  [[ -d $REPO/themes/$slug/backgrounds ]] && cp "$REPO/themes/$slug/backgrounds/"* "$dir/backgrounds/"
  local tmp; tmp="$(mktemp -d)"
  while read -r name url; do
    [[ -z $name || $name == \#* ]] && continue
    [[ -f $dir/backgrounds/$name ]] && continue
    echo "    downloading $name"
    if curl -fsSL --max-time 120 "$url" -o "$tmp/src"; then
      # Keep wallpapers at most 4K, as JPEG.
      magick "$tmp/src" -resize '3840x2160>' -quality 90 "$dir/backgrounds/$name"
    else
      warn "could not download $url; add a wallpaper to $dir/backgrounds/ yourself"
    fi
  done <"$REPO/themes/$slug/wallpapers.txt"
  rm -rf "$tmp"
}
install_theme glass-coast
install_theme clean-slate

# --- Icons --------------------------------------------------------------------------
say "Generating the Squircle icon set"
python3 -I "$REPO/icons/make_squircle.py" "$CONFIG/icons/squircle"
ICON_SET="squircle"

if (( WHITESUR )); then
  # WhiteSur is installed for this user only (no root), from its upstream repo.
  if [[ ! -d $HOME/.local/share/icons/WhiteSur && ! -d /usr/share/icons/WhiteSur ]]; then
    say "Downloading and installing the WhiteSur icon theme"
    command -v git >/dev/null || { echo "git is needed for --whitesur" >&2; exit 1; }
    src="$(mktemp -d)"
    git clone -q --depth 1 https://github.com/vinceliuice/WhiteSur-icon-theme.git "$src/WhiteSur-icon-theme"
    bash "$src/WhiteSur-icon-theme/install.sh" -d "$HOME/.local/share/icons" >/dev/null
    rm -rf "$src"
  fi
  say "Building the WhiteSur icon set for the dock"
  python3 -I "$REPO/icons/make_whitesur.py" "$CONFIG/icons/whitesur"
  # Omarchy sets Adwaita for GTK/Qt on every theme switch; this hook puts WhiteSur back.
  mkdir -p "$CONFIG/hooks/theme-set.d"
  install -m 755 "$REPO/hooks/whitesur-icons.sh" "$CONFIG/hooks/theme-set.d/whitesur-icons.sh"
  # An app installed later gets its icon drawn at the same size: a systemd user
  # unit watches the application directories and redraws the set.
  install -D -m 755 "$REPO/icons/make_whitesur.py" "$HOME/.local/share/zml-cluj/make_whitesur.py"
  install -D -m 755 "$REPO/icons/refresh-icons.sh" "$HOME/.local/share/zml-cluj/refresh-icons.sh"
  install -D -m 644 "$REPO/systemd/zml-cluj-icons.path" "$HOME/.config/systemd/user/zml-cluj-icons.path"
  install -D -m 644 "$REPO/systemd/zml-cluj-icons.service" "$HOME/.config/systemd/user/zml-cluj-icons.service"
  systemctl --user daemon-reload
  systemctl --user enable --now zml-cluj-icons.path >/dev/null 2>&1 || warn "could not start zml-cluj-icons.path; new apps' icons won't be resized"
  ICON_SET="whitesur"
fi

# --- Shell plugins -------------------------------------------------------------------
say "Installing shell plugins"
mkdir -p "$CONFIG/plugins"
for plugin in "$REPO"/plugins/*/; do
  id="$(basename "$plugin")"
  if { [[ $id == zml.snap ]] && (( ! SET_SNAP )); } || { [[ $id == zml.frame ]] && (( ! SET_FRAME )); } \
     || { [[ $id == zml.notification-center ]] && (( ! SET_NC )); }; then
    # --no-snap / --no-frame / --no-notification-center: take away a copy an earlier install left.
    if [[ -d $CONFIG/plugins/$id ]]; then
      omarchy plugin disable "$id" 2>/dev/null || true
      rm -rf "${CONFIG:?}/plugins/$id"
    fi
    continue
  fi
  if [[ -d $CONFIG/plugins/$id ]]; then
    mkdir -p "$BACKUP/plugins"
    cp -a "$CONFIG/plugins/$id" "$BACKUP/plugins/$id"
    rm -rf "$CONFIG/plugins/$id"
  fi
  cp -a "$plugin" "$CONFIG/plugins/$id"
  omarchy plugin validate "$CONFIG/plugins/$id"
done
omarchy plugin enable zml.app-switcher
omarchy plugin enable zml.dock-dots
omarchy plugin enable zml.desktop-menu
if (( SET_SNAP )); then
  omarchy-shell -q shell rescanPlugins >/dev/null 2>&1 || true
  omarchy plugin enable zml.snap
fi
if (( SET_FRAME )); then
  omarchy-shell -q shell rescanPlugins >/dev/null 2>&1 || true
  omarchy plugin enable zml.frame
fi
if (( SET_NC )); then
  omarchy-shell -q shell rescanPlugins >/dev/null 2>&1 || true
  omarchy plugin enable zml.notification-center
fi

# --- Font -------------------------------------------------------------------------------------
if (( SET_FONT )); then
  # Inter is the open font closest to macOS's SF Pro, whose license keeps it on Apple devices.
  say "Inter for the interface, at macOS sizes"
  omarchy pkg add inter-font
  # 9pt x the text-size factor (1.09 at text size 13) is about 13px, macOS's system text size.
  gsettings set org.gnome.desktop.interface font-name 'Inter 9'
  gsettings set org.gnome.desktop.interface document-font-name 'Inter 9'
  # The shell's menus, popups and the zml plugins follow OMARCHY_MENU_FONT: from the next
  # login through uwsm, and in this session through Hyprland before the shell restarts.
  mkdir -p "$HOME/.config/uwsm/env.d"
  install -m 644 "$REPO/uwsm/20-zml-cluj-font" "$HOME/.config/uwsm/env.d/20-zml-cluj-font"
  hyprctl eval 'hl.env("OMARCHY_MENU_FONT", "Inter")' >/dev/null || true
fi

# --- Cursor -----------------------------------------------------------------------------------
if (( SET_CURSOR )); then
  # apple_cursor (open source, drawn after macOS's cursor), for this user only.
  say "The macOS cursor"
  if [[ ! -d $HOME/.local/share/icons/macOS/cursors ]]; then
    src="$(mktemp -d)"
    curl -fsSL --max-time 120 https://github.com/ful1e5/apple_cursor/releases/download/v2.0.1/macOS.tar.xz -o "$src/macOS.tar.xz"
    mkdir -p "$HOME/.local/share/icons"
    tar -xJf "$src/macOS.tar.xz" -C "$HOME/.local/share/icons" ./macOS
    rm -rf "$src"
  fi
  gsettings set org.gnome.desktop.interface cursor-theme macOS
  gsettings set org.gnome.desktop.interface cursor-size 24
  # Every app from the next login (uwsm), and Hyprland and new apps right away.
  mkdir -p "$HOME/.config/uwsm/env.d"
  install -m 644 "$REPO/uwsm/21-zml-cluj-cursor" "$HOME/.config/uwsm/env.d/21-zml-cluj-cursor"
  hyprctl eval 'hl.env("XCURSOR_THEME", "macOS")' >/dev/null || true
  hyprctl setcursor macOS 24 >/dev/null || true
fi

# --- GTK theme ----------------------------------------------------------------------------------
if (( SET_GTK )); then
  # WhiteSur's prebuilt light and dark themes, pinned to a known commit, for this user only.
  say "The WhiteSur GTK theme (macOS-style GTK windows and dialogs)"
  WHITESUR_GTK="https://raw.githubusercontent.com/vinceliuice/WhiteSur-gtk-theme/d5782652d412137e26fb8ff55b55a5572e4c6995/release"
  mkdir -p "$HOME/.themes"
  for variant in Light Dark; do
    [[ -d $HOME/.themes/WhiteSur-$variant/gtk-3.0 ]] && continue
    src="$(mktemp -d)"
    curl -fsSL --max-time 120 "$WHITESUR_GTK/WhiteSur-$variant.tar.xz" -o "$src/theme.tar.xz"
    tar -xJf "$src/theme.tar.xz" -C "$HOME/.themes" "WhiteSur-$variant"
    rm -rf "$src"
  done
  # Omarchy sets Adwaita on every theme switch; this hook puts WhiteSur back.
  mkdir -p "$CONFIG/hooks/theme-set.d"
  install -m 755 "$REPO/hooks/whitesur-gtk.sh" "$CONFIG/hooks/theme-set.d/whitesur-gtk.sh"
fi

# --- Top bar: macOS menu bar layout ------------------------------------------------------
if (( SET_BAR )); then
  say "Arranging the top bar like a macOS menu bar"
  omarchy bar background glassy >/dev/null
  tmp="$(mktemp)"
  jq '
    def ids($xs): [$xs[] | .id];
    (.bar.layout // {}) as $l
    | ([$l.left, $l.centerBegin, $l.center, $l.centerEnd, $l.right] | map(. // []) | add) as $all
    | (first($all[] | select(.id == "omarchy.menu")) // {id: "omarchy.menu"}) as $menu
    | ((first($all[] | select(.id == "zml.clock" or .id == "omarchy.clock")) // {}) + {id: "zml.clock", format: "ddd d MMM  HH:mm", weekStartDay: "monday"}) as $clock
    | [$all[] | select(.id as $i | ["omarchy.menu", "omarchy.workspaces", "omarchy.active-window", "zml.active-window", "omarchy.clock", "zml.clock"] | index($i) | not)] as $rest
    | .bar.layout.left = [$menu, {id: "zml.active-window"}]
    | .bar.layout.centerBegin = [] | .bar.layout.center = [] | .bar.layout.centerEnd = []
    | .bar.layout.right = ([$rest[] | select(.id == "omarchy.tray")] + [$rest[] | select(.id != "omarchy.tray")] + [$clock])
  ' "$SHELL_JSON" >"$tmp" && mv "$tmp" "$SHELL_JSON"
fi

# --- Dock ------------------------------------------------------------------------------
say "Setting up the dock (bottom, glassy, always shown)"
omarchy dock position bottom
omarchy dock background glassy
omarchy dock visibility always

# --- Keybindings -------------------------------------------------------------------------
say "Adding keybindings (Super+Tab app switcher, macOS shortcuts)"
install -D -m 755 "$REPO/hypr/hide-app.sh" "$HOME/.local/share/zml-cluj/hide-app.sh"
mkdir -p "$(dirname "$BINDINGS")"
touch "$BINDINGS"
# Replace an earlier copy of the block, then append the current one.
sed -i '/^-- >>> zml-cluj >>>$/,/^-- <<< zml-cluj <<<$/d' "$BINDINGS"
if (( KEEP_WORKSPACE_KEYS )); then
  # Leave out the workspace unbinding loop.
  block="$(awk '/^-- No workspaces in use/{skip=1} skip && /^end$/{skip=0; next} !skip' "$REPO/hypr/bindings.lua")"
else
  block="$(cat "$REPO/hypr/bindings.lua")"
fi
printf '\n%s\n' "$block" >>"$BINDINGS"
# macOS window tiling: Ctrl+Alt shortcuts for zml.snap (left out with --no-snap).
sed -i '/^-- >>> zml-cluj snap >>>$/,/^-- <<< zml-cluj snap <<<$/d' "$BINDINGS"
if (( SET_SNAP )); then
  printf '\n%s\n' "$(cat "$REPO/hypr/snap-bindings.lua")" >>"$BINDINGS"
fi

# --- Dock guard ---------------------------------------------------------------------------------
# The Omarchy shell can lose the dock when the monitor goes away and comes back.
say "Dock guard: bring the dock back after the screen turns off"
install -D -m 755 "$REPO/hypr/dock-guard.sh" "$HOME/.local/share/zml-cluj/dock-guard.sh"
AUTOSTART="$HOME/.config/hypr/autostart.lua"
touch "$AUTOSTART"
sed -i '/^-- >>> zml-cluj dock >>>$/,/^-- <<< zml-cluj dock <<<$/d' "$AUTOSTART"
printf '\n%s\n' "$(cat "$REPO/hypr/dock-guard.lua")" >>"$AUTOSTART"

# --- Animations and blur ---------------------------------------------------------------------
say "Snappier window animations and lighter blur"
LOOKNFEEL="$HOME/.config/hypr/looknfeel.lua"
touch "$LOOKNFEEL"
sed -i '/^-- >>> zml-cluj animations >>>$/,/^-- <<< zml-cluj animations <<<$/d' "$LOOKNFEEL"
printf '\n%s\n' "$(cat "$REPO/hypr/looknfeel.lua")" >>"$LOOKNFEEL"
# The blur setting has to load after Omarchy's toggles, so it lives in its own
# file required at the end of hyprland.lua.
install -m 644 "$REPO/hypr/zml-perf.lua" "$HOME/.config/hypr/zml-perf.lua"
if [[ -f $HOME/.config/hypr/hyprland.lua ]] && ! grep -q 'require("hypr.zml-perf")' "$HOME/.config/hypr/hyprland.lua"; then
  printf '\n-- zml-cluj: lighter blur, after the toggles\nrequire("hypr.zml-perf")\n' >>"$HOME/.config/hypr/hyprland.lua"
fi

# --- Mouse ---------------------------------------------------------------------------------------
if (( SET_MOUSE )); then
  say "macOS-like mouse: adaptive acceleration, click to focus"
  INPUT="$HOME/.config/hypr/input.lua"
  touch "$INPUT"
  sed -i '/^-- >>> zml-cluj mouse >>>$/,/^-- <<< zml-cluj mouse <<<$/d' "$INPUT"
  printf '\n%s\n' "$(cat "$REPO/hypr/input.lua")" >>"$INPUT"
fi

if (( MX_MASTER )); then
  say "MX Master 3S: gesture button and gestures (Solaar)"
  omarchy pkg add solaar
  # Solaar rewrites its settings file when it quits, so stop it first.
  pkill -f '^/usr/bin/python[0-9.]* /usr/bin/solaar' 2>/dev/null || true
  mkdir -p "$HOME/.config/solaar"
  install -m 644 "$REPO/solaar/rules.yaml" "$HOME/.config/solaar/rules.yaml"
  python3 -I "$REPO/solaar/mx-master.py" on
  AUTOSTART="$HOME/.config/hypr/autostart.lua"
  touch "$AUTOSTART"
  sed -i '/^-- >>> zml-cluj solaar >>>$/,/^-- <<< zml-cluj solaar <<<$/d' "$AUTOSTART"
  printf '\n%s\n' "$(cat "$REPO/hypr/autostart.lua")" >>"$AUTOSTART"
  setsid uwsm-app -- solaar --window=hide >/dev/null 2>&1 &
fi

hyprctl reload >/dev/null
errors="$(hyprctl configerrors 2>/dev/null || true)"
[[ -z ${errors//[[:space:]]/} ]] || warn "Hyprland reports config errors: $errors"

# --- Windows and text ------------------------------------------------------------------------
say "Rounded window corners"
omarchy hyprland corners rounded
if (( SET_FLOATING )); then
  say "Floating windows by default"
  omarchy hyprland workspace layout default floating
fi
if (( SET_TEXT_SIZE )); then
  say "Text size 13 (dock icons 39px)"
  omarchy display text size 13
fi

# --- Theme and icons -----------------------------------------------------------------------------
say "Switching to theme $THEME and the $ICON_SET icons"
omarchy theme set "$THEME"
omarchy icons set "$ICON_SET"

say "Restarting the Omarchy shell"
omarchy restart shell

say "Done. Backup of your previous settings: $BACKUP"
echo "    Hold Super and tap Tab to switch apps. Run ./uninstall.sh to undo."
