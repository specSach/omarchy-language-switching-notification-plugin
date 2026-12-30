import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import "." as Local
import "LayoutModel.js" as Model

Item {
  id: root
  property var shell: null
  property var devices: []
  property var keyboard: null
  property var table: ({})
  property var pending: []
  property bool initialized: false
  property bool dirty: false
  property int retries: 0
  property bool showing: false
  property string output: ""
  readonly property var options: Model.settings(config.text)
  readonly property var dock: {
    try { return JSON.parse(shellConfig.text).dock || {} } catch (_) { return {} }
  }
  readonly property var input: InputMethodState.state || ({})
  readonly property string engine: Model.inputLabel(input, table)
  readonly property var codes: Model.labels(keyboard, table)
  readonly property int index: keyboard?.active_layout_index || 0
  readonly property bool compact: codes.length > options.maxVisibleLayouts
  readonly property var labels: engine ? [engine] : compact ? [codes[index] || ""] : codes
  readonly property int selection: compact || engine ? 0 : index
  readonly property bool locked: !!shell?.sessionLocked
  readonly property string home: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/omarchy/"
  WatchedFile { id: config; path: root.home + "osd.language_nt.json" }
  WatchedFile { id: shellConfig; path: root.home + "shell.json" }
  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function reveal() {
    if (locked || !labels[selection]) return
    output = Hyprland.focusedMonitor?.name || Quickshell.screens[0]?.name || ""
    showing = true
    hide.restart()
  }
  Timer { id: hide; interval: root.options.displayDuration; onTriggered: root.showing = false }
  onLockedChanged: if (locked) { hide.stop(); showing = false }
  ShellIpc {
    target: "osd.language_nt"
    function preview(): string { root.reveal(); return root.showing ? "ok" : "unavailable" }
    function status(): string {
      return JSON.stringify({ visible: root.showing, language: strings.language,
        caption: strings.t("layout"), labels: root.labels, selected: root.selection })
    }
  }

  // Merge a burst of per-device events into a single snapshot. If an event
  // arrived during the read, discard that snapshot and query once more.
  function refresh() {
    retry.stop()
    retries = 0
    dirty = true
    settle.restart()
  }
  Timer {
    id: settle
    interval: 16
    onTriggered: {
      if (query.running) return
      root.dirty = false
      query.running = true
    }
  }
  // A slow compositor at login must not consume the first real switch.
  Timer { id: retry; interval: 300; onTriggered: settle.restart() }
  function accept(text) {
    if (dirty) return
    let rows
    try { rows = JSON.parse(text).keyboards } catch (_) {}
    if (!Array.isArray(rows)) {
      if (++retries <= 2) retry.restart()
      else pending = []
      return
    }
    const next = Model.keyboards(rows)
    const changed = Model.change(devices, next, pending)
    pending = []
    const selected = changed || Model.choose(next, keyboard?.name) || null
    devices = next
    if (selected?.name !== keyboard?.name || selected?.layout !== keyboard?.layout
        || selected?.variant !== keyboard?.variant || selected?.active_layout_index !== keyboard?.active_layout_index)
      keyboard = selected
    const first = !initialized
    initialized = true
    if (codes.length < 2 && !engine) showing = false
    else if ((changed && !engine) || (first && options.showOnStartup)) reveal()
  }
  Component.onCompleted: refresh()
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "activelayout") {
        const name = event.parse(2)[0]
        root.pending = root.pending.filter(n => n !== name).slice(-31).concat([name])
        root.refresh()
      } else if (event.name === "configreloaded") {
        root.pending = []
        root.refresh()
      }
    }
  }
  Connections { target: InputDevices; function onChanged() { root.refresh() } }
  property string previousMethod: ""
  readonly property string method: input.current || ""
  onMethodChanged: {
    const previous = previousMethod
    previousMethod = method
    if (initialized && previous && method && previous !== method && (input.methods || []).length > 1)
      Qt.callLater(reveal)
  }
  Process {
    id: query
    command: ["hyprctl", "-j", "devices"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.accept(text) }
    onRunningChanged: if (!running && root.dirty) settle.restart()
  }
  Timer { interval: 3000; running: query.running; onTriggered: query.running = false }
  Process {
    command: ["xkbcli", "list", "--load-exotic"]
    running: true
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.table = Model.briefs(text) }
  }

  Variants {
    model: Quickshell.screens
    delegate: Local.LanguageOsd {
      required property var modelData
      screen: modelData
      opened: root.showing && !root.locked && (!root.options.activeMonitorOnly || root.output === modelData.name)
      options: root.options
      dock: root.dock
      labels: root.labels
      selection: root.selection
      caption: strings.t("layout")
    }
  }
}
