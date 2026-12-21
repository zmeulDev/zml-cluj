pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "Corner.js" as Corner

// Rounded top screen corners, like a MacBook display and the macOS menu bar:
// the two top corners of every monitor are cut in black with Apple's
// continuous curve. Click-through, reserves no space, and hidden while a
// window is fullscreen on that monitor.
//
// Idea from Estilo Mac Frame by MarcianoDeHolanda (MIT),
// https://github.com/MarcianoDeHolanda/omarchy-estilo-mac-frame, keeping only
// the part macOS has: no band down the sides, no bottom corners.
Item {
  id: root

  property var shell: null
  property var manifest: null

  readonly property var points: Corner.cornerPoints(Corner.EXTENT, Corner.SEGMENTS, Corner.EXPONENT)

  function toPath(list) {
    return list.map(function (p) { return Qt.point(p.x, p.y) })
  }

  Variants {
    model: Quickshell.screens

    delegate: Component {
      PanelWindow {
        id: corners
        required property var modelData

        readonly property var monitor: Hyprland.monitorFor(modelData)

        screen: modelData
        visible: !(monitor?.activeWorkspace?.hasFullscreen ?? false)
        color: "transparent"
        implicitHeight: Corner.EXTENT
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "zml-frame"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}

        anchors {
          top: true
          left: true
          right: true
        }

        Shape {
          anchors.fill: parent
          preferredRendererType: Shape.CurveRenderer

          ShapePath {
            fillColor: "#000000"
            strokeWidth: -1
            PathPolyline { path: root.toPath(root.points) }
          }
          ShapePath {
            fillColor: "#000000"
            strokeWidth: -1
            PathPolyline { path: root.toPath(Corner.mirrorX(root.points, corners.width)) }
          }
        }
      }
    }
  }
}
