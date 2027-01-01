#!/usr/bin/env bash
# System line and commands shown when foot opens: terminal/welcome.bash
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"
export XDG_STATE_HOME="$TMP/state"; mkdir -p "$XDG_STATE_HOME/zml-cluj"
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
has "welcome prints" "$(_zml_welcome | plain)" "Memory "
touch "$XDG_STATE_HOME/zml-cluj/terminal-welcome-off"; eq "welcome off" "$(_zml_welcome)" ""
finish
