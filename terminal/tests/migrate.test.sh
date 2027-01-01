#!/usr/bin/env bash
# migrate.sh: moving an old zml-cluj install to zml-omarchy in a temporary home
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"

mkdir -p "$TMP/bin"
cat >"$TMP/bin/systemctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"${MIGRATE_CALLS:?}"
EOF
chmod +x "$TMP/bin/systemctl"

run() { # home
  HOME="$1" PATH="$TMP/bin:$PATH" MIGRATE_CALLS="$TMP/calls" REPO_DIR="$REPO_DIR" \
    bash -c 'set -euo pipefail; source "$REPO_DIR/migrate.sh"; migrate_data; migrate_config "$REPO_DIR"'
}

H="$TMP/a"
mkdir -p "$H/.config/hypr" "$H/.config/solaar" "$H/.config/uwsm/env.d" "$H/.config/systemd/user" \
  "$H/.local/state/zml-cluj/backup-20260101-120000" "$H/.local/share/zml-cluj" "$H/.local/state/zml-omarchy" "$H/.local/share/zml-omarchy"
printf 'old-state\n' >"$H/.local/state/zml-cluj/marker"
printf 'dot\n' >"$H/.local/state/zml-cluj/.hidden"
printf 'backup\n' >"$H/.local/state/zml-cluj/backup-20260101-120000/settings.env"
ln -s "$H/.local/state/zml-cluj/backup-20260101-120000" "$H/.local/state/zml-cluj/latest"
printf 'hide\n' >"$H/.local/share/zml-cluj/hide-app.sh"
printf 'dot-share\n' >"$H/.local/share/zml-cluj/.dot"
printf 'old\n' >"$H/.local/share/zml-cluj/keep.txt"
printf 'new\n' >"$H/.local/share/zml-omarchy/keep.txt"
printf 'already\n' >"$H/.local/state/zml-omarchy/already.txt"

cat >"$H/.config/hypr/bindings.lua" <<'EOF'
-- >>> zml-cluj >>>
-- Added by zml-cluj/install.sh; removed by zml-cluj/uninstall.sh.
o.rebind("SUPER + H", "Hide app", "~/.local/share/zml-cluj/hide-app.sh")
cd ~/Projects/zml-cluj
-- <<< zml-cluj <<<
EOF
printf -- '-- zml-cluj: lighter blur\nrequire("hypr.zml-perf")\n' >"$H/.config/hypr/hyprland.lua"
cat >"$H/.bashrc" <<'EOF'
# >>> zml-cluj terminal >>>
# Added by zml-cluj/install.sh; removed by zml-cluj/uninstall.sh.
source ~/.local/share/zml-cluj/terminal/init.bash
# <<< zml-cluj terminal <<<
cd ~/Projects/zml-cluj
EOF
printf '# zml-cluj: gesture button\nplain: zml-cluj\n' >"$H/.config/solaar/rules.yaml"
printf 'font\n' >"$H/.config/uwsm/env.d/20-zml-cluj-font"
printf 'cursor\n' >"$H/.config/uwsm/env.d/21-zml-cluj-cursor"
printf 'old path\n' >"$H/.config/systemd/user/zml-cluj-icons.path"
printf 'old service\n' >"$H/.config/systemd/user/zml-cluj-icons.service"

: >"$TMP/calls"
run "$H"

has "bindings block renamed" "$(cat "$H/.config/hypr/bindings.lua")" ">>> zml-omarchy >>>"
hasnt "bindings: no old block marker" "$(cat "$H/.config/hypr/bindings.lua")" ">>> zml-cluj"
hasnt "bindings: no old Added by" "$(cat "$H/.config/hypr/bindings.lua")" "Added by zml-cluj"
has "bindings: path renamed" "$(cat "$H/.config/hypr/bindings.lua")" ".local/share/zml-omarchy/hide-app.sh"
hasnt "bindings: no old path" "$(cat "$H/.config/hypr/bindings.lua")" ".local/share/zml-cluj/"
has "bindings: your own line kept" "$(cat "$H/.config/hypr/bindings.lua")" "cd ~/Projects/zml-cluj"
has "hyprland comment renamed" "$(cat "$H/.config/hypr/hyprland.lua")" "-- zml-omarchy: lighter blur"
has "bashrc block renamed" "$(cat "$H/.bashrc")" "# >>> zml-omarchy terminal >>>"
hasnt "bashrc: no old block marker" "$(cat "$H/.bashrc")" "# >>> zml-cluj"
has "bashrc: your own line kept" "$(cat "$H/.bashrc")" "cd ~/Projects/zml-cluj"
has "rules comment renamed" "$(cat "$H/.config/solaar/rules.yaml")" "# zml-omarchy: gesture button"
has "rules: other line kept" "$(cat "$H/.config/solaar/rules.yaml")" "plain: zml-cluj"
yes_ "state file moved" test -f "$H/.local/state/zml-omarchy/marker"
yes_ "state dotfile moved" test -f "$H/.local/state/zml-omarchy/.hidden"
yes_ "share file moved" test -f "$H/.local/share/zml-omarchy/hide-app.sh"
yes_ "share dotfile moved" test -f "$H/.local/share/zml-omarchy/.dot"
no_ "empty old state dir gone" test -e "$H/.local/state/zml-cluj"
has "latest points to new backup" "$(readlink "$H/.local/state/zml-omarchy/latest")" "/.local/state/zml-omarchy/backup-20260101-120000"
yes_ "latest still resolves" test -e "$H/.local/state/zml-omarchy/latest"
eq "existing new entry not overwritten" "$(cat "$H/.local/share/zml-omarchy/keep.txt")" "new"
yes_ "conflicting old entry left" test -f "$H/.local/share/zml-cluj/keep.txt"
yes_ "pre-existing new entry kept" test -f "$H/.local/state/zml-omarchy/already.txt"
no_ "old font gone" test -e "$H/.config/uwsm/env.d/20-zml-cluj-font"
yes_ "new font installed" test -f "$H/.config/uwsm/env.d/20-zml-omarchy-font"
no_ "old cursor gone" test -e "$H/.config/uwsm/env.d/21-zml-cluj-cursor"
yes_ "new cursor installed" test -f "$H/.config/uwsm/env.d/21-zml-omarchy-cursor"
no_ "old path unit gone" test -e "$H/.config/systemd/user/zml-cluj-icons.path"
no_ "old service unit gone" test -e "$H/.config/systemd/user/zml-cluj-icons.service"
yes_ "new path unit installed" test -f "$H/.config/systemd/user/zml-omarchy-icons.path"
yes_ "new service unit installed" test -f "$H/.config/systemd/user/zml-omarchy-icons.service"
has "new unit from repo" "$(cat "$H/.config/systemd/user/zml-omarchy-icons.path")" "zml-omarchy-icons.service"
yes_ "refresh-icons installed" test -f "$H/.local/share/zml-omarchy/refresh-icons.sh"
eq "refresh-icons mode 755" "$(stat -c %a "$H/.local/share/zml-omarchy/refresh-icons.sh")" "755"
has "old unit disabled" "$(cat "$TMP/calls")" "disable --now zml-cluj-icons.path"
has "daemon-reload called" "$(cat "$TMP/calls")" "daemon-reload"
has "new unit enabled" "$(cat "$TMP/calls")" "enable --now zml-omarchy-icons.path"

before="$(cd "$H" && find . | sort)"
before_bindings="$(cat "$H/.config/hypr/bindings.lua")"
before_bashrc="$(cat "$H/.bashrc")"
before_latest="$(readlink "$H/.local/state/zml-omarchy/latest")"
: >"$TMP/calls"
run "$H"
eq "second run: tree unchanged" "$(cd "$H" && find . | sort)" "$before"
eq "second run: bindings unchanged" "$(cat "$H/.config/hypr/bindings.lua")" "$before_bindings"
eq "second run: bashrc unchanged" "$(cat "$H/.bashrc")" "$before_bashrc"
eq "second run: latest unchanged" "$(readlink "$H/.local/state/zml-omarchy/latest")" "$before_latest"
eq "second run: no systemctl calls" "$(cat "$TMP/calls")" ""

H="$TMP/b"; mkdir -p "$H"
: >"$TMP/calls"
run "$H"
no_ "nothing old: no new state dir" test -e "$H/.local/state/zml-omarchy"
no_ "nothing old: no new share dir" test -e "$H/.local/share/zml-omarchy"
no_ "nothing old: no old dirs created" test -e "$H/.local/state/zml-cluj"
eq "nothing old: no systemctl calls" "$(cat "$TMP/calls")" ""
H="$TMP/c"; mkdir -p "$H/.local/state/zml-cluj" "$H/.local/state/zml-omarchy"
echo first >"$H/.local/state/zml-cluj/install.log"; echo second >"$H/.local/state/zml-omarchy/install.log"
run "$H"
eq "logs joined, oldest first" "$(cat "$H/.local/state/zml-omarchy/install.log")" $'first\nsecond'
no_ "logs joined: old folder gone" test -e "$H/.local/state/zml-cluj"
finish
