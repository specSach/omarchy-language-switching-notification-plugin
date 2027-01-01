import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Hyprland
import qs.Commons
import "Anchors.js" as Anchors

Item {
  id: sensors
  required property var host
  property var pointer: null
  property var previousPointer: null
  property var window: null
  property bool moved: false
  property var caret: null
  property var previousCaret: null
  property var observed: ({})
  function observe(patch) {
    if (host.settingsOpen || host.previewing || host.locked || !host.activeApp) return
    const app = host.activeApp
    const old = observed.app === app ? observed : {app}
    if (old !== observed || Object.keys(patch).some(k => old[k] !== patch[k]))
      observed = Object.assign({},old,patch)
  }
  function track(point) {
    previousCaret = caret
    caret = point
    recent = Object.assign({},point,{time:Date.now()})
  }
  property var recent: null
  property var accessible: null
  property string caretSource: "unchecked"
  property string lastFallback: ""
  property string bridge: "unchecked"
  readonly property bool listening: access.running
  property int generation: 0
  property bool pending: false
  property bool firstFrame: false
  property bool needCaret: false
  property bool waitingAccess: false
  property bool waitingQuery: false
  property var sampledPointer: null
  property var sampledCaret: null
  property double sampledAt: 0
  property var notices: ({})
  property bool follow: false
  property double lastSound: 0
  readonly property var options: host.options
  readonly property string helper: decodeURIComponent(Qt.resolvedUrl("helpers/position.py").toString().replace(/^file:\/\//,""))
  function needsCaret(v) { return ["caret","adaptive"].includes(v?.placement) || !!v?.miniEnabled || !!v?.hideOnType }
  readonly property bool caretEnabled: needsCaret(options)
    || [options.screens,options.profiles,options.workspaces,options.languages].some(m => Object.values(m).some(needsCaret))
  readonly property bool accessEnabled: !host.locked && (options.insertMode || caretEnabled)
  readonly property bool continuous: host.liveOptions.miniEnabled && host.liveOptions.miniTyping
    && !host.liveOptions.miniHide && !host.liveOptions.hideOnType
  readonly property bool tracking: host.showing && !host.previewing && needCaret &&
    host.views.some(v => v.active && v.rows.some(row => row.kind === "layout"))
  readonly property bool watchMotion: access.running && !host.locked && !host.settingsOpen && (tracking || continuous)
  readonly property string watch: !watchMotion ? "off" : (continuous && host.liveOptions.typingTrigger === "edits"
    || tracking && host.views.some(v => v.active && host.forOutput(v.name).typingTrigger === "edits")) ? "edits" : "motion"
  readonly property string subscription: generation + ":" + watch
  onSubscriptionChanged: if (access.running) access.write("watch:" + subscription + "\n")
  Process {
    running: sensors.caretEnabled && !sensors.host.locked
    command: ["bash",sensors.helper.replace(/position\.py$/,"caret.sh"),"load"]
    onExited: code => sensors.bridge = code === 0 ? "connected" : "missing"
  }
  function placement(o) {
    if (o.placement === "adaptive" && (host.fullscreen || /^(steam_app_|gamescope)/i.test(host.app))) return "grid"
    return Anchors.resolve(o,caret,recent,pointer,sampledAt)
  }
  function sample(keep) {
    const outputs = options.activeMonitorOnly || host.exampleOutput || host.automation.policy.other ? [host.output] : host.monitors
    const views = outputs.map(name => host.forOutput(name))
    const opening = !keep || firstFrame
    generation++
    deadline.stop()
    moved = false
    window = host.automation.window
    if (views.some(o => o.placement === "window" || o.smartSide || o.placement === "adaptive"))
      host.automation.refreshWindow()
    needCaret = views.some(needsCaret)
    follow = views.some(o => o.placement === "pointer" && o.followPointer)
    const needPointer = views.some(o => o.placement === "pointer" || o.avoidPointer)
    if (views.some(o => o.avoidNotices) && !probe.running) probe.running = true
    pending = needCaret || needPointer
    firstFrame = opening && pending
    if (!pending) return
    sampledPointer = null
    sampledCaret = null
    waitingQuery = true
    waitingAccess = needCaret && access.running
    if (waitingAccess) access.write("watch:"+subscription+"\n"+generation+"\n")
    deadline.restart()
    request()
  }
  function request() {
    if (!pending || !waitingQuery || query.running || query.ticket === generation) return
    query.ticket = generation
    query.command = needCaret ? ["hyprctl","--batch","j/language-nt-caret;j/cursorpos"] : ["hyprctl","-j","cursorpos"]
    query.running = true
  }
  function finish() {
    if (!pending) return
    deadline.stop()
    sampledAt = Date.now()
    // Keep an already visible card in place if a repeat query times out.
    if (sampledPointer || firstFrame) {
      previousPointer = Date.now()-lastPointerAt < 400 ? pointer : null
      pointer = sampledPointer
      lastPointerAt = Date.now()
    }
    if (needCaret) {
      const point = sampledCaret || (!waitingAccess && accessible?.ticket === generation ? accessible : null)
      if (point) track(point)
      else caret = null
      caretSource = sampledCaret ? "Wayland" : caret ? "AT-SPI" : "unavailable"
      lastFallback = caret ? "" : waitingQuery || waitingAccess ? "timedOut"
        : bridge === "missing" && !listening ? "noSources" : "noRectangle"
      observe({source:caretSource,reason:lastFallback,placement:placement(host.currentOptions)})
    }
    pending = false
    firstFrame = false
  }
  property double lastPointerAt:0
  function cancel() {
    generation++
    deadline.stop()
    pending = false
    firstFrame = false
  }
  Timer { id: deadline; interval: 90; onTriggered: sensors.finish() }
  function parse(text) {
    try { return JSON.parse(text) } catch (_) { return {} }
  }
  Process {
    id: query
    property int ticket: -1
    onRunningChanged: if (!running) Qt.callLater(sensors.request)
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (!sensors.pending || query.ticket !== sensors.generation) return
        const parts = text.trim().split(/\n\s*\n/)
        sensors.sampledPointer = Anchors.point(sensors.parse(parts.pop()))
        sensors.waitingQuery = false
        if (sensors.needCaret) {
          sensors.bridge = parts[0]?.startsWith("{") ? "connected" : "missing"
          sensors.sampledCaret = Anchors.point(sensors.parse(parts[0]))
          if (sensors.sampledCaret) sensors.waitingAccess = false
        }
        if (!sensors.waitingAccess) sensors.finish()
      }
    }
  }
  Timer { interval: 500; running: query.running; onTriggered: query.running = false }
  Process {
    running: sensors.follow && sensors.host.showing && !sensors.firstFrame && !!sensors.pointer && !sensors.host.locked
    command: ["python3","-I",sensors.helper,"follow"]
    stdout: SplitParser {
      onRead: data => {
        const p = Anchors.point(sensors.parse(data))
        if (p && !sensors.pending) { sensors.previousPointer = sensors.pointer; sensors.pointer = p }
      }
    }
  }
  Process {
    id: probe
    command: ["omarchy-shell","notifications","probe"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: sensors.notices = sensors.parse(text) }
  }
  Process {
    id: access
    running: sensors.accessEnabled
    stdinEnabled: true
    command: ["python3","-I",sensors.helper,"access"]
    onRunningChanged: if (!running) sensors.accessible = null
    stdout: SplitParser {
      onRead: data => {
        const info = sensors.parse(data)
        if (info.generation !== sensors.generation || (info.ticket && info.ticket !== sensors.generation)) return
        const win = sensors.host.automation.window
        if (info.privateField || info.lost) {
          if (info.pid && info.pid === win?.pid && !sensors.host.previewing) sensors.forget()
          return
        }
        if (info.moved || info.edited) {
          if (sensors.watchMotion && info.pid && info.pid === win?.pid) {
            if (info.moved && sensors.caretSource === "AT-SPI" && sensors.host.showing && !sensors.pending) {
              const next = Anchors.fromAccess(info,win)
              if (next) sensors.track(next)
            }
            sensors.activity(info.edited)
          }
          return
        }
        if (info.ticket && info.editable && info.pid === win?.pid) sensors.observe({editable:true})
        if (info.ticket && sensors.pending && sensors.waitingAccess) {
          const point = Anchors.fromAccess(info,win)
          sensors.accessible = point ? Object.assign({},point,{ticket:info.ticket}) : null
          sensors.waitingAccess = false
          if (!sensors.waitingQuery) sensors.finish()
        }
        if (win?.pid === info.pid && sensors.options.insertMode && typeof info.overwrite === "boolean")
          sensors.host.insert(info.overwrite)
      }
    }
  }
  function activity(edited) {
    if (host.locked || host.settingsOpen || host.previewing && host.showing) return
    observe(edited ? {edited:true} : {motion:true})
    if (edited || host.currentOptions.typingTrigger !== "edits") moved = true
    host.typing(!!edited)
  }
  // Only watch geometry while a transient card is on screen. No key events.
  Loader {
    active: sensors.tracking && !sensors.pending && !!sensors.caret && !sensors.host.settingsOpen
      && sensors.caretSource === "Wayland" && !sensors.host.locked
    sourceComponent: Process {
      running:true
      command: ["python3","-I",sensors.helper,"movement",String(sensors.generation)]
      stdout: SplitParser {
        onRead: data => {
          const info = sensors.parse(data)
          if (info.generation !== sensors.generation || sensors.pending || !sensors.tracking) return
          if (info.lost) { sensors.forget(); return }
          const p = Anchors.point(info)
          if (!p || !sensors.caret) return
          if (sensors.caret.x === p.x && sensors.caret.y === p.y) return
          sensors.track(p)
          sensors.activity()
        }
      }
    }
  }
  function forget() {
    if (!host.previewing && (pending || host.showing && (needCaret || follow))) host.dismiss()
    accessible = null
    recent = null
    caret = null
    previousCaret = null
  }
  Connections {
    target: sensors.host
    function onLockedChanged() { if (sensors.host.locked) { sensors.observed = {}; sensors.forget() } }
  }
  Connections { target: Hyprland; function onActiveToplevelChanged() { sensors.forget() } }
  Connections {
    target:sensors.host.automation
    function onWindowChanged() {
      if (sensors.host.showing && sensors.window?.address === sensors.host.automation.window?.address)
        sensors.window = sensors.host.automation.window
    }
  }
  onAccessEnabledChanged: if (!accessEnabled) forget()
  function play(kind, on, test) {
    const o = test ? options : host.currentOptions
    if ((!test && !o.soundEnabled) || !o.volume || host.locked || player.running || Date.now()-lastSound < 65) return
    const sound = !test && kind === "layout" && o.languageSound !== "inherit" ? o.languageSound
      : o[!on && o.differentOff ? "offSound" : kind + "Sound"]
    if (!sound || sound === "silent") return
    const path = sound === "custom" ? host.home + "osd.language_nt.sounds/" + o.customSound
      : decodeURIComponent(Qt.resolvedUrl("sounds/" + sound + ".wav").toString().replace(/^file:\/\//,""))
    lastSound = Date.now()
    player.command = ["pw-play", "--latency", "24ms", "--volume", String(o.volume/100), "--sample-count", "48000", path]
    player.running = true
  }
  Process { id: player }
  Timer { interval: 1800; running: player.running; onTriggered: player.running = false }
  function scroll() { if (options.scrollLock && !host.locked) debounce.restart() }
  Timer { id: debounce; interval: 50; onTriggered: scrollRead.running = true }
  Process {
    id: scrollRead
    command: ["python3","-I",sensors.helper,"scroll"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: if (text.trim()) sensors.host.extra("Scroll Lock", sensors.host.translations.t(text.trim() === "True" ? "on" : "off"))
    }
  }
  // Subscribe only to supported peripherals; no per-device polling.
  Variants {
    model: sensors.options.keyboardBattery || sensors.options.mouseBattery ? UPower.devices.values : []
    delegate: Item {
      id: peripheral
      required property var modelData
      readonly property bool keyboard: modelData.type === UPowerDeviceType.Keyboard
      readonly property bool wanted: keyboard ? sensors.options.keyboardBattery :
        modelData.type === UPowerDeviceType.Mouse && sensors.options.mouseBattery
      readonly property int percent: Math.round(modelData.percentage * 100)
      readonly property bool low: wanted && modelData.isPresent && percent > 0 && percent <= sensors.options.batteryThreshold
      function notify() {
        if (low) sensors.host.extra(sensors.host.translations.t(keyboard ? "panel.keyboardBattery" : "panel.mouseBattery"), percent + "%")
      }
      onLowChanged: if (low) warning.restart()
      Component.onCompleted: if (low) warning.restart()
      Timer { id: warning; interval: 650; onTriggered: peripheral.notify() }
    }
  }
}
