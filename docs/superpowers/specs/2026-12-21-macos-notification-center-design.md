# macOS-style Notification Center (zml.notification-center) — design

## Intent
Give missed notifications a home, the way macOS does: click the date and time
in the menu bar and Notification Center slides in from the right, with
notifications stacked per app. It should feel like
a real Mac, not a cheap copy. Inspired by
[Estilo Mac Notifications](https://github.com/MarcianoDeHolanda/omarchy-estilo-mac-notifications)
(`notta.estilo-mac-notifications`, MIT), whose bell icon and single popup card
are not Mac, but whose idea (reading Omarchy's notification history, stacks per
app, Show less) is.

Second of three projects borrowed from the Estilo Mac plugins (screen corners
done, then this, then the dock).

## Goals
- Left click on the menu bar clock opens and closes Notification Center.
- Notifications grouped per app, newest group first; a group shows its newest
  notification with the others as a stack behind it; a click expands it.
- Each notification: app icon, app name, title (bold), body, relative time.
- Clear one notification, or a whole app group.
- A click on a notification brings its app forward (or opens it) and closes the
  panel.
- English and Romanian, following Omarchy's language.

## Non-goals
- Banners (the pop-ups when a notification arrives): Omarchy's toasts stay as
  they are.
- Focus / Do Not Disturb controls, notification settings, reply actions.
- Widgets (calendar, weather, reminders...): the user dropped the calendar
  widget, since the clock already has a calendar built in.
- A bell or any new icon in the bar.

## Anti-goals
- One big card with a title bar ("Notifications" heading, panel background):
  on the Mac, notifications and widgets float as separate glass cards with
  nothing behind them.
- Writing to Omarchy's notification files or changing anything under
  `/usr/share/omarchy`.
- Showing Omarchy's own short-lived confirmations ("Default layout set to
  floating", glyph toasts with a `toast:` group key) as if they were app
  notifications: macOS doesn't keep those.
- Losing a clear: a notification cleared in the panel never comes back, even
  after a shell restart.

## Constraints
- Omarchy 4.6.1, Quickshell shell plugins in `~/.config/omarchy/plugins/`,
  the repo's conventions (pure `.pragma library` JS tested with node, i18n
  JSON with `Translations`, `install.sh`/`uninstall.sh` with `--no-*` flags).
- Data, read-only: `~/.local/state/omarchy/notifications/history.json`
  (newest first, up to 100 rows: `key`, `app`, `appIcon`, `glyph`, `summary`,
  `body`, `groupKey`, `ts`, `execArgv`, `execActions`...) and `live.json`
  (toasts on screen now, same row shape). Both rewritten by Omarchy at any
  time.
- Bar at the top, glassy; clock (`zml.clock`) is the last item on the right.
  Dock at the bottom, always visible.

## Approaches
1. **Turn the clock's calendar popup into Notification Center** inside
   `zml.clock`: one plugin, but `Panel.qml` is already 780 lines (calendar,
   year bar, life bar) and notifications would be tangled into it.
2. **A separate service plugin, `zml.notification-center`** (picked): its own
   right-hand window, opened by the clock through IPC. Notifications stay
   separate from the clock, its logic is testable on its own, and the clock
   change is one line.
3. **A standard Omarchy `Panel` popup under the clock**: the least code, but it
   looks like every other bar popup, one card with a background, which is the
   anti-goal.

## Decided
**Opening.** `zml.clock`'s left click runs
`omarchy-shell zml.notification-center toggle` instead of opening its calendar
popup. Right click (format) and middle click (timezone) stay. The calendar
popup stays reachable through its IPC (`omarchy-shell omarchy.clock toggle`).
The panel opens on the monitor whose clock was clicked (the focused monitor).
Esc, a click anywhere outside the cards, or a second click on the clock closes
it. A window going fullscreen closes it.

**Look.** No panel background: a column of separate cards, about 356 px wide
(macOS's width), right-aligned with the screen's right edge with a small
margin, starting just below the bar. Cards are glass: the theme's popup
colour, translucent, blurred behind (a Hyprland `layer_rule` with `blur` and
`ignore_alpha` for the panel's namespace, in the repo's `hypr/looknfeel.lua`
block), corner radius about 18 px, Inter at the repo's sizes. The column
slides in from the right and fades, about 250 ms with the repo's `macOut`
curve, and slides back out on close. If the content is taller than the screen,
the column scrolls.

**Notifications.**
- Source: `live.json` + `history.json`, deduplicated by `key`, newest first.
  Rows with a `toast:` group key or with no title and no body are left out.
- Kept until cleared, as on the Mac. Omarchy drops history rows 24 hours
  after they close (`RETENTION_HOURS = 24` in its `Store.js`), so the plugin
  keeps its own copy of every row it has seen, merged with Omarchy's files on
  each change, newest 100 kept (my call: the same cap as Omarchy). A cleared
  row leaves this copy for good.
- Only notifications nobody dealt with stay: a history row whose
  `closed_reason` is `activated` (its banner was clicked) or `dismissed` (its
  banner was closed) is left out, as macOS drops a banner you clicked or
  closed. `expired` rows and live toasts are shown.
- Group: by app (`app`, case-insensitive), groups ordered by their newest
  notification.
- A group with one notification is a single card. A group with more shows its
  newest card with up to two thinner card edges peeking below it; a click
  expands it into all its cards, with a header row (app name, "Show less", and
  a round × that clears the group).
- Card, as macOS draws it: the app icon (about 34 px) on the left, the title
  in bold with the relative time at the right ("now", "5m", "2h",
  "Yesterday", weekday, then a short date), and the body below, up to four
  lines then elided. No app name line (macOS dropped it); the expanded
  group's header names the app.
- Preview of the look: `docs/superpowers/previews/2026-12-21-notification-center.jpg`
  (a static mockup, not the final pixels).
- Hovering a card shows a small round × at its top-left corner; it clears that
  notification. Hovering a collapsed stack's × clears the whole group.
- The kept rows and the cleared keys live in the plugin's own file,
  `~/.local/state/zml-cluj/notification-center.json` (mode 600, like
  Omarchy's). A cleared key is remembered while Omarchy's files still hold
  that row, so it cannot come back from them.
- With nothing to show, one small glass card says "No Notifications".

**Icons.** The app's desktop entry (`DesktopEntries.heuristicLookup(app)`, as
`zml.active-window` does) gives the icon from the current icon theme
(squircle/WhiteSur); else `appIcon` if it is an image path; else the row's
`glyph` or the app name's first letter on a rounded tile in the accent colour.

**Click on a notification.** The same order Omarchy uses when its toast is
clicked (`activate()` in its notifications `Service.qml`), minus the live
sender action a stored row no longer has:
1. the row's own command (`execArgv`), validated the way Omarchy's
   `Security.parseExecArgv` does (rules copied, not imported);
2. a screenshot notification (`omasnap`, with an `xdg-open <png>` action in
   `execActions`) opens the image;
3. the window of the process that sent it (`senderPid`), or one whose class
   matches its `source` or `app`: focused;
4. a browser notification (`source` is a hostname): that site opens;
5. the row's `link`;
6. otherwise `omarchy-hyprland-focus-app <app>`, which focuses or launches
   it (so a terminal app like Herdr without a desktop entry still has a
   fallback).
The notification is then cleared (as macOS does with one you clicked) and the
panel closes.

**Plugin.** `plugins/zml.notification-center/`, kind `service`, IPC target
`zml.notification-center` with `toggle`, `open`, `close`. Pure logic (row
parsing, filtering, grouping, relative time) in a `.pragma library`
JS file with node tests. i18n in `i18n/en.json` and
`i18n/ro.json`.

**Install.** Installed and enabled by default; `--no-notification-center`
skips it, removes an earlier copy, and leaves the clock's left click on the
calendar. `uninstall.sh` disables and removes it and puts the clock back. The
blur rule goes in and out with the existing looknfeel block. README: a row in
"What you get", the option, the manual step, and a screenshot.

## Left to the builder
- Exact spacing, font sizes and translucency, judged on screen against macOS.
- How the clock learns whether the notification center is installed (for
  `--no-notification-center`): a setting in its `shell.json` entry, the
  plugin's presence, or an IPC ping.
- Whether the click-outside catcher is one full-screen layer or the panel's
  own window with an input mask, as long as clicks outside close the panel
  and nothing else gets them while it is open.

## Changes after first use (2026-12-21)
The user asked, after trying it:
- **Calendar back:** a glass calendar card under the notifications (month
  name in red capitals, weekday initials, today in a filled red circle, days
  of other months dimmed, as many rows as the month needs, weeks from Monday,
  like the clock's calendar, which install.sh sets to Monday too). This replaces the earlier non-goal.
- **Clear All:** an expanded group's header has "Show less" and a "Clear All"
  pill (instead of a bare ×), so a long stack clears in one click.
- **Clicking opens the app:** a notification whose app has no window open
  launches its desktop entry (`uwsm-app -- gtk-launch -- <id>.desktop`, as
  Omarchy's dock does); a web notification opens its web app (an entry whose
  class or command names the site) before falling back to the browser. The
  old last step (`omarchy-hyprland-focus-app`) only focused and never launched.
