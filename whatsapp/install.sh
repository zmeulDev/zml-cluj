#!/usr/bin/env bash
# OmaWhatsApp (https://github.com/MoizIbnYousaf/Omarchy-Whatsapp) for Omarchy,
# with a wacli that WhatsApp accepts. Run by ../install.sh --whatsapp, or alone.
#
# The plugin needs its own patched wacli 0.19.0. Built as its README says, that
# one is refused by WhatsApp ("Client outdated (405)") and shows no QR code
# (issue 47). This builds the same source and patches with the newer WhatsApp
# library pinned in go.mod and go.sum next to this file. Linking the phone is
# left to you.
set -euo pipefail

ID=io.github.moizibnyousaf.omawhatsapp
URL=https://github.com/MoizIbnYousaf/Omarchy-Whatsapp
WACLI_URL=https://github.com/openclaw/wacli.git
WACLI_COMMIT=b87e6178b7b1e571ce2821ab516039cfa0c6ecf6
GO_VERSION=1.27.5

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN="$HOME/.config/omarchy/plugins/$ID"
WACLI="$HOME/.local/bin/wacli"
STAMP="$HOME/.local/share/zml-omarchy/whatsapp/wacli.stamp"

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; exit 1; }

recipe() { cat "$HERE"/{go.mod,go.sum,patches.sha256} | sha256sum | cut -d' ' -f1; }
stamp() { printf '%s %s\n' "$(recipe)" "$(sha256sum "$WACLI" | cut -d' ' -f1)"; } # recipe and result
built() { [[ -x $WACLI && -f $STAMP && $(<"$STAMP") == "$(stamp)" ]]; }
# Only the patches this recipe was checked with: the author may have changed the build since.
check_patches() { (cd "$PLUGIN/dependencies" && sha256sum --check --quiet --strict "$HERE/patches.sha256") >/dev/null 2>&1; }

build() {
  # In the cache folder, not /tmp: that one is in memory and this takes over 1 GB.
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}" go patch
  mkdir -p "$cache"; WORK="$(mktemp -d "$cache/zml-wacli-XXXXXX")"
  trap 'rm -rf "$WORK"' EXIT
  export GOPATH="$WORK/gopath" GOCACHE="$WORK/gocache" GOFLAGS='-modcacherw -mod=readonly' GOTOOLCHAIN=local
  export CGO_ENABLED=1 CGO_CFLAGS=-Wno-error=missing-braces
  mise install-into "go@$GO_VERSION" "$WORK/go" >"$WORK/go.log" 2>&1 || { tail -5 "$WORK/go.log" >&2; die "Go could not be downloaded."; }
  go="$WORK/go/bin/go"
  git clone -q "$WACLI_URL" "$WORK/clone"
  mkdir "$WORK/src"; git -C "$WORK/clone" archive "$WACLI_COMMIT" | tar x -C "$WORK/src"
  cd "$WORK/src"; git init -q .
  for patch in wacli-private-input wacli-send-queue wacli-omawhatsapp-outcomes; do
    git apply --unidiff-zero "$PLUGIN/dependencies/$patch.patch"
  done
  cp "$HERE"/go.{mod,sum} .
  "$go" build -trimpath -buildvcs=false -tags sqlite_fts5 '-ldflags=-s -w' -o "$WORK/wacli" ./cmd/wacli
  [[ $("$WORK/wacli" --private-args-version) == *'"build":"omawhatsapp.3"'* ]] || die "The new wacli doesn't answer as the plugin expects."
  # Ask WhatsApp for a QR code in a throwaway folder: says at once if this version got too old.
  timeout 12 "$WORK/wacli" --store "$WORK/store" auth >"$WORK/auth.log" 2>&1 || true
  if grep -qi 'outdated' "$WORK/auth.log"; then die "WhatsApp refuses this version too (405). See whatsapp/README.md to raise it."; fi
  grep -q 'Scan this QR code' "$WORK/auth.log" || say "Could not check that WhatsApp accepts it (offline?)"

  # A wacli of yours is kept aside.
  if [[ -e $WACLI && ! -f $STAMP ]]; then mv "$WACLI" "$WACLI.before-zml-omarchy"; say "Your previous wacli is now $WACLI.before-zml-omarchy"; fi
  install -D -m 755 "$WORK/wacli" "$WACLI"
  mkdir -p "${STAMP%/*}"; stamp >"$STAMP"
}

say "OmaWhatsApp: WhatsApp in the menu bar (unofficial client)"
omarchy pkg add git gcc pkgconf ffmpeg zenity mise
[[ -d $PLUGIN ]] || omarchy plugin add "$URL" --enable --yes

if built; then
  say "Its wacli is already built"
else
  check_patches || die "OmaWhatsApp changed its wacli build since this was written. Follow its README: $PLUGIN/README.md"
  say "Building its wacli (a minute or so)"
  build
  # If the app was already set up, point its background sync at the new wacli.
  if "$PLUGIN/bin/omawhatsapp" status 2>/dev/null | jq -e '.setup.consented' >/dev/null; then
    "$PLUGIN/bin/omawhatsapp" setup >/dev/null
    systemctl --user try-restart wacli-sync.service 'wacli-sync@*.service' || true
  fi
fi
say "Open OmaWhatsApp from Super+Space and follow it to link your phone"
