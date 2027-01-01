#!/usr/bin/env bash
# System line and commands shown when foot opens: terminal/welcome.bash
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"
export XDG_STATE_HOME="$TMP/state"; mkdir -p "$XDG_STATE_HOME/zml-omarchy"
unset TMUX HERDR_ENV ZML_TERMINAL_FORCE
source "$TERMINAL_DIR/welcome.bash"
mem() { printf 'MemTotal: %s kB\nMemFree: 1 kB\nMemAvailable: %s kB\n' "$1" "$2" >"$TMP/mem"; _zml_mem "$TMP/mem"; }
mem 16214016 10656640; eq "memory" "$REPLY|$REPLY_WARN" "5.3 / 15.5 GB|0"
mem 16000000 2400000; eq "memory at 85%: no warning" "$REPLY_WARN" 0
mem 16000000 2300000; eq "memory above 85%: warning" "$REPLY_WARN" 1
_zml_mem "$TMP/none"; eq "memory unreadable" "$REPLY" ""
_zml_disk 52291792 61985792 4096; eq "disk" "$REPLY|$REPLY_WARN" "199 GB free|0"
_zml_disk 999 10000 1073741824; eq "disk under 10%: warning" "$REPLY|$REPLY_WARN" "999 GB free|1"
_zml_disk 1000 10000 1073741824; eq "disk at 10%: no warning" "$REPLY_WARN" 0
mkdir -p "$TMP/hw/hwmon0" "$TMP/hw/hwmon1" "$TMP/empty"
echo nvme >"$TMP/hw/hwmon0/name"; echo 24850 >"$TMP/hw/hwmon0/temp1_input"
echo coretemp >"$TMP/hw/hwmon1/name"; echo 50000 >"$TMP/hw/hwmon1/temp1_input"
_zml_temp "$TMP/hw"; eq "temperature from the CPU, not the disk" "$REPLY|$REPLY_WARN" "50°C|0"
echo k10temp >"$TMP/hw/hwmon1/name"; echo 85000 >"$TMP/hw/hwmon1/temp1_input"
_zml_temp "$TMP/hw"; eq "AMD, 85 degrees: warning" "$REPLY|$REPLY_WARN" "85°C|1"
_zml_temp "$TMP/empty"; eq "no sensor" "$REPLY" ""
up() { echo "$1.55 100.0" >"$TMP/up"; _zml_up "$TMP/up"; printf '%s' "$REPLY"; }
eq "up minutes" "$(up 900)" "15m"; eq "up hours" "$(up 8040)" "2h 14m"; eq "up days" "$(up 183600)" "2d 3h"
line="$(_zml_system_line | plain)"
has "system line: memory" "$line" "Memory "; has "system line: disk" "$line" " GB free"; has "system line: up" "$line" "Up "
# Version, from pacman's folder names (omarchy itself takes too long to ask)
mkdir -p "$TMP/p1/omarchy-4.6.3-1" "$TMP/p1/omarchy-settings-9.9-1" "$TMP/p1/omarchy-dev-tools-1-1" "$TMP/p2/omarchy-dev-4.7.0.r12-1" "$TMP/p3"
_zml_version "$TMP/p1"; eq "version" "$REPLY" "4.6.3"; _zml_version "$TMP/p2"; eq "version, edge channel" "$REPLY" "4.7.0.r12"; _zml_version "$TMP/p3"; eq "version unknown" "$REPLY" ""
# Router: default route with the lowest metric, from hex
printf 'Iface\tDestination\tGateway\tFlags\tRefCnt\tUse\tMetric\tMask\nwlan0\t00000000\t0101A8C0\t0003\t0\t0\t600\t00000000\neth0\t00000000\tFE00000A\t0003\t0\t0\t100\t00000000\neth0\t0000000A\t00000000\t0001\t0\t0\t100\t00FFFFFF\n' >"$TMP/route"
_zml_gateway "$TMP/route"; eq "router" "$REPLY" "10.0.0.254"
head -1 "$TMP/route" >"$TMP/noroute"; _zml_gateway "$TMP/noroute"; eq "offline: no router" "$REPLY" ""; _zml_gateway "$TMP/none"; eq "no route file" "$REPLY" ""
ip() { [[ "$*" == "-4 route get 10.0.0.254" ]] && echo "10.0.0.254 dev eth0 src 10.0.0.7 uid 1000"; }
_zml_ip "$TMP/route"; eq "ip" "$REPLY|$REPLY_WARN" "10.0.0.7|0"; _zml_ip "$TMP/noroute"; eq "ip offline" "$REPLY" ""
ip() { return 1; }; _zml_ip "$TMP/route"; eq "ip command fails" "$REPLY" ""; unset -f ip
# Title
title="$(_zml_title 80 4.6.3 | plain)"
eq "big name" "$title" "╭─╮ ╭┬╮ ╭─╮ ╭─╮ ╭─╮ ╷ ╷ ╷ ╷
│ │ │││ ├─┤ ├┬╯ │   ├─┤ ╰┬╯
╰─╯ ╵ ╵ ╵ ╵ ╵╰╴ ╰─╯ ╵ ╵  ╵    4.6.3"
eq "narrow: plain name" "$(_zml_title 30 4.6.3 | plain)" "Omarchy 4.6.3"; eq "version unknown, narrow" "$(_zml_title 20 '' | plain)" "Omarchy"
eq "just fits" "$(_zml_title 35 4.6.3 | plain | wc -l)" 3; eq "just doesn't" "$(_zml_title 34 4.6.3 | plain | wc -l)" 1
# Folders
D="$TMP/dirs"; mkdir -p "$D"/{Documents,Downloads,Games,Music,Pictures,Projects,Videos,Wallpapers,Work,.hidden}; touch "$D/file.txt"; ln -s "$TMP" "$D/Link"; rm "$D/Link"
fold() { _zml_folders "$1" "${2:-$D}" | plain; }
names() { fold "$@" | LC_ALL=C sed 's/[^ -~]//g' | tr -s ' ' | sed 's/^ //;s/ $//'; }
eq "folders, down then across" "$(names 80)" "Documents Games Pictures Videos Work
Downloads Music Projects Wallpapers"
eq "a wide window keeps the same neat block" "$(names 200)" "$(names 80)"
mkdir -p "$TMP/many"/folder{10..40}; eq "many folders use the whole width" "$(names 200 "$TMP/many" | grep -c more)" 0
eq "fewer columns" "$(names 50)" "Documents Music Videos
Downloads Pictures Wallpapers
Games Projects Work"
cols_="$(fold 80)"; col() { local l; while IFS= read -r l; do [[ $l == *"$1"* ]] && { l=${l%%"$1"*}; echo ${#l}; }; done <<<"$cols_"; }
eq "columns line up" "$(col Games) $(col Pictures) $(col Videos)" "$(col Music) $(col Projects) $(col Wallpapers)"
eq "no spaces left at the end" "$(grep -c ' $' <<<"$cols_")" 0
hasnt "no hidden ones" "$(fold 80)" "hidden"; hasnt "no files" "$(fold 80)" "file.txt"
has "an icon" "$(fold 80)" $'\U000F024B Games'
eq "too many: three rows" "$(fold 20 | wc -l)" 3; has "too many: the rest counted" "$(fold 20)" "+7 more"
mkdir -p "$TMP/none_" "$TMP/odd/a name with spaces" "$TMP/odd/"$'bad\e[31m\nname' "$TMP/odd/averyveryveryveryveryverylongname" "$TMP/odd/-dash" "$TMP/odd/[x]"
eq "no folders: nothing" "$(fold 80 "$TMP/none_")" ""; eq "missing folder: nothing" "$(fold 80 "$TMP/nope")" ""
odd="$(_zml_folders 120 "$TMP/odd")"; has "spaces" "$odd" "a name with spaces"; has "brackets" "$odd" "[x]"; has "dash" "$odd" "-dash"
hasnt "control characters can't reach the screen" "$odd" $'\e[31m'; hasnt "long names cut" "$odd" "averyveryveryveryveryverylongname"; has "cut with an ellipsis" "$odd" "…"
mkdir -p "$TMP/linked"; ln -s "$D" "$TMP/linked/Shortcut"; has "links to folders count" "$(fold 80 "$TMP/linked")" "Shortcut"
for w in 120 80 50 30 20 10; do for d in "$D" "$TMP/odd"; do
  _zml_folders $w "$d" | plain | while IFS= read -r l; do (( ${#l} <= w )) || echo "over $w: $l"; done
done; done >"$TMP/over"; eq "folders fit every width" "$(cat "$TMP/over")" ""
( shopt -s nullglob dotglob failglob; names 80 ) >"$TMP/globs" 2>&1; hasnt "your glob settings don't matter" "$(cat "$TMP/globs")" "hidden"; has "and it still lists" "$(cat "$TMP/globs")" "Documents"
eq "narrow: values wrap, none lost" "$(_zml_system_line 40 | plain | grep -oE 'Memory|Disk|Up' | tr '\n' ' ')" "Memory Disk Up "
ff() { :; }; lt() { :; }; btop() { :; }; open() { :; }; tips() { :; }; fzf() { :; }
eq "two columns" "$(_zml_commands 100 | plain | wc -l)" 3
eq "one column when narrow" "$(_zml_commands 50 | plain | wc -l)" 6
eq "unknown width counts as 80" "$(_zml_commands '' | plain | wc -l)" 3
wide="$(_zml_commands 100 | plain)"
for t in "find a file" "search past commands" "folder tree" "open this folder in Files" "live system monitor" "all commands"; do has "shows: $t" "$wide" "$t"; done
for w in 76 50 30 20; do
  eq "fits $w columns" "$(_zml_commands $w | plain | awk -v w=$w 'length($0)>w')" ""
done
eq "descriptions line up, left" "$(awk '{print index($0, $0 ~ /find a/ ? "find a" : $0 ~ /folder tree/ ? "folder tree" : "live system")}' <<<"$wide" | sort -u | wc -l)" 1
eq "descriptions line up, right" "$(awk '{print index($0, $0 ~ /search past/ ? "search past" : $0 ~ /open this/ ? "open this" : "all commands")}' <<<"$wide" | sort -u | wc -l)" 1
for w in 80 50 30 12; do
  eq "system line fits $w columns" "$(_zml_system_line $w | plain | awk -v w=$w 'length($0)>w')" ""
done
has "narrow: memory goes last" "$(_zml_system_line 30 | plain)" "Memory "
unset -f btop; hasnt "missing command left out" "$(PATH= ; _zml_commands 100)" "btop"
yes_ "foot" _zml_in_foot foot; yes_ "footclient" _zml_in_foot footclient
no_ "nested bash" _zml_in_foot bash; no_ "herdr" _zml_in_foot herdr-core
TMUX=x; no_ "tmux" _zml_in_foot foot; unset TMUX
HERDR_ENV=1; no_ "herdr pane" _zml_in_foot foot; unset HERDR_ENV
ZML_TERMINAL_FORCE=1; yes_ "forced (tests)" _zml_in_foot bash
cd "$D"
w() { COLUMNS=$1 LINES=$2 _zml_welcome | plain; }
full="$(w 100 40)"; for x in "╭─╮ ╭┬╮" "Memory " "Documents" "find a file"; do has "welcome has: $x" "$full" "$x"; done
low="$(w 100 20)"; hasnt "low window: no big name" "$low" "╭─╮"; has "low window: plain name" "$low" "Omarchy"; has "low window: folders" "$low" "Documents"
has "12 rows: commands still fit" "$(w 100 12)" "find a file"; tiny="$(w 100 8)"; has "very low: values" "$tiny" "Memory "; hasnt "very low: no folders" "$tiny" "Documents"; hasnt "very low: no commands" "$tiny" "find a file"
eq "leaves room for the prompt" "$(( $(w 100 24 | wc -l) <= 21 && $(w 40 24 | wc -l) <= 21 && $(w 40 15 | wc -l) <= 12 ))" 1
cd "$TMP/none_"; eq "no double blank lines" "$(w 100 40 | cat -s)" "$(w 100 40)"; cd "$TMP"
touch "$XDG_STATE_HOME/zml-omarchy/terminal-welcome-off"; eq "welcome off" "$(_zml_welcome)" ""
finish
