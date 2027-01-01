# Hint text: load commands.tsv, format _zml_hint. Builtins only.
_zml_load_commands() {
  local file=$1 kind name usage desc params needed
  _ZML_NAMES=(); _ZML_USAGE=(); _ZML_DESC=(); _ZML_KEYS=(); _ZML_KEY_DESC=()
  declare -gA _ZML_PARAMS
  _ZML_PARAMS=()
  local IFS=$'\t'
  while IFS=$'\t' read -r kind name usage desc params || [[ -n $kind ]]; do
    [[ -z $kind ]] && continue
    if [[ $kind == cmd ]]; then
      if type -t "$name" >/dev/null 2>&1; then
        _ZML_NAMES+=("$name"); _ZML_USAGE+=("$usage"); _ZML_DESC+=("$desc")
        _ZML_PARAMS["$name"]=$params
      fi
    elif [[ $kind == key ]]; then
      needed=$usage
      if [[ $needed == - ]] || type -t "$needed" >/dev/null 2>&1; then
        _ZML_KEYS+=("$name"); _ZML_KEY_DESC+=("$desc")
      fi
    fi
  done < "$file"
}

# Truncate an ANSI string to $2 plain characters.
_zml_ansi_trunc() {
  local s=$1 n=$2 i=0 c count=0 out='' inesc=0
  while (( i < ${#s} )); do
    c=${s:i:1}
    if (( inesc )); then
      out+=$c
      if [[ $c == m ]]; then inesc=0; fi
      i=$((i+1)); continue
    fi
    if [[ $c == $'\e' ]]; then inesc=1; out+=$c; i=$((i+1)); continue; fi
    if (( count >= n )); then break; fi
    out+=$c; count=$((count+1)); i=$((i+1))
  done
  if (( count >= n )) && [[ $out != *$'\e[0m' ]]; then out+=$'\e[0m'; fi
  printf -v _ZML_TRUNC '%s' "$out"
}

_zml_hint() {
  local line=$1 cols=${2:-80}
  _ZML_HINT=(); _ZML_HINT_ANSI=()
  [[ -z $cols ]] && cols=80
  (( cols <= 0 )) && cols=80
  local seg=$line word has_space=0 rest='' last=-1 ii ch
  for (( ii=0; ii<${#seg}; ii++ )); do ch=${seg:ii:1}; [[ $ch == '|' || $ch == ';' || $ch == '&' ]] && last=$ii; done
  (( last >= 0 )) && seg=${seg:last+1}
  while [[ $seg == ' '* ]]; do seg=${seg:1}; done
  [[ -z $seg ]] && return
  if [[ $seg == sudo ]]; then
    :
  elif [[ $seg == sudo\ * ]]; then
    seg=${seg:5}
    while [[ $seg == ' '* ]]; do seg=${seg:1}; done
    [[ -z $seg ]] && return
  fi
  if [[ $seg == *' '* ]]; then
    word=${seg%% *}; has_space=1; rest=${seg#* }
  else
    word=$seg; rest=''
  fi
  [[ -z $word ]] && return
  local BLUE=$'\e[1;34m' GRAY=$'\e[90m' RESET=$'\e[0m'
  local idx=-1 i name
  # Exact lookup
  for i in "${!_ZML_NAMES[@]}"; do
    if [[ ${_ZML_NAMES[i]} == "$word" ]]; then idx=$i; break; fi
  done
  local -a plains ansis
  plains=(); ansis=()
  if (( idx >= 0 )); then
    local usage=${_ZML_USAGE[idx]} desc=${_ZML_DESC[idx]} pname=${_ZML_NAMES[idx]}
    plains+=("$usage   $desc")
    ansis+=("${BLUE}${usage}${RESET}   ${GRAY}${desc}${RESET}")
    local raw=${_ZML_PARAMS[$pname]:-}
    if [[ -n $raw && $raw != - ]]; then
      # Typed tokens after first word
      local -a toks=(); toks=()
      if [[ -n $rest ]]; then
        local t
        while [[ $rest == *' '* ]]; do t=${rest%% *}; toks+=("$t"); rest=${rest#* }; done
        toks+=("$rest")
      fi
      local -a pflags ptexts
      pflags=(); ptexts=()
      local entry
      while [[ $raw == *';'* ]]; do entry=${raw%%;*}; raw=${raw#*;}; pflags+=("${entry%%=*}"); ptexts+=("${entry#*=}"); done
      pflags+=("${raw%%=*}"); ptexts+=("${raw#*=}")
      local pi
      local -a p_plain p_ansi
      p_plain=(); p_ansi=()
      for pi in "${!pflags[@]}"; do
        local f=${pflags[pi]} txt=${ptexts[pi]} typed=0 tk
        for tk in "${toks[@]}"; do
          if [[ $tk == "$f" ]]; then typed=1; break; fi
          if (( ${#f} == 2 )) && [[ $f == -? && $tk == -[!-]* ]]; then
            local fc=${f:1} j found=0
            for (( j=1; j<${#tk}; j++ )); do [[ ${tk:j:1} == "$fc" ]] && found=1; done
            if (( found )); then typed=1; break; fi
          fi
        done
        p_plain+=("$f $txt")
        if (( typed )); then p_ansi+=("${BLUE}${f}${RESET} ${GRAY}${txt}${RESET}")
        else p_ansi+=("${GRAY}${f} ${txt}${RESET}"); fi
      done
      # Wrap: at most 2 param lines, break only if still first param line
      local cur_p='' cur_a='' nlines=0
      for pi in "${!p_plain[@]}"; do
        if [[ -z $cur_p ]]; then
          cur_p=${p_plain[pi]}; cur_a=${p_ansi[pi]}
        elif (( ${#cur_p} + 3 + ${#p_plain[pi]} < cols )); then
          cur_p+="   ${p_plain[pi]}"; cur_a+="   ${p_ansi[pi]}"
        elif (( nlines == 0 )); then
          plains+=("$cur_p"); ansis+=("$cur_a"); nlines=1
          cur_p=${p_plain[pi]}; cur_a=${p_ansi[pi]}
        else
          cur_p+="   ${p_plain[pi]}"; cur_a+="   ${p_ansi[pi]}"
        fi
      done
      if [[ -n $cur_p ]]; then plains+=("$cur_p"); ansis+=("$cur_a"); fi
    fi
  elif (( has_space == 0 )); then
    local count=0
    for i in "${!_ZML_NAMES[@]}"; do
      name=${_ZML_NAMES[i]}
      if [[ ${name:0:${#word}} == "$word" ]]; then
        plains+=("${_ZML_USAGE[i]}   ${_ZML_DESC[i]}")
        ansis+=("${BLUE}${_ZML_USAGE[i]}${RESET}   ${GRAY}${_ZML_DESC[i]}${RESET}")
        count=$((count+1)); (( count >= 3 )) && break
      fi
    done
  else
    return
  fi
  local max=$(( cols - 1 )); (( max < 0 )) && max=0
  local k
  for k in "${!plains[@]}"; do
    _ZML_HINT+=("${plains[k]:0:max}")
    _zml_ansi_trunc "${ansis[k]}" "$max"
    _ZML_HINT_ANSI+=("$_ZML_TRUNC")
  done
}

# --- On screen ---
# Typing keys run _zml_insert, which adds the character and draws the hint under the line.
_ZML_HINTS_ON=0; _ZML_ARMED=0; _ZML_PW=0
_ZML_PROMPT_HOOK=$'\n'"printf '\\e[J'; _zml_list_reset; _zml_pw"

_zml_pw() { # width of the last prompt line, without its \[ \] parts
  local p=${PS1@P}; p=${p##*$'\n'}
  while [[ $p == *$'\001'*$'\002'* ]]; do p=${p%%$'\001'*}${p#*$'\002'}; done
  _ZML_PW=${#p}
}

_zml_draw() { # [closed: without the list]; inside bind -x the cursor is on the first row of the input line
  local cols=${COLUMNS:-80} high=${LINES:-24} n down i most out='' rows=()
  _zml_list_is_chosen || _zml_list_keys_off
  if (( _ZML_CHOSEN < 0 )); then
    if [[ ${1:-} != closed ]] && (( READLINE_POINT == ${#READLINE_LINE} )); then _zml_list_find "$READLINE_LINE"; else _ZML_LIST=(); fi
  fi
  _zml_hint "$READLINE_LINE" "$cols"; n=${#_ZML_HINT_ANSI[@]}
  down=$(( (_ZML_PW + ${#READLINE_LINE}) / cols ))    # extra rows the line wraps onto
  if (( ${#_ZML_LIST[@]} )); then
    [[ $READLINE_LINE == *' ' ]] || n=$(( n > 1 ? 1 : n ))    # a name is begun: only the usage
    (( _ZML_CHOSEN >= 0 )) && n=0
  fi
  (( high < down + n + 2 )) && n=0            # no room
  most=$(( high - down - n - 3 ))             # the prompt, the row under the list, one spare
  _zml_list_rows "$cols" "$(( most > 5 ? 5 : most ))" "$_ZML_CHOSEN"
  _ZML_DRAWN=''; (( _ZML_LIST_ROWS )) && _ZML_DRAWN=$READLINE_LINE
  rows=("${_ZML_HINT_ANSI[@]:0:n}" "${_ZML_ROWS[@]}"); n=${#rows[@]}
  for (( i = 0; i < down + n; i++ )); do out+=$'\eD'; done    # make room, scrolling at the bottom
  (( down + n )) && out+=$'\e['$((down + n))A
  out+=$'\e7\r\e[J'
  (( down )) && out+=$'\e['${down}B
  for (( i = 0; i < n; i++ )); do out+=$'\e[B\r'${rows[i]}; done
  printf '%s\e8' "$out" >/dev/tty
}

# Tab and Up/Down must be native when repeated, or they lose their place. The first press
# clears the hint and gives the keys back; typing takes them again.
_zml_arm() {
  (( _ZML_ARMED )) && return
  bind '"\t": "\C-x\C-zt\C-x\C-zb"'; bind '"\e[A": "\C-x\C-za\C-x\C-zc"'; bind '"\e[B": "\C-x\C-zn\C-x\C-zd"'
  _ZML_ARMED=1
}
_zml_native_keys() {
  bind '"\t": menu-complete'; bind '"\e[A": history-search-backward'; bind '"\e[B": history-search-forward'
  _ZML_ARMED=0
}
_zml_disarm() { printf '\e7\r\e[J\e8' >/dev/tty; _zml_native_keys; }

_zml_insert() {
  READLINE_LINE=${READLINE_LINE:0:READLINE_POINT}$1${READLINE_LINE:READLINE_POINT}
  (( READLINE_POINT += 1 ))
  _zml_arm; _zml_draw
}
_zml_backspace() {
  if (( READLINE_POINT > 0 )); then
    READLINE_LINE=${READLINE_LINE:0:READLINE_POINT-1}${READLINE_LINE:READLINE_POINT}
    (( READLINE_POINT -= 1 ))
  fi
  _zml_arm; _zml_draw
}

_zml_bind_typing() { # on|off: every printable ASCII key
  local code hex ch key
  for (( code = 32; code < 127; code++ )); do
    printf -v hex '%02x' "$code"; printf -v ch "\\x$hex"
    key=$ch; [[ $ch == [\"\\] ]] && key="\\$ch"
    if [[ $1 == on ]]; then bind -x "\"$key\": _zml_insert ${ch@Q}"; else bind "\"$key\": self-insert"; fi
  done
}

_zml_hints_on() {
  (( _ZML_HINTS_ON )) && return 0
  _ZML_HINTS_ON=1
  # Private sequences: the editing keys below run a native action, then redraw.
  bind -x '"\C-x\C-za": _zml_disarm'; bind -x '"\C-x\C-zr": _zml_draw'
  bind -x '"\C-x\C-zt": _zml_list_open "\C-x\C-zb" menu-complete'
  bind -x '"\C-x\C-zn": _zml_list_open "\C-x\C-zd" history-search-forward'
  bind -x '"\e": _zml_esc'; bind 'set keyseq-timeout 50'    # Esc alone; arrows start with it too
  bind '"\C-x\C-zb": menu-complete'; bind '"\C-x\C-zc": history-search-backward'; bind '"\C-x\C-zd": history-search-forward'
  bind '"\C-x\C-zu": unix-line-discard'; bind '"\C-x\C-zw": unix-word-rubout'
  bind '"\C-x\C-zk": kill-line'; bind '"\C-x\C-zx": delete-char'
  bind '"\C-u": "\C-x\C-zu\C-x\C-zr"'; bind '"\C-w": "\C-x\C-zw\C-x\C-zr"'
  bind '"\C-k": "\C-x\C-zk\C-x\C-zr"'; bind '"\e[3~": "\C-x\C-zx\C-x\C-zr"'
  bind -x '"\C-?": _zml_backspace'; bind -x '"\C-h": _zml_backspace'
  _zml_bind_typing on
  _zml_arm
  # Clear the hint when a command runs, and before every prompt (covers Ctrl+C).
  PS0=$'\e[J'$PS0
  PROMPT_COMMAND+=$_ZML_PROMPT_HOOK
}

_zml_hints_off() {
  (( _ZML_HINTS_ON )) || return 0
  _ZML_HINTS_ON=0; _zml_list_reset
  bind -x '"\e": :'; bind 'set keyseq-timeout 500'
  _zml_native_keys
  bind '"\C-u": unix-line-discard'; bind '"\C-w": unix-word-rubout'; bind '"\C-k": kill-line'; bind '"\e[3~": delete-char'
  bind '"\C-?": backward-delete-char'; bind '"\C-h": backward-delete-char'
  _zml_bind_typing off
  PS0=${PS0#$'\e[J'}
  PROMPT_COMMAND=${PROMPT_COMMAND/"$_ZML_PROMPT_HOOK"/}
}

hints() {
  local off=${XDG_STATE_HOME:-$HOME/.local/state}/zml-omarchy/terminal-hints-off
  case "$#$1" in
    1on) rm -f "$off"; _zml_hints_on ;;
    1off) mkdir -p "${off%/*}"; : >"$off"; _zml_hints_off ;;
    *) echo "Usage: hints [on|off]"; return 1 ;;
  esac
}
