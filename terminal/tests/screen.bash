# A real interactive bash on a fake screen (tmux), for hints and tips. Nothing of yours is touched.
command -v tmux >/dev/null || { echo "skipped: no tmux"; exit 0; }
SOCK="zmltest$$"
t() { tmux -L "$SOCK" -f /dev/null "$@"; }
trap 't kill-server 2>/dev/null; rm -rf "$TMP"' EXIT
start() { # columns lines [keep: leave the welcome on screen]
  t kill-server 2>/dev/null
  mkdir -p "$TMP/home/work" "$TMP/home/.local/state"; touch "$TMP"/home/work/alpha{1,2}
  cat >"$TMP/home/rc" <<RC
export OMARCHY_PATH=/usr/share/omarchy
bind -f /usr/share/omarchy/default/bash/inputrc 2>/dev/null
HISTFILE=; PS1='\[\e[1m\]\$ \[\e[0m\]'; cd ~/work
source "$TERMINAL_DIR/init.bash"
RC
  t new-session -d -x "$1" -y "$2" "env -u TMUX -u HERDR_ENV -u XDG_STATE_HOME ZML_TERMINAL_FORCE=1 HOME='$TMP/home' bash --noprofile --rcfile '$TMP/home/rc' -i"
  t set -g window-size manual; t set -g escape-time 0; sleep 1; [[ ${3:-} == keep ]] || { t send-keys C-l; sleep .3; }
}
type_() { t send-keys -l -- "$1"; sleep .3; }
key() { t send-keys "$@"; sleep .4; }
resize() { t resize-window -x "$1" -y "$2"; sleep .5; }
screen() { t capture-pane -p; }
current() { t capture-pane -p | sed -n "$(( $(t display -p '#{cursor_y}') + 1 ))p" | sed 's/ *$//'; }
below() { t capture-pane -p | tail -n "+$(( $(t display -p '#{cursor_y}') + 2 ))" | sed 's/ *$//;/^$/d'; }
