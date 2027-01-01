#!/usr/bin/env bash
# What the hint says: _zml_hint in terminal/hints.bash (no drawing)
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"
T=$'\t'
cat >"$TMP/c.tsv" <<TSV
cmd${T}cat${T}cat <file>${T}show a file${T}-
cmd${T}cd${T}cd <folder>${T}go to a folder${T}-=previous folder;..=up one folder
cmd${T}cp${T}cp <file> <copy>${T}copy a file${T}-r=folders too;-i=ask first;-v=show progress
cmd${T}curl${T}curl <url>${T}get a web page${T}-
cmd${T}git${T}git <action>${T}track changes${T}status=what changed;commit=save changes
cmd${T}sudo${T}sudo <command>${T}run as administrator${T}-
cmd${T}zmlnotinstalled${T}zmlnotinstalled${T}not on this machine${T}-
key${T}Ctrl+R${T}fzf${T}search past commands${T}-
TSV
source "$TERMINAL_DIR/hints.bash"
_zml_load_commands "$TMP/c.tsv"
h() { _zml_hint "$1" "${2:-80}"; local IFS='|'; printf '%s' "${_ZML_HINT[*]}"; }
CP='cp <file> <copy>   copy a file|-r folders too   -i ask first   -v show progress'
eq "whole command" "$(h cp)" "$CP"
eq "with a space" "$(h 'cp ')" "$CP"
eq "with arguments" "$(h 'cp -r a b')" "$CP"
eq "leading spaces" "$(h '  cp')" "$CP"
eq "part of a command: first three, in list order" "$(h c)" "cat <file>   show a file|cd <folder>   go to a folder|cp <file> <copy>   copy a file"
eq "part, one match" "$(h cu)" "curl <url>   get a web page"
eq "no parameters" "$(h cat)" "cat <file>   show a file"
eq "empty" "$(h '')" ""; eq "spaces" "$(h '   ')" ""
eq "unknown" "$(h xyz)" ""; eq "part followed by a space" "$(h 'c ')" ""
eq "not installed" "$(h zmlnot)" ""; eq "keys aren't commands" "$(h Ctrl)" ""
eq "after a pipe" "$(h 'cat x | cp')" "$CP"; eq "after a pipe, nothing yet" "$(h 'cat x | ')" ""
eq "after &&" "$(h 'cat x && cp -r')" "$CP"; eq "after ;" "$(h 'cat x; cp')" "$CP"
eq "sudo alone" "$(h sudo)" "sudo <command>   run as administrator"
eq "after sudo" "$(h 'sudo cp')" "$CP"
eq "glob characters are plain text" "$(h '*')" ""; eq "brackets" "$(h '[a')" ""
eq "quotes" "$(h "\"'\\\$(")" ""
eq "parameters wrap whole" "$(h cp 34)" "cp <file> <copy>   copy a file|-r folders too   -i ask first|-v show progress"
for w in 80 40 34 30 25; do
  _zml_hint "cp -r" $w
  (( ${#_ZML_HINT[@]} <= 3 )) || fail "more than 3 lines at $w"
  for l in "${_ZML_HINT[@]}"; do (( ${#l} < w )) || fail "line too long at $w: $l"; done
done
_zml_hint "cp -ri x" 80
eq "styled lines say the same" "$(printf '%s\n' "${_ZML_HINT_ANSI[@]}" | plain)" "$(printf '%s\n' "${_ZML_HINT[@]}")"
bold=$'\e[1;34m'
has "typed -r stands out" "${_ZML_HINT_ANSI[1]}" "${bold}-r"; has "typed -i, in -ri" "${_ZML_HINT_ANSI[1]}" "${bold}-i"
hasnt "-v doesn't" "${_ZML_HINT_ANSI[1]}" "${bold}-v"
_zml_hint "cp --verbose x" 80; hasnt "a long option isn't a group of short ones" "${_ZML_HINT_ANSI[1]}" "${bold}-r"
_zml_hint "git commit" 80; has "typed action" "${_ZML_HINT_ANSI[1]}" "${bold}commit"; hasnt "other action" "${_ZML_HINT_ANSI[1]}" "${bold}status"
start=${EPOCHREALTIME/./}; for i in {1..200}; do _zml_hint "cp -r" 80; _zml_hint c 80; done; took=$(( (${EPOCHREALTIME/./} - start) / 400 ))
(( took < 3000 )) && pass "fast: ${took} us" || fail "slow: ${took} us per hint"
finish
