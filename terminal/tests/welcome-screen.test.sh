#!/usr/bin/env bash
# The welcome on a real screen: resizing lays it out again until the first command
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"; source "$TERMINAL_DIR/tests/screen.bash"
mkdir -p "$TMP/home/work"/{Documents,Downloads,Games,Music,Pictures,Projects,Videos,Wallpapers,Work}
n() { screen | grep -c -- "$1"; }
folders() { screen | grep -E 'Documents|Downloads|Games' | LC_ALL=C sed 's/[^ -~]//g' | tr -s ' ' | sed 's/^ //;s/ $//'; }
start 134 34 keep
has "wide: folders in a block" "$(folders | head -1)" "Documents"; eq "wide: one welcome" "$(n 'live system monitor')" 1
resize 60 34; eq "narrower: one welcome" "$(n 'live system monitor')" 1; eq "narrower: no broken row" "$(screen | grep -cE '^(ork|ocuments|ideos|allpapers|ames)')" 0
eq "narrower: folders in rows" "$(folders)" "Documents Music Videos
Downloads Pictures Wallpapers
Games Projects Work"
type_ "cp"; resize 110 30; eq "typed text stays" "$(current)" "\$ cp"; has "with its hint" "$(below)" "cp <"; eq "still one welcome" "$(n 'live system monitor')" 1
for w in 100 90 80 70 64; do t resize-window -x $w -y 30; sleep .02; done; sleep .6
eq "dragging: one welcome" "$(n 'live system monitor')" 1; eq "dragging: text stays" "$(current)" "\$ cp"
resize 64 16; eq "lower: no big name" "$(n '╭─╮ ╭┬╮')" 0; eq "lower: text stays" "$(current)" "\$ cp"
resize 100 34; eq "back: big name again" "$(n '╭─╮ ╭┬╮')" 1
key C-u; type_ "echo first-output"; key Enter; resize 120 34; resize 90 34
has "after a command: output is kept" "$(screen)" "first-output"; eq "after a command: prompt fine" "$(current)" "\$"
type_ "echo \$(trap -p WINCH)end"; key Enter; has "nothing left watching" "$(screen)" $'\nend'
start 100 30; resize 80 30; eq "after Ctrl+L it stays away" "$(n 'live system monitor')" 0
type_ "cp"; key C-l; eq "Ctrl+L still clears" "$(current)" "\$ cp"
finish
