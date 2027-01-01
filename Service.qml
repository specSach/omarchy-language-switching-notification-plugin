import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "." as Local
import "LayoutModel.js" as Model
import "Config.js" as Config
import "Locks.js" as Locks
import "Timeline.js" as Timeline
import "Releases.js" as Releases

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
  property var views: []
  function viewFor(name) { return views.find(v => v.name === name) }
  readonly property var primary: views.find(v => v.active && v.name === output) || views.find(v => v.active)
  readonly property var rows: primary?.rows.map(row => row.kind) || []
  readonly property string lockKind: rows.filter(kind => kind !== "layout").pop() || ""
  property var sourceDevice: null
  property string lastInput: ""
  readonly property bool caps: !!keyboard?.capsLock
  readonly property bool num: !!keyboard?.numLock
  property var lockQueue: []
  property bool settingsOpen: false
  property bool previewing: false
  property string exampleOutput: ""
  property string exampleApp: ""
  property string exampleWorkspace: ""
  property string exampleCode: ""
  property string initialSection: ""
  property bool typingPreview: false
  property var previewPatch: null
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
  readonly property string theme: themeName.text.trim()
  readonly property var options: Config.resolve(store.values, "", "", theme)
  readonly property var preferences: store
  readonly property var translations: strings
  readonly property var monitors: Quickshell.screens.map(s => s.name)
  readonly property string activeOutput: Hyprland.focusedMonitor?.name || monitors[0] || ""
  readonly property string target: exampleOutput && monitors.includes(exampleOutput) ? exampleOutput
    : options.monitor && monitors.includes(options.monitor) ? options.monitor : activeOutput
  readonly property var currentOptions: forOutput(output)
  readonly property var sensors: sources
  readonly property var activeApp: ToplevelManager.activeToplevel?.appId || rules.window?.class || ""
  readonly property var applications: settingsOpen ? [...new Set(ToplevelManager.toplevels.values.map(w => w.appId)
    .filter(id => id && /^[\w. :+-]{1,100}$/.test(id) && !(id in Object.prototype)).map(id => id.toLowerCase()))].sort() : []
  readonly property var automation: rules
  readonly property var liveOptions: Config.resolve(store.values,activeOutput,activeApp,theme,rules.workspace,codes[index])
  function forOutput(name) {
    const o = Config.resolve(store.values,name,previewing ? exampleApp : app,theme,
      exampleWorkspace || rules.workspace,exampleCode || codes[selection])
    if (previewing && previewPatch) return Object.assign(o,previewPatch)
    if (!previewing && rules.policy.other) o.placement = "grid"
    return o
  }
  function modeFor(o) {
    if (previewing) return o.style
    const base = Config.profile(o,app,fullscreen,codes[index])
    return base === "hide" ? base : rules.policy.style || base
  }
  function tryOptions(patch) { previewPatch = patch; reveal(null,true,undefined,"sample") }
  function typing(edited) {
    if (locked || settingsOpen || previewing && showing) return
    if (showing) {
      if (typingPreview) return
      const now = Date.now()
      const next = views.map(v => Timeline.typing(v,forOutput(v.name),edited,
        !!sources.caret && v.name === activeOutput && !rules.policy.other,now))
      if (next.some((v,i) => v !== views[i])) {
        views = next
        if (primary) schedule(now)
        else dismiss()
      }
      return
    }
    if (liveOptions.miniEnabled && liveOptions.miniTyping && !liveOptions.miniHide && !liveOptions.hideOnType
        && (edited || liveOptions.typingTrigger !== "edits") && !rules.policy.other && rules.policy.style !== "hide")
      reveal(null,false,undefined,"typing")
  }
  function sound(kind, on) { sources.play(kind,on,true) }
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
  WatchedFile { id: themeName; path: Commons.Color.stateHome + "/omarchy/current/theme.name" }
  Local.Sensors { id: sources; host: root }
  Local.Automation { id: rules; host: root }
  Local.Selection { id: conversion; host: root }
  readonly property var converter: conversion
  Local.Updates { id: updater; host: root }
  readonly property var updates: updater
  property string message: ""
  function extra(title, detail) {
    if (locked || settingsOpen || rules.policy.other || rules.policy.essentials || rules.policy.style === "hide"
        || Config.profile(liveOptions,activeApp,!!ToplevelManager.activeToplevel?.fullscreen) === "hide") return
    message = title + "   " + detail
    clearMessage.restart()
  }
  function insert(overwrite) {
    if (options.insertMode) extra("Insert",strings.t(overwrite ? "panel.overwrite" : "panel.insert"))
  }
  Timer { id: clearMessage; interval: 1900; onTriggered: root.message = "" }
  Loader {
    active: root.caps && root.liveOptions.persistentCaps && !root.locked && !root.settingsOpen && !root.showing
      && !rules.policy.essentials && !rules.policy.other && rules.policy.style !== "hide"
      && Config.profile(root.liveOptions,root.activeApp,!!ToplevelManager.activeToplevel?.fullscreen) !== "hide"
    sourceComponent: PanelWindow {
      screen: Quickshell.screens.find(s => s.name === root.activeOutput) || Quickshell.screens[0]
      anchors.top: true; anchors.right: true
      margins.top: Style.space(10); margins.right: Style.space(12)
      implicitWidth: Style.space(28); implicitHeight: implicitWidth
      color: "transparent"; exclusiveZone: 0
      mask: Region {}
      WlrLayershell.namespace: "language-nt-caps"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      WlrLayershell.layer: WlrLayer.Overlay
      Rectangle {
        anchors.fill: parent; radius: Style.cornerRadius; color: Commons.Color.popups.background
        Text {
          anchors.centerIn: parent; font.pixelSize: Style.space(17); text: "⇪"
          textFormat: Text.PlainText; color: Commons.Color.warning
        }
      }
    }
  }
  Loader {
    active: !!root.message && !root.locked
    sourceComponent: PanelWindow {
      screen: Quickshell.screens.find(s => s.name === root.target) || Quickshell.screens[0]
      anchors.bottom: true
      margins.bottom: Style.space(84)
      exclusionMode: ExclusionMode.Normal
      exclusiveZone: 0
      mask: Region {}
      color: "transparent"
      WlrLayershell.namespace: "omarchy-osd"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      implicitWidth: Math.ceil(label.implicitWidth) + Style.space(36)
      implicitHeight: Style.space(46)
      Rectangle {
        anchors.fill: parent
        radius: Style.cornerRadius
        color: Commons.Color.popups.background
        border.color: Commons.Color.accent
        NumberAnimation on opacity { from: 0; to: 1; duration: Style.duration(145); easing.type: Easing.OutCubic }
        Text {
          id: label
          anchors.centerIn: parent
          textFormat: Text.PlainText
          text: root.message
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
        }
      }
    }
  }
  WatchedFile { id: shellConfig; path: root.home + "shell.json" }
  Local.PluginStrings { id: strings; preference: root.options.uiLanguage }

  function scopedPreview(scope, subject) { reveal(null,true,undefined,scope,subject) }
  function reveal(card, preview, demo, scope, subject) {
    const kind = card?.kind || ""
    if (locked || (!kind && !codes[index])) return
    exampleOutput = scope === "screens" ? subject : ""
    exampleApp = scope === "profiles" ? subject : ""
    exampleWorkspace = scope === "workspaces" ? subject : ""
    exampleCode = scope === "languages" ? subject : ""
    if (scope !== "sample") previewPatch = null
    const typing = scope === "typing"
    const now = Date.now()
    const key = kind || (codes.join(",") + ":" + index)
    if (!typing && !preview && !kind && key === lastKey && now - lastSwitch < 80) return
    if (!preview && !typing && scope !== "warning") {
      if (!kind && scope !== "startup") rules.event("layout")
      if (rules.policy.style === "hide" || (kind && rules.policy.essentials)) return
    }
    const source = preview ? null : card?.device || keyboard
    const keep = showing && previewing === !!preview && output === target && (preview || app === activeApp)
      && (preview || Locks.same(sourceDevice, source))
    typingPreview = typing
    output = !preview && rules.policy.other ? monitors.find(n => n !== activeOutput) || "" : target
    if (!output) { dismiss(); return }
    const active = rules.window
    const window = ToplevelManager.activeToplevel
    app = activeApp || active?.initialClass || ""
    fullscreen = window ? window.fullscreen : !!active?.fullscreen
    previewing = !!preview
    if (!kind || !keep) demoIndex = exampleCode ? Math.max(0,codes.indexOf(exampleCode)) : demo === undefined ? -1 : demo
    streak = !kind && !preview && keep && rows[rows.length - 1] === "layout" && now - lastSwitch < 520 ? streak + 1 : 1
    const outputs = options.activeMonitorOnly || exampleOutput || rules.policy.other ? [output] : monitors
    const next = []
    let accepted = false
    for (const name of outputs) {
      const opts = name === output ? currentOptions : forOutput(name)
      const style = modeFor(opts)
      if (style === "hide") continue
      const keys = (card?.keys || [kind || "layout"]).filter(k => preview || k === "layout" || opts[k+"Lock"])
      if (keys.length) accepted = true
      const duration = kind ? opts.lockDuration : Config.timing(opts,style,streak).dwell
      const view = Timeline.view(keep ? viewFor(name) : null,name,keys,now,duration,opts,streak > 1 || demo >= 0)
      if (view) next.push(view)
    }
    if (!accepted) { if (!next.length) dismiss(); return }
    if (!typing) { lastSwitch = preview ? 0 : now; lastKey = key }
    if (card) lockCard = card
    sourceDevice = source
    if (!preview && !typing && scope !== "warning" && !rules.policy.mute) sources.play(kind || "layout", !kind || !!card.device[kind+"Lock"], false)
    sources.sample(keep)
    views = next
    showing = true
    sequence++
    schedule(now)
  }
  function schedule(now) {
    hide.interval = Math.max(1, Timeline.deadline(views) - now)
    hide.restart()
  }
  function expire() {
    const now = Date.now()
    views = Timeline.advance(views,now)
    if (!primary) { dismiss(); return }
    schedule(now)
  }
  function dismiss() { hide.stop(); showing = false; sources.cancel() }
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
  Timer { id: hide; onTriggered: root.expire() }
  onLockedChanged: {
    if (locked) { conversion.clear(); initialSection = ""; dismiss(); message = ""; settingsOpen = false; clearLocks() }
    else if (initialized) refresh()
  }
  onMonitorsChanged: if (showing && !monitors.includes(output)) dismiss()
  onSettingsOpenChanged: if (!settingsOpen) { conversion.clear(); initialSection = ""; store.end(); store.flush() } else Qt.callLater(updater.opened)
  Loader {
    active: root.settingsOpen
    sourceComponent: Local.Settings { controller: root }
  }
  ShellIpc {
    target: "osd.language_nt"
    function preview(): string { root.preview(); return root.showing ? "ok" : "unavailable" }
    function demo(): void { root.demo() }
    function previewLock(kind: string): void { root.previewLock(kind) }
    function insertMode(overwrite: bool): void { root.insert(overwrite) }
    function scrollLock(): void { sources.scroll() }
    function settings(): void { root.settingsOpen = !root.locked }
    function convert(): string {
      if (root.locked || !root.options.convertEnabled || root.settingsOpen) return "unavailable"
      root.initialSection = "convert"
      conversion.start(true)
      return "ok"
    }
    function close(): void { root.settingsOpen = false; root.dismiss() }
    function refresh(): void { root.refresh() }
    function exportConfig(): void { store.exportConfig() }
    function importConfig(): void { store.importConfig() }
    function preset(name: string): string {
      const data = Config.presetData(root.options, name)
      if (!data) return "unknown preset"
      const bound = root.options.themes[root.theme]
      const patch = bound ? {themes:Object.assign({},root.options.themes,{[root.theme]:Object.assign({},bound,data)})} : data
      if (!store.apply(Object.assign({}, store.values, patch), false)) return "invalid configuration"
      root.preview()
      return "ok"
    }
    function status(): string {
      return JSON.stringify({ visible: root.showing && root.views.some(v => v.active &&
          (!sources.firstFrame || !["pointer","caret","adaptive"].includes(root.forOutput(v.name).placement) && !root.forOutput(v.name).miniEnabled) &&
          sources.placement(root.forOutput(v.name)) !== "hide"), language: strings.language, version:Releases.current,
        updateAvailable:updater.available, latest:updater.latest, updateError:updater.problem,
        bar:rules.widgetReady, recording:rules.recording,dnd:rules.dnd, mini:root.liveOptions.miniEnabled,
        caretSource:sources.caretSource, fallbackReason:sources.lastFallback, bridge:sources.bridge, access:sources.listening,
        hideOnType:root.liveOptions.hideOnType,typingEffect:root.liveOptions.typingEffect,typingTrigger:root.liveOptions.typingTrigger,
        effectivePlacement:sources.placement(root.currentOptions),
        placement: root.currentOptions.placement, caretAvailable: !!sources.caret, theme: root.theme,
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
    if (initialized && options.keyboardConnected && next.some(k => !previous.some(p => Locks.same(p,k))))
      extra("󰌌", strings.t("panel.keyboardConnected"))
    if (initialized && options.keyboardDisconnected && previous.some(p => !next.some(k => Locks.same(p,k))))
      extra("󰌌", strings.t("panel.keyboardDisconnected"))
    const changed = Model.change(previous, next, pending)
    pending = []
    const locks = Locks.reconcile(previous, next, lockQueue)
    for (const change of locks.changes) rules.event(change.kind)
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
    const opts = !options.activeMonitorOnly ? {capsLock:true,numLock:true} : liveOptions
    const card = locks.changes.length ? Locks.presentation(locks.changes, opts) : null
    const layoutChanged = (codes.length > 1 || engine) && ((changed && !engine) || (first && options.showOnStartup))
    // A single devices response can confirm both a layout and one or two locks.
    if (layoutChanged && lastInput !== "layout") reveal(null,false,undefined,first ? "startup" : "")
    if (card) reveal(card)
    if (layoutChanged && lastInput === "layout") reveal(null,false,undefined,first ? "startup" : "")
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
        if (event.data === "osd.language_nt:scroll") sources.scroll()
        else root.lockEvent(event.data)
      } else if (event.name === "openlayer" || event.name === "closelayer") {
        if (/osk|wvkbd|squeekboard|onboard|maliit|virtual-keyboard/i.test(event.data)
            || (event.data === "omarchy-osd" && (!root.showing || root.currentOptions.placement !== "grid")))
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
      readonly property bool wanted: root.showing && !root.locked && !!root.viewFor(modelData.name)?.active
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
