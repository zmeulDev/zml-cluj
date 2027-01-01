# System line and commands shown when a foot window opens. Functions only.

_zml_mem() {
  local file=${1:-/proc/meminfo} total= avail= line
  REPLY=""; REPLY_WARN=0
  [[ -r $file ]] || return 0
  while read -r line; do
    case $line in
      MemTotal:*) total=${line#MemTotal:*}; total=${total//[^0-9]} ;;
      MemAvailable:*) avail=${line#MemAvailable:*}; avail=${avail//[^0-9]} ;;
    esac
  done < "$file" 2>/dev/null || return 0
  [[ -n $total && -n $avail ]] || return 0
  local used=$((total - avail))
  local ut=$(( (used * 10 + 524288) / 1048576 ))
  local tt=$(( (total * 10 + 524288) / 1048576 ))
  REPLY=$((ut / 10)).$((ut % 10))" / "$((tt / 10)).$((tt % 10))" GB"
  (( used * 100 > total * 85 )) && REPLY_WARN=1 || REPLY_WARN=0
}

_zml_disk() {
  local avail=$1 total=$2 size=$3
  REPLY=""; REPLY_WARN=0
  [[ -n $avail && -n $total && -n $size ]] || return 0
  REPLY=$(( avail * size / 1073741824 ))" GB free"
  (( avail * 100 < total * 10 )) && REPLY_WARN=1 || REPLY_WARN=0
}

_zml_temp() {
  local root=${1:-/sys/class/hwmon} d name val
  REPLY=""; REPLY_WARN=0
  [[ -d $root ]] || return 0
  for d in "$root"/*; do
    [[ -r $d/name ]] || continue
    IFS= read -r name < "$d/name" 2>/dev/null || continue
    case $name in
      coretemp|k10temp|zenpower|cpu_thermal) ;;
      *) continue ;;
    esac
    [[ -r $d/temp1_input ]] || continue
    IFS= read -r val < "$d/temp1_input" 2>/dev/null || continue
    val=${val//[^0-9-]}
    [[ $val =~ ^-?[0-9]+$ ]] || continue
    local deg=$(( (val + 500) / 1000 ))
    (( val < 0 )) && deg=$(( (val - 500) / 1000 ))
    REPLY="$deg°C"
    (( deg >= 85 )) && REPLY_WARN=1 || REPLY_WARN=0
    return 0
  done
}

_zml_up() {
  local file=${1:-/proc/uptime} v
  REPLY=""; REPLY_WARN=0
  [[ -r $file ]] || return 0
  IFS= read -r v _ < "$file" 2>/dev/null || return 0
  v=${v%%.*}
  [[ $v =~ ^[0-9]+$ ]] || return 0
  local d=$(( v / 86400 )) h=$(( (v % 86400) / 3600 )) m=$(( (v % 3600) / 60 ))
  local out=""
  (( d )) && out+="${d}d "
  (( h )) && out+="${h}h "
  (( m || !d && !h )) && out+="${m}m"
  REPLY=${out% }
}

# Adds "label value" to the system line, if there is a value and room for it.
_zml_add() { # label
  [[ -n $REPLY ]] || return 0
  local len=$(( ${#1} + 1 + ${#REPLY} )) gap=''
  (( _ZML_LEN )) && gap='   '
  (( _ZML_LEN + ${#gap} + len <= _ZML_MAX )) || return 0
  (( REPLY_WARN )) && REPLY=$'\e[1;33m'$REPLY$'\e[0m'
  _ZML_LINE+=$gap$'\e[90m'$1$'\e[0m '$REPLY
  _ZML_LEN=$(( _ZML_LEN + ${#gap} + len ))
}

_zml_system_line() { # columns
  local _ZML_LINE='' _ZML_LEN=0 _ZML_MAX=${1:-80} a b s
  _zml_mem; _zml_add Memory
  if read -r a b s < <(stat -f -c '%a %b %S' / 2>/dev/null); then _zml_disk "$a" "$b" "$s"; _zml_add Disk; fi
  _zml_temp; _zml_add CPU
  _zml_up; _zml_add Up
  [[ -n $_ZML_LINE ]] && printf '%s\n' "$_ZML_LINE"
}

_zml_commands() { # columns
  local width=${1:-80} i need text line
  local cmds=(ff Ctrl+R lt "open ." btop tips) keep=()
  local texts=("find a file" "search past commands" "folder tree" "open this folder in Files" "live system monitor" "all commands")
  for i in "${!cmds[@]}"; do
    need=${cmds[i]%% *}; [[ $need == Ctrl+R ]] && need=fzf
    type "$need" >/dev/null 2>&1 && keep+=("$i")
  done
  for i in "${!keep[@]}"; do
    local c=${cmds[keep[i]]}; text=${texts[keep[i]]}
    if (( width >= 76 && i % 2 == 0 )); then
      printf '\e[1;34m%-8s\e[0m\e[90m%-26s\e[0m' "$c" "$text"
      (( i == ${#keep[@]} - 1 )) && printf '\n'
    else
      (( width < 76 && ${#text} > width - 8 )) && text=${text:0:width > 8 ? width - 8 : 0}
      printf '\e[1;34m%-8s\e[0m\e[90m%s\e[0m\n' "$c" "$text"
    fi
  done
}

_zml_in_foot() {
  local parent=${1:-}
  [[ -v ZML_TERMINAL_FORCE ]] && return 0
  [[ -v TMUX || -v HERDR_ENV ]] && return 1
  if [[ -z $parent ]]; then
    IFS= read -r parent < "/proc/$PPID/comm" 2>/dev/null || return 1
  fi
  [[ $parent == foot || $parent == footclient ]]
}

_zml_welcome() {
  local off="${XDG_STATE_HOME:-$HOME/.local/state}/zml-cluj/terminal-welcome-off"
  [[ -e $off ]] && return 0
  _zml_in_foot || return 0
  _zml_system_line "$COLUMNS"
  printf '\n'
  _zml_commands "$COLUMNS"
  printf '\n'
}
