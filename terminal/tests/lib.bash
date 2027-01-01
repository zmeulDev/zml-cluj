# Helpers for the terminal tests. Each test file sources this and ends with `finish`.
TERMINAL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_DIR="$(dirname "$TERMINAL_DIR")"
TMP="$(mktemp -d)"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; fails=$((fails + 1)); }
eq() { if [[ $2 == "$3" ]]; then pass "$1"; else fail "$1"; printf '     want: %q\n     got:  %q\n' "$3" "$2"; fi; }
has() { if [[ $2 == *"$3"* ]]; then pass "$1"; else fail "$1"; printf '     missing: %q\n     in: %q\n' "$3" "$2"; fi; }
hasnt() { if [[ $2 != *"$3"* ]]; then pass "$1"; else fail "$1"; printf '     unexpected: %q\n     in: %q\n' "$3" "$2"; fi; }
yes_() { local n=$1; shift; if "$@" >/dev/null 2>&1; then pass "$n"; else fail "$n"; fi; }
no_() { local n=$1; shift; if "$@" >/dev/null 2>&1; then fail "$n"; else pass "$n"; fi; }
plain() { sed 's/\x1b\[[0-9;]*m//g'; }
finish() { rm -rf "$TMP"; if (( fails )); then echo "$fails failed"; exit 1; fi; echo "all passed"; }
