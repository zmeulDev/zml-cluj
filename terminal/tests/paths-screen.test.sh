#!/usr/bin/env bash
# The folder list on a real screen, with real keys
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"; source "$TERMINAL_DIR/tests/screen.bash"
W="$TMP/home/work"; mkdir -p "$W"/{Documents/{Letters,Taxes},Downloads,Music,"My Files",.hidden} "$TMP/home/many"/folder{100..219}
fresh() { key C-e; key C-u; }
start 80 20
type_ "cd "; l="$(below)"; has "cd + space: folders" "$l" "Documents"; has "hint stays above" "$(head -1 <<<"$l")" "cd <folder>"; hasnt "no files" "$l" "alpha1"; hasnt "no hidden" "$l" "hidden"
type_ "Do"; has "shorter" "$(below)" "Downloads"; hasnt "shorter: others gone" "$(below)" "Music"; eq "line intact" "$(current)" "\$ cd Do"
key Tab; eq "Tab: first" "$(current)" "\$ cd Documents"; has "keys shown" "$(below)" "Enter open"; has "list stays" "$(below)" "Downloads"
key Tab; eq "Tab: next" "$(current)" "\$ cd Downloads"; key Down; eq "Down: around" "$(current)" "\$ cd Documents"; key BTab; eq "Shift+Tab: back" "$(current)" "\$ cd Downloads"
key Left; eq "Left" "$(current)" "\$ cd Documents"; key Right; eq "Right" "$(current)" "\$ cd Downloads"; key Left
key Enter; eq "Enter takes it" "$(current)" "\$ cd Documents/"; has "and shows what's inside" "$(below)" "Letters"; eq "nothing ran" "$(screen | grep -c '^\$')" 1
key Enter; type_ "pwd"; key Enter; has "Enter again runs it" "$(screen)" "work/Documents"; type_ "cd .."; key Enter
type_ "cd Do"; key Tab; key Tab; key Escape; eq "Esc: what you typed" "$(current)" "\$ cd Do"; hasnt "Esc: list closed" "$(below)" "Downloads"
type_ "w"; has "typing opens it again" "$(below)" "Downloads"; key Escape; hasnt "Esc without choosing closes too" "$(below)" "Downloads"; eq "and keeps the line" "$(current)" "\$ cd Dow"; fresh
type_ "cd Do"; key Tab; type_ "/"; eq "typing goes on from the choice" "$(current)" "\$ cd Documents/"; has "with its contents" "$(below)" "Taxes"; fresh
type_ "cd Do"; key Tab; key Up; eq "Up from the first: what you typed" "$(current)" "\$ cd Do"; fresh
type_ "cd mu"; key Tab; eq "one match: taken at once" "$(current)" "\$ cd Music/"; fresh
type_ "cd my"; key Tab; eq "spaces escaped" "$(current)" '$ cd My\ Files/'; key Enter; type_ "pwd"; key Enter; has "and it works" "$(screen)" "work/My Files"; type_ "cd .."; key Enter
type_ "cd "; key Up; eq "Up: still history" "$(current)" "\$ cd .."; fresh
type_ "cat al"; has "files for cat" "$(below)" "alpha1"; key Tab; key Tab; key Enter; eq "file taken" "$(current)" "\$ cat alpha2"; key Enter; eq "then it runs" "$(current)" "\$"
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
start 80 6; type_ "cd "; eq "low window: line intact" "$(current)" "\$ cd"; eq "low window: one line" "$(screen | grep -c '^\$ cd')" 1
start 30 20; type_ "cd Documents/../Documents/../Do"; has "wrapped line: list below" "$(below)" "Downloads"; key Tab; key Tab; eq "wrapped: one list" "$(screen | grep -c 'Tab / ')" 1; key Enter; key Enter; type_ "pwd"; key Enter; has "wrapped: works" "$(screen | tr -d '\n')" "work/Downloads"
finish
