import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The macOS Window menu, opened from the app name in the bar: Minimize, Fill,
// Center, a Move & Resize submenu and Close Window. Everything acts on the
// window that was focused when it opened. Looks like zml.desktop-menu.
Item {
  id: root

  property var service: null

  property bool opened: false
  property string address: ""
  property string monitorName: ""
  property real anchorX: 0
  property real anchorY: 0
  property bool restoreEnabled: false

  property int highlighted: -1
  property bool subOpen: false
  property int subHighlighted: -1

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // A row has a label key, an action for the service (and its argument) and
  // the shortcut shown beside it; "-" is a separator.
  readonly property var entries: [
    { key: "minimize", action: "minimize" },
    { key: "fill", action: "tile", arg: "fill", shortcut: "⌃⌥F" },
    { key: "center", action: "tile", arg: "center", shortcut: "⌃⌥C" },
    { key: "moveResize", submenu: true },
    { key: "-" },
    { key: "closeWindow", action: "close" }
  ]
  readonly property int moveResizeIndex: 3

  readonly property var subEntries: [
    { key: "left", action: "tile", arg: "left", shortcut: "⌃⌥←" },
    { key: "right", action: "tile", arg: "right", shortcut: "⌃⌥→" },
    { key: "top", action: "tile", arg: "top", shortcut: "⌃⌥↑" },
    { key: "bottom", action: "tile", arg: "bottom", shortcut: "⌃⌥↓" },
    { key: "-" },
    { key: "topLeft", action: "tile", arg: "top-left" },
    { key: "topRight", action: "tile", arg: "top-right" },
    { key: "bottomLeft", action: "tile", arg: "bottom-left" },
    { key: "bottomRight", action: "tile", arg: "bottom-right" },
    { key: "-" },
    { key: "leftRight", action: "arrange", arg: "left-right", shortcut: "⌃⌥⇧←" },
    { key: "rightLeft", action: "arrange", arg: "right-left", shortcut: "⌃⌥⇧→" },
    { key: "topBottom", action: "arrange", arg: "top-bottom" },
    { key: "quarters", action: "arrange", arg: "quarters" },
    { key: "-" },
    { key: "restore", action: "restore", shortcut: "⌃⌥R" }
  ]

  function enabledEntry(entry) {
    if (!entry || entry.key === "-") return false
    return entry.action !== "restore" || root.restoreEnabled
  }

  function openFor(address, monitorName, x, y, restoreEnabled) {
    root.address = address
    root.monitorName = monitorName
    root.anchorX = x
    root.anchorY = y
    root.restoreEnabled = restoreEnabled
    root.highlighted = -1
    root.subOpen = false
    root.subHighlighted = -1
    root.opened = true
    Qt.callLater(function() { keys.forceActiveFocus() })
  }

  function close() {
    root.opened = false
    root.subOpen = false
  }

  function run(entry) {
    if (!enabledEntry(entry) || !entry.action) return
    var address = root.address
    root.close()
    if (root.service) root.service.perform(entry.action, entry.arg || "", address)
  }

  function step(list, current, delta) {
    var count = list.length
    var i = current
    for (var n = 0; n < count; n++) {
      i = ((i + delta) % count + count) % count
      if (enabledEntry(list[i])) return i
    }
    return current
  }

  function openSub(highlightFirst) {
    root.highlighted = root.moveResizeIndex
    root.subOpen = true
    root.subHighlighted = highlightFirst ? step(root.subEntries, -1, 1) : -1
  }

  component MenuRow: Rectangle {
    id: row
    property string text: ""
    property string shortcut: ""
    property bool submenu: false
    property bool enabledRow: true
    property bool highlighted: false
    readonly property bool hovered: rowMouse.containsMouse
    readonly property real contentWidth: label.implicitWidth + (shortcutText.visible ? shortcutText.implicitWidth + Style.spacing.controlPaddingX * 2 : 0)
      + Style.spacing.controlPaddingX * 3 + Style.font.body
    signal triggered()

    width: parent ? parent.width : 0
    height: Style.spacing.popupRowHeight
    radius: Style.cornerRadius
    color: row.enabledRow && (rowMouse.containsMouse || highlighted) ? Style.hoverFill : "transparent"
    opacity: row.enabledRow ? 1 : 0.45

    Text {
      id: label
      anchors.verticalCenter: parent.verticalCenter
      anchors.left: parent.left
      anchors.leftMargin: Style.spacing.controlPaddingX
      textFormat: Text.PlainText
      text: row.text
      color: Commons.Color.popups.text
      font.family: Style.font.menuFamily
      font.pixelSize: Style.font.body
    }

    Text {
      id: shortcutText
      visible: row.shortcut !== "" || row.submenu
      anchors.verticalCenter: parent.verticalCenter
      anchors.right: parent.right
      anchors.rightMargin: Style.spacing.controlPaddingX
      textFormat: Text.PlainText
      text: row.submenu ? "›" : row.shortcut
      color: Commons.Color.popups.text
      opacity: row.submenu ? 1 : 0.55
      font.family: Style.font.menuFamily
      font.pixelSize: Style.font.body
    }

    MouseArea {
      id: rowMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: row.enabledRow ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: if (row.enabledRow) row.triggered()
    }
  }

  component MenuCard: BorderSurface {
    id: card
    property var model: []
    property int current: -1
    property bool submenuOwner: false
    // The widest row's own width: the rows fill the column, so the column
    // can't measure them itself.
    property real widest: 0
    signal hoveredRow(int index)
    signal chosen(int index)

    width: Math.max(Style.space(200), widest) + padding * 2
    height: column.implicitHeight + padding * 2
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Style.normalBorderWidth)
    padding: Style.spacing.sm

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton }

    Column {
      id: column
      x: card.contentLeftInset
      y: card.contentTopInset
      width: card.width - card.contentLeftInset - card.contentRightInset
      spacing: 0

      Repeater {
        model: card.model

        delegate: Item {
          required property int index
          required property var modelData
          readonly property bool separator: modelData.key === "-"
          width: column.width
          implicitWidth: separator ? 0 : row.contentWidth
          height: separator ? Style.spacing.sm * 2 + 1 : row.height
          onImplicitWidthChanged: card.widest = Math.max(card.widest, implicitWidth)
          Component.onCompleted: card.widest = Math.max(card.widest, implicitWidth)

          PanelSeparator {
            visible: parent.separator
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Style.spacing.controlPaddingX / 2
            anchors.rightMargin: Style.spacing.controlPaddingX / 2
          }

          MenuRow {
            id: row
            visible: !parent.separator
            text: parent.separator ? "" : strings.t(parent.modelData.key)
            shortcut: parent.modelData.shortcut || ""
            submenu: !!parent.modelData.submenu
            enabledRow: !!parent.modelData.submenu || root.enabledEntry(parent.modelData)
            highlighted: card.current === parent.index
            onHoveredChanged: if (hovered) card.hoveredRow(parent.index)
            onTriggered: card.chosen(parent.index)
          }
        }
      }
    }
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "zml-snap-window-menu"
    screen: {
      var screens = Quickshell.screens
      for (var i = 0; i < screens.length; i++) {
        if (String(screens[i].name) === root.monitorName) return screens[i]
      }
      return null
    }

    // Anywhere off the menu closes it.
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onPressed: root.close()
    }

    Item {
      id: keys
      focus: true
      Keys.onPressed: function(event) {
        var k = event.key
        if (k === Qt.Key_Escape) {
          if (root.subOpen) { root.subOpen = false; root.subHighlighted = -1 } else root.close()
        } else if (root.subOpen && root.subHighlighted >= 0) {
          if (k === Qt.Key_Down || k === Qt.Key_Tab) root.subHighlighted = root.step(root.subEntries, root.subHighlighted, 1)
          else if (k === Qt.Key_Up || k === Qt.Key_Backtab) root.subHighlighted = root.step(root.subEntries, root.subHighlighted, -1)
          else if (k === Qt.Key_Left) { root.subOpen = false; root.subHighlighted = -1 }
          else if (k === Qt.Key_Return || k === Qt.Key_Enter) root.run(root.subEntries[root.subHighlighted])
          else return
        } else {
          if (k === Qt.Key_Down || k === Qt.Key_Tab) root.highlighted = root.step(root.entries, root.highlighted, 1)
          else if (k === Qt.Key_Up || k === Qt.Key_Backtab) root.highlighted = root.step(root.entries, root.highlighted, -1)
          else if ((k === Qt.Key_Right || k === Qt.Key_Return || k === Qt.Key_Enter) && root.highlighted === root.moveResizeIndex) root.openSub(true)
          else if ((k === Qt.Key_Return || k === Qt.Key_Enter) && root.highlighted >= 0) root.run(root.entries[root.highlighted])
          else return
        }
        event.accepted = true
      }
    }

    MenuCard {
      id: menu
      model: root.entries
      current: root.highlighted
      // Opens under the app name, kept on screen.
      x: Math.max(Style.gapsOut, Math.min(root.anchorX, panel.width - width - Style.gapsOut))
      y: root.anchorY
      opacity: root.opened ? 1 : 0
      scale: root.opened ? 1 : 0.97
      transformOrigin: Item.TopLeft
      Behavior on opacity { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

      onHoveredRow: function(index) {
        root.highlighted = index
        if (index === root.moveResizeIndex) root.openSub(false)
        else { root.subOpen = false; root.subHighlighted = -1 }
      }
      onChosen: function(index) {
        if (index === root.moveResizeIndex) root.openSub(true)
        else root.run(root.entries[index])
      }
    }

    MenuCard {
      id: sub
      visible: root.subOpen
      model: root.subEntries
      current: root.subHighlighted
      // Beside Move & Resize, on the left when there is no room on the right.
      readonly property real rowY: menu.y + menu.contentTopInset + root.moveResizeIndex * Style.spacing.popupRowHeight - Style.spacing.sm
      x: menu.x + menu.width + width <= panel.width - Style.gapsOut ? menu.x + menu.width : Math.max(Style.gapsOut, menu.x - width)
      y: Math.max(Style.gapsOut, Math.min(rowY, panel.height - height - Style.gapsOut))

      onHoveredRow: function(index) { root.subHighlighted = index }
      onChosen: function(index) { root.run(root.subEntries[index]) }
    }
  }
}
