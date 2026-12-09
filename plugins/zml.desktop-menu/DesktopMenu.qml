import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// macOS-style right-click menu on the desktop. A clear layer sits above the
// wallpaper and below every window, so it only sees clicks on the bare
// desktop: a right click opens the menu where the pointer is. Because this
// layer covers Omarchy's own desktop clicks, double-clicking the desktop does
// nothing (the wallpaper and theme pickers are in the menu instead).
Item {
  id: root

  property var shell: null
  property var manifest: null
  // The shell assigns this on every plugin, so it must stay writable.
  property string omarchyPath: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"

  property bool opened: false
  property real clickX: 0
  property real clickY: 0
  property int highlighted: -1

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // A row has a label key and the command it runs; "-" is a separator.
  readonly property var entries: [
    { key: "terminal", argv: ["omarchy", "launch", "terminal"] },
    { key: "files", argv: ["omarchy", "launch", "files"] },
    { key: "browser", argv: ["omarchy", "launch", "browser"] },
    { key: "-" },
    { key: "wallpaper", argv: ["omarchy-shell", "shell", "summon", "omarchy.image-picker", "{\"source\":\"backgrounds\"}"] },
    { key: "themes", argv: ["omarchy-shell", "shell", "summon", "omarchy.image-picker", "{\"source\":\"themes\"}"] },
    { key: "-" },
    { key: "screenshot", argv: ["omarchy", "capture", "screenshot"] },
    { key: "-" },
    { key: "menu", argv: ["omarchy-menu", "toggle", "root"] },
    { key: "about", argv: ["omarchy", "launch", "about"] }
  ]

  function openAt(x, y) {
    root.clickX = x
    root.clickY = y
    root.highlighted = -1
    root.opened = true
    Qt.callLater(function() { keys.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function run(index) {
    var entry = root.entries[index]
    if (!entry || !entry.argv) return
    root.close()
    Quickshell.execDetached(entry.argv)
  }

  function step(delta) {
    var count = root.entries.length
    var i = root.highlighted
    for (var n = 0; n < count; n++) {
      i = ((i + delta) % count + count) % count
      if (root.entries[i].argv) { root.highlighted = i; return }
    }
  }

  // The click catchers, one per screen, between the wallpaper and the windows.
  Variants {
    model: Quickshell.screens

    PanelWindow {
      required property var modelData
      screen: modelData
      color: "transparent"
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "zml-desktop-menu-clicks"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: function(mouse) {
          if (mouse.button === Qt.RightButton) root.openAt(mouse.x, mouse.y)
        }
      }
    }
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "zml-desktop-menu"

    // Anywhere off the menu closes it; a right click there moves it, as on a Mac.
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onPressed: function(mouse) {
        if (mouse.button === Qt.RightButton) root.openAt(mouse.x, mouse.y)
        else root.close()
      }
    }

    BorderSurface {
      id: menu
      width: Math.max(Style.space(200), menuColumn.implicitWidth) + padding * 2
      height: menuColumn.implicitHeight + padding * 2
      // Opens down and right from the pointer, flipping when it would run off screen.
      x: root.clickX + width > panel.width - Style.gapsOut ? Math.max(Style.gapsOut, root.clickX - width) : root.clickX
      y: root.clickY + height > panel.height - Style.gapsOut ? Math.max(Style.gapsOut, root.clickY - height) : root.clickY
      radius: Style.cornerRadius
      color: Commons.Color.popups.background
      borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Style.normalBorderWidth)
      padding: Style.spacing.sm

      opacity: root.opened ? 1 : 0
      scale: root.opened ? 1 : 0.97
      transformOrigin: Item.TopLeft
      Behavior on opacity { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

      MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton }

      Item {
        id: keys
        focus: true
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) root.close()
          else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) root.step(1)
          else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) root.step(-1)
          else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && root.highlighted >= 0) root.run(root.highlighted)
          else return
          event.accepted = true
        }
      }

      Column {
        id: menuColumn
        x: menu.contentLeftInset
        y: menu.contentTopInset
        width: menu.width - menu.contentLeftInset - menu.contentRightInset
        spacing: 0

        Repeater {
          model: root.entries

          delegate: Item {
            required property int index
            required property var modelData
            readonly property bool separator: !modelData.argv
            width: menuColumn.width
            implicitWidth: separator ? 0 : row.contentWidth
            height: separator ? Style.spacing.sm * 2 + 1 : row.height

            PanelSeparator {
              visible: parent.separator
              anchors.verticalCenter: parent.verticalCenter
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.leftMargin: Style.spacing.controlPaddingX / 2
              anchors.rightMargin: Style.spacing.controlPaddingX / 2
            }

            PopupMenuRow {
              id: row
              visible: !parent.separator
              text: parent.separator ? "" : strings.t(parent.modelData.key)
              highlighted: root.highlighted === parent.index
              onHoveredChanged: if (hovered) root.highlighted = parent.index
              onTriggered: root.run(parent.index)
            }
          }
        }
      }
    }
  }
}
