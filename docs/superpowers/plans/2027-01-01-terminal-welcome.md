# Terminal Hints, Welcome and `tips` Implementation Plan

> **For agentic workers:** the tests already exist in `terminal/tests/`. Do one task at a time, make its tests pass, never edit a test. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In foot, a short explanation of the command appears under the line while you type; new windows open with a system line and a few commands; `tips` searches the whole list.

**Architecture:** `~/.bashrc` sources `init.bash`, which loads three small files and one list. Hints work by binding the printable keys to a bash function (`bind -x`) that inserts the character and draws below the line.

**Tech Stack:** bash 5.3 with readline, fzf, coreutils; tests in bash with tmux as the screen.

**Spec:** `docs/superpowers/specs/2027-01-01-terminal-welcome-design.md`

**Who does what:** the user's local model builds Tasks 1-6 through `pi`; Claude wrote the plan and tests, and does Task 7.

## Global Constraints

- English, ASCII only in `commands.tsv`. Only bash, foot and what Omarchy ships. No AI tools in the list.
- Never run a command for the user; never touch `/usr/share/omarchy`; no network.
- Names start with `_zml_` / `_ZML_`, except the commands `tips` and `hints`.
- Colors: bold blue `\e[1;34m`, bold yellow `\e[1;33m`, gray `\e[90m`, reset `\e[0m`.
- No processes started while typing: builtins only in hint code. The welcome may start one `stat`.
- Off markers: `${XDG_STATE_HOME:-$HOME/.local/state}/zml-cluj/terminal-welcome-off` and `terminal-hints-off`.
- Opening a shell gets at most 30 ms slower.

## Review Focus

1. Window resized while a hint shows, narrower, wider or very small: one hint at most, line intact (`hints-screen`).
2. Typing at the bottom of the window, or a line longer than it: the hint never covers the line (`hints-screen`).
3. Quotes, backslashes, `!`, `%`, `*`: typed exactly (`hints-screen`, `hints-text`).
4. Tab and Up/Down pressed repeatedly: still cycle (`hints-screen`).
5. `.bashrc` that is a link, lacks a final newline, or already has the block (`install`).

---

### Task 1: The list

**Files:** Create `terminal/commands.tsv`. Test: `terminal/tests/commands.test.sh`

Five tab-separated columns: kind, name, usage, description, parameters. No header.
- `cmd`: usage starts with the name, placeholders in `<>`; parameters are `flag=text;flag=text`, 5 at most, `-` if none.
- `key`: usage is the program it needs (`fzf`) or `-`; parameters `-`.
- Plain words for a beginner. Description at most 45 characters, parameter text at most 26, no final period.

```
cmd	cp	cp <file> <copy>	copy a file	-r=folders too;-i=ask before overwriting;-v=show progress
key	Ctrl+R	fzf	search past commands	-
```

Commands in this order, everyday ones first, with these parameters:
`ls` -a -R; `cd` - ..; `cat` -n; `cp` -r -i -v; `mv` -i -n -v; `mkdir` -p -v; `rm` (description says "permanently") -r -i -f; `open`; `ff`; `lt`; `lsa`; `bat` -n -p; `less` -N -S; `head` -n; `tail` -n -f; `rg` -i -l -n; `grep` -i -r -n; `find` -name -type; `fd` -H -e; `rmdir`; `touch`; `ln` -s; `chmod` +x; `tar` -x -c -z -f -v; `zip` -r; `unzip` -l -d; `df` -h; `du` -s -h; `free` -h; `ps` -e -f; `kill` -9; `btop`; `fastfetch`; `man`; `tldr`; `history`; `clear`; `git` status add commit push pull; `lazygit`; `ssh` -p -i; `scp` -r -P; `curl` -o -O -L; `ping` -c; `ip` a; `systemctl` status start stop restart; `sudo`; `pacman` -S -Ss -Rs -Syu; `omarchy` update; `nvim`; `wc` -l -w; `sort` -n -r -u; `tips` on off; `hints` on off.

Keys: `Tab` complete what you type; `Up` earlier commands; `Ctrl+R` (fzf) search past commands; `Ctrl+T` (fzf) find a file and insert its name; `Alt+C` (fzf) find a folder and go there; `Ctrl+C` stop the running command; `Ctrl+L` clear the screen; `Ctrl+U` delete before the cursor; `Super+C` copy; `Super+V` paste; `Ctrl++` bigger text; `Ctrl+-` smaller text; `Ctrl+0` normal text size; `Ctrl+Shift+R` search the text above; `Ctrl+Shift+O` open a link by its letters.

- [ ] **Step 1:** Write the file. **Step 2:** `bash terminal/tests/commands.test.sh` prints `all passed`.

### Task 2: Welcome

**Files:** Create `terminal/welcome.bash` (functions only, prints nothing when sourced). Test: `terminal/tests/welcome.test.sh`

Readings set `REPLY` (text, empty if unreadable) and `REPLY_WARN` (0 or 1), and read files with builtins:
- `_zml_mem [file=/proc/meminfo]`: `5.3 / 15.5 GB`, used = MemTotal - MemAvailable, GB = 1024^3, rounded to one decimal; warns above 85 %.
- `_zml_disk <available_blocks> <total_blocks> <block_size>`: `199 GB free`, rounded down; warns under 10 %.
- `_zml_temp [root=/sys/class/hwmon]`: `50°C` from `temp1_input` of the first sensor named `coretemp`, `k10temp`, `zenpower` or `cpu_thermal`; warns from 85.
- `_zml_up [file=/proc/uptime]`: `15m`, `2h 14m`, `2d 3h`.

And:
- `_zml_system_line`: `Memory ...   Disk ...   CPU ...   Up ...`; disk from `stat -f -c '%a %b %S' /`; empty readings skipped; labels gray, warned values bold yellow.
- `_zml_commands <columns>`: rows `ff` find a file | `Ctrl+R` search past commands; `lt` folder tree | `open .` open this folder in Files; `btop` live system monitor | `tips` all commands. Two columns from 76 columns up, else one; empty width means 80. Cut lines to the width. Commands bold blue, text gray. Skip one whose first word `type` can't find (`Ctrl+R` needs `fzf`).
- `_zml_in_foot [parent=name from /proc/$PPID/comm]`: true if `ZML_TERMINAL_FORCE` is set; false if `TMUX` or `HERDR_ENV` is set; else true for `foot` or `footclient`.
- `_zml_welcome`: nothing if the off marker exists or not in foot; else system line, blank line, commands for `$COLUMNS`, blank line.

- [ ] **Step 1:** Implement. **Step 2:** `bash terminal/tests/welcome.test.sh` prints `all passed`.

### Task 3: Hint text

**Files:** Create `terminal/hints.bash`. Test: `terminal/tests/hints-text.test.sh`

**Interfaces (produces):**
- `_zml_load_commands <file>`: fills `_ZML_NAMES` (file order, `cmd` rows that `type` finds), `_ZML_USAGE`, `_ZML_DESC`, `_ZML_PARAMS` (associative, by name), `_ZML_KEYS` (names of `key` rows whose needed program is found or `-`), `_ZML_KEY_DESC`.
- `_zml_hint <line> <columns>`: fills `_ZML_HINT` (plain) and `_ZML_HINT_ANSI` (same lines, colored).

Rules:
- Use the text after the last `|`, `;` or `&`, without leading spaces and a leading `sudo ` (`sudo` alone is a command).
- Word without a space after it: exact name, else up to 3 names that start with it. Word followed by a space: exact name only. Nothing otherwise. Compare as plain text, never as a pattern.
- Exact: line 1 `usage   description`; then parameters as `flag text`, joined with three spaces, wrapped between parameters, 2 lines at most. Prefix: one `usage   description` line each.
- Every line shorter than `columns`, cut if needed.
- Colors: usage bold blue, rest gray. A parameter's flag is bold blue only if already typed, as its own word or inside a group of short ones (`-ri` has `-r` and `-i`).
- No subshells or programs.

- [ ] **Step 1:** Implement. **Step 2:** `bash terminal/tests/hints-text.test.sh` prints `all passed`.

### Task 4: Hints on screen

**Files:** Modify `terminal/hints.bash`; create `terminal/init.bash`. Test: `terminal/tests/hints-screen.test.sh`; `hints-text.test.sh` still passes.

**Interfaces:** Consumes `_zml_hint`, `_zml_load_commands`, `_zml_welcome`, `_zml_in_foot`. Produces `_zml_hints_on`, `_zml_hints_off`, and the command `hints [on|off]` (sets the marker and takes effect at once; anything else prints `Usage: hints [on|off]` and returns 1).

`init.bash`: find its folder through `BASH_SOURCE`; source `welcome.bash`, `hints.bash`, and `tips.bash` if present; load `commands.tsv`; if in foot, turn hints on unless marked off or `set -o vi` is active, then call `_zml_welcome`.

This drawing method was proven in a spike; keep it, with the names changed and `_zml_hint` for the text:

```bash
_pw(){ # width of the last prompt line, without the \[ \] parts; run from PROMPT_COMMAND
  local p=${PS1@P}; p=${p##*$'\n'}
  while [[ $p == *$'\001'*$'\002'* ]]; do p=${p%%$'\001'*}${p#*$'\002'}; done; _ZML_PW=${#p}; }
_draw(){ # inside bind -x the cursor is on the first row of the input line
  _text "$READLINE_LINE"; local n=${#_ZML_HINT[@]} down i out=''
  down=$(( (_ZML_PW+${#READLINE_LINE})/COLUMNS ))         # extra rows the line wraps onto
  (( LINES < down+n+2 )) && n=0                           # no room
  for ((i=0;i<down+n;i++)); do out+=$'\eD'; done          # make room, scrolling at the bottom
  (( down+n )) && out+=$'\e['$((down+n))A
  out+=$'\e7\r\e[J'; (( down )) && out+=$'\e['${down}B
  for ((i=0;i<n;i++)); do out+=$'\e[B\r'${_ZML_HINT_ANSI[i]}; done
  printf '%s\e8' "$out" >/dev/tty; }
# Tab and Up/Down must be native when repeated, or they lose their place. The first press
# clears the hint and gives the keys back; typing arms them again.
_arm(){ bind '"\t": "\C-x1\C-x2"'; bind '"\e[A": "\C-x1\C-x3"'; bind '"\e[B": "\C-x1\C-x4"'; _ARMED=1; }
_disarm(){ printf '\e7\r\e[J\e8' >/dev/tty; bind 'TAB: menu-complete'; bind '"\e[A": history-search-backward'; bind '"\e[B": history-search-forward'; _ARMED=0; }
bind -x '"\C-x1": _disarm'; bind '"\C-x2": menu-complete'; bind '"\C-x3": history-search-backward'; bind '"\C-x4": history-search-forward'
# Editing keys: run the native action, then redraw.
bind '"\C-x5": unix-line-discard'; bind -x '"\C-x6": _draw'; bind '"\C-u": "\C-x5\C-x6"'
# Clear the hint when a command runs, and before every new prompt (covers Ctrl+C).
PS0='\e[J'"$PS0"; PROMPT_COMMAND+=$'\n'"printf '\\e[J'; _pw"
```

- Bind every printable ASCII character, space included; `"` and `\` need escaping in `bind`. Inserting goes at `READLINE_POINT`.
- Backspace (`\C-?`, `\C-h`) deletes before the cursor and redraws. Ctrl+W, Ctrl+K and Delete (`\e[3~`) like Ctrl+U.
- `_zml_hints_off` gives every key back (`self-insert`, `backward-delete-char`...) and undoes the PS0 and PROMPT_COMMAND changes. Turning on twice must not add them twice.

- [ ] **Step 1:** Implement. **Step 2:** both hint tests print `all passed`.

### Task 5: `tips`

**Files:** Create `terminal/tips.bash`. Test: `terminal/tests/tips.test.sh`

- `tips on|off`: the welcome marker. Anything else: `Usage: tips [on|off]`, return 1.
- `tips`: rows `usage   description` for commands, `key   description` for keys, aligned. Without `fzf`, print them. With it: `--height=~60% --reverse --no-sort --prompt='Search: '`, footer `Enter: put it on the prompt (doesn't run it)   Esc: close`. Carry the kind and name in hidden columns (`--with-nth`), search what is shown.
- Enter on a command: `_zml_prefill <name>`. On a key, or Esc: nothing, return 0.

```bash
_zml_prefill() {   # the terminal answers ESC[5n with ESC[0n, which readline maps to our function
  _ZML_PREFILL=$1
  bind -x '"\C-x7": _zml_prefill_now'   # sets READLINE_LINE and READLINE_POINT, then draws the hint if on
  bind '"\e[0n": "\C-x7"'
  printf '\e[5n'
}
```

- [ ] **Step 1:** Implement. **Step 2:** `bash terminal/tests/tips.test.sh` prints `all passed`.

### Task 6: Install and uninstall

**Files:** Create `terminal/bashrc.block`; modify `install.sh`, `uninstall.sh`. Test: `terminal/tests/install.test.sh`

`terminal/bashrc.block`, exactly:

```bash
# >>> zml-cluj terminal >>>
# Added by zml-cluj/install.sh; removed by zml-cluj/uninstall.sh.
[[ $- == *i* && -r ~/.local/share/zml-cluj/terminal/init.bash ]] && source ~/.local/share/zml-cluj/terminal/init.bash
# <<< zml-cluj terminal <<<
```

- A section headed `# --- Terminal ---...` in each script, like the dock guard's: in `install.sh` right after the dock guard section, in `uninstall.sh` before the line `say "Restarting the Omarchy shell"`, closed by a next heading `# --- Shell restart ---...`.
- Install, if `SET_TERMINAL` and not `DRY_RUN`: copy the four `.bash` files and `commands.tsv` to `$HOME/.local/share/zml-cluj/terminal/`; remove an old block with `sed -i --follow-symlinks`; append the new one on its own lines. Running twice leaves the file identical.
- Uninstall: remove the block, the folder and both markers; fine when already gone.
- `BASHRC="$HOME/.bashrc"` next to `BINDINGS=` in both; back it up as `$BACKUP/bashrc` with the others.
- `--no-terminal` sets `SET_TERMINAL=0` (default 1): parser, header comment (`Skip the terminal hints, welcome and tips`), and the line range `--help` prints.

- [ ] **Step 1:** Implement. **Step 2:** `bash terminal/tests/install.test.sh` prints `all passed`.

### Task 7: Check and write up (Claude)

- [ ] Review the whole diff; run all tests; fix what's wrong.
- [ ] `./install.sh` in full; shell start time with and without the block.
- [ ] Look at it in foot: screenshot, and a click-list for the user, resizing included.
- [ ] README (what you get, option, backup list, uninstall, layout) and the devlog entry.
