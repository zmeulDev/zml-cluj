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

  property var memory: Memory.empty()
  property var _pending: []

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
    command: ["sh", "-c",
      "cfg=\"${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/shell.json\"; "
      + "printf '{\"monitors\":%s,\"clients\":%s,\"active\":%s,\"gapsIn\":%s,\"gapsOut\":%s,\"titlebar\":%s,\"dock\":%s}' "
      + "\"$(hyprctl -j monitors || echo '[]')\" \"$(hyprctl -j clients || echo '[]')\" \"$(hyprctl -j activewindow || echo '{}')\" "
      + "\"$(hyprctl -j getoption general:gaps_in || echo '{}')\" \"$(hyprctl -j getoption general:gaps_out || echo '{}')\" "
      + "\"$(hyprctl -j getoption plugin:hyprbars:bar_height 2>/dev/null || echo '{}')\" "
      + "\"$(jq -c '.dock // {}' \"$cfg\" 2>/dev/null || echo '{}')\""]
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
        } catch (e) {
          console.warn("zml.snap: could not read Hyprland's state:", e)
        }
        var callbacks = root._pending
        root._pending = []
        for (var i = 0; i < callbacks.length; i++) callbacks[i]()
      }
    }
  }

  // Runs `then` once Hyprland's state has been read again.
  function refresh(then) {
    root._pending = root._pending.concat([then])
    if (!snapshot.running) snapshot.running = true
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
    return Zones.hasTitlebar(client) ? root.titlebarHeight : 0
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
  // can't be). Needs a fresh snapshot.
  function place(address, zoneId) {
    var client = clientFor(address)
    if (!client) return ""
    var rect = rectFor(client, zoneId)
    if (!rect) return ""
    var saved = { tiled: !client.floating, at: client.at, size: client.size }
    root.memory = Memory.remember(root.memory, client.address, saved, rect)
    return Bridge.buildPlaceLua(client.address, rect)
  }

  function tileWindow(address, zoneId) {
    refresh(function() { root.run(root.place(address || root.activeAddress, zoneId)) })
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

  // Back to the size before the first tile; `at` keeps it where a drag left it.
  // Needs a fresh snapshot.
  function restoreNow(address, at) {
    var client = clientFor(address)
    if (!client) return
    var entry = Memory.lookup(root.memory, client.address, client)
    root.memory = Memory.forget(root.memory, client.address)
    if (entry) run(Bridge.buildRestoreLua(client.address, entry.saved, at))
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

  function openWindowMenu(x, monitorName) {
    // Task 5.
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!event) return
      if (event.name === "closewindow") {
        root.memory = Memory.forget(root.memory, Bridge.normalizeAddress(event.data))
      }
    }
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
