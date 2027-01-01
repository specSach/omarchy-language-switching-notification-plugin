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
  property string warning: ""
  property string layoutExit: ""
  readonly property bool alternate: options.designer || Config.styles.indexOf(mode) >= 11
  readonly property bool bare: !hasKeys && !options.designer && ["floatingText","ring","edge","keyboardMini"].includes(mode)
  readonly property int warningHeight: warning && hasLayout ? warningText.implicitHeight + gap : 0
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
  color: bare ? "transparent" : tones.paper
  radius: options.designer && options.shape === "square" ? 0 : (options.designer ? options.shape === "capsule" : mode === "island") ? height/2 : Math.min(rounding, height / 2)
  borderSpec: bare ? Border.flat("transparent",0) : warning ? Border.flat(Commons.Color.warning,Style.space(2)) : options.customLook ? Border.flat(tones.outline, Style.space(options.outlineWidth))
    : Border.surfaceSpec("popups", "border", tones.outline, Math.max(1, Style.space(1)))
  LayoutMirroring.enabled: false
  LayoutMirroring.childrenInherit: true

  // The frame follows the target width, not intermediate frames of the pill.
  // A new event retargets the running Behaviors without queuing transitions.
  property real frameWidth: Math.max(warningHeight ? warningText.implicitWidth : 0,hasLayout ? alternate ? special.implicitWidth : layoutRow.targetWidth : 0, hasKeys ? keyWidth : 0) + 2 * targetPad
  component Resize: NumberAnimation {
    duration: surface.options.smoothResize ? surface.speed : 0
    easing.type: Easing.Bezier
    easing.bezierCurve: Config.curve(surface.options)
  }
  Behavior on frameWidth { Resize {} }
  Behavior on pad { Resize {} }
  implicitWidth: Math.ceil(frameWidth + borderLeft + borderRight)
  implicitHeight: Math.max(1,Math.ceil(borderTop + borderBottom + 2 * pad + languageSlot.extent + capsSlot.extent + numSlot.extent - gap + warningHeight))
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
        duration: !surface.options.rowMotion ? 0 : !slot.wanted && slot.kind === "layout" && surface.layoutExit
          ? surface.layoutExit === "quickFade" ? Math.min(surface.speed,Style.duration(60)) : 0
          : Math.min(surface.speed, Style.duration(slot.wanted ? 180 : 150))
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
    naturalHeight: surface.alternate ? special.implicitHeight : layoutRow.height
    Loader {
      id:special
      active:surface.alternate
      anchors.centerIn:parent
      scale:Math.min(1,parent.width/Math.max(1,width))
      sourceComponent: Local.AccentRow { card: surface }
    }
    Local.LayoutRow {
      id: layoutRow
      visible: !surface.alternate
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
  Text {
    id:warningText; visible:surface.warningHeight > 0
    anchors.horizontalCenter:parent.horizontalCenter
    y: numSlot.y+numSlot.extent
    text: "⚠  "+surface.warning; textFormat:Text.PlainText
    color:tones.readable(tones.paper,Commons.Color.warning)
    font.family:Style.font.family; font.pixelSize:surface.body; font.bold:true
  }
  Rectangle {
    id: line
    visible: surface.options.progress && surface.moving && ["line","shrink"].includes(surface.options.progressStyle)
    x: surface.pad + surface.borderLeft + (surface.options.progressStyle === "shrink" ? (surface.innerWidth-width)/2 : 0)
    y: surface.height - height - surface.borderBottom - 1
    width: surface.innerWidth * fraction
    height: surface.unit(2)
    color: tones.highlight
    property real fraction: 1
    onFractionChanged: if (outline.visible) outline.requestPaint()
    NumberAnimation { id: countdown; target: line; property: "fraction"; from: 1; to: 0; duration: Style.duration(surface.dwell) }
  }
  Canvas {
    id:outline
    anchors.fill:parent
    visible:surface.options.progress && surface.moving && ["perimeter","circle"].includes(surface.options.progressStyle)
    onVisibleChanged: if (visible) requestPaint()
    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      ctx.strokeStyle = tones.highlight
      ctx.lineWidth = Math.max(1,surface.unit(2))
      const d = ctx.lineWidth/2
      ctx.beginPath()
      if (surface.options.progressStyle === "circle") {
        const r = Math.min(surface.unit(5),height/4)
        ctx.arc(width-r-d,height-r-d,r,-Math.PI/2,Math.PI*(2*line.fraction-0.5))
      } else {
        const r = Math.max(0,Math.min(surface.radius-d,width/2-d,height/2-d))
        const length = Math.max(1,2*(width+height-4*d-4*r)+2*Math.PI*r)
        ctx.setLineDash([Math.max(0.01,length*line.fraction),length+1])
        ctx.roundedRect(d,d,width-2*d,height-2*d,r,r)
      }
      ctx.stroke()
    }
  }
  readonly property real remainingOpacity: options.progress && moving && options.progressStyle === "dim" ? 0.4+line.fraction*0.6 : 1
  function restart() {
    capsSlot.highlight()
    numSlot.highlight()
    if (options.progress && moving) countdown.restart()
    else countdown.stop()
  }
  Timer { id:refresh; interval:0; onTriggered:surface.restart() }
  onSequenceChanged: refresh.restart()
  onMovingChanged: refresh.restart()
}
