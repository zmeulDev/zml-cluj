import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "omarchy.active-window"


  readonly property var toplevel: ToplevelManager.activeToplevel
  // macOS-style: the focused app's name (from its desktop entry), not the window title.
  readonly property string windowTitle: toplevel ? (toplevel.title || "") : ""
  readonly property var entry: toplevel && toplevel.appId ? DesktopEntries.heuristicLookup(toplevel.appId) : null
  readonly property string title: toplevel ? ((entry && entry.name) || toplevel.appId || windowTitle) : ""
  readonly property int maxLabelWidth: Number(setting("maxWidth", 280))
  readonly property bool tooltipHovered: visible && opacity > 0 && mouseArea.containsMouse

  visible: title !== "" && !vertical
  implicitWidth: visible ? Math.min(maxLabelWidth, Math.ceil(labelMetrics.advanceWidth)) + Style.spacing.controlPaddingX * 2 : 0
  implicitHeight: barSize

  Behavior on implicitWidth {
    NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic }
  }

  // Measured apart from the visible Text, whose width follows the widget's:
  // reading labelText.implicitWidth here made a binding loop.
  TextMetrics {
    id: labelMetrics
    font: labelText.font
    text: root.title
  }

  Item {
    anchors.fill: parent
    anchors.leftMargin: Style.space(8)
    anchors.rightMargin: Style.space(8)
    clip: true

    Text {
      id: labelText
      textFormat: Text.PlainText
      anchors.verticalCenter: parent.verticalCenter
      anchors.left: parent.left
      width: parent.width
      text: root.title
      color: root.bar ? root.bar.barForeground : Commons.Color.foreground
      font.family: Style.font.menuFamily
      font.pixelSize: Style.font.body
      elide: Text.ElideRight
      font.bold: true
    }
  }

  // A left click opens the macOS Window menu of zml.snap under the name. If
  // zml.snap isn't there (omarchy-shell exits non-zero), the click brings the
  // window forward, as it did before.
  Process {
    id: windowMenu
    property var target: null
    onExited: function(exitCode) {
      if (exitCode !== 0 && target) target.activate()
    }
  }

  function openWindowMenu() {
    var win = root.QsWindow.window
    var screenName = win && win.screen ? String(win.screen.name || "") : ""
    var x = Math.round(root.mapToItem(null, 0, 0).x)
    windowMenu.target = root.toplevel
    windowMenu.command = ["omarchy-shell", "zml.snap", "windowMenu", String(x), screenName]
    windowMenu.running = true
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor

    onClicked: function(mouse) {
      if (!root.toplevel) return
      if (mouse.button === Qt.MiddleButton) {
        root.toplevel.close()
      } else if (mouse.button === Qt.RightButton) {
        root.toplevel.close()
      } else {
        root.openWindowMenu()
      }
    }
    onEntered: if (root.bar) root.bar.showTooltip(root, root.windowTitle || root.title)
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }
}
