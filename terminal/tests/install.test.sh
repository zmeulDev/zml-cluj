#!/usr/bin/env bash
# The "Terminal" sections of install.sh and uninstall.sh, run alone in a temporary home
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"
section() { awk '/^# --- Terminal -/{on=1;print;next} on&&/^# --- /{exit} on' "$REPO_DIR/$1"; }
run() { # script home dry_run set_terminal
  { echo 'set -euo pipefail; say(){ :; }; warn(){ :; }; TMP_DIRS=()'; section "$1"; } |
    env -u XDG_STATE_HOME HOME="$2" REPO="$REPO_DIR" DRY_RUN="$3" SET_TERMINAL="$4" BASHRC="$2/.bashrc" BACKUP="$2/backup" bash; }
blocks() { grep -c '^# >>> zml-omarchy terminal >>>$' "$1"; }
has "install.sh has the section" "$(section install.sh)" "zml-omarchy terminal"
has "uninstall.sh has the section" "$(section uninstall.sh)" "zml-omarchy terminal"
H="$TMP/a"; mkdir -p "$H/backup"; printf 'alias p=python' >"$H/.bashrc"
run install.sh "$H" 1 1; eq "dry run changes nothing" "$(cat "$H/.bashrc")" "alias p=python"; no_ "dry run copies nothing" test -e "$H/.local/share/zml-omarchy/terminal"
run install.sh "$H" 0 0; eq "--no-terminal changes nothing" "$(cat "$H/.bashrc")" "alias p=python"
run install.sh "$H" 0 1; eq "one block" "$(blocks "$H/.bashrc")" 1; eq "your line intact" "$(head -1 "$H/.bashrc")" "alias p=python"
for f in init.bash welcome.bash hints.bash paths.bash tips.bash commands.tsv; do yes_ "copied $f" test -r "$H/.local/share/zml-omarchy/terminal/$f"; done
no_ "tests aren't copied" test -e "$H/.local/share/zml-omarchy/terminal/tests"
before="$(cat "$H/.bashrc")"; run install.sh "$H" 0 1; eq "installing twice changes nothing" "$(cat "$H/.bashrc")" "$before"
has "loads in an interactive shell" "$(HOME="$H" ZML_TERMINAL_FORCE=1 bash --rcfile "$H/.bashrc" -ic 'type -t tips hints' 2>/dev/null)" "function"
mkdir -p "$H/.local/state/zml-omarchy"; touch "$H/.local/state/zml-omarchy/terminal-welcome-off" "$H/.local/state/zml-omarchy/terminal-hints-off"
run uninstall.sh "$H" 0 1; eq "uninstall: no block" "$(blocks "$H/.bashrc")" 0; has "uninstall: your line stays" "$(cat "$H/.bashrc")" "alias p=python"
no_ "uninstall: files gone" test -e "$H/.local/share/zml-omarchy/terminal"; eq "uninstall: markers gone" "$(ls "$H/.local/state/zml-omarchy")" ""
run uninstall.sh "$H" 0 1 && pass "uninstalling twice is fine" || fail "uninstalling twice is fine"
H="$TMP/b"; mkdir -p "$H/dots" "$H/backup"; echo 'alias p=python' >"$H/dots/bashrc"; ln -s dots/bashrc "$H/.bashrc"
run install.sh "$H" 0 1; yes_ "a linked .bashrc stays a link" test -L "$H/.bashrc"; eq "its target gets the block" "$(blocks "$H/dots/bashrc")" 1
run uninstall.sh "$H" 0 1; yes_ "still a link after uninstall" test -L "$H/.bashrc"; eq "target clean" "$(blocks "$H/dots/bashrc")" 0
for s in install.sh uninstall.sh; do
  H="$TMP/d-$s"; mkdir -p "$H/backup"; { head -3 "$TERMINAL_DIR/bashrc.block"; echo 'alias keep=me'; } >"$H/.bashrc"
  run "$s" "$H" 0 1; has "$s: a block missing its last line doesn't eat your lines" "$(cat "$H/.bashrc")" "alias keep=me"
  eq "$s: and no double block" "$(( $(grep -c '^\[\[ \$- == .*terminal/init.bash' "$H/.bashrc") <= 1 ))" 1
done
has "backup follows a link" "$(grep 'BASHRC.*BACKUP' "$REPO_DIR/install.sh")" "cp -pL"
H="$TMP/c"; mkdir -p "$H/backup"; run install.sh "$H" 0 1; eq "no .bashrc yet: created" "$(blocks "$H/.bashrc")" 1
has "--help lists the flag" "$("$REPO_DIR/install.sh" --help)" "--no-terminal"; has "--help is whole" "$("$REPO_DIR/install.sh" --help)" "see uninstall.sh"
finish
