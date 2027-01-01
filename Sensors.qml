import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Hyprland
import qs.Commons

Item {
  id: sensors
  required property var host
  property var pointer: null
  property var caret: null
  property var notices: ({})
  property bool follow: false
  property double lastSound: 0
  readonly property var options: host.options
  readonly property string helper: decodeURIComponent(Qt.resolvedUrl("helpers/position.py").toString().replace(/^file:\/\//,""))
  readonly property bool accessEnabled: !host.locked && (options.insertMode || options.placement === "caret"
    || [options.screens,options.profiles].some(m => Object.values(m).some(v => v?.placement === "caret")))
  function sample() {
    const outputs = options.activeMonitorOnly ? [host.output] : host.monitors
    const views = outputs.map(name => host.forOutput(name))
    follow = views.some(o => o.placement === "pointer" && o.followPointer)
    if (views.some(o => o.placement === "pointer" || o.avoidPointer)) {
      pointer = null
      if (!query.running) query.running = true
    }
    if (views.some(o => o.avoidNotices) && !probe.running) probe.running = true
  }
  function parse(text) {
    try { return JSON.parse(text) } catch (_) { return {} }
  }
  function point(data) { return Number.isFinite(data?.x) && Number.isFinite(data?.y) ? data : null }
  Process {
    id: query
    command: ["hyprctl","-j","cursorpos"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: sensors.pointer = sensors.point(sensors.parse(text)) }
  }
  Process {
    running: sensors.follow && sensors.host.showing && !sensors.host.locked
    command: ["python3","-I",sensors.helper,"follow"]
    stdout: SplitParser { onRead: data => sensors.pointer = sensors.point(sensors.parse(data)) }
  }
  Process {
    id: probe
    command: ["omarchy-shell","notifications","probe"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: sensors.notices = sensors.parse(text) }
  }
  Process {
    id: access
    running: sensors.accessEnabled
    command: ["python3","-I",sensors.helper,"access"]
    onRunningChanged: if (!running) sensors.caret = null
    stdout: SplitParser {
      onRead: data => {
        const info = sensors.parse(data)
        const pid = Hyprland.activeToplevel?.lastIpcObject?.pid
        if (pid && pid !== info.pid) { sensors.caret = null; return }
        sensors.caret = sensors.point(info)
        if (sensors.options.insertMode && typeof info.overwrite === "boolean")
          sensors.host.insert(info.overwrite)
      }
    }
  }
  Connections { target: Hyprland; function onActiveToplevelChanged() { sensors.caret = null } }
  function play(kind, on, test) {
    const o = options
    if ((!test && !o.soundEnabled) || !o.volume || host.locked || player.running || Date.now()-lastSound < 65) return
    const sound = o[!on && o.differentOff ? "offSound" : kind + "Sound"]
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
