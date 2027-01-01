import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "SwitcherModel.js" as SwitcherModel

// macOS-style app switcher. Super+Tab summons it with {"step": 1} (Super+Shift+Tab
// with {"step": -1}); summoning it again while open moves the selection.
// Releasing Super switches to the selected app, Escape cancels.
Item {
  id: root

  property var shell: null
  property var manifest: null

  property bool opened: false
  property bool loading: false
  property int pendingSteps: 0
  property var apps: []
  // Icons drawn by the current Omarchy icon set (as the dock shows them).
  readonly property string setIconsDir: Quickshell.env("HOME") + "/.local/state/omarchy/current/icons"
  property var setIcons: ({})
  property string clientsRaw: ""
  property bool clientsDone: false
  property bool iconsDone: false
  property int selectedIndex: 0

  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color border: Commons.Color.menu.border
  property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  property color selectedBackground: Commons.Color.menu.selectedBackground
  readonly property int cornerRadius: Math.max(Style.cornerRadius, Style.space(18))
  property string fontFamily: Style.font.menuFamily

  property int iconSize: Style.space(88)
  property int cellSize: iconSize + Style.space(24)
  property int cardPadding: Style.space(16)
  property int maxCells: Math.max(1, Math.floor((panel.width - Style.gapsOut * 4 - cardPadding * 2) / cellSize))

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function parseStep(payloadJson) {
    try {
      var p = JSON.parse(payloadJson || "{}")
      var s = Number(p && p.step)
      return s === -1 ? -1 : 1
    } catch (e) {
      return 1
    }
  }

  function open(payloadJson) {
    var step = parseStep(payloadJson)
    if (root.opened) {
      if (root.loading) root.pendingSteps += step
      else root.move(step)
      return
    }
    root.chosen = null
    root.opened = true
    root.loading = true
    root.apps = []
    root.selectedIndex = 0
    root.pendingSteps = step
    root.clientsDone = false
    root.iconsDone = false
    clients.running = true
    iconList.running = true
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
    root.loading = false
  }

  function dismiss() {
    root.close()
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "zml.app-switcher")
  }

  function toggle() {
    if (root.opened) root.dismiss()
    else root.open("{}")
  }

  function move(delta) {
    root.selectedIndex = SwitcherModel.wrap(root.selectedIndex, delta, root.apps.length)
    strip.positionViewAtIndex(root.selectedIndex, ListView.Contain)
  }

  function loaded(raw) {
    var list = SwitcherModel.appsFromClients(raw)
    var entries = DesktopEntries.applications.values
    for (var i = 0; i < list.length; i++) {
      var entry = SwitcherModel.claimingEntry(list[i].appId, entries) || DesktopEntries.heuristicLookup(list[i].appId)
      list[i].name = (entry && entry.name) ? String(entry.name) : list[i].appId
      var candidates = SwitcherModel.iconCandidates(entry ? entry.icon : "", list[i].appId)
      list[i].icon = ""
      for (var c = 0; c < candidates.length && !list[i].icon; c++) {
        if (root.setIcons[candidates[c]]) list[i].icon = "file://" + root.setIconsDir + "/" + candidates[c] + ".svg"
        else list[i].icon = Quickshell.iconPath(candidates[c], true)
      }
    }
    root.apps = list
    root.loading = false
    // Like macOS, the first Tab lands on the previously used app.
    root.selectedIndex = 0
    var steps = root.pendingSteps
    root.pendingSteps = 0
    if (list.length > 1) root.move(steps)
  }

  // Closing the switcher makes Hyprland focus the previous window again, and
  // that may come after a focus sent right away. So the chosen window is
  // focused once Hyprland says that the switcher is gone. Only then is the
  // plugin hidden, because the shell unloads it on hide.
  property var chosen: null

  function commit() {
    root.chosen = root.apps[root.selectedIndex] || null
    if (!root.chosen) return root.dismiss()
    root.close()
    closeFallback.restart()
  }

  function focusChosen() {
    var app = root.chosen
    root.chosen = null
    closeFallback.stop()
    if (!app) return
    var target = "window = \"address:" + app.address + "\""
    if (app.minimized) {
      var monitor = Hyprland.focusedMonitor
      var workspace = monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
      if (workspace >= 1)
        Hyprland.dispatch("hl.dsp.window.move({ workspace = \"" + workspace + "\", " + target + " })")
    }
    Hyprland.dispatch("hl.dsp.focus({ " + target + " })")
    Hyprland.dispatch("hl.dsp.window.alter_zorder({ mode = \"top\", " + target + " })")
    root.dismiss()
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (root.chosen && event.name === "closelayer" && event.data === "omarchy-app-switcher") root.focusChosen()
    }
  }

  // In case the event never comes.
  Timer {
    id: closeFallback
    interval: 400
    onTriggered: root.focusChosen()
  }

  Process {
    id: clients
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector {
      onStreamFinished: { root.clientsRaw = text; root.clientsDone = true; root.maybeLoad() }
    }
  }

  Process {
    id: iconList
    command: ["ls", "-1", root.setIconsDir]
    stdout: StdioCollector {
      onStreamFinished: {
        var names = ({})
        var lines = text.split("\n")
        for (var i = 0; i < lines.length && i < 5000; i++)
          if (/^[A-Za-z0-9._+-]+\.svg$/.test(lines[i])) names[lines[i].slice(0, -4)] = true
        root.setIcons = names
        root.iconsDone = true
        root.maybeLoad()
      }
    }
  }

  function maybeLoad() {
    if (root.opened && root.loading && root.clientsDone && root.iconsDone) root.loaded(root.clientsRaw)
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "omarchy-app-switcher"

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    BorderSurface {
      id: card
      anchors.centerIn: parent
      width: Math.max(Style.space(240), Math.min(root.apps.length, root.maxCells) * root.cellSize + root.cardPadding * 2)
      height: root.cellSize + root.cardPadding * 2 + nameLabel.height + Style.space(6)
      radius: root.cornerRadius
      color: root.background
      borderSpec: root.borderSpec
      padding: root.cardPadding
      opacity: root.loading ? 0 : 1

      MouseArea { anchors.fill: parent; onClicked: {} }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            root.dismiss()
          } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
            root.move(-1)
          } else if (event.key === Qt.Key_Tab || Util.readingKey(event) === Qt.Key_Right) {
            root.move(1)
          } else if (Util.readingKey(event) === Qt.Key_Left) {
            root.move(-1)
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.commit()
          } else {
            return
          }
          event.accepted = true
        }
        // Letting go of Super picks the selected app, as letting go of Cmd does on a Mac.
        Keys.onReleased: function(event) {
          if (event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R || event.key === Qt.Key_Meta) {
            if (!root.loading) root.commit()
            event.accepted = true
          }
        }
      }

      ListView {
        id: strip
        anchors.top: parent.top
        anchors.topMargin: card.contentTopInset
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(root.apps.length, root.maxCells) * root.cellSize
        height: root.cellSize
        orientation: ListView.Horizontal
        interactive: false
        clip: true
        model: root.apps

        delegate: Item {
          required property int index
          required property var modelData
          width: root.cellSize
          height: root.cellSize

          Rectangle {
            anchors.fill: parent
            anchors.margins: Style.space(2)
            radius: root.cornerRadius - Style.space(4)
            color: root.selectedBackground
            opacity: index === root.selectedIndex ? 1 : 0
          }

          Image {
            anchors.centerIn: parent
            width: root.iconSize
            height: root.iconSize
            sourceSize.width: root.iconSize * 2
            sourceSize.height: root.iconSize * 2
            source: parent.modelData.icon
            fillMode: Image.PreserveAspectFit
            smooth: true
            asynchronous: true
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.selectedIndex = index
            onClicked: { root.selectedIndex = index; root.commit() }
          }
        }
      }

      Text {
        id: nameLabel
        textFormat: Text.PlainText
        anchors.top: strip.bottom
        anchors.topMargin: Style.space(6)
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - root.cardPadding * 2
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: root.apps.length > 0 && root.apps[root.selectedIndex] ? root.apps[root.selectedIndex].name : strings.t("empty")
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.title
        font.bold: true
      }
    }
  }
}
