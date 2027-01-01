#!/bin/bash
# zml-omarchy: brings the dock back after the monitor goes away and comes back
# (screen off while locked). The Omarchy shell then sometimes rebuilds the bar
# but not the dock. Hyprland runs this on every monitor.added (hypr/dock-guard.lua):
# it waits until the screen is unlocked, and restarts the shell only if the dock
# should be showing and isn't.

interval="${ZML_DOCK_GUARD_INTERVAL:-5}"
tries="${ZML_DOCK_GUARD_TRIES:-8640}" # 12 hours at 5 seconds

# One watcher at a time.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/zml-omarchy-dock-guard.lock"
flock -n 9 || exit 0

for ((i = 0; i < tries; i++)); do
  sleep "$interval"
  status="$(omarchy-shell lock status 2>/dev/null)" || continue
  [[ $(jq -r '.locked or .sessionLocked or .pending' <<<"$status" 2>/dev/null) == false ]] || continue

  # Unlocked: give the shell a moment to settle, then look once.
  sleep "$interval"
  [[ $(omarchy dock visibility 2>/dev/null) == always ]] || exit 0
  hyprctl layers -j | jq -e '[.. | .namespace? // empty] | index("omarchy-dock")' >/dev/null && exit 0
  omarchy restart shell
  exit 0
done
