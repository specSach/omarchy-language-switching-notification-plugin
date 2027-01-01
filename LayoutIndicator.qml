import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Local
import "Config.js" as Config

BorderSurface {
  id: surface
  required property var options
  required property var translations
  property var labels: []
  property int selection: 0
  property var languageNames: labels.map(code => translations.t("lang." + code, code))
  property string mode: options.style
  property var rows: ["layout"]
  property bool caps: false
  property bool num: false
  property bool expanded: false
  property bool animate: true
  property int streak: 1
  property int sequence: 0
  property int dwell: 900
  readonly property string latest: rows[rows.length - 1] || ""
  readonly property bool hasLayout: rows.includes("layout")
  readonly property bool hasKeys: rows.includes("caps") || rows.includes("num")
  readonly property bool moving: animate && options.animationsEnabled && !Style.reduceMotion
  readonly property int speed: moving ? Style.duration(Config.timing(options, mode, streak).switchMs) : 0
  readonly property int body: Math.round(Style.font.body * options.size * options.textSize / 10000)
  function unit(n) { return Style.space(n * options.size / 100) }
  readonly property int rounding: options.followSystemCorners ? Style.cornerRadius : unit(options.cornerSize)
  readonly property int keyHeight: Math.max(unit(32), body + unit(14))
  readonly property int gap: unit(6)
  readonly property int pillWidth: Math.ceil(Math.max(unit(56), keyMetrics.advanceWidth(translations.t("on")) + unit(20),
    keyMetrics.advanceWidth(translations.t("off")) + unit(20)))
  readonly property int keyWidth: keyHeight + Math.ceil(keyMetrics.advanceWidth("Caps Lock")) + unit(30) + pillWidth
  readonly property int targetPad: unit((hasKeys ? 10 : ["micro","dot","split"].includes(mode) ? 4 : 9) * options.paddingSize/100)
  property real pad: targetPad
  readonly property var colors: tones
  FontMetrics { id: keyMetrics; font.family: Style.font.family; font.pixelSize: surface.body; font.bold: true }
  Local.ThemePalette {
    id: tones
    options: surface.options
    animate: surface.moving
    material: surface.options.material
    custom: {
      if (!surface.hasLayout) return ""
      const code = surface.labels[surface.selection]
      if (Config.has(surface.options.colors,code)) return surface.options.colors[code]
      if (surface.mode !== "dot" && surface.mode !== "status") return ""
      return ["",Commons.Color.warning,Commons.Color.urgent,Commons.Color.foreground][surface.selection] || ""
    }
  }
  color: tones.paper
  radius: Math.min(rounding, height / 2)
  borderSpec: options.customLook ? Border.flat(tones.outline, Style.space(options.outlineWidth))
    : Border.surfaceSpec("popups", "border", tones.outline, Math.max(1, Style.space(1)))
  LayoutMirroring.enabled: false
  LayoutMirroring.childrenInherit: true

  // The frame follows the target width, not intermediate frames of the pill.
  // A new event retargets the running Behaviors without queuing transitions.
  property real frameWidth: Math.max(hasLayout ? layoutRow.targetWidth : 0, hasKeys ? keyWidth : 0) + 2 * targetPad
  component Resize: NumberAnimation {
    duration: surface.options.smoothResize ? surface.speed : 0
    easing.type: Easing.Bezier
    easing.bezierCurve: Config.curve(surface.options)
  }
  Behavior on frameWidth { Resize {} }
  Behavior on pad { Resize {} }
  implicitWidth: Math.ceil(frameWidth + borderLeft + borderRight)
  implicitHeight: Math.ceil(borderTop + borderBottom + 2 * pad + languageSlot.extent + capsSlot.extent + numSlot.extent - gap)
  readonly property real innerWidth: Math.max(1, width - borderLeft - borderRight - 2 * pad)
  component Slot: Item {
    id: slot
    required property string kind
    required property real naturalHeight
    readonly property bool wanted: surface.rows.includes(kind)
    property real amount: wanted ? 1 : 0
    readonly property real extent: amount * (naturalHeight + surface.gap)
    Behavior on amount {
      NumberAnimation {
        duration: surface.options.rowMotion ? Math.min(surface.speed, Style.duration(slot.wanted ? 180 : 150)) : 0
        easing.type: Easing.OutCubic
      }
    }
    width: surface.innerWidth
    height: naturalHeight
    x: surface.borderLeft + surface.pad
    visible: amount > 0
    property real emphasis: surface.latest === kind ? 1 : 0.79
    Behavior on emphasis { NumberAnimation { duration: Math.min(surface.speed, Style.duration(130)); easing.type: Easing.OutCubic } }
    opacity: emphasis * Math.max(0, (amount - 0.63) / 0.37)
  }
  Slot {
    id: languageSlot
    kind: "layout"
    y: surface.borderTop + surface.pad
    naturalHeight: layoutRow.height
    Local.LayoutRow {
      id: layoutRow
      anchors.centerIn: parent
      scale: Math.min(1, parent.width / Math.max(1, width))
      options: surface.options
      mode: surface.mode
      labels: surface.labels
      selection: surface.selection
      translations: surface.translations
      languageNames: surface.languageNames.map((name,i) => surface.options.titles[surface.labels[i]] || name)
      expanded: surface.expanded
      tones: surface.colors
      caps: surface.caps && !surface.rows.includes("caps")
      num: surface.num && !surface.rows.includes("num")
      streak: surface.streak
      animate: surface.moving && languageSlot.amount > 0
    }
  }
  component KeySlot: Slot {
    id: key
    naturalHeight: surface.keyHeight
    Local.LockRow {
      id: keyRow
      anchors.centerIn: parent
      width: Math.max(surface.keyWidth, key.width)
      scale: Math.min(1, key.width / Math.max(1, width))
      card: surface
      caps: key.kind === "caps"
      isOn: caps ? surface.caps : surface.num
    }
    function highlight() { keyRow.highlight() }
  }
  KeySlot { id: capsSlot; kind: "caps"; y: languageSlot.y + languageSlot.extent }
  KeySlot { id: numSlot; kind: "num"; y: capsSlot.y + capsSlot.extent }
  Rectangle {
    id: line
    visible: surface.options.progress && surface.moving
    x: surface.pad + surface.borderLeft
    y: surface.height - height - surface.borderBottom - 1
    width: surface.innerWidth * fraction
    height: surface.unit(2)
    color: tones.highlight
    property real fraction: 1
    NumberAnimation { id: countdown; target: line; property: "fraction"; from: 1; to: 0; duration: Style.duration(surface.dwell) }
  }
  function restart() {
    capsSlot.highlight()
    numSlot.highlight()
    if (line.visible) countdown.restart()
    else countdown.stop()
  }
  onSequenceChanged: Qt.callLater(restart)
  onMovingChanged: Qt.callLater(restart)
}
