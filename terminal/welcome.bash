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

# Omarchy's version from pacman's folder names: asking omarchy itself takes 45 ms.
_zml_version() {
  local root=${1:-/var/lib/pacman/local} globs found
  REPLY=""; REPLY_WARN=0
  globs=$(shopt -p nullglob failglob)
  shopt -s nullglob; shopt -u failglob
  found=("$root"/omarchy-[0-9]* "$root"/omarchy-dev-[0-9]*)
  eval "$globs"
  (( ${#found[@]} )) || return 0
  REPLY=${found[0]##*/omarchy-}; REPLY=${REPLY#dev-}; REPLY=${REPLY%%-*}
}

_zml_gateway() {
  # The router of the default route with the lowest metric; the file has it in reversed hex.
  local file=${1:-/proc/net/route} iface dest gw flags ref use metric mask best= best_metric=
  REPLY=""; REPLY_WARN=0
  [[ -r $file ]] || return 0
  while read -r iface dest gw flags ref use metric mask; do
    [[ $dest == 00000000 && $gw != 00000000 && $gw != "" && $metric =~ ^[0-9]+$ ]] || continue
    if [[ -z $best_metric || $metric -lt $best_metric ]]; then
      best=$gw; best_metric=$metric
    fi
  done < "$file" 2>/dev/null || true
  [[ -n $best ]] || return 0
  REPLY=$((16#${best:6:2})).$((16#${best:4:2})).$((16#${best:2:2})).$((16#${best:0:2}))
}

_zml_ip() { # this computer's address towards the router, so the local one even with a VPN
  REPLY=""; REPLY_WARN=0
  _zml_gateway "${1:-/proc/net/route}"
  local router=$REPLY word prev= out
  REPLY=""
  [[ -n $router ]] || return 0
  out=$(ip -4 route get "$router" 2>/dev/null) || return 0
  for word in $out; do
    if [[ $prev == src ]]; then REPLY=$word; return 0; fi
    prev=$word
  done
}

# Adds "label value" to the system line, if there is a value.
_zml_add() { # label
  [[ -n $REPLY ]] || return 0
  local len=$(( ${#1} + 1 + ${#REPLY} )) gap=''
  (( _ZML_LEN )) && gap='   '
  (( len > _ZML_MAX )) && return 0
  if (( _ZML_LEN + ${#gap} + len > _ZML_MAX )); then
    printf '%s\n' "$_ZML_LINE"
    _ZML_LINE=''; _ZML_LEN=0; gap=''
  fi
  (( REPLY_WARN )) && REPLY=$'\e[1;33m'$REPLY$'\e[0m'
  _ZML_LINE+=$gap$'\e[90m'$1$'\e[0m '$REPLY
  _ZML_LEN=$(( _ZML_LEN + ${#gap} + len ))
}

_zml_system_line() { # columns
  local _ZML_LINE='' _ZML_LEN=0 _ZML_MAX=${1:-80} a b s
  _zml_ip; _zml_add IP
  _zml_mem; _zml_add Memory
  if read -r a b s < <(stat -f -c '%a %b %S' / 2>/dev/null); then _zml_disk "$a" "$b" "$s"; _zml_add Disk; fi
  _zml_temp; _zml_add CPU
  _zml_up; _zml_add Up
  [[ -n $_ZML_LINE ]] && printf '%s\n' "$_ZML_LINE"
}

_zml_title() { # columns version
  local cols=${1:-80} ver=${2:-}
  if (( cols >= 30 + ${#ver} )); then
    printf '\e[34m%s\e[0m\n' '╭─╮ ╭┬╮ ╭─╮ ╭─╮ ╭─╮ ╷ ╷ ╷ ╷'
    printf '\e[34m%s\e[0m\n' '│ │ │││ ├─┤ ├┬╯ │   ├─┤ ╰┬╯'
    if [[ -n $ver ]]; then
      printf '\e[34m%s\e[0m    \e[90m%s\e[0m\n' '╰─╯ ╵ ╵ ╵ ╵ ╵╰╴ ╰─╯ ╵ ╵  ╵' "$ver"
    else
      printf '\e[34m%s\e[0m\n' '╰─╯ ╵ ╵ ╵ ╵ ╵╰╴ ╰─╯ ╵ ╵  ╵'
    fi
  else
    if [[ -n $ver ]]; then
      printf '\e[1;34mOmarchy\e[0m \e[90m%s\e[0m\n' "$ver"
    else
      printf '\e[1;34mOmarchy\e[0m\n'
    fi
  fi
}

_zml_folders() { # columns [dir]
  local width=${1:-80} dir=${2:-.} globs p name icon i row longest=0 line cell
  local names=() icons=()
  globs=$(shopt -p nullglob dotglob failglob)
  shopt -s nullglob; shopt -u dotglob failglob
  for p in "$dir"/*; do [[ -d $p ]] && names+=("${p##*/}"); done
  eval "$globs"
  (( ${#names[@]} )) || return 0

  local max=$(( width - 2 < 24 ? width - 2 : 24 ))
  (( max < 1 )) && max=1
  for i in "${!names[@]}"; do
    name=${names[i]//[[:cntrl:]]/}
    case $name in
      Documents) icon=$'\U000F0C82' ;;
      Downloads) icon=$'\U000F024D' ;;
      Music) icon=$'\U000F1359' ;;
      Pictures) icon=$'\U000F024F' ;;
      *) icon=$'\U000F024B' ;;
    esac
    (( ${#name} > max )) && name=${name:0:max-1}…
    (( ${#name} > longest )) && longest=${#name}
    names[i]=$name; icons+=("$icon")
  done

  local count=${#names[@]} eff rows more=0 cols
  eff=$(( width < 80 ? width : 80 ))
  cols=$(( (eff + 3) / (longest + 5) ))
  (( cols < 1 )) && cols=1
  rows=$(( (count + cols - 1) / cols ))
  if (( rows > 3 )); then
    cols=$(( (width + 3) / (longest + 5) )); (( cols < 1 )) && cols=1
    rows=$(( (count + cols - 1) / cols ))
  fi
  if (( rows > 3 )); then rows=3; more=$(( count - cols * 3 + 1 )); count=$(( cols * 3 )); fi
  for (( row = 0; row < rows; row++ )); do
    line=''
    for (( i = row; i < count; i += rows )); do
      if (( more && i == count - 1 )); then
        line+=$'\e[90m'"+$more more"$'\e[0m'
      else
        printf -v cell '%*s' "$(( i + rows < count ? longest - ${#names[i]} + 3 : 0 ))" ''
        line+=$'\e[1;34m'"${icons[i]} ${names[i]}"$'\e[0m'$cell
      fi
    done
    printf '%s\n' "$line"
  done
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
  [[ -e ${XDG_STATE_HOME:-$HOME/.local/state}/zml-omarchy/terminal-welcome-off ]] && return 0
  _zml_in_foot || return 0
  local cols=${COLUMNS:-80} lines=${LINES:-24} block used=0 i
  _zml_version
  local blocks=(
    "$(_zml_title "$(( lines < 26 ? 1 : cols ))" "$REPLY")"
    "$(_zml_system_line "$cols")"
    "$(_zml_folders "$cols")"
    "$(_zml_commands "$cols")"
  )
  # Rows used, each block with the blank line after it.
  for block in "${blocks[@]}"; do
    [[ -n $block ]] && { block=${block//[!$'\n']/}; (( used += ${#block} + 2 )); }
  done
  for i in 2 3; do    # too low: leave out the folders, then the commands
    (( used > lines - 3 )) && [[ -n ${blocks[i]} ]] || continue
    block=${blocks[i]//[!$'\n']/}; (( used -= ${#block} + 2 )); blocks[i]=''
  done
  for block in "${blocks[@]}"; do [[ -n $block ]] && printf '%s\n\n' "$block"; done
  return 0
}

_zml_welcome_watch() { # redraw on resize until the first command, unless the user has their own WINCH trap
  [[ -z $(trap -p WINCH) ]] || return 0
  _ZML_FRESH=1; _ZML_PENDING=0
  bind -x '"\C-x\C-zg": _zml_welcome_redraw'; bind '"\e[0n": "\C-x\C-zg"'
  bind '"\C-x\C-zl": clear-screen'; bind -x '"\C-x\C-zo": _zml_welcome_done'; bind '"\C-l": "\C-x\C-zo\C-x\C-zl"'
  trap _zml_welcome_resized WINCH
  PS0+='${| _zml_welcome_done; }'
}
_zml_welcome_resized() { (( _ZML_PENDING )) && return; _ZML_PENDING=1; printf '\e[5n' >/dev/tty; }
_zml_welcome_redraw() {
  _ZML_PENDING=0
  { printf '\e[H\e[2J'; _zml_welcome; printf '\n'; } >/dev/tty
  (( _ZML_HINTS_ON )) && _zml_draw
}
_zml_welcome_done() {
  (( _ZML_FRESH )) || return 0
  _ZML_FRESH=0
  trap - WINCH
  bind -r '\e[0n'; bind '"\C-l": clear-screen'
}
