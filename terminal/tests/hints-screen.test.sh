#!/usr/bin/env bash
# The hint on a real screen: drawing, resizing and keys
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"; source "$TERMINAL_DIR/tests/screen.bash"
start 80 12
type_ "cp"; eq "typed line intact" "$(current)" "\$ cp"; has "hint below" "$(below)" "cp <"
type_ " -r"; has "hint stays" "$(below)" "-r "; type_ " a"; eq "line goes on" "$(current)" "\$ cp -r a"
key BSpace; eq "backspace" "$(current)" "\$ cp -r"
type_ "b"; eq "backspace took one character, not the space" "$(current)" "\$ cp -r b"; key BSpace; key BSpace
key Left; key Left; type_ "x"; eq "typing in the middle" "$(current)" "\$ cp x-r"
key C-u; eq "Ctrl+U clears after the cursor only" "$(current)" "\$ -r"; eq "hint gone" "$(below)" ""
key C-e; key C-u; type_ 'echo "a\b" $HOME ; # !'\''%{}'; eq "special characters" "$(current)" '$ echo "a\b" $HOME ; # !'\''%{}'
key C-e; key C-u; type_ "mkdir new"; key Enter; yes_ "Enter runs it" test -d "$TMP/home/work/new"; hasnt "Enter removes the hint" "$(screen)" "mkdir <"
type_ "cp"; key C-c; hasnt "Ctrl+C removes the hint" "$(below)$(screen)" "cp <"
type_ "echo one"; key Enter; type_ "echo two"; key Enter
type_ "ec"; key Up; eq "Up: last match" "$(current)" "\$ echo two"; key Up; eq "Up again" "$(current)" "\$ echo one"; key C-e; key C-u
type_ "cp al"; key Tab; key Tab; a="$(current)"; key Tab; b="$(current)"
has "Tab completes" "$a" "\$ cp alpha"; [[ $a != "$b" ]] && pass "Tab moves on" || fail "Tab moves on ($a, $b)"
hasnt "no hint mixed into Tab's list" "$(below)" "cp <"; type_ " "; has "hint back after Tab" "$(below)" "cp <"; key C-u
t send-keys C-l; sleep .3; for i in {1..14}; do t send-keys Enter; done; sleep .5
type_ "cp"; eq "bottom of the window: line intact" "$(current)" "\$ cp"; has "bottom: hint visible" "$(below)" "cp <"
type_ " alpha alpha alpha alpha alpha alpha alpha alpha alpha alpha alpha alpha alpha"
has "wrapped line: hint below it" "$(below)" "cp <"; eq "wrapped: one hint" "$(screen | grep -c 'cp <')" 1
resize 40 12; type_ "b"; eq "narrower: one hint" "$(screen | grep -c 'cp <')" 1; has "narrower: below the line" "$(below)" "cp <"
resize 110 16; type_ "c"; eq "wider: one hint" "$(screen | grep -c 'cp <')" 1; has "wider: line whole" "$(current)" "alphabc"
key C-u; type_ "cp a/b-c"; key C-w; eq "Ctrl+W deletes back to the space" "$(current)" "\$ cp"; type_ "z"; eq "and keeps the space" "$(current)" "\$ cp z"
key C-u; eq "clean after Ctrl+U" "$(below)" ""
start 80 12; type_ "cp"; resize 24 12; type_ " "; eq "very narrow: one hint at most" "$(( $(screen | grep -c 'cp <') <= 1 ))" 1; eq "very narrow: line intact" "$(current)" "\$ cp"
resize 80 2; type_ "a"; eq "too low: no hint" "$(below)" ""; eq "too low: line intact" "$(current)" "\$ cp a"
start 80 12; type_ "hints off"; key Enter; type_ "cp"; eq "hints off" "$(below)" ""; key C-u
type_ "hints on"; key Enter; type_ "cp"; has "hints on" "$(below)" "cp <"; key C-u
type_ "hints what"; key Enter; has "usage" "$(screen)" "Usage: hints [on|off]"
finish
