#!/usr/bin/env bash
# zml-omarchy: a macOS-style setup for Omarchy.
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
#   --no-terminal         Skip the terminal hints, welcome and tips
#   --whatsapp            Add OmaWhatsApp, an unofficial WhatsApp client, and
#                         build the wacli it needs (needs sudo, a minute or so)
#   --dry-run             Show the steps without changing anything
#   -h, --help            Show this help
#
# Everything it changes is backed up first to
# ~/.local/state/zml-omarchy/backup-<timestamp>/ (see uninstall.sh).

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$REPO/migrate.sh"
THEME="glass-coast"
SET_TEXT_SIZE=1
SET_FLOATING=1
KEEP_WORKSPACE_KEYS=0
SET_BAR=1
WHITESUR=0
ICON_SET="squircle"
SET_MOUSE=1
SET_FONT=1
SET_CURSOR=1
SET_GTK=1
MX_MASTER=0
SET_SNAP=1
SET_FRAME=1
SET_NC=1
SET_TERMINAL=1
WHATSAPP=0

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
    --no-terminal) SET_TERMINAL=0 ;;
    --whatsapp) WHATSAPP=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,32p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

# Validate theme
if [[ "$THEME" != "glass-coast" && "$THEME" != "clean-slate" ]]; then
  echo "Error: --theme must be 'glass-coast' or 'clean-slate', got '$THEME'" >&2
  exit 1
fi

if (( WHITESUR )); then
  ICON_SET="whitesur"
fi

# Dry‑run support
DRY_RUN=${DRY_RUN:-0}
if (( DRY_RUN )); then
 echo "-- Dry run: no changes will be made."
fi

# Temporary directory cleanup
TMP_DIRS=()
cleanup() {
 for d in "${TMP_DIRS[@]}"; do
   [[ -d "$d" ]] && rm -rf "$d"
 done
}
trap cleanup EXIT

if (( ! DRY_RUN )); then
  migrate_data
fi

# Logging
LOG_FILE="$HOME/.local/state/zml-omarchy/install.log"
mkdir -p "$(dirname "$LOG_FILE")"
if (( ! DRY_RUN )); then
 exec > >(tee -a "$LOG_FILE") 2>&1
else
 exec > >(tee -a "$LOG_FILE") 2>&1
fi


# --- Definitions -----------------------------------------------------------------
CONFIG="$HOME/.config/omarchy"
SHELL_JSON="$CONFIG/shell.json"
BINDINGS="$HOME/.config/hypr/bindings.lua"
BASHRC="$HOME/.bashrc"
BACKUP="$HOME/.local/state/zml-omarchy/backup-$(date +%Y%m%d-%H%M%S)"

# --- Logging functions -----------------------------------------------------------------
# Define say and warn before they are used.
# These are simple wrappers for colored output.
# They are defined here to avoid undefined function errors.
# They will be used throughout the script.
# If DRY_RUN is set, they still print messages.
# The actual actions are wrapped with DRY_RUN checks.

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
# The running bar and dock create the same blur files as these commands, and now
# and then the two meet; a moment later it works.
glassy() {
  local try
  for try in 1 2 3 4; do
    omarchy "$1" background glassy >/dev/null 2>&1 && return
    sleep 1
  done
  warn "could not make the $1 glassy; try later: omarchy $1 background glassy"
}

# --- Backups --------------------------------------------------------------------
say "Backing up current settings to $BACKUP"
if (( ! DRY_RUN )); then
  mkdir -p "$BACKUP"
  [[ -f $SHELL_JSON ]] && cp -a "$SHELL_JSON" "$BACKUP/shell.json"
  [[ -f $BINDINGS ]] && cp -a "$BINDINGS" "$BACKUP/bindings.lua"
  [[ -f $BASHRC ]] && cp -pL "$BASHRC" "$BACKUP/bashrc"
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
  ln -sfn "$BACKUP" "$HOME/.local/state/zml-omarchy/latest"
fi
if (( ! DRY_RUN )); then
  migrate_config "$REPO"
fi

# --- Themes ----------------------------------------------------------------------
install_theme() {
  local slug="$1" dir="$CONFIG/themes/$1"
  say "Installing theme $slug"
  if (( DRY_RUN )); then
    return
  fi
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
say "Installing themes"
if (( ! DRY_RUN )); then
  install_theme glass-coast
  install_theme clean-slate
fi

# --- Icons --------------------------------------------------------------------------
say "Generating icon set: $ICON_SET"
if (( ! DRY_RUN )); then
  # Icon generation
  python3 -I "$REPO/icons/make_squircle.py" "$CONFIG/icons/squircle"
  if (( WHITESUR )); then
    python3 -I "$REPO/icons/make_whitesur.py" "$CONFIG/icons/whitesur"
  fi
fi

# --- Shell plugins -------------------------------------------------------------------
say "Installing shell plugins"
if (( ! DRY_RUN )); then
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
  # On a fresh Omarchy the running shell doesn't know the new plugins until it looks again.
  omarchy-shell -q shell rescanPlugins >/dev/null 2>&1 || true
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
fi

if (( SET_FONT )); then
  say "Inter for the interface, at macOS sizes"
  if (( ! DRY_RUN )); then
    omarchy pkg add inter-font
    gsettings set org.gnome.desktop.interface font-name 'Inter 9'
    gsettings set org.gnome.desktop.interface document-font-name 'Inter 9'
    mkdir -p "$HOME/.config/uwsm/env.d"
    install -m 644 "$REPO/uwsm/20-zml-omarchy-font" "$HOME/.config/uwsm/env.d/20-zml-omarchy-font"
    hyprctl eval 'hl.env("OMARCHY_MENU_FONT", "Inter")' >/dev/null || true
  fi
fi

# --- Cursor -----------------------------------------------------------------------------------
if (( SET_CURSOR )); then
  say "macOS cursor (ful1e5/apple_cursor, size 24)"
  if (( ! DRY_RUN )); then
    if [[ ! -d $HOME/.local/share/icons/macOS/cursors ]]; then
      src="$(mktemp -d)"
      curl -fsSL --max-time 120 https://github.com/ful1e5/apple_cursor/releases/download/v2.0.1/macOS.tar.xz -o "$src/macOS.tar.xz"
      mkdir -p "$HOME/.local/share/icons"
      tar -xJf "$src/macOS.tar.xz" -C "$HOME/.local/share/icons" ./macOS
      rm -rf "$src"
    fi
    gsettings set org.gnome.desktop.interface cursor-theme macOS
    gsettings set org.gnome.desktop.interface cursor-size 24
    mkdir -p "$HOME/.config/uwsm/env.d"
    install -m 644 "$REPO/uwsm/21-zml-omarchy-cursor" "$HOME/.config/uwsm/env.d/21-zml-omarchy-cursor"
    hyprctl eval 'hl.env("XCURSOR_THEME", "macOS")' >/dev/null || true
    hyprctl setcursor macOS 24 >/dev/null || true
  fi
fi

# --- GTK theme ----------------------------------------------------------------------------------
if (( SET_GTK )); then
  say "The WhiteSur GTK theme (macOS-style GTK windows and dialogs)"
  if (( ! DRY_RUN )); then
    # WhiteSur's prebuilt light and dark themes, pinned to a known commit, for this user only.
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
fi

# --- Top bar: macOS menu bar layout ------------------------------------------------------
if (( SET_BAR )); then
  say "Arranging the top bar like a macOS menu bar"
  if (( ! DRY_RUN )); then
    glassy bar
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
fi

# --- Dock ------------------------------------------------------------------------------
say "Setting up the dock (bottom, glassy, always shown)"
if (( ! DRY_RUN )); then
  omarchy dock position bottom
  glassy dock
  omarchy dock visibility always
fi

# --- Keybindings -------------------------------------------------------------------------
say "Adding keybindings (Super+Tab app switcher, macOS shortcuts)"
if (( ! DRY_RUN )); then
  install -D -m 755 "$REPO/hypr/hide-app.sh" "$HOME/.local/share/zml-omarchy/hide-app.sh"
  mkdir -p "$(dirname "$BINDINGS")"
  touch "$BINDINGS"
  # Replace an earlier copy of the block, then append the current one.
  sed -i '/^-- >>> zml-omarchy >>>$/,/^-- <<< zml-omarchy <<<$/d' "$BINDINGS"
  if (( KEEP_WORKSPACE_KEYS )); then
    # Leave out the workspace unbinding loop.
    block="$(awk '/^-- No workspaces in use/{skip=1} skip && /^end$/{skip=0; next} !skip' "$REPO/hypr/bindings.lua")"
  else
    block="$(cat "$REPO/hypr/bindings.lua")"
  fi
  printf '\n%s\n' "$block" >>"$BINDINGS"
  # macOS window tiling: Ctrl+Alt shortcuts for zml.snap (left out with --no-snap).
  sed -i '/^-- >>> zml-omarchy snap >>>$/,/^-- <<< zml-omarchy snap <<<$/d' "$BINDINGS"
  if (( SET_SNAP )); then
    printf '\n%s\n' "$(cat "$REPO/hypr/snap-bindings.lua")" >>"$BINDINGS"
  fi
fi

# --- Dock guard ---------------------------------------------------------------------------------
# The Omarchy shell can lose the dock when the monitor goes away and comes back.
say "Dock guard: bring the dock back after the screen turns off"
if (( ! DRY_RUN )); then
  install -D -m 755 "$REPO/hypr/dock-guard.sh" "$HOME/.local/share/zml-omarchy/dock-guard.sh"
  AUTOSTART="$HOME/.config/hypr/autostart.lua"
  touch "$AUTOSTART"
  sed -i '/^-- >>> zml-omarchy dock >>>$/,/^-- <<< zml-omarchy dock <<<$/d' "$AUTOSTART"
  printf '\n%s\n' "$(cat "$REPO/hypr/dock-guard.lua")" >>"$AUTOSTART"
fi

# --- Terminal ---------------------------------------------------------------------
if (( SET_TERMINAL )); then
  say "Terminal: hints while typing, welcome and tips"
fi
if (( SET_TERMINAL && ! DRY_RUN )); then
  mkdir -p "$HOME/.local/share/zml-omarchy/terminal"
  for f in init.bash welcome.bash hints.bash paths.bash tips.bash commands.tsv; do
    install -m 644 "$REPO/terminal/$f" "$HOME/.local/share/zml-omarchy/terminal/$f"
  done
  touch "$BASHRC"
  # Only a whole block is removed: without its last line, sed would delete the rest of the file.
  if grep -q '^# <<< zml-omarchy terminal <<<$' "$BASHRC"; then
    sed -i --follow-symlinks '/^# >>> zml-omarchy terminal >>>$/,/^# <<< zml-omarchy terminal <<<$/d' "$BASHRC"
  else
    sed -i --follow-symlinks '/zml-omarchy.*terminal\|^# Added by zml-omarchy/d' "$BASHRC"
  fi
  [[ -s $BASHRC && -n "$(tail -c 1 "$BASHRC")" ]] && printf '\n' >>"$BASHRC"
  cat "$REPO/terminal/bashrc.block" >>"$BASHRC"
fi

# --- Animations and blur ---------------------------------------------------------------------
say "Snappier window animations and lighter blur"
if (( ! DRY_RUN )); then
  LOOKNFEEL="$HOME/.config/hypr/looknfeel.lua"
  touch "$LOOKNFEEL"
  sed -i '/^-- >>> zml-omarchy animations >>>$/,/^-- <<< zml-omarchy animations <<<$/d' "$LOOKNFEEL"
  printf '\n%s\n' "$(cat "$REPO/hypr/looknfeel.lua")" >>"$LOOKNFEEL"
  # The blur setting has to load after Omarchy's toggles, so it lives in its own
  # file required at the end of hyprland.lua.
  install -m 644 "$REPO/hypr/zml-perf.lua" "$HOME/.config/hypr/zml-perf.lua"
  if [[ -f $HOME/.config/hypr/hyprland.lua ]] && ! grep -q 'require("hypr.zml-perf")' "$HOME/.config/hypr/hyprland.lua"; then
    printf '\n-- zml-omarchy: lighter blur, after the toggles\nrequire("hypr.zml-perf")\n' >>"$HOME/.config/hypr/hyprland.lua"
  fi
fi

# --- Mouse ---------------------------------------------------------------------------------------
if (( SET_MOUSE )); then
  say "macOS-like mouse: adaptive acceleration, click to focus"
  if (( ! DRY_RUN )); then
    INPUT="$HOME/.config/hypr/input.lua"
    touch "$INPUT"
    sed -i '/^-- >>> zml-omarchy mouse >>>$/,/^-- <<< zml-omarchy mouse <<<$/d' "$INPUT"
    printf '\n%s\n' "$(cat "$REPO/hypr/input.lua")" >>"$INPUT"
  fi
fi

if (( MX_MASTER )); then
  say "MX Master 3S: gesture button and gestures (Solaar)"
  if (( ! DRY_RUN )); then
    omarchy pkg add solaar
    # Solaar rewrites its settings file when it quits, so stop it first.
    pkill -f '^/usr/bin/python[0-9.]* /usr/bin/solaar' 2>/dev/null || true
    mkdir -p "$HOME/.config/solaar"
    install -m 644 "$REPO/solaar/rules.yaml" "$HOME/.config/solaar/rules.yaml"
    python3 -I "$REPO/solaar/mx-master.py" on
    AUTOSTART="$HOME/.config/hypr/autostart.lua"
    touch "$AUTOSTART"
    sed -i '/^-- >>> zml-omarchy solaar >>>$/,/^-- <<< zml-omarchy solaar <<<$/d' "$AUTOSTART"
    printf '\n%s\n' "$(cat "$REPO/hypr/autostart.lua")" >>"$AUTOSTART"
    setsid uwsm-app -- solaar --window=hide >/dev/null 2>&1 &
  fi
fi

if (( ! DRY_RUN )); then
  hyprctl reload >/dev/null
  errors="$(hyprctl configerrors 2>/dev/null || true)"
  [[ -z ${errors//[[:space:]]/} ]] || warn "Hyprland reports config errors: $errors"
fi

# --- Windows and text ------------------------------------------------------------------------
say "Rounded window corners"
if (( ! DRY_RUN )); then
  omarchy hyprland corners rounded
  if (( SET_FLOATING )); then
    say "Floating windows by default"
    omarchy hyprland workspace layout default floating
    # Omarchy lets a workspace with open windows keep its old layout, and this one
    # has at least the terminal that runs the installer.
    [[ $(omarchy hyprland workspace layout current 2>/dev/null) == floating ]] ||
      omarchy hyprland workspace layout toggle floating >/dev/null || warn "this workspace still tiles its windows; Super+L changes it"
  fi
  if (( SET_TEXT_SIZE )); then
    say "Text size 13 (dock icons 39px)"
    omarchy display text size 13
  fi
fi

# --- WhatsApp ---------------------------------------------------------------------------------
if (( WHATSAPP )); then
  if (( DRY_RUN )); then
    say "OmaWhatsApp and its wacli"
  else
    bash "$REPO/whatsapp/install.sh" || warn "WhatsApp was not set up; everything else goes on. Try again with whatsapp/install.sh"
  fi
fi

# --- Theme and icons -----------------------------------------------------------------------------
say "Switching to theme $THEME and the $ICON_SET icons"
if (( ! DRY_RUN )); then
  omarchy theme set "$THEME"
  omarchy icons set "$ICON_SET"
fi

say "Restarting the Omarchy shell"
if (( ! DRY_RUN )); then
  omarchy restart shell
fi

if (( DRY_RUN )); then
  say "Dry run finished: nothing was changed and no backup was made."
else
  say "Done. Backup of your previous settings: $BACKUP"
  echo "    Hold Super and tap Tab to switch apps. Run ./uninstall.sh to undo."
fi
