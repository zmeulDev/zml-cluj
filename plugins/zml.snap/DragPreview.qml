import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// The outline of the zone a dragged window will fill, as on macOS: a thin
// line in the accent colour with a faint tint, never a solid panel. It takes
// no clicks, so the drag goes on underneath.
PanelWindow {
  id: win

  property var service: null
  readonly property var preview: service ? service.dragPreview : null
  readonly property bool shown: !!preview
  property var last: null

  onPreviewChanged: if (preview) last = preview

  screen: {
    var name = last ? String(last.monitorName) : ""
    var screens = Quickshell.screens
    for (var i = 0; i < screens.length; i++) {
      if (String(screens[i].name) === name) return screens[i]
    }
    return screens.length > 0 ? screens[0] : null
  }
  visible: shown || outline.opacity > 0.01
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "zml-snap-preview"
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  color: "transparent"
  mask: Region {}

  Rectangle {
    id: outline
    readonly property color accent: Commons.Color.menu.selectedBackground
    x: win.last ? win.last.x : 0
    y: win.last ? win.last.y : 0
    width: win.last ? win.last.width : 0
    height: win.last ? win.last.height : 0
    radius: Style.cornerRadius
    color: Qt.rgba(accent.r, accent.g, accent.b, 0.12)
    border.width: 2
    border.color: Qt.rgba(accent.r, accent.g, accent.b, 0.85)
    opacity: win.shown ? 1 : 0
    scale: win.shown ? 1 : 0.97

    Behavior on opacity { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Style.duration(140); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
    Behavior on x { enabled: win.shown; NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
    Behavior on y { enabled: win.shown; NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
    Behavior on width { enabled: win.shown; NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
    Behavior on height { enabled: win.shown; NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
  }
}
