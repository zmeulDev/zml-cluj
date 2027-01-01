# Terminal Welcome: Resizing Implementation Plan

**Goal:** Folders form a neat block, and the welcome follows the window until the first command.
**Who does what:** Claude wrote this and the tests; the user's local model builds Task 1 through `pi`; Claude checks.

## Global Constraints

- bash 5.3 builtins. Names start with `_zml_` / `_ZML_`. The code runs in the user's shell: leave no stray variables or options.

## Review Focus

Dragging (many resizes in a row), text already typed, a command already run, Ctrl+L. Each has a test.

### Task 1: Follow the window

**Files:** Modify `terminal/welcome.bash` and `terminal/init.bash` only. Tests: `terminal/tests/welcome.test.sh`, `terminal/tests/welcome-screen.test.sh`

1. `_zml_folders`: compute the columns for `min(width, 80)`. If that needs more than 3 rows, compute them again for the full width.
2. `_zml_welcome` also returns 0 without printing as now when off; leave its signature alone.
3. Add to `welcome.bash` the functions below (proven in a spike; the terminal answers `ESC[5n` with `ESC[0n`, which readline maps to our redraw, so the prompt and the typed text are kept):

```bash
_zml_welcome_watch() { # redraw on resize until the first command, unless the user has their own WINCH trap
  [[ -z $(trap -p WINCH) ]] || return 0
  _ZML_FRESH=1; _ZML_PENDING=0
  bind -x '"\C-x\C-zg": _zml_welcome_redraw'; bind '"\e[0n": "\C-x\C-zg"'
  bind '"\C-x\C-zl": clear-screen'; bind -x '"\C-x\C-zo": _zml_welcome_done'; bind '"\C-l": "\C-x\C-zo\C-x\C-zl"'
  trap _zml_welcome_resized WINCH
  PS0+='${| _zml_welcome_done; }'      # append: hints_off removes its own part from the front
}
_zml_welcome_resized() { (( _ZML_PENDING )) && return; _ZML_PENDING=1; printf '\e[5n' >/dev/tty; }
_zml_welcome_redraw()  { _ZML_PENDING=0; clear the screen with \e[H\e[2J, _zml_welcome, one newline (all to /dev/tty); then _zml_draw if _ZML_HINTS_ON; }
_zml_welcome_done()    { once only: _ZML_FRESH=0, trap - WINCH, bind -r '\e[0n', bind '"\C-l": clear-screen'; }
```

4. `init.bash`: after `_zml_welcome`, call `_zml_welcome_watch`, unless the off marker `terminal-welcome-off` exists or `set -o vi` is active.

- [ ] Both tests print `all passed`. Run them with `timeout 100`.
