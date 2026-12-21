import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import "Zones.js" as Zones
import "Memory.js" as Memory
import "Bridge.js" as Bridge

// macOS-style window tiling. Tiles the focused window into a half, a quarter,
// the whole screen or the centre, arranges two or four windows, and gives a
// window back the size it had before (omarchy-shell zml.snap ...).
Item {
  id: root

  property var shell: null
  property var manifest: null
  // The shell assigns this on every plugin, so it must stay writable.
  property string omarchyPath: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"

  // Hyprland state, refreshed before every action.
  property var monitors: []
  property var clients: []
  property string activeAddress: ""
  property int gapsIn: 5
  property int gapsOut: 10
  property int titlebarHeight: 30
  property var dockConfig: ({ position: "bottom", visibility: "always" })
  property var systemBar: []

  property var memory: Memory.empty()
  property var _pending: []
  // Callbacks asked for while a read was already running: they wait for the
  // next read, which starts after it, so they never act on older state.
  property var _next: []
  // Windows just placed, whose actual size is read back (settle).
  property var _toSettle: []

  // Drag to edges: the zone under the pointer while a window is dragged near
  // an edge, and the outline once it has rested there (DragPreview.qml).
  property var _candidate: null
  property var dragPreview: null

  // The dock's height at the bottom of the screen, as Omarchy's DockWindow.qml
  // draws it: gap + icon + inset on both sides. 0 when it hides or sits elsewhere.
  readonly property int dockHeight: String(dockConfig.visibility || "") === "always" && String(dockConfig.position || "bottom") === "bottom"
    ? Style.spacing.xs + Math.round(36 * Style.fontScale) + Style.spacing.md * 2 : 0

  function firstNumber(option, fallback) {
    if (!option) return fallback
    if (typeof option.int === "number") return option.int
    var n = parseInt(String(option.css || option.custom || ""), 10)
    return isFinite(n) ? n : fallback
  }

  Process {
    id: snapshot
    // Each part is checked to be JSON on its own (j), so one odd answer, like
    // hyprbars' option on a system without titlebars, can't spoil the rest.
    command: ["sh", "-c",
      "j() { out=$(\"$@\" 2>/dev/null | jq -c . 2>/dev/null); [ -n \"$out\" ] && printf '%s' \"$out\" || printf 'null'; }; "
      + "cfg=\"${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/shell.json\"; "
      // Chromium browsers set to use the system title bar (sb), by class.
      + "sb() { c=\"${XDG_CONFIG_HOME:-$HOME/.config}\"; out=''; for p in chrome:google-chrome google-chrome:google-chrome "
      + "chromium:chromium brave-browser:BraveSoftware/Brave-Browser brave-origin:BraveSoftware/Brave-Origin "
      + "microsoft-edge:microsoft-edge vivaldi-stable:vivaldi helium:net.imput.helium; do "
      + "grep -qs '\"custom_chrome_frame\":false' \"$c/${p#*:}/Default/Preferences\" && out=\"$out,\\\"${p%%:*}\\\"\"; "
      + "done; printf '[%s]' \"${out#,}\"; }; "
      + "printf '{\"monitors\":%s,\"clients\":%s,\"active\":%s,\"gapsIn\":%s,\"gapsOut\":%s,\"titlebar\":%s,\"dock\":%s,\"systemBar\":%s}' "
      + "\"$(j hyprctl -j monitors)\" \"$(j hyprctl -j clients)\" \"$(j hyprctl -j activewindow)\" "
      + "\"$(j hyprctl -j getoption general:gaps_in)\" \"$(j hyprctl -j getoption general:gaps_out)\" "
      + "\"$(j hyprctl -j getoption plugin:hyprbars:bar_height)\" "
      + "\"$(j jq -c '.dock // {}' \"$cfg\")\" \"$(j sb)\""]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(this.text || "{}")
          if (Array.isArray(data.monitors)) root.monitors = data.monitors
          if (Array.isArray(data.clients)) root.clients = data.clients
          root.activeAddress = Bridge.normalizeAddress(data.active && data.active.address)
          root.gapsIn = root.firstNumber(data.gapsIn, root.gapsIn)
          root.gapsOut = root.firstNumber(data.gapsOut, root.gapsOut)
          root.titlebarHeight = root.firstNumber(data.titlebar, 0)
          if (data.dock && typeof data.dock === "object") root.dockConfig = data.dock
          if (Array.isArray(data.systemBar)) root.systemBar = data.systemBar
        } catch (e) {
          console.warn("zml.snap: could not read Hyprland's state:", e)
        }
        var callbacks = root._pending
        root._pending = []
        for (var i = 0; i < callbacks.length; i++) callbacks[i]()
      }
    }
    // The next read, for what was asked while this one ran, starts once this
    // process is gone (setting running before that does nothing).
    onExited: {
      if (root._next.length === 0) return
      root._pending = root._next
      root._next = []
      snapshot.running = true
    }
  }

  // Runs `then` once Hyprland's state has been read again.
  function refresh(then) {
    if (snapshot.running) {
      root._next = root._next.concat([then])
    } else {
      root._pending = root._pending.concat([then])
      snapshot.running = true
    }
  }

  function run(lua) {
    if (lua) Quickshell.execDetached(["hyprctl", "eval", lua])
  }

  function clientFor(address) {
    var norm = Bridge.normalizeAddress(address)
    if (!norm) return null
    for (var i = 0; i < root.clients.length; i++) {
      if (Bridge.normalizeAddress(root.clients[i].address) === norm) return root.clients[i]
    }
    return null
  }

  function monitorFor(client) {
    for (var i = 0; i < root.monitors.length; i++) {
      if (root.monitors[i].id === client.monitor) return root.monitors[i]
    }
    return null
  }

  function titlebarFor(client) {
    return Zones.hasTitlebar(client, root.systemBar) ? root.titlebarHeight : 0
  }

  // Where `zoneId` puts this client, as the window's own rect (titlebar
  // excluded). Needs a fresh snapshot.
  function rectFor(client, zoneId) {
    var mon = monitorFor(client)
    if (!mon) return null
    var tb = titlebarFor(client)
    var area = Zones.usableArea(mon, root.dockHeight, root.gapsOut)
    var current = { width: client.size[0], height: client.size[1] + tb }
    var zone = Zones.zoneRect(zoneId, area, root.gapsIn * 2, current)
    return zone ? Zones.windowRect(zone, tb) : null
  }

  // Remembers the window and returns the Lua that places it ("" when it
  // can't be: gone, minimized, hidden). `before` ({at, size}) is the window
  // before a drag, which is what Return to Previous Size gives back. Needs a
  // fresh snapshot.
  function place(address, zoneId, before) {
    var client = clientFor(address)
    if (!Zones.isUsable(client)) return ""
    var rect = rectFor(client, zoneId)
    if (!rect) return ""
    var saved = {
      tiled: !client.floating,
      at: before && before.at ? before.at : client.at,
      size: before && before.size ? before.size : client.size,
      fullscreen: Number(client.fullscreen) || 0
    }
    root.memory = Memory.remember(root.memory, client.address, saved, rect, client)
    root._toSettle = root._toSettle.concat([client.address])
    settleDelay.restart()
    return Bridge.buildPlaceLua(client.address, rect)
  }

  // Shortly after placing, reads back the size each window took: an app with a
  // minimum size stays larger than its zone, and still counts as tiled.
  Timer {
    id: settleDelay
    interval: 400
    onTriggered: root.refresh(function() {
      var list = root._toSettle
      root._toSettle = []
      for (var i = 0; i < list.length; i++) {
        var client = root.clientFor(list[i])
        if (client) root.memory = Memory.settle(root.memory, client.address, client.size)
      }
    })
  }

  function tileWindow(address, zoneId, before) {
    refresh(function() { root.run(root.place(address || root.activeAddress, zoneId, before)) })
  }

  // The active window goes in the first zone, the ones used before it in the
  // next. One eval, with the active window last, so it keeps the focus.
  function arrangeFrom(address, kind) {
    refresh(function() {
      var zones = Zones.arrangeZones(kind)
      var targets = Zones.arrangeTargets(root.clients, Bridge.normalizeAddress(address || root.activeAddress), zones.length)
      var lua = []
      for (var i = targets.length - 1; i >= 0; i--) {
        var one = root.place(targets[i], zones[i])
        if (one) lua.push(one)
      }
      root.run(lua.join("; "))
    })
  }

  // Back to the size before the first tile; `at` keeps it where a drag left
  // it. Kept on screen. Needs a fresh snapshot.
  function restoreNow(address, at) {
    var client = clientFor(address)
    if (!Zones.isUsable(client)) return
    var entry = Memory.lookup(root.memory, client.address, client)
    root.memory = Memory.forget(root.memory, client.address)
    if (!entry) return
    var where = at || entry.saved.at
    var mon = monitorFor(client)
    if (!entry.saved.tiled && mon && where && entry.saved.size) {
      var area = Zones.windowRect(Zones.usableArea(mon, root.dockHeight, root.gapsOut), titlebarFor(client))
      var rect = Zones.clampRect({ x: where[0], y: where[1], width: entry.saved.size[0], height: entry.saved.size[1] }, area)
      where = [rect.x, rect.y]
    }
    run(Bridge.buildRestoreLua(client.address, entry.saved, where))
  }

  function restoreWindow(address, at) {
    refresh(function() { root.restoreNow(address || root.activeAddress, at) })
  }

  // From the last snapshot: whether Return to Previous Size has anything to do.
  function canRestore(address) {
    var client = clientFor(address)
    return !!client && !!Memory.lookup(root.memory, client.address, client)
  }

  function minimizeWindow(address) {
    refresh(function() {
      var client = root.clientFor(address || root.activeAddress)
      if (client) Quickshell.execDetached(["omarchy-hyprland-window-minimize", client.address])
    })
  }

  function closeWindow(address) {
    refresh(function() {
      var client = root.clientFor(address || root.activeAddress)
      if (client) root.run(Bridge.buildCloseLua(client.address))
    })
  }

  // What a Window menu item does, on the window it was opened for.
  function perform(action, arg, address) {
    if (action === "tile") tileWindow(address, arg)
    else if (action === "arrange") arrangeFrom(address, arg)
    else if (action === "restore") restoreWindow(address, null)
    else if (action === "minimize") minimizeWindow(address)
    else if (action === "close") closeWindow(address)
  }

  // Opens the Window menu for the focused window, under the bar at `x` on that
  // monitor (local to it), straight away from what is already known (the
  // focused window follows Hyprland's events); Return to Previous Size is
  // brought up to date once Hyprland's state has been read again.
  function openWindowMenu(x, monitorName) {
    var address = root.activeAddress
    var mon = monitorNamed(monitorName)
    if (!mon) {
      for (var i = 0; i < root.monitors.length; i++) if (root.monitors[i].focused) mon = root.monitors[i]
    }
    if (!address || !mon || !menuLoader.item) {
      if (root.monitors.length === 0) refresh(function() { root.openWindowMenu(x, monitorName) })
      return
    }
    var reserved = Array.isArray(mon.reserved) ? Number(mon.reserved[1]) || 0 : 0
    menuLoader.item.openFor(address, String(mon.name), isFinite(x) ? x : 0, reserved, root.canRestore(address))
    refresh(function() {
      var menu = menuLoader.item
      if (menu && menu.opened && menu.address === address) menu.restoreEnabled = root.canRestore(address)
    })
  }

  Loader {
    id: menuLoader
    source: Qt.resolvedUrl("WindowMenu.qml")
    onLoaded: item.service = root
  }

  function monitorNamed(name) {
    for (var i = 0; i < root.monitors.length; i++) {
      if (String(root.monitors[i].name) === name) return root.monitors[i]
    }
    return null
  }

  // The outline for a zone: the zone itself (titlebar included), local to its
  // monitor, which is where DragPreview draws it.
  function previewFor(candidate) {
    var mon = monitorNamed(candidate.monitorName)
    if (!mon) return null
    var area = Zones.usableArea(mon, root.dockHeight, root.gapsOut)
    var zone = Zones.zoneRect(candidate.zoneId, area, root.gapsIn * 2)
    if (!zone) return null
    return {
      address: candidate.address,
      monitorName: candidate.monitorName,
      zoneId: candidate.zoneId,
      x: zone.x - mon.x, y: zone.y - mon.y, width: zone.width, height: zone.height
    }
  }

  function showCandidate() {
    if (root._candidate) root.dragPreview = previewFor(root._candidate)
  }

  function clearDrag() {
    restDelay.stop()
    root._candidate = null
    root.dragPreview = null
  }

  // Like macOS, the outline waits until the pointer rests near the edge, so
  // a window moved past an edge is left alone; Alt shows it at once. Once it
  // shows, moving to another zone moves it straight away.
  Timer {
    id: restDelay
    interval: 300
    onTriggered: root.showCandidate()
  }

  function onEdge(address, monitorName, lx, ly, alt) {
    var mon = monitorNamed(monitorName)
    if (!mon) {
      refresh(function() {})
      return
    }
    var size = Zones.logicalSize(mon)
    var zoneId = Zones.classifyPointer(lx, ly, size.width, size.height)
    if (!zoneId) {
      clearDrag()
      return
    }
    var old = root._candidate
    if (old && old.address === address && old.monitorName === monitorName && old.zoneId === zoneId) {
      if (alt && !root.dragPreview) showCandidate()
      return
    }
    root._candidate = { address: address, monitorName: monitorName, zoneId: zoneId }
    if (alt || root.dragPreview) {
      restDelay.stop()
      showCandidate()
    } else {
      restDelay.restart()
    }
  }

  function onRelease(address, dragged, before) {
    var preview = root.dragPreview
    clearDrag()
    if (preview && preview.address === address) {
      tileWindow(address, preview.zoneId, before)
    } else if (dragged) {
      // A tiled window dragged out of its zone gets its old size back, where
      // it was dropped.
      refresh(function() {
        var client = root.clientFor(address)
        if (client) root.restoreNow(address, client.at)
      })
    }
  }

  function onSensor(data) {
    var parts = data.split(":")
    var address = Bridge.normalizeAddress(parts[1])
    if (!address) return
    if (parts[0] === "edge" && parts.length >= 6) {
      onEdge(address, parts[2], Number(parts[3]), Number(parts[4]), parts[5] === "1")
    } else if (parts[0] === "away") {
      clearDrag()
    } else if (parts[0] === "release") {
      var x = Number(parts[3]), y = Number(parts[4]), w = Number(parts[5]), h = Number(parts[6])
      var before = parts.length >= 5 && isFinite(x) && isFinite(y) ? { at: [x, y] } : null
      if (before && parts.length >= 7 && w > 0 && h > 0) before.size = [w, h]
      onRelease(address, parts[2] === "1", before)
    }
  }

  readonly property string sensorId: "snap_" + Date.now() + "_" + Math.floor(Math.random() * 100000)

  function installSensor() {
    run(Bridge.buildSensorLua({ edge: 18, id: root.sensorId }))
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!event) return
      var data = String(event.data || "")
      if (event.name === "activewindowv2") {
        root.activeAddress = Bridge.normalizeAddress(data)
      } else if (event.name === "closewindow") {
        root.memory = Memory.forget(root.memory, Bridge.normalizeAddress(data))
      } else if (event.name === "custom" && data.indexOf("zml_snap:") === 0) {
        root.onSensor(data.slice("zml_snap:".length))
      } else if (event.name === "configreloaded") {
        // A reload clears the Lua state, the sensor with it.
        root.installSensor()
      }
    }
  }

  Loader {
    source: Qt.resolvedUrl("DragPreview.qml")
    onLoaded: item.service = root
  }

  Component.onCompleted: {
    refresh(function() {})
    installSensor()
  }

  Component.onDestruction: {
    restDelay.stop()
    Quickshell.execDetached(["hyprctl", "eval", Bridge.buildUnsensorLua(root.sensorId)])
  }

  ShellIpc {
    target: "zml.snap"

    function tile(zone: string): void { root.tileWindow("", zone) }
    function arrange(kind: string): void { root.arrangeFrom("", kind) }
    function restore(): void { root.restoreWindow("", null) }
    function minimize(): void { root.minimizeWindow("") }
    function close(): void { root.closeWindow("") }
    function windowMenu(x: string, monitor: string): void { root.openWindowMenu(Number(x), monitor) }
  }
}
