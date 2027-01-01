pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// macOS-style Notification Center. A click on the menu bar clock slides a
// column of glass cards in from the right: notifications stacked per app, with
// no panel behind them. They come from Omarchy's own notification files, and
// the plugin keeps its own copy, so a notification stays until it is cleared
// (Omarchy drops its history after 24 hours). Esc, a click anywhere else, or
// a window going fullscreen closes it.
//
// Idea from Estilo Mac Notifications by MarcianoDeHolanda (MIT),
// https://github.com/MarcianoDeHolanda/omarchy-estilo-mac-notifications:
// reading Omarchy's history and stacking it per app. The look and behaviour
// follow macOS instead of its bell and single card.
Item {
  id: root

  property var shell: null
  property var manifest: null
  // The shell assigns this on every plugin, so it must stay writable.
  property string omarchyPath: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"

  readonly property string omarchyDir: Quickshell.env("HOME") + "/.local/state/omarchy/notifications"
  readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/zml-omarchy"
  readonly property string statePath: stateDir + "/notification-center.json"

  property bool opened: false
  property bool closing: false
  property var state: ({ kept: [], cleared: {} })
  property bool stateReady: false
  // history.json and live.json have each loaded (or are missing): the first
  // merge waits for them, so it never works from half the picture.
  property int sourcesSettled: 0
  property string savedText: ""
  property var expanded: ({})
  property real now: Date.now() / 1000

  readonly property var groups: Model.groups(Model.visible(state.kept))

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  readonly property var locale: Qt.locale(Commons.I18n.formatLocale)

  function open() {
    if (root.opened) return
    root.refresh()
    root.now = Date.now() / 1000
    root.expanded = ({})
    root.closing = false
    root.opened = true
  }

  function close() {
    if (!root.opened) return
    root.opened = false
    root.closing = true
    closeTimer.restart()
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  function refresh() {
    if (!root.folderReady || !root.stateReady || root.sourcesSettled < 2) return
    var next = Model.merge(root.state, Model.parseRows(liveFile.text()), Model.parseRows(historyFile.text()), Date.now() / 1000)
    root.save(next)
  }

  function save(next) {
    var text = JSON.stringify({ version: 1, kept: next.kept, cleared: next.cleared }) + "\n"
    // Unchanged: keep the same state object, so the cards aren't rebuilt
    // (a × under the pointer would hide) each time Omarchy rewrites its files.
    if (text === root.savedText) return
    root.state = next
    root.savedText = text
    stateFile.setText(text)
  }

  function clearKeys(keys) {
    root.save(Model.clear(root.state, keys, Date.now() / 1000))
  }

  function clearGroup(group) {
    root.clearKeys(group.rows.map(function (r) { return r.key }))
    root.setExpanded(group.id, false)
  }

  function setExpanded(id, on) {
    var next = {}
    for (var k in root.expanded) next[k] = root.expanded[k]
    if (on) next[id] = true
    else delete next[id]
    root.expanded = next
  }

  function timeText(ts) {
    var t = Model.relativeTime(ts, root.now, new Date(root.now * 1000))
    switch (t.kind) {
    case "now": return strings.t("now")
    case "minutes": return strings.t("minutes").arg(Commons.I18n.formatNumber(t.value))
    case "hours": return strings.t("hours").arg(Commons.I18n.formatNumber(t.value))
    case "yesterday": return strings.t("yesterday")
    case "weekday": return root.locale.dayName(t.value, Locale.LongFormat)
    default: return new Date(t.value * 1000).toLocaleDateString(root.locale, Locale.ShortFormat)
    }
  }

  function windows() {
    var out = []
    var list = Hyprland.toplevels.values
    for (var i = 0; i < list.length; i++) {
      var ipc = list[i].lastIpcObject || {}
      out.push({
        address: String(ipc.address || list[i].address || ""),
        pid: Number(ipc.pid || 0),
        wmClass: String(ipc["class"] || ""),
        focusOrder: ipc.focusHistoryID !== undefined ? Number(ipc.focusHistoryID) : 9999
      })
    }
    return out
  }

  function apps() {
    var out = []
    var list = DesktopEntries.applications.values
    for (var i = 0; i < list.length; i++)
      out.push({ id: String(list[i].id || ""), name: String(list[i].name || ""),
                 wmClass: String(list[i].startupClass || ""), exec: String(list[i].execString || "") })
    return out
  }

  function activate(row) {
    var action = Model.clickAction(row, root.windows(), root.apps())
    switch (action.kind) {
    case "exec": Quickshell.execDetached(action.argv); break
    case "open": Quickshell.execDetached(["xdg-open", action.path]); break
    case "focus":
      var address = String(action.address)
      if (/^(0x)?[0-9a-f]+$/i.test(address)) {
        if (address.indexOf("0x") !== 0) address = "0x" + address
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"address:" + address + "\" })"])
      }
      break
    case "url": Qt.openUrlExternally(action.url); break
    // Launched the way Omarchy's dock does, in its own scope.
    case "launch": Quickshell.execDetached(["uwsm-app", "--", "gtk-launch", "--", action.id + ".desktop"]); break
    case "app": Quickshell.execDetached(["omarchy-hyprland-focus-app", action.app]); break
    }
    root.clearKeys([row.key])
    root.close()
  }

  // The notifications' text is private: the folder is the user's alone
  // before anything is written to it, and each save (a new file, written
  // atomically) is made 600 like Omarchy's.
  property bool folderReady: false
  Process {
    running: true
    command: ["sh", "-c", 'mkdir -p "$1" && chmod 700 "$1"', "sh", root.stateDir]
    onExited: { root.folderReady = true; stateFile.reload() }
  }

  FileView {
    id: historyFile
    path: root.omarchyDir + "/history.json"
    watchChanges: true
    printErrors: false
    property bool settled: false
    onFileChanged: reload()
    onLoaded: { if (!settled) { settled = true; root.sourcesSettled++ } root.refresh() }
    onLoadFailed: { if (!settled) { settled = true; root.sourcesSettled++ } root.refresh() }
  }

  FileView {
    id: liveFile
    path: root.omarchyDir + "/live.json"
    watchChanges: true
    printErrors: false
    property bool settled: false
    onFileChanged: reload()
    onLoaded: { if (!settled) { settled = true; root.sourcesSettled++ } root.refresh() }
    onLoadFailed: { if (!settled) { settled = true; root.sourcesSettled++ } root.refresh() }
  }

  FileView {
    id: stateFile
    path: root.statePath
    printErrors: false
    atomicWrites: true
    onSaved: Quickshell.execDetached(["chmod", "600", root.statePath])
    onLoaded: {
      root.savedText = text()
      root.state = Model.parseState(text())
      root.stateReady = true
      root.refresh()
    }
    // Only a missing file means "nothing kept yet"; any other read error
    // leaves the state alone rather than overwrite the kept copy.
    onLoadFailed: function(error) {
      if (error !== FileViewError.FileNotFound) return
      root.stateReady = true
      root.refresh()
    }
  }

  Timer {
    id: closeTimer
    interval: 260
    onTriggered: root.closing = false
  }

  // The ages on the cards move on while the panel is open.
  Timer {
    interval: 30000
    repeat: true
    running: root.opened
    onTriggered: root.now = Date.now() / 1000
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!event || !root.opened) return
      var name = String(event.name)
      // A window going fullscreen, or focus moving to another monitor (a click
      // there doesn't reach this panel's window), closes it.
      if ((name === "fullscreen" && String(event.data) === "1") || name === "focusedmon" || name === "focusedmonv2")
        root.close()
    }
  }

  ShellIpc {
    target: "zml.notification-center"

    function toggle(): void { root.toggle() }
    function open(): void { root.open() }
    function close(): void { root.close() }
  }

  OverlayWindow {
    id: panel
    shown: root.opened || root.closing
    WlrLayershell.namespace: "zml-notification-center"

    readonly property real barHeight: {
      var ipc = panel.targetMonitor ? panel.targetMonitor.lastIpcObject : null
      var reserved = ipc && ipc.reserved ? Number(ipc.reserved[1]) : 0
      return reserved > 0 ? reserved : 28
    }

    // Anywhere off the cards closes it.
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      onPressed: root.close()
    }

    Item {
      id: keys
      focus: true
      Keys.onEscapePressed: root.close()
    }
    onShownChanged: if (shown) Qt.callLater(function () { keys.forceActiveFocus() })

    Flickable {
      id: flick
      width: 356
      anchors.top: parent.top
      anchors.topMargin: panel.barHeight + 8
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 8
      x: parent.width - width - 10 + (root.opened ? 0 : width + 20)
      opacity: root.opened ? 1 : 0
      contentHeight: column.implicitHeight + 16
      clip: false
      boundsBehavior: Flickable.StopAtBounds
      interactive: contentHeight > height

      Behavior on x { NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1, 0.36, 1, 1, 1] } }
      Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

      Column {
        id: column
        width: flick.width
        y: 8
        spacing: 10

        // Nothing to show: one small glass card, like macOS's empty state.
        Rectangle {
          visible: root.groups.length === 0
          width: column.width
          height: visible ? 44 : 0
          radius: 18
          color: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g,
                         Commons.Color.popups.background.b, 0.72)
          border.width: 0.5
          border.color: Qt.rgba(0, 0, 0, 0.12)

          Text {
            anchors.centerIn: parent
            text: strings.t("empty")
            color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.6)
            font.family: Style.font.menuFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
          }

          MouseArea { anchors.fill: parent }
        }

        Repeater {
          model: root.groups

          delegate: Column {
            id: groupItem
            required property var modelData
            readonly property bool many: modelData.rows.length > 1
            readonly property bool open: many && root.expanded[modelData.id] === true
            width: column.width
            spacing: 8

            // Expanded group header: the app's name, Show less, and a × for the group.
            Item {
              visible: groupItem.open
              width: parent.width
              height: visible ? 26 : 0

              // A click on the header is not a click outside the cards.
              MouseArea { anchors.fill: parent }

              Text {
                anchors.left: parent.left
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                text: groupItem.modelData.app
                color: "white"
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.25)
                font.family: Style.font.menuFamily
                font.pixelSize: 14
                font.weight: Font.DemiBold
              }

              Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Pill {
                  label: strings.t("showLess")
                  onClicked: root.setExpanded(groupItem.modelData.id, false)
                }
                Pill {
                  label: strings.t("clearAll")
                  onClicked: root.clearGroup(groupItem.modelData)
                }
              }
            }

            // Collapsed: the newest card, with the others peeking below it.
            Item {
              visible: !groupItem.open
              width: parent.width
              height: visible ? front.height + (groupItem.many ? 16 : 0) : 0

              // Only the part below the card shows: the card is translucent, so
              // edges drawn behind it would show through.
              Item {
                visible: groupItem.many
                y: front.height
                width: parent.width
                height: 16
                clip: true

                Rectangle {
                  visible: groupItem.modelData.rows.length > 2
                  x: 24; width: parent.width - 48
                  y: -14; height: 30
                  radius: 16
                  color: Qt.rgba(front.glass.r, front.glass.g, front.glass.b, 0.55)
                  border.width: 0.5
                  border.color: Qt.rgba(0, 0, 0, 0.14)
                }
                Rectangle {
                  x: 12; width: parent.width - 24
                  y: -21; height: 30
                  radius: 16
                  color: Qt.rgba(front.glass.r, front.glass.g, front.glass.b, 0.8)
                  border.width: 0.5
                  border.color: Qt.rgba(0, 0, 0, 0.10)
                }
              }

              Card {
                id: front
                width: parent.width
                row: groupItem.modelData.rows[0]
                timeText: root.timeText(row.ts)
                stacked: groupItem.many
                onActivated: groupItem.many ? root.setExpanded(groupItem.modelData.id, true) : root.activate(row)
                onCloseClicked: groupItem.many ? root.clearGroup(groupItem.modelData) : root.clearKeys([row.key])
              }
            }

            Repeater {
              model: groupItem.open ? groupItem.modelData.rows : []

              delegate: Card {
                required property var modelData
                width: groupItem.width
                row: modelData
                timeText: root.timeText(modelData.ts)
                onActivated: root.activate(modelData)
                onCloseClicked: root.clearKeys([modelData.key])
              }
            }
          }
        }

        // The month, as macOS's calendar widget shows it under the notifications.
        Rectangle {
          id: calendar
          readonly property var today: new Date(root.now * 1000)
          // Weeks start on Monday, as the clock's calendar does (set by install.sh).
          readonly property int weekStart: 1
          readonly property var weeks: Model.calendarWeeks(today.getFullYear(), today.getMonth(), weekStart, today.getDate())
          readonly property color ink: Commons.Color.popups.text
          readonly property color red: Commons.Color.urgent

          width: column.width
          height: calendarColumn.implicitHeight + 26
          radius: 18
          color: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g,
                         Commons.Color.popups.background.b, 0.72)
          border.width: 0.5
          border.color: Qt.rgba(0, 0, 0, 0.12)

          MouseArea { anchors.fill: parent }

          Column {
            id: calendarColumn
            x: 16
            y: 13
            width: parent.width - 32
            spacing: 4

            Text {
              text: root.locale.standaloneMonthName(calendar.today.getMonth(), Locale.LongFormat).toUpperCase()
              color: calendar.red
              font.family: Style.font.menuFamily
              font.pixelSize: 12
              font.weight: Font.Bold
              font.letterSpacing: 0.3
            }

            Grid {
              columns: 7
              width: parent.width
              rowSpacing: 2

              Repeater {
                model: 7
                delegate: Text {
                  required property int index
                  width: calendarColumn.width / 7
                  horizontalAlignment: Text.AlignHCenter
                  text: root.locale.dayName((calendar.weekStart + index) % 7, Locale.NarrowFormat)
                  color: Qt.rgba(calendar.ink.r, calendar.ink.g, calendar.ink.b, 0.5)
                  font.family: Style.font.menuFamily
                  font.pixelSize: 11
                  font.weight: Font.DemiBold
                }
              }

              Repeater {
                model: [].concat.apply([], calendar.weeks)
                delegate: Item {
                  required property var modelData
                  width: calendarColumn.width / 7
                  height: 24

                  Rectangle {
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    radius: 11
                    color: calendar.red
                    visible: parent.modelData.today
                  }

                  Text {
                    anchors.centerIn: parent
                    text: Commons.I18n.formatNumber(parent.modelData.day)
                    color: parent.modelData.today ? "white"
                         : Qt.rgba(calendar.ink.r, calendar.ink.g, calendar.ink.b, parent.modelData.inMonth ? 0.9 : 0.3)
                    font.family: Style.font.menuFamily
                    font.pixelSize: 12
                    font.weight: parent.modelData.today ? Font.Bold : Font.Normal
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  // A small glass button: "Show less", or a round × for the group.
  component Pill: Rectangle {
    id: pill
    property string label: ""
    property bool round: false
    signal clicked()
    height: 24
    width: round ? 24 : pillText.implicitWidth + 20
    radius: 12
    color: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g,
                   Commons.Color.popups.background.b, pillHover.hovered ? 0.9 : 0.72)
    border.width: 0.5
    border.color: Qt.rgba(0, 0, 0, 0.12)

    Text {
      id: pillText
      anchors.centerIn: parent
      text: pill.label
      color: Commons.Color.popups.text
      font.family: Style.font.menuFamily
      font.pixelSize: pill.round ? 11 : 12
      font.weight: Font.DemiBold
    }

    HoverHandler { id: pillHover }
    MouseArea { anchors.fill: parent; onClicked: pill.clicked() }
  }
}
