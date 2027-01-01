# Terminal Welcome: Name, IP and Folders Implementation Plan

**Goal:** The welcome opens with the OS name in thin line art, its version, the local IP and the folders of the current directory.
**Spec:** `docs/superpowers/specs/2027-01-01-terminal-welcome-design.md` ("What you see on opening")
**Who does what:** Claude wrote this and the tests; the user's local model builds Task 1 through `pi`; Claude checks, installs and writes up.

## Global Constraints

- bash 5.3, builtins only, except one `stat` and one `ip` per welcome. The code runs in the user's own shell: change no shell option, leave no stray variables (use `local`).
- Names start with `_zml_`. Colors: bold blue `\e[1;34m`, blue `\e[34m`, bold yellow `\e[1;33m`, gray `\e[90m`, reset `\e[0m`.
- Everything fits the window width.

## Review Focus

Strange folder names, unusual glob options, a low window, being offline, a VPN. Each has a test in `welcome.test.sh`.

### Task 1: Extend the welcome

**Files:** Modify `terminal/welcome.bash` only. Test: `terminal/tests/welcome.test.sh`

Functions that read set `REPLY` (empty if unknown) and `REPLY_WARN=0`, like the existing ones:
- `_zml_version [root=/var/lib/pacman/local]`: from a folder `omarchy-<version>-<release>` or `omarchy-dev-<version>-<release>` whose version starts with a digit: `4.6.3`.
- `_zml_gateway [file=/proc/net/route]`: router of the default route (Destination `00000000`) with the lowest Metric (7th column). The Gateway column is hex in reverse byte order: `0101A8C0` is `192.168.1.1`.
- `_zml_ip [route_file]`: no router, empty. Else the address after `src` in the output of `ip -4 route get <router>`.

Functions that print:
- `_zml_title <columns> <version>`: the three rows below in blue, then on the last row three spaces after column 27 and the version in gray. That needs 30 + the version's length columns; with less room, one line: `Omarchy` bold blue and the version gray.

```
╭─╮ ╭┬╮ ╭─╮ ╭─╮ ╭─╮ ╷ ╷ ╷ ╷
│ │ │││ ├─┤ ├┬╯ │   ├─┤ ╰┬╯
╰─╯ ╵ ╵ ╵ ╵ ╵╰╴ ╰─╯ ╵ ╵  ╵
```

- `_zml_system_line <columns>`: first `IP`, then the existing values. A value without room starts a new line instead of being dropped; one wider than the window is skipped.
- `_zml_folders <columns> [dir=.]`: folders and links to folders in `dir`, no hidden ones, in glob order. Remove control characters from names; cut names over 24 characters (or wider than the window allows) with `…`. Each cell: icon, space, name, padded to the longest shown name + 3 spaces; no padding after the last column. Columns = as many as fit, at least 1. At most 3 rows, filled down then across (rows = what the count needs). If not all fit, the last cell is `+N more` in gray. Names bold blue. Icons as bash escapes: `\U000F0C82` Documents, `\U000F024D` Downloads, `\U000F1359` Music, `\U000F024F` Pictures, `\U000F024B` all others. Must work with `nullglob`, `dotglob` or `failglob` set by the user.
- `_zml_welcome`: blocks separated by one blank line, one after the last: title, system line, folders (skipped if none), commands. Window height `${LINES:-24}`: under 26 rows use the one-line title; then drop folders, then commands, until at least 3 rows stay free.

- [ ] **Step 1:** Run `bash terminal/tests/welcome.test.sh`: new checks fail. **Step 2:** Implement. **Step 3:** It prints `all passed`.
