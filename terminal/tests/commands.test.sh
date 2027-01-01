#!/usr/bin/env bash
# The list behind the hints and tips: terminal/commands.tsv
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"
F="$TERMINAL_DIR/commands.tsv"
yes_ "the list exists" test -s "$F"
eq "five columns, none empty, known kind" "$(awk -F'\t' 'NF!=5 || $1!~/^(cmd|key)$/ || $2=="" || $3=="" || $4=="" || $5==""' "$F")" ""
eq "no duplicate names" "$(cut -f2 "$F" | sort | uniq -d)" ""
eq "no AI tools" "$(grep -iE 'claude|codex|opencode|copilot' "$F")" ""
eq "ASCII only" "$(grep -P '[^\x00-\x7F]' "$F")" ""
want="ls lsa lt cd open ff cat bat less head tail rg grep find fd mkdir rmdir cp mv rm touch ln chmod tar zip unzip df du free ps kill btop fastfetch man tldr history clear git lazygit ssh scp curl ping ip systemctl sudo pacman omarchy nvim wc sort tips hints"
have=" $(awk -F'\t' '$1=="cmd"{print $2}' "$F" | tr '\n' ' ')"
for n in $want; do [[ $have == *" $n "* ]] || fail "missing command: $n"; done
keys=" $(awk -F'\t' '$1=="key"{print $2}' "$F" | tr '\n' ' ')"
for n in Tab Up Ctrl+R Ctrl+T Alt+C Ctrl+C Ctrl+L Ctrl+U Super+C Super+V Ctrl++ Ctrl+- Ctrl+0 Ctrl+Shift+R Ctrl+Shift+O; do
  [[ $keys == *" $n "* ]] || fail "missing key: $n"
done
while IFS=$'\t' read -r kind name usage desc params; do
  (( ${#desc} <= 45 )) || fail "$name: description over 45 characters"
  [[ $desc != *. ]] || fail "$name: description ends with a period"
  [[ $kind == cmd ]] || continue
  [[ $usage == "$name" || $usage == "$name "* ]] || fail "$name: usage must start with the name"
  [[ $params == - ]] && continue
  IFS=';' read -ra list <<<"$params"
  (( ${#list[@]} <= 5 )) || fail "$name: more than 5 parameters"
  page=""
  case $name in ls|lsa|lt|cd|open|ff|tips|hints|history|clear|omarchy|git|ip|systemctl) ;; *) page="$(MANWIDTH=100 man "$name" 2>/dev/null | col -b)" ;; esac
  for p in "${list[@]}"; do
    [[ $p == ?*=?* ]] || { fail "$name: parameter '$p' is not flag=text"; continue; }
    flag=${p%%=*} text=${p#*=}
    (( ${#text} <= 26 )) || fail "$name $flag: text over 26 characters"
    case "$name $flag" in "kill -9"|"pacman -Rs") continue ;; esac  # right, but their manuals word it differently
    [[ -n $page && $flag == -* ]] && { grep -qF -- "$flag" <<<"$page" || fail "$name $flag: not in its manual"; }
  done
done <"$F"
has "kill -9 has its dash" "$(grep -P '^cmd\tkill\t' "$F")" $'\t-9='
has "pacman -Rs has its dash" "$(grep -P '^cmd\tpacman\t' "$F")" ";-Rs="
has "cd - is the previous folder" "$(grep -P '^cmd\tcd\t' "$F")" "-=previous folder"
has "rm warns" "$(grep -P '^cmd\trm\t' "$F")" "permanently"
finish
