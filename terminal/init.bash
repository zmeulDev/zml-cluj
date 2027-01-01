# zml-omarchy: hints while typing, welcome and tips, for foot. Sourced from ~/.bashrc.
_ZML_DIR=${BASH_SOURCE[0]%/*}
source "$_ZML_DIR/welcome.bash"
source "$_ZML_DIR/hints.bash"
source "$_ZML_DIR/paths.bash"
[[ -r $_ZML_DIR/tips.bash ]] && source "$_ZML_DIR/tips.bash"
_zml_load_commands "$_ZML_DIR/commands.tsv"
if _zml_in_foot; then
  # The keys are set up for bash's default (emacs) editing mode.
  if [[ ! -e ${XDG_STATE_HOME:-$HOME/.local/state}/zml-omarchy/terminal-hints-off && ! -o vi ]]; then _zml_hints_on; fi
  _zml_welcome
  if [[ ! -e ${XDG_STATE_HOME:-$HOME/.local/state}/zml-omarchy/terminal-welcome-off && ! -o vi ]]; then _zml_welcome_watch; fi
fi
