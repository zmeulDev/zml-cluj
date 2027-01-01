# Folders and files that can come next on the line: find, lay out, move, pick. Builtins only.
_ZML_LIST=(); _ZML_LIST_DIR=(); _ZML_ROWS=(); _ZML_LIST_ROWS=0

# What can come next: _ZML_LIST (names), _ZML_LIST_DIR (1 folder, 0 file),
# _ZML_HEAD (the line up to where a name goes). Nothing typed is ever evaluated.
_zml_list_find() { # line
  local line=$1 seg i cmd usage='' word args path dir begin only=0 words=0
  _ZML_LIST=(); _ZML_LIST_DIR=(); _ZML_HEAD=''
  seg=${line##*[|;&]}; seg=${seg#"${seg%%[! ]*}"}
  [[ $seg == 'sudo '* ]] && { seg=${seg#sudo }; seg=${seg#"${seg%%[! ]*}"}; }
  [[ $seg == *' '* ]] || return 0
  cmd=${seg%% *}
  for i in "${!_ZML_NAMES[@]}"; do [[ ${_ZML_NAMES[i]} == "$cmd" ]] && { usage=${_ZML_USAGE[i]}; break; }; done
  [[ $usage == *'<file>'* || $usage == *'<folder>'* ]] || return 0

  # The word being typed starts after the last space without a backslash.
  for (( i = ${#seg} - 1; i >= 0; i-- )); do [[ ${seg:i:1} == ' ' && ${seg:i-1:1} != '\' ]] && break; done
  word=${seg:i+1}; args=${seg:0:i}
  [[ $word == -* || $word == *[\'\"\$\`*?[{\(\<\>]* ]] && return 0

  # Words already given, without flags: find takes the folder first, grep the word first.
  while [[ $args == *' '* ]]; do args=${args#* }; [[ -n ${args%% *} && $args != -* ]] && (( words++ )); [[ $cmd == find ]] && return 0; done
  i=${usage#*<}; [[ ${i%%>*} == word ]] && (( words < 1 )) && return 0
  [[ $cmd == @(cd|mkdir|rmdir|find) ]] && only=1

  path=${word//\\/}; [[ $path == '~' || $path == '~/'* ]] && path=$HOME${path:1}
  begin=${path##*/}; dir=${path%"$begin"}
  _ZML_HEAD=${line%"$word"}; [[ $word == */* ]] && _ZML_HEAD+=${word%/*}/
  if [[ $begin != .. && $word != '~' ]]; then
    _zml_list_collect "$dir" "$begin" "$only"
    (( ${#_ZML_LIST[@]} == 1 )) && [[ ${_ZML_LIST[0]} == "$begin" ]] || return 0
    (( _ZML_LIST_DIR[0] )) || { _ZML_LIST=(); _ZML_LIST_DIR=(); return 0; }
  fi
  # The full name of a folder: show what is inside.
  _ZML_HEAD=$line/; _zml_list_collect "$path/" '' "$only"
}

_zml_list_collect() { # folder-with-slash beginning folders-only
  local globs p name found=()
  _ZML_LIST=(); _ZML_LIST_DIR=()
  printf -v globs '%s ' "${BASHOPTS//:/ }"
  shopt -s nullglob nocaseglob; shopt -u dotglob failglob
  found=("$1$2"*)
  [[ " $globs" == *' nullglob '* ]] || shopt -u nullglob
  [[ " $globs" == *' nocaseglob '* ]] || shopt -u nocaseglob
  [[ " $globs" == *' dotglob '* ]] && shopt -s dotglob
  [[ " $globs" == *' failglob '* ]] && shopt -s failglob
  local files=()
  for p in "${found[@]}"; do
    name=${p##*/}
    [[ $name == *[[:cntrl:]]* || $name == . || $name == .. ]] && continue
    if [[ -d $p ]]; then _ZML_LIST+=("$name"); _ZML_LIST_DIR+=(1); elif (( ! $3 )); then files+=("$name"); fi
  done
  for name in "${files[@]}"; do _ZML_LIST+=("$name"); _ZML_LIST_DIR+=(0); done
}

_zml_list_line() { # index: REPLY = the line with that name on it
  local name=${_ZML_LIST[$1]}
  [[ $_ZML_HEAD == *' ' && $name == -* ]] && name=./$name
  printf -v name '%q' "$name"; REPLY=$_ZML_HEAD$name
}

# Lays the list out in _ZML_ROWS, down then across; in pages if it is too long.
_zml_list_rows() { # columns max-rows chosen-index(-1: none)
  local width=$1 most=$2 chosen=$3 count=${#_ZML_LIST[@]} max longest=0 i row name icon gap line w cols rows first last foot='' sizes=() seen=0
  _ZML_ROWS=(); _ZML_LIST_ROWS=0
  (( most > 0 && count > 0 )) || return 0
  max=$(( width - 3 < 30 ? width - 3 : 30 )); (( max < 1 )) && max=1
  for name in "${_ZML_LIST[@]}"; do (( sizes[${#name}]++ )); done    # how many of each length
  for i in "${!sizes[@]}"; do longest=$i; done; (( longest > max )) && longest=$max
  # Up to 80 columns, then the full width, then tighter: cut the longest tenth of the names.
  for w in $(( width < 80 ? width : 80 )) "$width" tight; do
    if [[ $w == tight ]]; then
      w=$width
      for (( i = 1; i < longest; i++ )); do (( seen += sizes[i] )); (( i >= 12 && seen * 10 >= count * 9 )) && break; done
      longest=$i; max=$i
    fi
    cols=$(( (w + 2) / (longest + 5) )); (( cols < 1 )) && cols=1
    rows=$(( (count + cols - 1) / cols )); (( rows <= most )) && break
  done
  (( rows > most )) && rows=$most
  first=$(( chosen < 0 ? 0 : chosen / (rows * cols) * rows * cols ))
  last=$(( first + rows * cols < count ? first + rows * cols : count ))
  for (( row = 0; row < rows; row++ )); do
    line=''
    for (( i = first + row; i < last; i += rows )); do
      name=${_ZML_LIST[i]}; (( ${#name} > max )) && name=${name:0:max-1}…
      if (( ! _ZML_LIST_DIR[i] )); then icon=$'\U000F0214'; else
        case $name in
          Documents) icon=$'\U000F0C82' ;;
          Downloads) icon=$'\U000F024D' ;;
          Music) icon=$'\U000F1359' ;;
          Pictures) icon=$'\U000F024F' ;;
          *) icon=$'\U000F024B' ;;
        esac
      fi
      printf -v gap '%*s' "$(( i + rows < last ? longest - ${#name} + 3 : 0 ))" ''
      if (( i == chosen )); then line+=$'\e[1;34;7m'"$icon $name${gap:0:1}"$'\e[0m'${gap:1}
      elif (( _ZML_LIST_DIR[i] )); then line+=$'\e[1;34m'"$icon $name"$'\e[0m'$gap
      else line+="$icon $name$gap"; fi
    done
    _ZML_ROWS+=("$line")
  done
  _ZML_LIST_ROWS=$rows
  if (( chosen >= 0 )); then
    foot='Tab / arrows move   Enter open   Esc close'
    (( count > rows * cols )) && foot="$(( chosen + 1 )) of $count   $foot"
  elif (( last < count )); then foot="+$(( count - last )) more"; fi
  [[ -n $foot ]] && _ZML_ROWS+=($'\e[90m'"${foot:0:width-1}"$'\e[0m')
  return 0
}

_zml_list_move() { # index next|prev|down|up|left|right: REPLY = new index, -1 out of the list
  local i=$1 last=$(( ${#_ZML_LIST[@]} - 1 )) rows=$_ZML_LIST_ROWS
  case $2 in
    next|down) (( i = i < last ? i + 1 : 0 )) ;;
    prev) (( i = i > 0 ? i - 1 : last )) ;;
    up) (( i-- )) ;;
    left) (( i >= rows && (i -= rows) )) ;;
    right) if (( i + rows <= last )); then (( i += rows )); elif (( last / rows > i / rows )); then i=$last; fi ;;
  esac
  REPLY=$i
}

# --- On screen ---
# _ZML_CHOSEN: place in the list, -1 when not in it. _ZML_TYPED: the line before choosing.
# _ZML_DRAWN: the line the visible list belongs to, empty when there is none.
_ZML_CHOSEN=-1; _ZML_TYPED=''; _ZML_DRAWN=''

_zml_list_key() { _zml_list_move "$_ZML_CHOSEN" "$1"; _zml_choose "$REPLY"; }
_zml_list_keys() { # the keys while choosing
  bind -x '"\t": _zml_list_key next'; bind -x '"\e[Z": _zml_list_key prev'
  bind -x '"\e[A": _zml_list_key up'; bind -x '"\e[B": _zml_list_key down'
  bind -x '"\e[C": _zml_list_key right'; bind -x '"\e[D": _zml_list_key left'
  # Enter: the first part takes the choice, or makes the second part run the line.
  bind -x '"\C-x\C-ze": _zml_list_enter'; bind '"\C-m": "\C-x\C-ze\C-x\C-zj"'
}
_zml_list_keys_off() { # leave the list and give its keys back
  (( _ZML_CHOSEN < 0 )) && return
  _ZML_CHOSEN=-1; _ZML_ARMED=0; _zml_arm
  bind '"\e[Z": menu-complete-backward'; bind '"\e[C": forward-char'; bind '"\e[D": backward-char'
  bind '"\C-m": accept-line'
}
_zml_list_is_chosen() { (( _ZML_CHOSEN >= 0 )) && { _zml_list_line "$_ZML_CHOSEN"; [[ $REPLY == "$READLINE_LINE" ]]; }; }
_zml_list_enter() {
  if _zml_list_is_chosen; then _zml_take; bind -x '"\C-x\C-zj": :'
  else _zml_list_keys_off; bind '"\C-x\C-zj": accept-line'; fi
}

_zml_choose() { # index, or -1: back to what was typed
  if (( $1 < 0 )); then
    _zml_list_keys_off; READLINE_LINE=$_ZML_TYPED
  else
    (( _ZML_CHOSEN < 0 )) && { _ZML_TYPED=$READLINE_LINE; _zml_list_keys; }
    _ZML_CHOSEN=$1; _zml_list_line "$1"; READLINE_LINE=$REPLY
  fi
  READLINE_POINT=${#READLINE_LINE}; _zml_draw
}
_zml_take() { # put the chosen one on the line; a folder then shows what is inside
  local slash=''; (( _ZML_LIST_DIR[_ZML_CHOSEN] )) && slash=/
  _zml_list_line "$_ZML_CHOSEN"; READLINE_LINE=$REPLY$slash; READLINE_POINT=${#READLINE_LINE}
  _zml_list_keys_off; _zml_draw
}

# Tab and Down outside the list: into it if it is on screen, otherwise the native action.
_zml_list_open() { # second-part-key native-action
  if [[ -n $_ZML_DRAWN && $_ZML_DRAWN == "$READLINE_LINE" ]] && (( READLINE_POINT == ${#READLINE_LINE} )); then
    bind -x "\"$1\": :"
    _zml_choose 0; (( ${#_ZML_LIST[@]} == 1 )) && _zml_take
  else
    _zml_disarm; bind "\"$1\": $2"
  fi
}
_zml_esc() { # close the list, back to what was typed
  (( _ZML_CHOSEN >= 0 )) && { _zml_list_keys_off; READLINE_LINE=$_ZML_TYPED; READLINE_POINT=${#READLINE_LINE}; }
  [[ -n $_ZML_DRAWN ]] && _zml_draw closed
}
_zml_list_reset() { _zml_list_keys_off; _ZML_DRAWN=''; } # before every prompt (covers Ctrl+C)
