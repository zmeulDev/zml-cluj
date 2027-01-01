#!/usr/bin/env bash
# The folder list: leaving it in unusual ways, small windows, hints off
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"; source "$TERMINAL_DIR/tests/screen.bash"
W="$TMP/home/work"; mkdir -p "$W"/{Documents/{Letters,Taxes},Downloads,Music,"My Files",.hidden} "$TMP/home/many"/folder{100..219}
fresh() { key C-e; key C-u; }
start 80 20
# Enter must never get stuck
type_ "cd D"; key Tab; key C-c; type_ "echo fine1"; key Enter; has "after Ctrl+C" "$(screen)" $'\nfine1'
type_ "cd D"; key Tab; key C-u; type_ "echo fine2"; key Enter; has "after Ctrl+U" "$(screen)" $'\nfine2'
type_ "cd D"; key Tab; key C-a; key C-k; type_ "echo fine3"; key Enter; has "after Ctrl+A, Ctrl+K" "$(screen)" $'\nfine3'
type_ "cd D"; key Tab; key BSpace; eq "Backspace from the choice" "$(current)" "\$ cd Document"; fresh
type_ "echo ab"; key Left; type_ "x"; eq "Left is normal outside the list" "$(current)" "\$ echo axb"; fresh
type_ "echo a b"; key Escape; eq "Esc alone changes nothing" "$(current)" "\$ echo a b"; fresh
key C-l; for i in {1..18}; do t send-keys Enter; done; sleep .4; type_ "cd "; eq "bottom of the window: line intact" "$(current)" "\$ cd"; has "bottom: list visible" "$(below)" "Documents"; key Tab; key Tab; eq "bottom: one prompt line" "$(screen | grep -c '^\$ cd')" 1; key Escape; fresh
type_ "cd ../many/"; has "many: counted" "$(below)" "more"; key Tab; has "many: position" "$(below)" "1 of 120"; key BTab; has "many: the last page" "$(below)" "folder219"; fresh
type_ "hints off"; key Enter; type_ "cd Do"; eq "hints off: no list" "$(below)" ""; key Tab; has "normal Tab" "$(screen)" "Downloads"; fresh; type_ "echo fine4"; key Enter; has "normal Enter" "$(screen)" $'\nfine4'
rm -f "$TMP/home/.local/state/zml-omarchy/terminal-hints-off"; start 80 6; type_ "cd "; eq "low window: line intact" "$(current)" "\$ cd"; eq "low window: one line" "$(screen | grep -c '^\$ cd')" 1
start 30 20; type_ "cd Documents/../Documents/../Do"; has "wrapped line: list below" "$(below)" "Downloads"; key Tab; key Tab; eq "wrapped: one list" "$(screen | grep -c 'Tab / ')" 1; key Enter; key Enter; type_ "pwd"; key Enter; has "wrapped: works" "$(screen | tr -d '\n')" "work/Downloads"
finish
