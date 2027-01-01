# WhatsApp (`./install.sh --whatsapp`)

Installs [OmaWhatsApp](https://github.com/MoizIbnYousaf/Omarchy-Whatsapp) by
MoizIbnYousaf (MIT), a WhatsApp client in the Omarchy bar, and builds the `wacli`
it needs. Nothing of theirs is stored here. Run `whatsapp/install.sh` to install
only this.

## Before you use it

- It is **not an official WhatsApp app**. It links like WhatsApp Web does, and
  WhatsApp may restrict accounts that use unofficial clients.
- Messages are stored unencrypted in `~/.local/state/wacli`.
- Its setup can also let AI agents read and send messages. Leave that off if you
  don't want it.

## Linking your phone

1. Super+Space, **OmaWhatsApp**, and accept the setup.
2. **Show QR code**, then on the phone: WhatsApp, Linked devices, Link a device.
3. Leave that window open until it closes by itself: it is downloading your
   history. Background sync starts after it.

## Why a separate build

The plugin's own recipe gives a `wacli` that WhatsApp refuses:
`Client outdated (405)`, and no QR code
([issue 47](https://github.com/MoizIbnYousaf/Omarchy-Whatsapp/issues/47)). Here the
same source and patches are built with a newer
[whatsmeow](https://github.com/tulir/whatsmeow), the library that talks to
WhatsApp. `go.mod` and `go.sum` pin every version, and `patches.sha256` the
plugin's patches that were read and tested. If the author changes them, the
script stops and sends you to their README.

## When WhatsApp refuses this one too

In a checkout of wacli at the commit in `install.sh`, with the three patches
applied: copy `go.mod` and `go.sum` there, run
`go get go.mau.fi/whatsmeow@<version in the newest wacli's go.mod>`,
`go mod tidy` and `go test ./...`, then copy both files back here.

## Removing it

`./uninstall.sh` leaves it alone, because it holds your messages. To remove it:
on the phone, log the device out from Linked devices; then run
`omawhatsapp teardown`, `omarchy plugin remove io.github.moizibnyousaf.omawhatsapp`
and delete `~/.local/bin/wacli`. Your messages stay in `~/.local/state/wacli`
until you delete that folder.
