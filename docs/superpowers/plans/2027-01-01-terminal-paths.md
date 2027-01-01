# Terminal Folder List Implementation Plan

**Goal:** While typing a path in foot, show the folders and files that can come next, and let Tab, arrows and Enter pick one.
**Spec:** `docs/superpowers/specs/2027-01-01-terminal-welcome-design.md` ("Folders and files while typing a path")
**Who does what:** Claude wrote this and the tests; the user's local model builds both tasks through `pi`; Claude checks, installs and writes up.

## Global Constraints

- bash 5.3 builtins only, no subshells or forks on a key press. Names start with `_zml_` / `_ZML_`; everything else `local`. Restore every shell option you change.
- Never `eval` or expand what the user typed: the only expansion is a leading `~` or `~/` to `$HOME`.
- Colors: folder `\e[1;34m`, chosen `\e[1;34;7m`, gray `\e[90m`, reset `\e[0m`. Small, readable functions with a short comment each.

## Review Focus

Enter stuck after leaving the list some other way (Ctrl+C, Ctrl+U), names with spaces or `$`, huge folders, the bottom of the window, wrapped lines. Each has a test.

### Task 1: What is in the list and how it is laid out

**Files:** Create `terminal/paths.bash`. Test: `terminal/tests/paths.test.sh`

- `_zml_list_find <line>`: sets arrays `_ZML_LIST` (real names), `_ZML_LIST_DIR` (1 folder, 0 file) and `_ZML_HEAD` (the line up to where a name goes). Empty arrays when there is nothing to offer.
  - Current command: the part after the last `|`, `;` or `&`, without leading spaces and `sudo `. It must be in `_ZML_NAMES` with a usage (`_ZML_USAGE`, same index) containing `<file>` or `<folder>`, and be followed by a space.
  - `cd mkdir rmdir find`: folders only. `find`: only its first argument. Usage whose first `<...>` is `<word>` (grep, rg): only after one argument that isn't a flag.
  - The word being typed: after the last space that has no backslash before it. Starting with `-`, or containing a quote, `$`, backtick, `*`, `?`, `[`, `{`, `(`, `<` or `>`: nothing. Remove the backslashes to get the real path; split at the last `/` into folder and beginning of the name.
  - Match with globs `"$dir/$begin"*/` (folders, links to folders included) then `"$dir/$begin"*` (files), with `nullglob` and `nocaseglob` on, `dotglob` and `failglob` off. Leave out names with control characters.
  - If the beginning is `.`, `..` or the whole word is `~`, or the only match is a folder with exactly that name: list what is inside it, with `/` added to `_ZML_HEAD`. If the only match is a file with exactly that name: nothing.
- `_zml_list_line <index>`: `REPLY` = `_ZML_HEAD` + the name escaped with `printf -v ... %q`. With `_ZML_HEAD` ending in a space and a name starting with `-`, put `./` before it.
- `_zml_list_rows <columns> <max rows> <chosen index or -1>`: sets `_ZML_ROWS` (colored rows) and `_ZML_LIST_ROWS` (grid rows). Each row shorter than `columns`. Cell: icon, space, name, padded to the longest name + 3 spaces; no padding after the last column; the chosen cell is icon, name and one space, highlighted as a whole (the space comes out of the padding). Icons as in `_zml_folders` in `welcome.bash`, files `\U000F0214` without color. Names over 30 characters, or too wide for the window, are cut with `…`.
  - Filled down then across. Columns for `min(columns, 80)`; if that needs more than `max rows`, for the full width. If it still doesn't fit: pages of rows × columns, and the page with the chosen one is shown.
  - Last row, gray: none chosen and several pages: `+N more`. Chosen: `Tab / arrows move   Enter open   Esc close`, with `3 of 120   ` in front if several pages. Cut to the width.
  - `max rows` 0 or an empty list: both empty / 0.
- `_zml_list_move <index> next|prev|down|up|left|right`: `REPLY` = new index, using `_ZML_LIST_ROWS`. next/down +1 and prev -1, wrapping; up -1, and -1 from the first; left/right one column (± rows); right onto a missing cell goes to the last item if that is in a later column; otherwise stay.

- [ ] `timeout 60 bash terminal/tests/paths.test.sh` prints `all passed`.

### Task 2: On screen, with keys

**Files:** Modify `terminal/hints.bash`, `terminal/paths.bash`, `terminal/init.bash` (source `paths.bash` after `hints.bash`). Tests: `terminal/tests/paths-screen.test.sh`, and `hints-screen`, `tips`, `welcome-screen` must still pass.

State: `_ZML_CHOSEN` (-1 = not in the list), `_ZML_TYPED` (line before choosing), `_ZML_DRAWN` (line the visible list belongs to, empty if none).

- `_zml_draw`: if `_ZML_CHOSEN` >= 0 and `READLINE_LINE` is no longer the chosen line, leave the list. Not choosing: `_zml_list_find` when the cursor is at the end, otherwise no list. Under the input line draw: the hint rows, then `_ZML_ROWS`. With a list and a word already begun, only the first hint row; while choosing, no hint rows. Max list rows: 5, fewer if the window is low (keep the existing "no room" rule for hints; a list needs its rows + its last row to fit too).
- `_zml_choose <index>`: remember `_ZML_TYPED` on entering, set line, cursor at the end, draw. Index -1: back to `_ZML_TYPED`, out of the list, list still visible.
- `_zml_take`: folder: line + `/`; file: line as is. Leave the list and draw.
- Keys on entering the list, given back on leaving (one function each, `_zml_list_keys` / `_zml_list_keys_off`):
  - Tab, Shift+Tab, arrows: `bind -x` to `_zml_list_move` + `_zml_choose`. Given back: Tab, Up, Down as in `_zml_arm`; `"\e[Z"` menu-complete-backward; `"\e[C"` forward-char; `"\e[D"` backward-char.
  - Enter, proven in a spike: `bind '"\C-m": "\C-x\C-ze\C-x\C-zj"'`; `\C-x\C-ze` is a `bind -x` handler that, if the line is still the chosen one, calls `_zml_take` and does `bind -x '"\C-x\C-zj": :'`, else leaves the list and does `bind '"\C-x\C-zj": accept-line'`. Given back: `bind '"\C-m": accept-line'`.
- Tab and Down outside the list keep their two-part macros (`\C-x\C-za` then `\C-x\C-zb` / `\C-x\C-zd`). Give each its own first part: if `_ZML_DRAWN` is the current line and the cursor is at its end, enter the list at 0 (or `_zml_take` at once when there is a single match) and make the second part `bind -x ... :`; otherwise clear, `_zml_native_keys` and make the second part `menu-complete` / `history-search-forward`.
- Esc, proven in a spike: in `_zml_hints_on`, `bind -x '"\e": _zml_esc'` and `bind 'set keyseq-timeout 50'` (arrows keep working). `_zml_esc`: in the list, back to `_ZML_TYPED`; then, if a list is visible, redraw with only the hint and `_ZML_DRAWN` empty. In `_zml_hints_off`: `bind -x '"\e": :'`, keyseq-timeout 500, and leave the list.
- `_ZML_PROMPT_HOOK` also leaves the list and empties `_ZML_DRAWN`, so after Ctrl+C every key is normal again.

- [ ] All four screen tests and `paths.test.sh` print `all passed` (`timeout 110` each).
