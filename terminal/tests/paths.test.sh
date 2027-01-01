#!/usr/bin/env bash
# What the folder list contains and how it is laid out
source "$(dirname "${BASH_SOURCE[0]}")/lib.bash"
source "$TERMINAL_DIR/hints.bash"; source "$TERMINAL_DIR/paths.bash"; _zml_load_commands "$TERMINAL_DIR/commands.tsv"
HOME="$TMP/h"; mkdir -p "$HOME"/{Documents/{Letters,Taxes},Downloads,"My Files",Music,.config/omarchy/{themes,themed},.cache,Work,Workspace,-dash,'a$b'}; touch "$HOME"/{draft.txt,"two words.txt",.secret}; cd "$HOME"
find_() { _zml_list_find "$1"; local i o=''; for i in "${!_ZML_LIST[@]}"; do o+="${_ZML_LIST[i]}"; (( _ZML_LIST_DIR[i] )) && o+=/; o+=' '; done; echo "${o% }"; }
L() { eq "$1" "$(find_ "$2")" "$3"; }
L "letters narrow it" "cd Do" "Documents/ Downloads/"
L "case doesn't matter" "cd do" "Documents/ Downloads/"
L "cd: no files" "cd dr" ""
L "others: folders first, then files" "cp d" "Documents/ Downloads/ draft.txt"
L "ls shows files too" "ls dr" "draft.txt"
L "inside a folder" "cd Documents/" "Letters/ Taxes/"
L "full name, no slash: what's inside" "cd Documents" "Letters/ Taxes/"
L "full name but others too: all" "cd Work" "Work/ Workspace/"
L "home" "cd ~/.config/omarchy/" "themed/ themes/"; L "home, as in the screenshot" "cd $HOME/.config/omarchy" "themed/ themes/"
L "hidden after the dot" "cd .c" ".cache/ .config/"; hasnt "hidden ones stay hidden" "$(find_ 'cp ')" ".secret"
L "a dot alone: the hidden ones" "cd ." ".cache/ .config/"; has "two dots at the end" "$(find_ 'cd Documents/..')" "Music/"
L "two dots" "cd Documents/../Do" "Documents/ Downloads/"; has "up one folder" "$(cd Documents; find_ 'cd ..')" "Music/"
L "escaped space" 'cd My\ F' "My Files/"; L "second argument" "cp draft.txt Mu" "Music/"
L "sudo" "sudo cat dr" "draft.txt"; L "after a pipe" "ls | cat dr" "draft.txt"; L "after &&" "ls && cd Mu" "Music/"
L "a flag" "cp -" ""; L "no space yet" "cd" ""; L "not about files" "kill D" ""; L "unknown command" "qqq D" ""
L "grep: the word comes first" "grep d" ""; L "grep: then the file" "grep x dr" "draft.txt"; L "grep: flags don't count" "grep -i d" ""
L "find: only the first" "find . -name D" ""
L "quotes are left alone" 'cd "Do' ""; L "variables are left alone" 'cd $HOME/D' ""; L "patterns are left alone" 'cd D*' ""; L "no command substitution" 'cd `touch x`' ""
L "full file name: nothing left to pick" "cat draft.txt" ""; L "nothing there" "cd nope/x" ""
mkdir -p bad/$'a\e[31mb' bad/fine; L "control characters left out" "cd bad/" "fine/"
line() { _zml_list_find "$1"; _zml_list_line "$2"; echo "$REPLY"; }
eq "line" "$(line 'cd Do' 1)" "cd Downloads"; eq "line keeps ~" "$(line 'cd ~/.config/omarchy/th' 1)" "cd ~/.config/omarchy/themes"
eq "line adds the missing slash" "$(line 'cd Documents' 0)" "cd Documents/Letters"; eq "line escapes" "$(line 'cd my' 0)" 'cd My\ Files'
eq "line: dollar" "$(line 'cd a' 0)" 'cd a\$b'; cd_="$(find_ 'cd ')"; cd_="${cd_%%-dash*}"; eq "line: leading dash" "$(line 'cd ' "$(tr -cd / <<<"$cd_" | wc -c)")" "cd ./-dash"; eq "line: pipe kept" "$(line 'ls | cat dr' 0)" "ls | cat draft.txt"
( shopt -s failglob dotglob; find_ "cd zz"; find_ "cp "; shopt -q failglob && shopt -q dotglob && echo kept ) >"$TMP/o" 2>&1
hasnt "your glob settings don't matter" "$(cat "$TMP/o")" "secret"; has "and are kept" "$(cat "$TMP/o")" "kept"; hasnt "no glob error" "$(cat "$TMP/o")" "no match"

# Layout
rows() { _zml_list_find "$1"; _zml_list_rows "$2" "$3" "$4"; printf '%s\n' "${_ZML_ROWS[@]}"; }
clean() { plain | LC_ALL=C sed 's/[^ -~]//g' | tr -s ' ' | sed 's/^ //;s/ $//'; }
mkdir -p om/{branding,defaults,extensions,hooks,icons,plugins,themed,themes}
eq "down, then across" "$(rows 'cd om/' 60 5 -1 | clean)" "branding extensions icons themed
defaults hooks plugins themes"
eq "chosen: keys under it" "$(rows 'cd om/' 60 5 5 | clean | tail -1)" "Tab / arrows move Enter open Esc close"
eq "chosen: one highlighted" "$(rows 'cd om/' 60 5 5 | grep -o $'\e\[1;34;7m[^\e]*' | clean)" "plugins"
same() { rows 'cd om/' 60 5 "$1" | head -2 | plain; }
eq "choosing moves nothing" "$(same 0)$(same 3)" "$(same -1)$(same -1)"
mkdir -p many/folder{100..219}
eq "many: five rows and a count" "$(rows 'cd many/' 80 5 -1 | wc -l)" 6; has "many: the rest counted" "$(rows 'cd many/' 80 5 -1 | tail -1 | clean)" "more"
p="$(rows 'cd many/' 80 5 119 | clean)"; has "moving on shows the rest" "$p" "folder219"; has "and where you are" "$p" "120 of 120"; hasnt "first page gone" "$p" "folder100"
mkdir -p mixed/{app{10..69},a-really-long-folder-name-here}
eq "one long name doesn't spread the rest" "$(rows 'cd mixed/' 130 5 -1 | head -1 | grep -o app | wc -l)" 7
has "it is cut instead" "$(for i in 0 60; do rows 'cd mixed/' 130 5 $i; done)" "a-really-lo…"; _zml_list_find "cd mixed/a-r"; _zml_list_line 0; eq "but whole on the line" "$REPLY" "cd mixed/a-really-long-folder-name-here"
mkdir -p few/{a,b,a-really-long-folder-name-here}; has "room for all: nothing cut" "$(rows 'cd few/' 130 5 -1)" "a-really-long-folder-name-here"
mkdir -p long/averyveryveryveryveryveryveryverylongfoldername; has "long names cut" "$(rows 'cd long/' 80 5 -1)" "…"
for w in 200 80 40 20 10; do for l in "cd om/" "cd many/" "cd long/" "cp "; do for s in -1 0; do rows "$l" $w 5 $s | plain | while IFS= read -r x; do (( ${#x} < w )) || echo "$w: $x"; done; done; done; done >"$TMP/over"; eq "fits every width" "$(cat "$TMP/over")" ""
eq "low: fewer rows" "$(rows 'cd many/' 80 2 -1 | wc -l)" 3; eq "no room: nothing" "$(rows 'cd many/' 80 0 -1)" ""
# Moving: 8 folders in 2 rows
move() { _zml_list_find "cd om/"; _zml_list_rows 60 5 "$1"; _zml_list_move "$1" "$2"; echo "$REPLY"; }
eq "next" "$(move 0 next)" 1; eq "next wraps" "$(move 7 next)" 0; eq "prev wraps" "$(move 0 prev)" 7; eq "down" "$(move 1 down)" 2; eq "up" "$(move 1 up)" 0; eq "up from the first: out of the list" "$(move 0 up)" -1
eq "right" "$(move 1 right)" 3; eq "left" "$(move 3 left)" 1; eq "left edge" "$(move 1 left)" 1; eq "right edge" "$(move 7 right)" 7
mkdir -p five/{a,b,c,d,e}; move5() { _zml_list_find "cd five/"; _zml_list_rows 18 5 "$1"; _zml_list_move "$1" right; echo "$_ZML_LIST_ROWS $REPLY"; }
eq "right onto a missing cell: the last one" "$(move5 1) $(move5 3) $(move5 4)" "2 3 2 4 2 4"
before_="$(compgen -v | sort)"; _zml_list_find "cp "; _zml_list_rows 80 5 1; _zml_list_line 1; eq "no stray variables" "$(comm -13 <(echo "$before_") <(compgen -v | sort) | grep -v '^REPLY$\|^_ZML_\|^BASH\|^PIPESTATUS\|^before_\|^_$' | tr '\n' ' ')" ""
mkdir -p big; (cd big; touch f{1..3000}); s=${EPOCHREALTIME/./}; for i in 1 2 3 4 5; do _zml_list_find "cat big/f"; _zml_list_rows 100 5 -1; done; ms=$(( (${EPOCHREALTIME/./} - s) / 5000 )); (( ms < 80 )) && pass "3000 files: fast" || fail "3000 files: $ms ms per key"
finish
