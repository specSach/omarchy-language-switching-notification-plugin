import QtQuick
import qs.Commons
import ".." as Plugin
import "../Config.js" as Config

Rectangle {
  id: stage
  required property var panel
  property string kind: "layout"
  property int sample: 0
  property int sequence: 0
  property bool caps: false
  property bool num: true
  property bool mixed: false
  readonly property var opts: panel.opts
  readonly property bool tuning: panel.section === "tuning"
  readonly property int factor: tuning && panel.slow ? 3 : 1
  readonly property bool motion: opts.animationsEnabled && !Style.reduceMotion
  function replay() {
    if (!motion) { play("layout"); return }
    demo.restart()
  }
  property real phase: 1
  property bool exiting: false
  readonly property string effect: exiting ? opts.exitEffect : opts.enterEffect
  readonly property bool automatic: effect === "auto" && opts.motion !== "fade"
  readonly property real distance: automatic || effect === "slide" ? (1-phase)*Style.space(opts.travel) : 0
  onTuningChanged: { demo.stop(); phase = 1 }
  SequentialAnimation {
    id: demo
    ScriptAction { script: { stage.exiting = false; stage.phase = 0 } }
    NumberAnimation {
      target: stage; property: "phase"; to: 1
      duration: Style.duration(stage.opts.animationIn*stage.factor)
      easing.type: Easing.Bezier; easing.bezierCurve: Config.curve(stage.opts)
    }
    PauseAnimation { duration: Style.duration(130) }
    ScriptAction { script: stage.play("layout") }
    PauseAnimation { duration: Style.duration(stage.opts.animationSwitch*stage.factor + 240) }
    ScriptAction { script: stage.exiting = true }
    NumberAnimation {
      target: stage; property: "phase"; to: 0
      duration: Style.duration(stage.opts.animationOut*stage.factor)
      easing.type: Easing.Bezier; easing.bezierCurve: Config.curve(stage.opts)
    }
    PauseAnimation { duration: Style.duration(200) }
    ScriptAction { script: stage.exiting = false }
    NumberAnimation { target: stage; property: "phase"; to: 1; duration: Style.duration(140); easing.type: Easing.OutCubic }
  }
  readonly property bool both: opts.combineLocks && opts.capsLock && opts.numLock
  function reset(forceLayout) {
    mixed = false
    recent.stop()
    kind = panel.tab === 3 && !forceLayout && !panel.section ? (opts.numLock ? "num" : "caps") : "layout"
  }
  function play(next, external) {
    mixed = recent.running && (mixed || (kind === "layout") !== (next === "layout"))
    kind = next
    if (kind === "layout") {
      sample++
      if (external) panel.controller.demo()
    } else {
      if (kind === "caps") caps = !caps
      else num = !num
      if (external) {
        panel.controller.previewLock(kind)
        const device = panel.controller.lockCard?.device
        if (device) { caps = device.capsLock; num = device.numLock }
      }
    }
    sequence++
    recent.restart()
  }
  Timer { id: recent; interval: stage.kind === "layout" ? stage.opts.displayDuration : stage.opts.lockDuration; onTriggered: stage.mixed = false }
  radius: Style.cornerRadius
  color: Util.mix(panel.color, panel.accent, 0.09)
  clip: true
  Item {
    width: parent.width
    height: buttons.y
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: stage.play(stage.kind) }
    Plugin.LayoutIndicator {
      id: sampleCard
      anchors.centerIn: parent
      opacity: stage.phase*remainingOpacity
      anchors.horizontalCenterOffset: stage.distance * (options.direction === "left" ? -1 : options.direction === "right" ? 1 : 0)
      anchors.verticalCenterOffset: stage.distance * (options.direction === "up" || options.direction === "auto" && options.position.startsWith("top") ? -1 : options.direction === "down" || options.direction === "auto" ? 1 : 0)
      scale: Math.min(1, (parent.width - stage.panel.pad) / Math.max(1,width), (parent.height - Style.space(10)) / Math.max(1,height))
        * (1-(stage.automatic || stage.effect === "zoom" ? options.zoom*(1-stage.phase)/100 : 0))
      options: stage.factor === 1 ? stage.opts : Object.assign({},stage.opts,{animationSwitch:stage.opts.animationSwitch*stage.factor})
      mode: stage.panel.tentativeStyle || options.style
      translations: stage.panel.controller.translations
      rows: {
        if (stage.panel.tentativeStyle) return ["layout"]
        const key = stage.kind === "layout" ? stage.lastLock : stage.kind
        const locks = stage.both ? [key === "caps" ? "num" : "caps", key] : [key]
        if (stage.mixed && options.combineLayout)
          return stage.kind === "layout" ? locks.concat("layout") : ["layout"].concat(locks)
        return stage.kind === "layout" ? ["layout"] : locks
      }
      caps: stage.caps
      num: stage.num
      labels: stage.panel.labels
      selection: stage.panel.scope === "languages" ? Math.max(0,labels.indexOf(stage.panel.subject))
        : stage.panel.section === "layouts" ? Math.max(0,labels.indexOf(stage.panel.layoutCode)) : stage.sample % labels.length
      expanded: recent.running || !!stage.panel.tentativeStyle
      sequence: stage.sequence
      dwell: recent.interval
    }
  }
  property string lastLock: "num"
  onKindChanged: if (kind !== "layout") lastLock = kind
  Row {
    id: buttons
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Style.space(5)
    spacing: Style.space(3)
    Repeater {
      model: ["layout", "caps", "num"]
      Action {
        required property string modelData
        required property int index
        height: Style.space(28)
        width: Math.min(implicitWidth, (stage.width - Style.space(12)) / 3)
        textSize: Style.font.bodySmall
        icon: ["󰌌", "󰌎", "󰎠"][index]
        text: stage.width < Style.space(345) ? "" : index ? (index === 1 ? "Caps" : "Num") : stage.panel.t("layout")
        tip: stage.panel.t("panel.test").arg(stage.panel.t(index ? modelData + "Lock" : "layout"))
        selected: stage.kind === modelData
        onClicked: stage.play(modelData)
      }
    }
  }
}
