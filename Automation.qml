import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "Config.js" as Config
import "Policy.js" as Policy

Item {
  id: auto
  required property var host
  readonly property var options: host.options
  readonly property var window: Hyprland.activeToplevel?.lastIpcObject
  readonly property string workspace: String(Hyprland.focusedMonitor?.activeWorkspace?.name || window?.workspace?.name || "")
  readonly property var rule: Config.rule(host.preferences.values,host.activeApp)
  readonly property string identity: Policy.key({memory:options.memory,preference:rule.preference},host.activeApp,window?.address)
  readonly property string current: host.codes[host.index] || ""
  readonly property string warning: rule.preference === "warn" && rule.preferred && rule.preferred !== current ? rule.preferred : ""
  readonly property bool dnd: !!parse(quiet.text).dnd
  readonly property bool recording: !!recorder.text.trim()
  readonly property var policy: Policy.quiet(options,recording,dnd)
  readonly property string directory: Commons.Color.stateHome+"/omarchy/osd.language_nt."
  property var memory: ({})
  property var days: ({})
  property string previousCode: ""
  property double since: 0
  property bool ready: false
  property int requested: -1
  property string requestedFocus: ""
  property bool widgetReady: false
  function parse(text) {
    try { return text && text.length <= 262144 ? JSON.parse(text) || {} : {} } catch (_) { return {} }
  }
  WatchedFile { id: quiet; path: auto.options.dndMode !== "inherit" ? Quickshell.env("HOME")+"/.local/state/omarchy/notifications/quiet.json" : "" }
  WatchedFile { id: recorder; path: auto.options.autoRecord ? Quickshell.env("XDG_RUNTIME_DIR")+"/omarchy-screenrecord-pid" : "" }
  FileView { id: remembered; path: auto.directory+"memory.json"; blockAllReads:true; atomicWrites:true; printErrors:false }
  FileView { id: counters; path: auto.directory+"statistics.json"; blockAllReads:true; atomicWrites:true; printErrors:false }
  Component.onCompleted: {
    const saved = parse(remembered.text())
    for (const id of Object.keys(saved).slice(-200))
      if (id.startsWith("a:") && typeof saved[id] === "string") memory[id] = saved[id]
    const stats = parse(counters.text())
    for (const key of Object.keys(stats).sort().slice(-31)) {
      const r = stats[key]
      if (/^\d{4}-\d\d-\d\d$/.test(key) && Array.isArray(r?.hours) && r.hours.length === 24 && r.time && r.switches
          && [r.layout,r.caps,r.num,...r.hours,...Object.values(r.time),...Object.values(r.switches)].every(x => Number.isFinite(x) && x >= 0))
        days[key] = r
    }
    ready = true
    updateClock()
    focus.restart()
  }
  Component.onDestruction: {
    if (ready && (since || saveStats.running)) { account(); counters.setText(JSON.stringify(days)) }
    if (ready && saveMemory.running) persistMemory()
  }
  function remember() {
    if (!identity || !current || host.engine || !window || host.locked || host.settingsOpen || rule.preference === "force") return
    if (memory[identity] === current) return
    memory[identity] = current
    const keys = Object.keys(memory)
    if (keys.length > 200) delete memory[keys[0]]
    if (identity.startsWith("a:")) saveMemory.restart()
  }
  Timer {
    id: saveMemory; interval: 400
    onTriggered:auto.persistMemory()
  }
  function persistMemory() {
    const data = {}
    for (const key of Object.keys(memory)) if (key.startsWith("a:")) data[key] = memory[key]
    remembered.setText(JSON.stringify(data))
  }
  function account() {
    const now = Date.now()
    if (since && previousCode && now > since) {
      const from = Math.max(since,now-90000)
      const today = new Date(now).setHours(0,0,0,0)
      if (from < today) days = Policy.count(days,from,"",previousCode,(today-from)/1000)
      days = Policy.count(days,now,"",previousCode,(now-Math.max(today,from))/1000)
      saveStats.restart()
    }
    since = 0
  }
  function updateClock() {
    if (!ready) return
    account()
    previousCode = current
    if (options.statistics && !host.locked && current) since = Date.now()
  }
  function event(kind) {
    if (!options.statistics || host.locked) return
    days = Policy.count(days,Date.now(),kind,current,0)
    saveStats.restart()
  }
  function clearStats() { since = 0; days = {}; updateClock(); counters.setText("{}") }
  Timer { id: saveStats; interval: 750; onTriggered: counters.setText(JSON.stringify(auto.days)) }
  Timer { repeat:true; running:auto.ready && auto.options.statistics && !auto.host.locked; interval:60000; onTriggered:auto.updateClock() }
  readonly property bool tracking: options.statistics && !host.locked
  onTrackingChanged: updateClock()
  onCurrentChanged: {
    updateClock()
    if (ready && host.initialized && !focus.running && (!requestedFocus || requestedFocus === window?.address)) remember()
  }
  function perform(action) {
    if (host.locked || action === "nothing") return
    if (action === "settings") { host.settingsOpen = true; return }
    if ((host.input.methods || []).length > 1) { InputMethodState.cycle(action === "previous"); return }
    const count = host.codes.length
    if (count < 2) return
    const base = requested >= 0 ? requested : host.index
    change((base + (action === "previous" ? -1 : 1) + count)%count)
  }
  function change(index) {
    if (host.locked || host.engine || index < 0 || !host.keyboard) return
    requested = index
    requestedFocus = window?.address || ""
    dispatch.restart()
  }
  Timer {
    id: dispatch; interval: 24
    onTriggered: {
      if (auto.host.locked || (auto.requestedFocus && auto.requestedFocus !== auto.window?.address)) {
        auto.requested = -1; auto.requestedFocus = ""; return
      }
      if (switcher.running) return
      const commands = Policy.commands(auto.host.devices,auto.host.keyboard,auto.requested)
      auto.requested = -1
      if (!commands.length) { auto.requestedFocus = ""; return }
      switcher.command = ["hyprctl","--batch",commands.join(";")]
      switcher.running = true
    }
  }
  Process {
    id:switcher
    onExited: {
      if (auto.requested >= 0) dispatch.restart()
      else { auto.requestedFocus = ""; sync.restart() }
    }
  }
  Timer { id:sync; interval:100; onTriggered:auto.host.refresh() }
  Timer { running:switcher.running; interval:1500; onTriggered:switcher.running = false }
  Timer {
    id:focus; interval:100
    onTriggered: {
      if (!auto.ready || !auto.host.initialized || auto.host.locked || auto.host.settingsOpen || !auto.window || auto.host.engine) return
      const target = Policy.wanted(auto.rule,auto.host.codes,auto.memory,auto.identity)
      if (target >= 0 && target !== auto.host.index) auto.change(target)
      else auto.remember()
      if (auto.warning && !auto.host.showing) auto.host.reveal(null,false,undefined,"warning")
    }
  }
  Connections {
    target: Hyprland
    function onActiveToplevelChanged() { focus.restart() }
    function onRawEvent(event) {
      if (event.name === "closewindow") delete auto.memory["w:0x"+event.data]
    }
  }
  Connections {
    target: auto.host
    function onInitializedChanged() { focus.restart() }
    function onSettingsOpenChanged() { if (!auto.host.settingsOpen) focus.restart() }
    function onLockedChanged() { if (!auto.host.locked) focus.restart() }
  }
  // Only service-only installations from 2.x need a one-time re-enable.
  Timer {
    interval: 1400; running: !!auto.host.shell
    onTriggered: {
      const groups = Object.values(auto.host.shell?.barConfig?.layout || {})
      const has = id => groups.some(group => Array.isArray(group) && group.some(e => (e?.id || e) === id))
      if (has("omarchy.keyboard-layout") && !has("osd.language_nt")) {
        auto.host.preferences.beforeMigration()
        Quickshell.execDetached(["omarchy","plugin","enable","osd.language_nt"])
      }
    }
  }
}
