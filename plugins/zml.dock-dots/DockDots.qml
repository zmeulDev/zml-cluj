import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
// The built-in dock's own model, so the dots group windows into apps and order
// the slots exactly as the dock does.
import "file:///usr/share/omarchy/shell/plugins/dock/DockModel.js" as DockModel

// macOS-style running-app markers for Omarchy's built-in dock. The dock itself
// is untouched: this draws a thin, click-through strip along the dock's screen
// edge, with a dot under each app that has windows and an accent pill under the
// focused app. Slot geometry mirrors DockWindow.qml (apps button first, then
// one slot per app, centered along the edge).
Item {
  id: root

  property var shell: null
  property var manifest: null

  // --- Dock settings, read from the same files the dock reads ---------------
  // The shell assigns this on every plugin, so it must stay writable.
  property string omarchyPath: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"
  property var dockConfig: ({})
  property var defaultDockConfig: ({})

  function parseDock(raw) {
    try {
      var parsed = JSON.parse(raw)
      return parsed && typeof parsed.dock === "object" && parsed.dock ? parsed.dock : ({})
    } catch (e) {
      return null
    }
  }

  FileView {
    path: Quickshell.env("HOME") + "/.config/omarchy/shell.json"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      var d = root.parseDock(text())
      if (d !== null) root.dockConfig = d
    }
  }

  FileView {
    path: root.omarchyPath + "/config/omarchy/shell.json"
    onLoaded: {
      var d = root.parseDock(text())
      if (d !== null) root.defaultDockConfig = d
    }
  }

  readonly property string position: DockModel.normalizePosition(dockConfig.position)
  readonly property string visibility: DockModel.normalizeVisibility(dockConfig.visibility, dockConfig.autohide)
  readonly property bool vertical: DockModel.isVertical(position)

  // --- Items, built the way Dock.qml builds them -----------------------------
  readonly property var terminalEntries: {
    var values = DesktopEntries.applications.values
    var out = []
    for (var i = 0; i < values.length; i++) {
      var entry = values[i]
      if (entry.runInTerminal || String(entry.execString || "").indexOf("--app-id=") >= 0)
        out.push({ id: entry.id, execString: entry.execString, command: entry.command, runInTerminal: entry.runInTerminal })
    }
    return out
  }

  readonly property var webAppEntries: {
    var values = DesktopEntries.applications.values
    var out = []
    for (var i = 0; i < values.length; i++) {
      var entry = values[i]
      if (String(entry.startupClass || "").indexOf("chrome-") === 0)
        out.push({ id: entry.id, startupClass: entry.startupClass })
    }
    return out
  }

  function entryForAppId(appId) {
    var entry = DesktopEntries.heuristicLookup(appId)
    if (entry) return entry
    var id = DockModel.claimingEntryId(appId, root.terminalEntries) || DockModel.webAppEntryId(appId, root.webAppEntries)
    return id ? DesktopEntries.byId(id) : null
  }

  readonly property var items: {
    var appsRevision = DesktopEntries.applications.values.length
    var pinned = DockModel.pinnedIds(root.dockConfig, root.defaultDockConfig).filter(function(id) {
      return !!DesktopEntries.byId(id)
    })
    var windows = []
    var toplevels = Hyprland.toplevels.values
    for (var i = 0; i < toplevels.length; i++) {
      var toplevel = toplevels[i].wayland
      if (!toplevel || !toplevel.appId) continue
      var workspace = toplevels[i].workspace
      var minimized = !!workspace && DockModel.isMinimizedWorkspace(workspace.name)
      if (toplevel.parent && !minimized) continue
      var entry = root.entryForAppId(toplevel.appId)
      windows.push({
        key: entry ? DockModel.standInKey(entry.id, entry.categories, pinned) : toplevel.appId,
        hasEntry: !!entry && !entry.noDisplay,
        workspaceId: workspace ? workspace.id : -1,
        minimized: minimized,
        address: toplevels[i].address,
        toplevel: toplevel
      })
    }
    var built = DockModel.orderItems(DockModel.buildItems(pinned, windows), [])
    var out = []
    for (var k = 0; k < built.length; k++) {
      var focused = false
      for (var w = 0; w < built[k].windows.length; w++)
        if (built[k].windows[w].toplevel && built[k].windows[w].toplevel.activated) focused = true
      out.push({ key: built[k].key, running: built[k].windows.length > 0, focused: focused })
    }
    return out
  }

  // --- One strip per screen, as the dock has one window per screen ----------
  Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
      id: strip
      required property var modelData
      screen: modelData

      // Mirrors DockWindow.qml's sizing.
      readonly property int gap: Style.spacing.xs
      readonly property int iconSize: Math.round(36 * Style.fontScale)
      readonly property int iconInset: Style.spacing.md
      readonly property int slotSize: iconSize + iconInset * 2
      // The band between the icons and the screen edge, where the dots sit.
      readonly property int band: iconInset + gap
      readonly property int dot: Math.max(4, Math.round(iconSize * 0.13))
      // Dots are centered right at the icons' edge (icon tiles have a little
      // transparent padding), so the strip reaches a dot's width past the band.
      readonly property int thickness: band + dot
      // Dot center measured from the strip's screen-edge side, and from its top/left.
      // The dock leaves only Style.spacing.sm between its icons' box and its
      // shelf's edge. The zml-omarchy icon sets draw every icon at 206 of 256 px
      // (icons/make_whitesur.py), so the icons' visible edge sits a little
      // inside their box, and the dot is centered between it and the shelf's edge.
      readonly property int shelfInset: iconInset - Style.spacing.sm
      readonly property real iconPad: iconSize * (256 - 206) / 512
      readonly property real centerFromEdge: gap + (shelfInset + iconInset + iconPad) / 2
      readonly property real centerFromStart: (root.position === "bottom" || root.position === "right")
        ? thickness - centerFromEdge : centerFromEdge

      readonly property var monitor: Hyprland.monitorFor(screen)
      readonly property int workspaceId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
      // 1 is maximized, 2 or 3 fullscreen: the dock tucks away for either.
      readonly property int fullscreenMode: {
        var mode = 0
        var toplevels = Hyprland.toplevels.values
        for (var i = 0; i < toplevels.length; i++) {
          var t = toplevels[i]
          if (!t.workspace || t.workspace.id !== workspaceId) continue
          var ipc = t.lastIpcObject
          mode = Math.max(mode, ipc && ipc.fullscreen ? ipc.fullscreen : 0)
        }
        return mode
      }
      readonly property bool occupied: {
        var toplevels = Hyprland.toplevels.values
        for (var i = 0; i < toplevels.length; i++)
          if (toplevels[i].workspace && toplevels[i].workspace.id === workspaceId) return true
        return false
      }
      // Only while the dock is out: always, or first-app on an empty workspace.
      readonly property bool dockOut: fullscreenMode === 0
        && (root.visibility === "always" || (root.visibility === "first-app" && !occupied))

      visible: dockOut && root.items.length > 0
      color: "transparent"
      WlrLayershell.namespace: "zml-dock-dots"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Normal
      exclusiveZone: 0
      // Clicks pass straight through to the dock and windows.
      mask: Region {}

      anchors {
        top: root.position !== "bottom"
        bottom: root.position !== "top"
        left: root.position !== "right"
        right: root.position !== "left"
      }
      implicitWidth: root.vertical ? thickness : 0
      implicitHeight: root.vertical ? 0 : thickness

      Item {
        id: row
        // The apps button takes the first slot; apps follow.
        readonly property int slots: root.items.length + 1
        readonly property real length: slots * strip.slotSize
        width: root.vertical ? strip.thickness : length
        height: root.vertical ? length : strip.thickness
        x: root.vertical ? 0 : Math.round((strip.width - width) / 2)
        y: root.vertical ? Math.round((strip.height - height) / 2) : 0

        Repeater {
          model: root.items

          delegate: Rectangle {
            required property int index
            required property var modelData
            readonly property real along: (index + 1.5) * strip.slotSize
            readonly property real longSide: modelData.focused ? strip.dot * 3 : strip.dot

            visible: modelData.running
            width: root.vertical ? strip.dot : longSide
            height: root.vertical ? longSide : strip.dot
            radius: strip.dot / 2
            color: modelData.focused ? Commons.Color.accent : Commons.Color.foreground
            opacity: modelData.focused ? 1 : 0.85
            x: root.vertical ? Math.round(strip.centerFromStart - width / 2) : Math.round(along - width / 2)
            y: root.vertical ? Math.round(along - height / 2) : Math.round(strip.centerFromStart - height / 2)

            Behavior on width { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
            Behavior on x { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Style.duration(160) } }
          }
        }
      }
    }
  }
}
