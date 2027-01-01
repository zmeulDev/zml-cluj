#!/usr/bin/env bash
# whatsapp/install.sh in a temporary home, with every outside command replaced
source "$(dirname "${BASH_SOURCE[0]}")/../../terminal/tests/lib.bash"
ID=io.github.moizibnyousaf.omawhatsapp; B="$TMP/bin"; mkdir -p "$B"
REAL="$HOME/.config/omarchy/plugins/$ID"
[[ -d $REAL ]] || { echo "skipped: OmaWhatsApp isn't installed here"; rm -rf "$TMP"; exit 0; }
cat >"$B/omarchy" <<X
#!/bin/bash
echo "omarchy \$*" >>"\$HOME/calls"
[[ "\$1 \$2" == "plugin add" ]] && { mkdir -p "\$HOME/.config/omarchy/plugins/$ID/bin"; cp -r "$REAL/dependencies" "\$HOME/.config/omarchy/plugins/$ID/"; printf '#!/bin/bash\necho "app \$1" >>"\$HOME/calls"; echo "{\\\\"setup\\\\":{\\\\"consented\\\\":true}}"\n' >"\$HOME/.config/omarchy/plugins/$ID/bin/omawhatsapp"; chmod +x "\$HOME/.config/omarchy/plugins/$ID/bin/omawhatsapp"; }
exit 0
X
printf '#!/bin/bash\necho "systemctl $*" >>"$HOME/calls"\n' >"$B/systemctl"
cat >"$B/mise" <<'X'
#!/bin/bash
mkdir -p "$3/bin"; cat >"$3/bin/go" <<'G'
#!/bin/bash
echo "go $1" >>"$HOME/calls"; cp go.mod "$HOME/used.mod"
while [[ $1 != -o ]]; do shift; done
printf '#!/bin/bash\n[[ $1 == --private-args-version ]] && { echo "{\\"build\\":\\"omawhatsapp.3\\"}"; exit; }\necho "%s"\n' "$ANSWER" >"$2"; chmod +x "$2"
G
chmod +x "$3/bin/go"
X
cat >"$B/git" <<'X'
#!/bin/bash
case "$1 $3" in "clone "*) mkdir -p "$4";; "-C archive") tar c -T /dev/null;; esac
echo "git $1 ${3:-}" >>"$HOME/calls"
X
chmod +x "$B"/*
run() { env -u XDG_CACHE_HOME HOME="$1" PATH="$B:$PATH" ANSWER="${2:-Scan this QR code}" bash "$REPO_DIR/whatsapp/install.sh" 2>&1; }
H="$TMP/a"; mkdir -p "$H"; out="$(run "$H")"; c="$(cat "$H/calls")"
has "plugin added" "$c" "omarchy plugin add https://github.com/MoizIbnYousaf/Omarchy-Whatsapp --enable --yes"
yes_ "wacli installed" test -x "$H/.local/bin/wacli"; yes_ "with our versions" cmp "$H/used.mod" "$REPO_DIR/whatsapp/go.mod"
has "sync moved to it" "$c" "app setup"; has "sync restarted only if running" "$c" "try-restart wacli-sync.service"; eq "build folder gone" "$(ls "$H/.cache")" ""; has "next step" "$out" "link your phone"
: >"$H/calls"; out="$(run "$H")"; hasnt "again: no second build" "$(cat "$H/calls")" "go build"; has "and says so" "$out" "already built"; hasnt "again: plugin left alone" "$(cat "$H/calls")" "plugin add"; hasnt "again: sync left alone" "$(cat "$H/calls")" "systemctl"
echo x >>"$H/.local/bin/wacli"; : >"$H/calls"; run "$H" >/dev/null; has "replaced by another wacli: built again" "$(cat "$H/calls")" "go build"
echo "# changed" >>"$H/.config/omarchy/plugins/$ID/dependencies/wacli-send-queue.patch"; rm "$H/.local/share/zml-omarchy/whatsapp/wacli.stamp"; : >"$H/calls"; out="$(run "$H")"; code=$?
eq "changed patches: stops" "$code" 1; has "and points to the README" "$out" "Follow its README"; hasnt "and builds nothing" "$(cat "$H/calls")" "go build"
H="$TMP/b"; mkdir -p "$H/.local/bin"; echo mine >"$H/.local/bin/wacli"; out="$(run "$H" "Client outdated (405)")"; code=$?
eq "refused by WhatsApp: stops" "$code" 1; has "and says why" "$out" "405"; eq "your wacli untouched" "$(cat "$H/.local/bin/wacli")" "mine"; eq "build folder gone too" "$(ls "$H/.cache")" ""
run "$H" >/dev/null; eq "your own wacli kept aside" "$(cat "$H/.local/bin/wacli.before-zml-omarchy")" "mine"
has "help mentions it" "$(HOME="$TMP/c" bash "$REPO_DIR/install.sh" --help)" "--whatsapp"
has "help is complete" "$(HOME="$TMP/c" bash "$REPO_DIR/install.sh" --help)" "--help"
finish
