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

  // Keep the fullscreen snapshot fresh, the way Omarchy's bar does: window
  // fullscreen and focus changes, and special workspaces opening or closing.
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var name = event ? String(event.name) : ""
      if (name === "fullscreen" || name === "activewindowv2" || name === "moveworkspacev2") {
        Hyprland.refreshToplevels()
        Hyprland.refreshWorkspaces()
      } else if (name === "activespecial") {
        Hyprland.refreshMonitors()
      }
    }
  }

  Variants {
    model: Quickshell.screens

    delegate: Component {
      PanelWindow {
        id: corners
        required property var modelData

        readonly property var monitor: Hyprland.monitorFor(modelData)
        readonly property bool underFullscreen: {
          var workspace = monitor ? monitor.activeWorkspace : null
          var ipc = monitor ? monitor.lastIpcObject : null
          var special = ipc ? ipc.specialWorkspace : null
          return !!workspace && !!ipc && Corner.coveredByFullscreen(Hyprland.toplevels.values,
            workspace.id, workspace.hasFullscreen, special && special.name ? special.name : null,
            { x: ipc.x, y: ipc.y, width: modelData.width, height: modelData.height })
        }

        screen: modelData
        visible: !underFullscreen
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
