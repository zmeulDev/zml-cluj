#!/bin/bash
# Use the WhiteSur icon theme for GTK and Qt apps. Omarchy sets Adwaita on every
# theme switch, so this runs after it (theme-set hook) and puts WhiteSur back:
# WhiteSur-light for light themes, WhiteSur-dark for dark ones.

mode=$(sed -n 's/^mode *= *"\(.*\)".*/\1/p' "$HOME/.local/state/omarchy/current/theme/colors.toml" 2>/dev/null)
if [[ $mode == "light" ]]; then
  icons="WhiteSur-light"
else
  icons="WhiteSur-dark"
fi
[[ -d $HOME/.local/share/icons/$icons || -d /usr/share/icons/$icons ]] || exit 0

# GTK
if [[ $(gsettings get org.gnome.desktop.interface icon-theme) != "'$icons'" ]]; then
  gsettings set org.gnome.desktop.interface icon-theme "$icons"
fi

# Qt (qtengine)
config="${XDG_CONFIG_HOME:-$HOME/.config}/qtengine/config.json"
if [[ -f $config ]] && [[ $(jq -r '.theme.iconTheme // empty' "$config") != "$icons" ]]; then
  real=$(realpath "$config")
  jq --arg icons "$icons" '.theme.iconTheme = $icons' "$real" >"$real.tmp" && mv "$real.tmp" "$real"
fi
