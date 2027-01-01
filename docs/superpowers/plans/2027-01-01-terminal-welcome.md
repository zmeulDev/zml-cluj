# Terminal Welcome and `tips` Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every new foot window shows a system line and six useful commands, and `tips` opens a searchable list of everyday ones.

**Architecture:** One bash file, sourced from a marked block in `~/.bashrc`, defines the system readings, the welcome and `tips`. The list is a separate TSV file, so adding a tip needs no code. `install.sh` copies both to `~/.local/share/zml-cluj/terminal/`.

**Tech Stack:** bash 5.3, fzf, coreutils `stat`; tests in plain bash.

**Spec:** `docs/superpowers/specs/2027-01-01-terminal-welcome-design.md`

## Global Constraints

- English everywhere in the repo. Nothing under `/usr/share/omarchy` is touched.
- Universal commands only: in Omarchy's `omarchy-base.packages`, its bash defaults, bash or coreutils. No Claude Code or other AI tool.
- `tips` never runs a command. Destructive entries say so.
- No network access; the welcome adds at most 30 ms to opening a shell.
- Warnings: memory above 85 %, less than 10 % of the disk free, CPU at 85 °C or more.
- Colors only from the terminal's palette (4 blue, 3 yellow, 90 gray), so they follow the theme.
- All shell names start with `_zml_`, except `tips`.
- Every change gets a `docs/devlog.md` entry. Commits end with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`.

## Review Focus

1. A tip with quotes, backslashes or `$`: reaches the prompt unchanged, unexpanded (Task 2).
2. `~/.bashrc` is a symlink into a dotfiles repo: stays a symlink, its target gets the block (Task 3).
3. `install.sh` run twice, or a `.bashrc` with no final newline: one block, on its own lines, user text intact (Task 3).
4. A narrow window, or `COLUMNS` unset: one column of commands, no error (Task 1).
5. `fzf` removed by the user: `tips` prints the plain list (Task 2).

## Files

- `terminal/welcome.bash`: readings, welcome, `tips`. Defines functions, then calls `_zml_welcome`.
- `terminal/tips.tsv`: the list.
- `terminal/bashrc.block`: the block appended to `~/.bashrc`.
- `terminal/tests/welcome.test.sh`, `terminal/tests/install.test.sh`: exit non-zero on failure, print `ok`/`FAIL` per check.
- `install.sh`, `uninstall.sh`, `README.md`, `docs/devlog.md`: modified.

---

### Task 1: System line and welcome

**Files:** Create `terminal/welcome.bash`, `terminal/tests/welcome.test.sh`

**Interfaces (produces):** readings set `REPLY` (text, empty if unreadable) and `REPLY_WARN` (0 or 1):
- `_zml_mem [meminfo=/proc/meminfo]`: used = MemTotal - MemAvailable
- `_zml_disk <avail_blocks> <total_blocks> <block_size>`
- `_zml_temp [hwmon_root=/sys/class/hwmon]`: first sensor named `coretemp`, `k10temp`, `zenpower` or `cpu_thermal`, its `temp1_input`
- `_zml_up [uptime=/proc/uptime]`
- `_zml_system_line`, `_zml_commands <columns>`: print to stdout
- `_zml_should_welcome <parent_comm>`: status 0 or 1
- `_zml_welcome`: prints a blank-line-separated system line and commands, if it should
- `_ZML_OFF=${XDG_STATE_HOME:-$HOME/.local/state}/zml-cluj/terminal-welcome-off`

- [ ] **Step 1: Write the failing tests**, with fixture files in a `mktemp -d`:

| Call | `REPLY` | `REPLY_WARN` |
|---|---|---|
| `_zml_mem`, total 16214016 kB, available 10656640 kB | `5.3 / 15.5 GB` | 0 |
| `_zml_mem`, total 16000000, available 2400000 (exactly 85 %) | | 0 |
| `_zml_mem`, total 16000000, available 2300000 | | 1 |
| `_zml_disk 52291792 61985792 4096` | `199 GB free` | 0 |
| `_zml_disk 999 10000 1073741824` | `999 GB free` | 1 |
| `_zml_temp`, coretemp 50000, and an earlier `nvme` 24850 | `50°C` | 0 |
| `_zml_temp`, k10temp 85000 | `85°C` | 1 |
| `_zml_temp`, empty directory | empty | 0 |
| `_zml_up`: 900 / 8040 / 183600 seconds | `15m` / `2h 14m` / `2d 3h` | 0 |

```bash
# ANSI codes are stripped by the helper `plain`. Each tool is a stub function.
eq "$(_zml_commands 100 | plain | wc -l)" 3
eq "$(_zml_commands 50 | plain | wc -l)" 6
eq "$(_zml_commands '' | plain | wc -l)" 3            # unset COLUMNS counts as 80
unset -f btop; has_not "$(PATH= _zml_commands 100)" btop
yes_ _zml_should_welcome foot; yes_ _zml_should_welcome footclient
no_ _zml_should_welcome bash;  no_ _zml_should_welcome herdr-core
TMUX=x no_ _zml_should_welcome foot; HERDR_ENV=1 no_ _zml_should_welcome foot
touch "$_ZML_OFF"; no_ _zml_should_welcome foot       # _ZML_OFF in the temp dir
```

- [ ] **Step 2: Run** `bash terminal/tests/welcome.test.sh`. Expected: fails, `welcome.bash` missing.
- [ ] **Step 3: Implement `terminal/welcome.bash`.** Read files with builtins; the only process started is one `stat -f -c '%a %b %S' /`. GB means GiB; round to one decimal for memory and down for disk. Parent comes from `/proc/$PPID/comm`. Two columns from 76 columns up. Exact copy, in reading order by column:

| Left | | Right | |
|---|---|---|---|
| `ff` | find a file | `Ctrl+R` | search past commands |
| `lt` | folder tree | `open .` | open this folder in Files |
| `btop` | live system monitor | `tips` | all commands |

  Labels: `Memory`, `Disk`, `CPU`, `Up`, three spaces between values, unreadable ones skipped. Labels and descriptions gray, commands bold blue, warnings bold yellow. A command is skipped when `type` can't find its first word; `Ctrl+R` needs `fzf`.

- [ ] **Step 4: Run the tests.** Expected: every line `ok`, exit 0.
- [ ] **Step 5: Commit** `Terminal: system line and welcome`.

### Task 2: `tips`

**Files:** Create `terminal/tips.tsv`; modify `terminal/welcome.bash`, `terminal/tests/welcome.test.sh`

**Interfaces:**
- Consumes: `_ZML_OFF`.
- Produces: `tips [on|off]`; `_zml_tips_rows` prints the available `tips.tsv` rows; `_zml_prefill <text>`.
- `tips.tsv` columns, tab-separated: text, kind (`cmd` or `key`), required command (or `-`), description. Found next to `welcome.bash` through `BASH_SOURCE`.

- [ ] **Step 1: Write the failing tests**

```bash
eq "$(awk -F'\t' 'NF!=4 || $2!~/^(cmd|key)$/' terminal/tips.tsv)" ""
eq "$(cut -f1 terminal/tips.tsv | sort | uniq -d)" ""
eq "$(grep -ciE 'claude|codex|opencode|\bcx\b' terminal/tips.tsv)" 0
has "$(grep '^rm ' terminal/tips.tsv)" "permanently"
tips off; yes_ test -e "$_ZML_OFF"; tips on; no_ test -e "$_ZML_OFF"
has "$(PATH= tips)" "mkdir"                           # no fzf: plain list
no_ tips nonsense                                     # prints "Usage: tips [on|off]"
```

  And a pty test (`python3 -I`, standard library `pty`) that starts `bash --norc -i`, sources the file, runs `_zml_prefill 'rm "my file" \x $HOME'`, answers the terminal query `ESC[5n` with `ESC[0n`, and checks that the line shows `rm "my file" \x $HOME` and nothing ran.

- [ ] **Step 2: Run the tests.** Expected: the new ones fail.
- [ ] **Step 3: Write `tips.tsv`** with these rows; try each once on this machine first:

| Text | Kind | Needs | Description |
|---|---|---|---|
| `ls` | cmd | - | list the files in this folder |
| `lsa` | cmd | eza | list files, hidden ones too |
| `lt` | cmd | eza | show folders as a tree |
| `cd name` | cmd | - | go to a folder; part of the name is enough once visited |
| `cd` | cmd | - | go to your home folder |
| `cd -` | cmd | - | go back to the previous folder |
| `..` | cmd | - | go up one folder |
| `open .` | cmd | xdg-open | open this folder in Files |
| `open file` | cmd | xdg-open | open a file in its app, like a double-click |
| `ff` | cmd | fzf | find a file and preview it |
| `bat file` | cmd | bat | show a file with colors; q closes it |
| `rg text` | cmd | rg | search for text inside files |
| `mkdir name` | cmd | - | make a new folder |
| `cp file copy` | cmd | - | copy a file |
| `cp -r folder copy` | cmd | - | copy a folder |
| `mv file new` | cmd | - | move or rename a file or folder |
| `rm file` | cmd | - | delete a file permanently (no trash) |
| `btop` | cmd | btop | live system monitor; q closes it |
| `fastfetch` | cmd | fastfetch | details about this computer |
| `df -h /` | cmd | - | disk space used and free |
| `lazygit` | cmd | lazygit | git in panels; q closes it |
| `tldr tar` | cmd | tldr | short examples for any command |
| `omarchy update` | cmd | omarchy | update Omarchy and the system |
| `tips off` | cmd | - | hide the welcome (tips on brings it back) |
| `Tab` | key | - | complete what you're typing |
| `Up` | key | - | bring back earlier commands |
| `Ctrl+R` | key | fzf | search past commands |
| `Ctrl+T` | key | fzf | find a file and insert its name |
| `Alt+C` | key | fzf | find a folder by name and go there |
| `Ctrl+C` | key | - | stop the running command |
| `Ctrl+L` | key | - | clear the screen |
| `Ctrl+U` | key | - | delete everything before the cursor |
| `Super+C / Super+V` | key | - | copy / paste |
| `Ctrl++ / Ctrl+-` | key | - | bigger / smaller text |
| `Ctrl+0` | key | - | normal text size |
| `Ctrl+Shift+R` | key | foot | search the text above |
| `Ctrl+Shift+O` | key | foot | open a link by typing its letters |

- [ ] **Step 4: Implement.** fzf inline (`--height=~60% --reverse --no-sort --prompt='Search: '`), matching text and description, footer `Enter: put it on the prompt (doesn't run it)   Esc: close`, palette colors. A `cmd` goes to `_zml_prefill`; a `key` or Esc does nothing and returns 0. `_zml_prefill` was proven in a spike, and its method isn't obvious:

```bash
_zml_prefill() {   # the terminal answers ESC[5n with ESC[0n, which readline maps to our widget
  _ZML_PREFILL=$1
  bind -x '"\C-x\C-z": READLINE_LINE=$_ZML_PREFILL; READLINE_POINT=${#_ZML_PREFILL}'
  bind '"\e[0n": "\C-x\C-z"'
  printf '\e[5n'
}
```

- [ ] **Step 5: Run the tests.** Expected: all `ok`.
- [ ] **Step 6: Commit** `Terminal: searchable tips`.

### Task 3: Install, uninstall, docs

**Files:** Create `terminal/bashrc.block`, `terminal/tests/install.test.sh`; modify `install.sh`, `uninstall.sh`, `README.md`, `docs/devlog.md`

**Interfaces:** Consumes `welcome.bash`, `tips.tsv`. Produces flag `--no-terminal` (`SET_TERMINAL=0`), and in both scripts `BASHRC="$HOME/.bashrc"`.

`terminal/bashrc.block`, exactly:

```bash
# >>> zml-cluj terminal >>>
# Added by zml-cluj/install.sh; removed by zml-cluj/uninstall.sh.
[[ $- == *i* && -r ~/.local/share/zml-cluj/terminal/welcome.bash ]] && source ~/.local/share/zml-cluj/terminal/welcome.bash
# <<< zml-cluj terminal <<<
```

- [ ] **Step 1: Write the failing test.** `install.test.sh` extracts the section between `# --- Terminal ---` and the next `# --- ` heading from each script and runs it with `HOME` in a temp dir, `REPO` set and `DRY_RUN=0`. Checks:
  - `.bashrc` holding `alias p=python` with no final newline: alias line intact, one block.
  - Installing twice: still one block.
  - `.bashrc` as a symlink: still a symlink, the target has the block, before and after uninstall.
  - `DRY_RUN=1`: `.bashrc` unchanged, nothing copied.
  - Uninstall: block, installed folder and the off marker are gone, `alias p=python` stays.
- [ ] **Step 2: Run** `bash terminal/tests/install.test.sh`. Expected: fails, no such section.
- [ ] **Step 3: Implement** a `# --- Terminal ---` section in both scripts, following the dock guard's pattern, with `sed -i --follow-symlinks`. Back up `.bashrc` as `$BACKUP/bashrc`. Uninstall only removes the block, so later edits to `.bashrc` survive. Add the flag to the header comment (and the line range `--help` prints) and the parser.
- [ ] **Step 4: Run both test files.** Expected: all `ok`. Then `./install.sh --dry-run --no-terminal` and `./install.sh --help`: the first skips the section, the second lists the flag and ends at the same last line as before.
- [ ] **Step 5: README:** a `Terminal` row in "What you get", the flag in "Options", `~/.bashrc` in the backup list, the uninstall sentence, and `terminal/` in the layout.
- [ ] **Step 6: Commit** `Install the terminal welcome (--no-terminal to skip)`.

### Task 4: Check it for real

- [ ] **Step 1:** Run `./install.sh` in full (the user allows it on this machine).
- [ ] **Step 2:** Time `bash -ic exit` ten times with and without the block. Expected: at most 30 ms apart.
- [ ] **Step 3:** Open foot and take a `grim` screenshot; compare with `docs/superpowers/previews/2027-01-01-terminal-welcome.png`. Save it as `docs/superpowers/previews/2027-01-01-terminal-welcome-real.png`, only the foot window, nothing private in view.
- [ ] **Step 4:** Give the user a click-list: open foot; `tips`, type `folder`, Enter on `mkdir name` (must not run); Esc; `tips off`, new window; `tips on`; a narrow window; tmux shows no welcome.
- [ ] **Step 5:** Complete the devlog entry: what was built, commits, problems met and how they were solved, shots to film. Commit `Devlog: terminal welcome`.
