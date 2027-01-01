#!/bin/bash
# zml-omarchy: Super+H, like Cmd+H on macOS. Hides the focused app by minimizing
# every one of its windows on the current workspace to the dock.

read -r class workspace < <(hyprctl activewindow -j | jq -r '"\(.class // "") \(.workspace.id // "")"')
[[ -n $class && $workspace =~ ^[0-9]+$ ]] || exit 0

hyprctl clients -j |
  jq -r --arg class "$class" --argjson ws "$workspace" \
    '.[] | select(.class == $class and .workspace.id == $ws) | .address' |
  while read -r address; do
    omarchy-hyprland-window-minimize "$address"
  done
exit 0
