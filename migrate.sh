# zml-omarchy: move an old zml-cluj install to the new name.
# Sourced by install.sh and uninstall.sh; safe under `set -euo pipefail`.

migrate_data() {
  local old new entry name moved_latest=0
  for pair in \
    "$HOME/.local/state/zml-cluj|$HOME/.local/state/zml-omarchy" \
    "$HOME/.local/share/zml-cluj|$HOME/.local/share/zml-omarchy"; do
    old="${pair%%|*}"; new="${pair##*|}"
    [[ -d $old ]] || continue
    for entry in "$old"/* "$old"/.[!.]* "$old"/..?*; do
      [[ -e $entry || -L $entry ]] || continue
      name="$(basename "$entry")"
      # A dry run may have started a new log already: keep one log, oldest lines first.
      if [[ $name == install.log && -f $entry && -f "$new/$name" ]]; then
        cat "$new/$name" >>"$entry" && mv -f "$entry" "$new/$name" || true
        continue
      fi
      if [[ -e "$new/$name" || -L "$new/$name" ]]; then
        continue
      fi
      mkdir -p "$new" || continue
      if mv "$entry" "$new/$name" 2>/dev/null; then
        [[ $name == latest && $old == "$HOME/.local/state/zml-cluj" ]] && moved_latest=1
      fi
    done
    if (( moved_latest )) && [[ -L "$new/latest" ]]; then
      local target newtarget
      target="$(readlink "$new/latest")"
      case "$target" in
        *"/.local/state/zml-cluj/"*)
          newtarget="${target//\/.local\/state\/zml-cluj\//\/.local\/state\/zml-omarchy\/}"
          ln -sfn "$newtarget" "$new/latest" || true
          ;;
      esac
    fi
    rmdir "$old" 2>/dev/null || true
  done
  return 0
}

migrate_config() {
  local repo="${1:-}" file
  for file in \
    "$HOME/.config/hypr/bindings.lua" \
    "$HOME/.config/hypr/autostart.lua" \
    "$HOME/.config/hypr/looknfeel.lua" \
    "$HOME/.config/hypr/input.lua" \
    "$HOME/.config/hypr/hyprland.lua" \
    "$HOME/.config/solaar/rules.yaml" \
    "$HOME/.bashrc"; do
    [[ -f $file ]] || continue
    grep -q 'zml-cluj' "$file" 2>/dev/null || continue
    sed -i --follow-symlinks \
      -e 's/>>> zml-cluj/>>> zml-omarchy/g' \
      -e 's/<<< zml-cluj/<<< zml-omarchy/g' \
      -e 's/Added by zml-cluj\//Added by zml-omarchy\//g' \
      -e 's/removed by zml-cluj\//removed by zml-omarchy\//g' \
      -e 's/\.local\/share\/zml-cluj\//.local\/share\/zml-omarchy\//g' \
      -e '/^-- zml-cluj:/ s/zml-cluj/zml-omarchy/' \
      -e '/^# zml-cluj:/ s/zml-cluj/zml-omarchy/' \
      "$file" || true
  done

  local old new
  for old in "$HOME/.config/uwsm/env.d/20-zml-cluj-font" "$HOME/.config/uwsm/env.d/21-zml-cluj-cursor"; do
    new="${old/zml-cluj/zml-omarchy}"
    if [[ -e $old && ! -e $new ]]; then
      mv "$old" "$new" || true
    fi
  done

  if [[ -n $repo && -f "$HOME/.config/systemd/user/zml-cluj-icons.path" ]]; then
    systemctl --user disable --now zml-cluj-icons.path >/dev/null 2>&1 || true
    rm -f "$HOME/.config/systemd/user/zml-cluj-icons.path" "$HOME/.config/systemd/user/zml-cluj-icons.service"
    mkdir -p "$HOME/.config/systemd/user"
    install -m 644 "$repo/systemd/zml-omarchy-icons.path" "$HOME/.config/systemd/user/zml-omarchy-icons.path" || true
    install -m 644 "$repo/systemd/zml-omarchy-icons.service" "$HOME/.config/systemd/user/zml-omarchy-icons.service" || true
    systemctl --user daemon-reload >/dev/null 2>&1 || true
    systemctl --user enable --now zml-omarchy-icons.path >/dev/null 2>&1 || true
    mkdir -p "$HOME/.local/share/zml-omarchy"
    install -m 755 "$repo/icons/refresh-icons.sh" "$HOME/.local/share/zml-omarchy/refresh-icons.sh" || true
  fi
  return 0
}
