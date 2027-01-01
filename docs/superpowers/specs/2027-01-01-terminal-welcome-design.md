# Terminal welcome and `tips` (foot) - design

Status: waiting for approval.

## Intent and why
Omarchy's terminal (foot) opens to an empty prompt and never says what it can
do. Most of what the user missed was already installed (`ff`, `lt`, Ctrl+R,
`claude -c`...) but impossible to guess. The terminal should show a few useful
commands and the state of the computer each time it opens, and offer the full
list on demand. The user mostly runs Claude Code in it.

## Goals
- Every new foot window shows a system line and a few commands above the prompt.
- `tips` opens a searchable list of everyday commands and shortcuts.
- English text, installed by `install.sh` with the rest of zml-cluj.
- Every change is recorded in `docs/devlog.md`, for a later YouTube video.

## Non-goals
- Tabs, splits, a graphical settings window or another terminal.
- Changing foot's shortcuts, colors or font.
- A live system monitor: the values are read once, as the window opens
  (`btop` is in the tips for live values).

## Anti-goals
- A slower terminal: no network access, no noticeable delay.
- Noise: nothing printed in scripts, tmux, Herdr, nested shells, or windows
  that start a program directly.
- Running something by surprise: `tips` never executes a command.

## What you see

    Memory 5.3 / 15.5 GB   Disk 200 GB free   CPU 50°C   Up 2h 14m

    ff         find a file             Ctrl+R   search past commands
    claude -c  continue last chat      lt       folder tree
    cx         Claude, auto mode       tips     all commands

- A value turns yellow when it needs attention: memory above 85%, less than
  10% of the disk free, CPU at 85°C or more.
- A value that can't be read (no temperature sensor, say) is left out.
- Commands that aren't installed are left out, so the list is right on other
  people's machines too.
- A narrow window gets one column of commands.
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

## Decided by the user
- The rows show on every opening, plus a command for the full list.
- Approach 1, with system data added.
- English for everything in the repo, installed by `install.sh`.
- A log of all changes, for the video.

## Calls made in this design
- The command is `tips` (the Romanian `ajutor` was a placeholder).
- The four system values, their warning levels, and the six commands above.
- `--no-terminal` skips this in `install.sh`; `uninstall.sh` removes it.
  `~/.bashrc` is backed up first and gets one marked block, like the Hyprland
  files.
- The user's local model may help draft or review text while this is built.
  The feature itself doesn't depend on it, so it works for anyone.

## Left to the builder
- File names and layout, and how the chosen command reaches the prompt.
- The full list of tips. Each entry is checked against the installed version
  before it goes in; destructive commands say so.
- Spacing and exact wording, after a look on screen.
