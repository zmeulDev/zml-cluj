#!/usr/bin/env bash
# zml-omarchy: undo install.sh.
#
# Usage: ./uninstall.sh [--keep-themes]
#
# Restores the settings saved by the most recent install
# (~/.local/state/zml-omarchy/latest), removes the plugins, the Squircle icon set,
# the keybinding and mouse blocks and the Solaar rule, and (unless
# --keep-themes) the two themes. The solaar package itself stays installed, and so does OmaWhatsApp
# (--whatsapp), which holds your messages: see whatsapp/README.md to remove it.

set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/migrate.sh"
migrate_data
migrate_config "$(dirname "${BASH_SOURCE[0]}")"

KEEP_THEMES=0
[[ ${1:-} == "--keep-themes" ]] && KEEP_THEMES=1

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

CONFIG="$HOME/.config/omarchy"
SHELL_JSON="$CONFIG/shell.json"
BINDINGS="$HOME/.config/hypr/bindings.lua"
BASHRC="$HOME/.bashrc"
BACKUP="$HOME/.local/state/zml-omarchy/latest"

declare -A prev=()
if [[ -f $BACKUP/settings.env ]]; then
  while IFS='=' read -r key value; do prev[$key]="$value"; done <"$BACKUP/settings.env"
else
  echo "No install backup found at $BACKUP; falling back to Omarchy defaults." >&2
fi

say "Removing shell plugins"
for id in zml.app-switcher zml.dock-dots zml.desktop-menu zml.active-window zml.clock zml.snap zml.frame zml.notification-center; do
  omarchy plugin disable "$id" 2>/dev/null || true
  rm -rf "${CONFIG:?}/plugins/$id"
done

if [[ -f $BACKUP/shell.json ]]; then
  say "Restoring your previous bar, dock and shell settings"
  cp -a "$BACKUP/shell.json" "$SHELL_JSON"
else
  say "Putting the built-in bar back"
  omarchy bar reset
fi

say "Removing the keybinding block"
[[ -f $BINDINGS ]] && sed -i '/^-- >>> zml-omarchy >>>$/,/^-- <<< zml-omarchy <<<$/d' "$BINDINGS"
[[ -f $BINDINGS ]] && sed -i '/^-- >>> zml-omarchy snap >>>$/,/^-- <<< zml-omarchy snap <<<$/d' "$BINDINGS"
rm -f "$HOME/.local/share/zml-omarchy/hide-app.sh"
rm -f "$HOME/.local/share/zml-omarchy/dock-guard.sh"
[[ -f $HOME/.config/hypr/autostart.lua ]] && sed -i '/^-- >>> zml-omarchy dock >>>$/,/^-- <<< zml-omarchy dock <<<$/d' "$HOME/.config/hypr/autostart.lua"

say "Removing the animation and blur tweaks"
[[ -f $HOME/.config/hypr/looknfeel.lua ]] && sed -i '/^-- >>> zml-omarchy animations >>>$/,/^-- <<< zml-omarchy animations <<<$/d' "$HOME/.config/hypr/looknfeel.lua"
[[ -f $HOME/.config/hypr/hyprland.lua ]] && sed -i '/^-- zml-omarchy: lighter blur, after the toggles$/d; /^require("hypr.zml-perf")$/d' "$HOME/.config/hypr/hyprland.lua"
rm -f "$HOME/.config/hypr/zml-perf.lua"

say "Removing the mouse settings"
[[ -f $HOME/.config/hypr/input.lua ]] && sed -i '/^-- >>> zml-omarchy mouse >>>$/,/^-- <<< zml-omarchy mouse <<<$/d' "$HOME/.config/hypr/input.lua"
if [[ -f $HOME/.config/hypr/autostart.lua ]] && grep -q '^-- >>> zml-omarchy solaar >>>$' "$HOME/.config/hypr/autostart.lua"; then
  say "Removing the MX Master 3S gesture button rules"
  pkill -f '^/usr/bin/python[0-9.]* /usr/bin/solaar' 2>/dev/null || true
  sed -i '/^-- >>> zml-omarchy solaar >>>$/,/^-- <<< zml-omarchy solaar <<<$/d' "$HOME/.config/hypr/autostart.lua"
  if [[ -f $BACKUP/solaar-rules.yaml ]]; then
    cp -a "$BACKUP/solaar-rules.yaml" "$HOME/.config/solaar/rules.yaml"
  elif grep -q '^# zml-omarchy:' "$HOME/.config/solaar/rules.yaml" 2>/dev/null; then
    rm -f "$HOME/.config/solaar/rules.yaml"
  fi
  [[ -f $HOME/.config/solaar/config.yaml ]] && python3 -I "$(dirname "${BASH_SOURCE[0]}")/solaar/mx-master.py" off || true
  command -v solaar >/dev/null && solaar config "MX Master 3S" divert-keys "Mouse Gesture Button" Regular >/dev/null 2>&1 || true
fi
hyprctl reload >/dev/null

if [[ -f $HOME/.config/uwsm/env.d/20-zml-omarchy-font ]]; then
  say "Putting the interface font back"
  rm -f "$HOME/.config/uwsm/env.d/20-zml-omarchy-font"
  hyprctl eval 'hl.env("OMARCHY_MENU_FONT", "")' >/dev/null || true
  for key in font-name document-font-name; do
    value="${prev[${key//-/_}]:-}"
    if [[ -n $value ]]; then gsettings set org.gnome.desktop.interface "$key" "$value"
    else gsettings reset org.gnome.desktop.interface "$key"; fi
  done
fi

if [[ -f $HOME/.config/uwsm/env.d/21-zml-omarchy-cursor ]]; then
  say "Putting the cursor back"
  rm -f "$HOME/.config/uwsm/env.d/21-zml-omarchy-cursor"
  cursor="${prev[cursor_theme]:-}"; cursor="${cursor//\'/}"
  [[ -n $cursor && $cursor != macOS ]] || cursor=default
  gsettings set org.gnome.desktop.interface cursor-theme "$cursor"
  hyprctl eval "hl.env(\"XCURSOR_THEME\", \"$cursor\")" >/dev/null || true
  hyprctl setcursor "$cursor" 24 >/dev/null || true
fi

say "Restoring window, text and icon settings"
corners="${prev[corners]:-theme}"
omarchy hyprland corners "$corners"
omarchy hyprland workspace layout default "${prev[layout]:-dwindle}"
[[ -n ${prev[text_size]:-} ]] && omarchy display text size "${prev[text_size]}"
icons="${prev[icons]:-Original}"
case "${icons,,}" in squircle|whitesur) icons="Original" ;; esac
omarchy icons set "$icons"
rm -rf "${CONFIG:?}/icons/squircle" "${CONFIG:?}/icons/whitesur"

# WhiteSur (--whitesur): drop the hook and the user-installed theme, and give
# GTK and Qt back Omarchy's Adwaita icons.
if [[ -f $CONFIG/hooks/theme-set.d/whitesur-icons.sh ]]; then
  say "Removing the WhiteSur icon theme"
  rm -f "$CONFIG/hooks/theme-set.d/whitesur-icons.sh"
  systemctl --user disable --now zml-omarchy-icons.path >/dev/null 2>&1 || true
  rm -f "$HOME/.config/systemd/user/zml-omarchy-icons.path" "$HOME/.config/systemd/user/zml-omarchy-icons.service"
  systemctl --user daemon-reload
  rm -f "$HOME/.local/share/zml-omarchy/make_whitesur.py" "$HOME/.local/share/zml-omarchy/refresh-icons.sh"
  rm -rf "$HOME/.local/share/icons/WhiteSur" "$HOME/.local/share/icons/WhiteSur-light" "$HOME/.local/share/icons/WhiteSur-dark"
  gsettings set org.gnome.desktop.interface icon-theme "Adwaita" 2>/dev/null || true
  command -v omarchy-theme-set-qt >/dev/null && omarchy-theme-set-qt || true
fi

# WhiteSur GTK theme: drop the hook and the theme, and give GTK back Adwaita.
if [[ -f $CONFIG/hooks/theme-set.d/whitesur-gtk.sh ]]; then
  say "Removing the WhiteSur GTK theme"
  rm -f "$CONFIG/hooks/theme-set.d/whitesur-gtk.sh"
  rm -rf "$HOME/.themes/WhiteSur-Light" "$HOME/.themes/WhiteSur-Dark"
  # Omarchy's own setting for the current theme: Adwaita or Adwaita-dark.
  omarchy-theme-set-gnome 2>/dev/null || gsettings set org.gnome.desktop.interface gtk-theme Adwaita 2>/dev/null || true
fi

theme="${prev[theme]:-}"
case "${theme,,}" in ""|"glass coast"|"clean slate") theme="" ;; esac
if [[ -n $theme ]]; then
  say "Switching back to theme $theme"
  omarchy theme set "$theme"
fi
if (( ! KEEP_THEMES )); then
  current="$(omarchy theme current 2>/dev/null || true)"
  case "${current,,}" in
    "glass coast"|"clean slate")
      echo "Theme $current is still in use, so the themes were kept. Switch theme, then delete ~/.config/omarchy/themes/{glass-coast,clean-slate}." ;;
    *)
      say "Removing the Glass Coast and Clean Slate themes"
      rm -rf "${CONFIG:?}/themes/glass-coast" "${CONFIG:?}/themes/clean-slate" ;;
  esac
fi

# --- Terminal ---------------------------------------------------------------------
say "Removing the terminal hints, welcome and tips"
if [[ -f $BASHRC ]]; then
  # Only a whole block is removed: without its last line, sed would delete the rest of the file.
  if grep -q '^# <<< zml-omarchy terminal <<<$' "$BASHRC"; then
    sed -i --follow-symlinks '/^# >>> zml-omarchy terminal >>>$/,/^# <<< zml-omarchy terminal <<<$/d' "$BASHRC"
  else
    sed -i --follow-symlinks '/zml-omarchy.*terminal\|^# Added by zml-omarchy/d' "$BASHRC"
  fi
fi
rm -rf "$HOME/.local/share/zml-omarchy/terminal"
rm -f "${XDG_STATE_HOME:-$HOME/.local/state}/zml-omarchy/terminal-welcome-off" "${XDG_STATE_HOME:-$HOME/.local/state}/zml-omarchy/terminal-hints-off"

# --- Shell restart -----------------------------------------------------------------
say "Restarting the Omarchy shell"
omarchy restart shell
# zml.snap's drag sensor lives in Hyprland's Lua. The shell normally removes it
# as the plugin unloads, but the reload above can put it back first.
hyprctl eval 'do
  local prev = _G.__zml_snap_sensor
  if prev then
    if prev.timer then pcall(function() prev.timer:set_enabled(false) end) end
    for _, b in ipairs(prev.binds or {}) do pcall(function() b:unbind() end) end
    if prev.sub then pcall(function() prev.sub:remove() end) end
    if prev.keys then pcall(function() prev.keys:remove() end) end
    _G.__zml_snap_sensor = nil
  end
end' >/dev/null 2>&1 || true
say "Done."
