#!/bin/bash
# Use the WhiteSur GTK theme (macOS-style windows and dialogs) for GTK apps.
# Omarchy sets Adwaita on every theme switch, so this runs after it (theme-set
# hook) and puts WhiteSur back: WhiteSur-Light for light themes, WhiteSur-Dark
# for dark ones.

mode=$(sed -n 's/^mode *= *"\(.*\)".*/\1/p' "$HOME/.local/state/omarchy/current/theme/colors.toml" 2>/dev/null)
if [[ $mode == "light" ]]; then
  theme="WhiteSur-Light"
else
  theme="WhiteSur-Dark"
fi
[[ -d $HOME/.themes/$theme || -d $HOME/.local/share/themes/$theme ]] || exit 0

if [[ $(gsettings get org.gnome.desktop.interface gtk-theme) != "'$theme'" ]]; then
  gsettings set org.gnome.desktop.interface gtk-theme "$theme"
fi
