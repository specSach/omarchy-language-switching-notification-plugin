import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "." as Local
import "LayoutModel.js" as Model
import "Config.js" as Config
import "Locks.js" as Locks
import "Timeline.js" as Timeline

Item {
  id: root
  property var shell: null
  property var devices: []
  property var keyboard: null
  property var catalog: ({table: {}, descriptions: {}})
  readonly property var table: catalog.table
  property var knownNames: []
  property int reads: 0
  property int fastHits: 0
  property int sequence: 0
  property int streak: 0
  property double lastSwitch: 0
  property string lastKey: ""
  property var lockCard: null
  property var timeline: []
  readonly property var rows: timeline.map(row => row.kind)
  readonly property string lockKind: rows.filter(kind => kind !== "layout").pop() || ""
  property var sourceDevice: null
  property string lastInput: ""
  readonly property bool caps: !!keyboard?.capsLock
  readonly property bool num: !!keyboard?.numLock
  property var lockQueue: []
  property bool settingsOpen: false
  property bool previewing: false
  property bool expanded: false
  property int demoIndex: -1
  property var overlayLayers: ({})
  property string app: ""
  property bool fullscreen: false
  property var pending: []
  property bool initialized: false
  property bool dirty: false
  property int retries: 0
  property bool showing: false
  property string output: ""
  property string warmOutput: ""
  readonly property var options: Config.resolve(store.values, "")
  readonly property var preferences: store
  readonly property var translations: strings
  readonly property var monitors: Quickshell.screens.map(s => s.name)
  readonly property string activeOutput: Hyprland.focusedMonitor?.name || monitors[0] || ""
  readonly property string target: options.monitor && monitors.includes(options.monitor) ? options.monitor : activeOutput
  readonly property var currentOptions: Config.resolve(store.values, output)
  readonly property var dock: {
    try { return JSON.parse(shellConfig.text).dock || {} } catch (_) { return {} }
  }
  readonly property var input: InputMethodState.state || ({})
  readonly property string engine: Model.inputLabel(input, table)
  // Keep the delegate list stable across group switches on one keyboard.
  readonly property string layout: keyboard?.layout || ""
  readonly property string variant: keyboard?.variant || ""
  readonly property var layoutSpec: layout ? {layout, variant} : null
  readonly property var codes: engine ? [engine] : Model.labels(layoutSpec, table)
  readonly property int index: engine ? 0 : keyboard?.active_layout_index || 0
  readonly property int selection: previewing && demoIndex >= 0 ? demoIndex : index
  readonly property var languageKeys: layoutSpec ? Model.keys(layoutSpec).map(key => table[key] || key.split(":")[0].toUpperCase()) : []
  readonly property var languageNames: engine ? [String(input.name || engine).slice(0, 40)]
    : languageKeys.map((key, i) => strings.t("lang." + key, codes[i] || ""))
  readonly property bool locked: !!shell?.sessionLocked
  readonly property string home: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/omarchy/"
  Local.Preferences { id: store; directory: root.home }
  WatchedFile { id: shellConfig; path: root.home + "shell.json" }
  Local.PluginStrings { id: strings; preference: root.options.uiLanguage }

  function reveal(card, preview, demo) {
    const kind = card?.kind || ""
    if (locked || (!kind && !codes[index])) return
    const now = Date.now()
    const key = kind || (codes.join(",") + ":" + index)
    if (!preview && !kind && key === lastKey && now - lastSwitch < 80) return
    const source = preview ? null : card?.device || keyboard
    const keep = showing && previewing === !!preview && output === target
      && (preview || Locks.same(sourceDevice, source))
    output = target
    const active = Hyprland.activeToplevel?.lastIpcObject
    const window = ToplevelManager.activeToplevel
    app = window?.appId || active?.class || active?.initialClass || ""
    fullscreen = window ? window.fullscreen : !!active?.fullscreen
    const style = preview ? currentOptions.style : Config.profile(currentOptions, app, fullscreen)
    if (style === "hide" && options.activeMonitorOnly) { dismiss(); return }
    streak = !kind && !preview && rows[rows.length - 1] === "layout" && now - lastSwitch < 520 ? streak + 1 : 1
    lastSwitch = preview ? 0 : now
    lastKey = key
    if (card) lockCard = card
    sourceDevice = source
    previewing = !!preview
    if (!kind || !keep) demoIndex = demo === undefined ? -1 : demo
    const duration = kind ? currentOptions.lockDuration : Config.timing(currentOptions, style, streak).dwell
    timeline = Timeline.update(keep ? timeline : [], card?.keys || [kind || "layout"], now, duration, currentOptions)
    if (!kind || !rows.includes("layout")) {
      expanded = !kind && (streak > 1 || demoIndex >= 0)
      collapse.stop()
      if (expanded && duration > 500) { collapse.interval = duration - 240; collapse.restart() }
    }
    root.duration = Math.max(...timeline.map(row => row.until)) - now
    showing = true
    sequence++
    schedule(now)
  }
  function schedule(now) {
    hide.interval = Math.max(1, Math.min(...timeline.map(row => row.until)) - now)
    hide.restart()
  }
  function expire() {
    const now = Date.now()
    const next = Timeline.live(timeline, now)
    // Keep the last visual snapshot intact while the window fades out.
    if (!next.length) { dismiss(); return }
    timeline = next
    schedule(now)
  }
  function dismiss() { hide.stop(); collapse.stop(); showing = false }
  function preview() { reveal(null, true) }
  function demo() {
    const current = showing && rows.includes("layout") ? selection : index
    reveal(null, true, (current + 1) % Math.max(1, codes.length))
  }
  function previewLock(kind) {
    if (kind !== "caps" && kind !== "num") return
    const previous = showing && previewing && lockKind ? lockCard : null
    const sample = Object.assign({capsLock: false, numLock: false}, previous?.device || {})
    sample[kind + "Lock"] = !sample[kind + "Lock"]
    reveal({kind, device: sample}, true)
  }
  property int duration: 900
  Timer { id: hide; onTriggered: root.expire() }
  Timer { id: collapse; onTriggered: root.expanded = false }
  onLockedChanged: {
    if (locked) { dismiss(); settingsOpen = false; clearLocks() }
    else if (initialized) refresh()
  }
  onMonitorsChanged: if (showing && !monitors.includes(output)) output = target
  onSettingsOpenChanged: if (!settingsOpen) store.flush()
  Loader {
    active: root.settingsOpen
    sourceComponent: Local.Settings { controller: root }
  }
  ShellIpc {
    target: "osd.language_nt"
    function preview(): string { root.preview(); return root.showing ? "ok" : "unavailable" }
    function demo(): void { root.demo() }
    function previewLock(kind: string): void { root.previewLock(kind) }
    function settings(): void { root.settingsOpen = !root.locked }
    function close(): void { root.settingsOpen = false; root.dismiss() }
    function refresh(): void { root.refresh() }
    function exportConfig(): void { store.exportConfig() }
    function importConfig(): void { store.importConfig() }
    function preset(name: string): string {
      if (!Config.has(Config.presets, name)) return "unknown preset"
      if (!store.apply(Object.assign({}, store.values, Config.presets[name]), false)) return "invalid configuration"
      root.preview()
      return "ok"
    }
    function status(): string {
      return JSON.stringify({ visible: root.showing, language: strings.language,
        settingsLanguage: root.options.settingsLanguage,
        caption: strings.t("layout"), labels: root.codes, selected: root.index, style: root.options.style,
        settings: root.settingsOpen, outputs: root.monitors, error: store.problem, deviceReads: root.reads,
        cacheHits: root.fastHits, caps: root.caps, num: root.num, sequence: root.sequence,
        lockKind: root.showing ? root.lockKind : "", combined: root.showing && root.rows.length > 1,
        rows: root.showing ? root.rows : [], languageName: root.languageNames[root.index] || "",
        previewing: root.showing && root.previewing })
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
      root.reads++
      query.running = true
    }
  }
  // A slow compositor at login must not consume the first real switch.
  Timer { id: retry; interval: 300; onTriggered: settle.restart() }
  Timer { id: lockRetry; onTriggered: root.refresh() }
  function clearLocks() {
    lockRetry.stop()
    lockQueue = []
  }
  function lockEvent(data) {
    const input = Locks.event(data)
    if (!input || locked) return
    if (!input.release) lastInput = input.kind
    lockRetry.stop()
    lockQueue = Locks.enqueue(lockQueue, input)
    refresh()
  }
  function accept(text) {
    if (dirty) return
    let rows
    try { rows = JSON.parse(text).keyboards } catch (_) {}
    if (!Array.isArray(rows)) {
      if (++retries <= 2) retry.restart()
      else { pending = []; clearLocks() }
      return
    }
    knownNames = rows.map(row => row.name)
    const next = Model.keyboards(rows)
    const previous = devices
    const changed = Model.change(previous, next, pending)
    pending = []
    const locks = Locks.reconcile(previous, next, lockQueue)
    lockQueue = locks.pending
    lockRetry.stop()
    if (lockQueue.length) {
      lockRetry.interval = [40, 100, 240][Math.min(...lockQueue.map(item => item.tries)) - 1]
      lockRetry.restart()
    }
    const last = locks.changes[locks.changes.length - 1]
    const selected = changed || last?.device || Model.choose(next, keyboard?.name) || null
    devices = next
    keyboard = selected
    const first = !initialized
    initialized = true
    if (first && codes.length > 1) warmOutput = target
    const opts = locks.changes.length ? Config.resolve(store.values, target) : options
    const card = locks.changes.length ? Locks.presentation(locks.changes, opts) : null
    const layoutChanged = (codes.length > 1 || engine) && ((changed && !engine) || (first && options.showOnStartup))
    // A single devices response can confirm both a layout and one or two locks.
    if (layoutChanged && lastInput !== "layout") reveal(null)
    if (card) reveal(card)
    if (layoutChanged && lastInput === "layout") reveal(null)
  }
  function layoutEvent(parts) {
    const [name, description] = parts
    const slot = devices.findIndex(k => k.name === name)
    if (slot < 0 && knownNames.includes(name)) return
    lastInput = "layout"
    const k = devices[slot]
    const next = k ? Model.eventIndex(k, description, catalog.descriptions) : -1
    if (next < 0 || query.running || dirty || retry.running) {
      pending = pending.filter(n => n !== name).slice(-31).concat([name])
      refresh()
      return
    }
    fastHits++
    if (next === k.active_layout_index) return
    const updated = Object.assign({}, k, {active_layout_index: next, active_keymap: description})
    devices[slot] = updated
    keyboard = updated
    if (!engine && codes.length > 1) reveal(null)
  }
  Component.onCompleted: { refresh(); if (options.avoidOverlaps) geometry.start() }
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "activelayout") {
        root.layoutEvent(event.parse(2))
      } else if (event.name === "custom") {
        root.lockEvent(event.data)
      } else if (event.name === "openlayer" || event.name === "closelayer") {
        if (/osk|wvkbd|squeekboard|onboard|maliit|virtual-keyboard/i.test(event.data)
            || (event.data === "omarchy-osd" && !root.showing && root.options.position === "bottom"))
          if (root.options.avoidOverlaps) geometry.restart()
      } else if (event.name === "configreloaded") {
        root.pending = []
        root.clearLocks()
        root.refresh()
      }
    }
  }
  Timer { id: geometry; interval: 70; onTriggered: layers.running = true }
  Process {
    id: layers
    command: ["hyprctl", "-j", "layers"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try { root.overlayLayers = JSON.parse(text) } catch (_) { root.overlayLayers = {} }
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
      Qt.callLater(function() { root.reveal(null) })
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
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.catalog = Model.catalog(text) }
  }

  Variants {
    model: Quickshell.screens
    delegate: Loader {
      id: host
      required property var modelData
      readonly property bool wanted: root.showing && !root.locked && (!root.options.activeMonitorOnly || root.output === modelData.name)
      // Prepare only the initial monitor in the background. Other monitors
      // pay the creation cost on first use and keep their instance afterwards.
      readonly property bool warm: !!root.warmOutput && root.warmOutput === modelData.name
      asynchronous: !wanted
      active: false
      onWarmChanged: if (warm) active = true
      onWantedChanged: if (wanted) active = true
      Component.onCompleted: if (wanted || warm) active = true
      sourceComponent: Local.LanguageOsd { controller: root; screen: host.modelData; requested: host.wanted }
    }
  }
}
