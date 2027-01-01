# tips: search the commands and shortcuts. Functions only.

# Puts text on the next prompt without running it: the prompt asks the terminal
# ESC[5n, and its answer, ESC[0n, is a key for readline that calls our function.
# The question is part of the prompt because an answer that comes earlier, before
# bash reads keys, would be printed on the screen.
_zml_prefill() {
  _ZML_PREFILL=$1
  bind -x '"\C-x\C-zp": _zml_prefill_now'
  bind '"\e[0n": "\C-x\C-zp"'
  PROMPT_COMMAND+=$'\n_zml_prefill_ask'
}
_zml_prefill_ask() {
  PROMPT_COMMAND=${PROMPT_COMMAND/$'\n_zml_prefill_ask'/}
  _ZML_PS1=$PS1; PS1+='\[\e[5n\]'
}
_zml_prefill_now() {
  PS1=$_ZML_PS1
  bind '"\e[0n": set-mark' # the prompt can be drawn again and ask again: a key that does nothing
  READLINE_LINE=$_ZML_PREFILL; READLINE_POINT=${#READLINE_LINE}
  (( _ZML_HINTS_ON )) && _zml_draw
}

_zml_tips_rows() { # text, description, kind, name; the first two are shown
  local i width=0
  for i in "${_ZML_USAGE[@]}" "${_ZML_KEYS[@]}"; do (( ${#i} > width )) && width=${#i}; done
  local row='\e[1;34m%-*s\e[0m\t\e[90m%s\e[0m\t%s\t%s\n'
  for i in "${!_ZML_NAMES[@]}"; do printf "$row" "$width" "${_ZML_USAGE[i]}" "${_ZML_DESC[i]}" cmd "${_ZML_NAMES[i]}"; done
  for i in "${!_ZML_KEYS[@]}"; do printf "$row" "$width" "${_ZML_KEYS[i]}" "${_ZML_KEY_DESC[i]}" key "${_ZML_KEYS[i]}"; done
}

tips() {
  local off=${XDG_STATE_HOME:-$HOME/.local/state}/zml-omarchy/terminal-welcome-off picked text desc kind name
  case "$#$1" in
    0) ;;
    1on) rm -f "$off"; return ;;
    1off) mkdir -p "${off%/*}"; : >"$off"; return ;;
    *) echo "Usage: tips [on|off]"; return 1 ;;
  esac
  if ! type fzf >/dev/null 2>&1; then
    while IFS=$'\t' read -r text desc _; do printf '%s   %s\n' "$text" "$desc"; done < <(_zml_tips_rows)
    return
  fi
  picked=$(_zml_tips_rows | fzf --ansi --exact --height='~60%' --reverse --no-sort --tabstop=3 \
    --delimiter=$'\t' --with-nth=1,2 --prompt='Search: ' \
    --color='16,fg+:-1:bold,bg+:-1,gutter:-1,hl:4:underline,hl+:4:underline:bold,pointer:4,prompt:4:bold,info:8,border:8,separator:8,footer:8' \
    --footer="Enter: put it on the prompt (doesn't run it)   Esc: close") || return 0
  IFS=$'\t' read -r text desc kind name <<<"$picked"
  [[ $kind == cmd ]] && _zml_prefill "$name"
  return 0
}
