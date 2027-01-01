#!/usr/bin/env bash
# The searchable list: terminal/tips.bash
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"; source "$TERMINAL_DIR/tests/screen.bash"
start 90 24
type_ "tips off"; key Enter; yes_ "tips off" test -e "$TMP/home/.local/state/zml-omarchy/terminal-welcome-off"
type_ "tips on"; key Enter; no_ "tips on" test -e "$TMP/home/.local/state/zml-omarchy/terminal-welcome-off"
type_ "tips what"; key Enter; has "usage" "$(screen)" "Usage: tips [on|off]"
key C-l; type_ "tips"; key Enter; sleep .6
has "search prompt" "$(screen)" "Search:"; has "footer" "$(screen)" "Esc: close"
type_ "mkdir"; sleep .3; has "finds it" "$(screen)" "mkdir <"
key Enter; sleep .5; eq "on the prompt, not run" "$(current)" "\$ mkdir"; has "with its hint" "$(below)" "mkdir <"
key C-u; key C-l; type_ "tips"; key Enter; sleep .6; type_ "permanently"; sleep .3; has "searches descriptions" "$(screen)" "rm <"
key Escape; sleep .5; eq "Esc leaves an empty prompt" "$(current)" "\$"
type_ "tips"; key Enter; sleep .6; type_ "Ctrl+Shift+O"; sleep .3; key Enter; sleep .5; eq "a key only closes the list" "$(current)" "\$"
has "without fzf: plain list" "$(HOME="$TMP/home"; source "$TERMINAL_DIR/hints.bash"; source "$TERMINAL_DIR/tips.bash"; _zml_load_commands "$TERMINAL_DIR/commands.tsv"; PATH= ; tips)" "mkdir <"
# A prompt that takes a moment (starship does): the terminal's answer arrives before bash reads keys.
type_ "PS1='\\n\$(sleep .3)\$ '"; key Enter; sleep .4; key C-l; type_ "tips"; key Enter; sleep .6; type_ "mkdir"; sleep .3; key Enter; sleep .9
eq "slow prompt: on the prompt" "$(current)" "\$ mkdir"; eq "slow prompt: nothing left on screen" "$(screen | grep -cF '[0n')" 0
key C-u; type_ "stty -a | grep -ow -- '-*echo'"; key Enter; sleep .6; has "typing is shown to programs again" "$(screen)" $'\necho\n'
finish
