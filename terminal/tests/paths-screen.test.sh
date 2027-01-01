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
type_ "ls docu"; key Tab; eq "one match: only one step" "$(current)" "\$ ls Documents/"; has "then its contents" "$(below)" "Letters"; fresh
type_ "cd D"; eq "one letter: only the usage above" "$(below | grep -c 'previous folder')" 0; fresh
type_ "cd my"; key Tab; eq "spaces escaped" "$(current)" '$ cd My\ Files/'; key Enter; type_ "pwd"; key Enter; has "and it works" "$(screen)" "work/My Files"; type_ "cd .."; key Enter
type_ "cd "; key Up; eq "Up: still history" "$(current)" "\$ cd .."; fresh
type_ "cat al"; has "files for cat" "$(below)" "alpha1"; key Tab; key Tab; key Enter; eq "file taken" "$(current)" "\$ cat alpha2"; key Enter; eq "then it runs" "$(current)" "\$"
finish
