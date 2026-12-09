#!/usr/bin/env bash
# zml-cluj: undo install.sh.
#
# Usage: ./uninstall.sh [--keep-themes]
#
# Restores the settings saved by the most recent install
# (~/.local/state/zml-cluj/latest), removes the plugins, the Squircle icon set
# and the keybinding block, and (unless --keep-themes) the two themes.

set -euo pipefail

KEEP_THEMES=0
[[ ${1:-} == "--keep-themes" ]] && KEEP_THEMES=1

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

CONFIG="$HOME/.config/omarchy"
SHELL_JSON="$CONFIG/shell.json"
BINDINGS="$HOME/.config/hypr/bindings.lua"
BACKUP="$HOME/.local/state/zml-cluj/latest"

declare -A prev=()
if [[ -f $BACKUP/settings.env ]]; then
  while IFS='=' read -r key value; do prev[$key]="$value"; done <"$BACKUP/settings.env"
else
  echo "No install backup found at $BACKUP; falling back to Omarchy defaults." >&2
fi

say "Removing shell plugins"
for id in zml.app-switcher zml.dock-dots zml.desktop-menu zml.active-window; do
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
[[ -f $BINDINGS ]] && sed -i '/^-- >>> zml-cluj >>>$/,/^-- <<< zml-cluj <<<$/d' "$BINDINGS"

say "Removing the animation and blur tweaks"
[[ -f $HOME/.config/hypr/looknfeel.lua ]] && sed -i '/^-- >>> zml-cluj animations >>>$/,/^-- <<< zml-cluj animations <<<$/d' "$HOME/.config/hypr/looknfeel.lua"
[[ -f $HOME/.config/hypr/hyprland.lua ]] && sed -i '/^-- zml-cluj: lighter blur, after the toggles$/d; /^require("hypr.zml-perf")$/d' "$HOME/.config/hypr/hyprland.lua"
rm -f "$HOME/.config/hypr/zml-perf.lua"
hyprctl reload >/dev/null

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
  rm -rf "$HOME/.local/share/icons/WhiteSur" "$HOME/.local/share/icons/WhiteSur-light" "$HOME/.local/share/icons/WhiteSur-dark"
  gsettings set org.gnome.desktop.interface icon-theme "Adwaita" 2>/dev/null || true
  command -v omarchy-theme-set-qt >/dev/null && omarchy-theme-set-qt || true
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

say "Restarting the Omarchy shell"
omarchy restart shell
say "Done."
