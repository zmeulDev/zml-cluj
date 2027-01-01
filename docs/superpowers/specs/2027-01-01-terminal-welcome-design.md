# Terminal hints, welcome and `tips` (foot) - design

Status: approved by the user on 2027-01-01, with universal commands only;
hints while typing added and approved the same day.

## Intent and why
Omarchy's terminal (foot) opens to an empty prompt and never says what it can
do. Most of what the user missed was already installed (`ff`, `lt`, Ctrl+R...)
but impossible to guess. The terminal should show a few useful
commands and the state of the computer each time it opens, and offer the full
list on demand. It is for anyone on Omarchy, not one person's tools.

## Goals
- **Hints while typing (the main part):** under the line you type, a few words
  on what the command does and its most used parameters.
- Every new foot window shows a system line and a few commands above the prompt.
- `tips` opens a searchable list of everyday commands and shortcuts.
- English text, installed by `install.sh` with the rest of zml-cluj.
- Every change is recorded in `docs/devlog.md`, for a later YouTube video.

## Non-goals
- New programs (ble.sh, inshellisense, another shell) or gray autosuggestions:
  only foot, bash and what Omarchy ships.
- Tabs, splits, a graphical settings window or another terminal.
- Claude Code or any other AI tool, in the welcome or in `tips`: not everyone
  uses one.
- Changing foot's shortcuts, colors or font.
- A live system monitor: the values are read once, as the window opens
  (`btop` is in the tips for live values).

## Anti-goals
- A slower terminal: no network access, no noticeable delay.
- Noise: nothing printed in scripts, tmux, Herdr, nested shells, or windows
  that start a program directly.
- Running something by surprise: `tips` never executes a command.

## Hints while typing

    > c                                   > cp -r
    cat <file>   show a file              cp <file> <copy>   copy a file
    cd <folder>   go to a folder          -r folders too   -i ask first
    cp <file> <copy>   copy a file

- Part of a command: up to 3 commands that start that way. A whole command:
  what it does and 3 to 5 parameters. A parameter already typed is highlighted.
- After `|`, `;`, `&` or `sudo`, the hint is for the command that follows.
- An unknown command shows nothing. Enter and Ctrl+C remove the hint.
- It follows the window: at most 3 lines, cut to the width, redrawn at the new
  size on the next key after a resize, and hidden when the window is too small.
- Tab, the arrows and Ctrl+R work as before. `hints off` / `hints on`.
- foot has no plugins, so this lives in bash, in foot windows only.

## What you see on opening

    ╭─╮ ╭┬╮ ╭─╮ ╭─╮ ╭─╮ ╷ ╷ ╷ ╷
    │ │ │││ ├─┤ ├┬╯ │   ├─┤ ╰┬╯
    ╰─╯ ╵ ╵ ╵ ╵ ╵╰╴ ╰─╯ ╵ ╵  ╵    4.6.3

    IP 192.168.1.20   Memory 5.3 / 15.5 GB   Disk 200 GB free   CPU 50°C   Up 2h 14m

    Documents   Games   Pictures   Videos
    Downloads   Music   Projects   Work

    ff      find a file               Ctrl+R  search past commands
    lt      folder tree               open .  open this folder in Files
    btop    live system monitor       tips    all commands

- The name is drawn in thin rounded lines (the user's pick; the official block
  logo was too heavy). Without room for it: plain `Omarchy 4.6.3`.
- The IP is the one on the local network, also with a VPN on; left out when
  offline.
- The folders are those of the folder the terminal opens in, with icons, no
  hidden ones, at most three rows, then `+12 more`.
- A value turns yellow when it needs attention: memory above 85%, less than
  10% of the disk free, CPU at 85°C or more.
- A value that can't be read, or a command that isn't installed, is left out.
- A narrow window wraps the values, uses fewer folder columns and one column of
  commands. A low window leaves out the big name, then folders and commands.
- Folders keep to 80 columns, in line with the commands, and use the whole width
  only when they wouldn't fit in three rows.
- Until the first command runs, resizing the window lays the welcome out again
  and keeps what you typed. After that, or after Ctrl+L, it is never redrawn.
- `tips off` hides the welcome in new windows; `tips on` brings it back.

`tips` opens the list in the fzf search already used by Ctrl+R. Typing filters
on both the command and its description ("delete" finds `rm`). Enter on a
command puts it on the prompt, ready to edit, without running it; Enter on a
keyboard shortcut only closes the list. Esc closes it.

## Constraints
- Omarchy 4.x, bash 5.3, foot; `fzf` ships with Omarchy.
- Nothing under `/usr/share/omarchy` is touched.
- macOS's Terminal has no such welcome. This is a deliberate exception to the
  "like a Mac" rule, chosen by the user.

## Approaches
1. **In bash** (picked): a small script loaded from `~/.bashrc`. Uses what is
   installed, follows the theme's colors, easy to extend. It looks like text,
   not like a Mac window.
2. A Quickshell panel like Spotlight: closest to macOS, much more work, and it
   takes you out of the terminal. Could reuse the same list later.
3. A wrapper set as foot's shell: surely foot only, but tied to how Omarchy
   launches terminals, and `tips` would still need bash.

For the hints: ble.sh has a ready info area, but it is a large extra program;
inshellisense takes over the arrows and wraps the shell. Plain bash was tried
in a throwaway spike and works, so nothing is installed.

## Decided by the user
- Hints while typing, in very few words, in foot only and with no extra tools.
- They must cope with the window being resized.
- Claude writes the plan and the tests, the local model builds through `pi`,
  Claude checks the result.
- The rows show on every opening, plus a command for the full list.
- Approach 1, with system data added.
- Only universal commands: what every Omarchy install has, nothing tied to an
  optional app or an AI agent.
- English for everything in the repo, installed by `install.sh`.
- A log of all changes, for the video.

## Calls made in this design
- The command is `tips` (the Romanian `ajutor` was a placeholder).
- The four system values, their warning levels, and the six commands above.
- `--no-terminal` skips this in `install.sh`; `uninstall.sh` removes it.
  `~/.bashrc` is backed up first and gets one marked block, like the Hyprland
  files.
- One list feeds both the hints and `tips`. Enter in `tips` puts the command's
  name on the prompt, and its hint shows at once.

## Left to the builder
- File names and layout, and how the chosen command reaches the prompt.
- The full list of tips. Each entry is checked against the installed version
  before it goes in; destructive commands say so.
- Spacing and exact wording, after a look on screen.

## Folders and files while typing a path

    ~ ❯ cd ~/.config/omarchy/plugins
    branding   extensions   icons      themed
    defaults   hooks       [plugins]   themes
    Tab / arrows move   Enter open   Esc close

- After a command that takes a path, what can come next appears under the hint,
  side by side, folders first. `cd`, `mkdir`, `rmdir` and `find` show only
  folders. Letters shorten the list; upper and lower case don't matter.
- The full name of a folder shows what is inside it, even without the last `/`.
- Tab or Down enters the list and the line follows the choice. Enter takes it
  (a folder then shows its contents); Enter again runs the command. Esc brings
  back what you typed. Typing goes on from the choice.
- With a single match, Tab takes it at once.
- Hidden ones appear only after typing the dot.
- At most five rows; the rest is counted, and moving on shows it. When not
  everything fits, the longest tenth of the names is cut so more columns fit.
- Up searches the history as before, until you are in the list.
- Approaches: side by side (picked by the user) or one under the other (easier
  for long names, but shows only a few). Foot only, no other programs.
