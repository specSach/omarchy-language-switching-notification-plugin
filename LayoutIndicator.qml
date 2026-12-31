import QtQuick
import QtQuick.Window
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Local
import "Config.js" as Config

BorderSurface {
  id: card
  required property var options
  required property var labels
  required property int selection
  required property string caption
  property string languageName: ""
  property string mode: options.style
  property bool expanded: false
  property bool animate: true
  property bool caps: false
  property bool num: false
  property int streak: 1
  property int sequence: 0
  property int dwell: 900
  readonly property bool tiny: mode === "micro"
  readonly property bool full: mode === "typography"
  readonly property bool compact: tiny || full || labels.length > options.maxVisibleLayouts
    || (mode === "dynamic" && !expanded) || options.motion === "roll"
  readonly property bool moving: animate && options.animationsEnabled && !Style.reduceMotion
  readonly property int speed: moving ? Style.duration(Config.timing(options,mode,streak).switchMs) : 0
  readonly property int body: Math.round(Style.font.body * options.size / 100)
  function unit(n) { return Style.space(n * options.size / 100) }
  readonly property int pad: tiny ? unit(4) : unit(9)
  readonly property int gap: unit(10)
  readonly property int rounding: options.followSystemCorners ? Style.cornerRadius : unit(10)
  readonly property var names: labels.map(code => Object.prototype.hasOwnProperty.call(options.aliases, code) ? options.aliases[code] : code)
  readonly property bool rtl: Commons.I18n.rightToLeft
  readonly property bool capsBadge: options.layoutLocks && caps && options.capsLock
  readonly property bool numBadge: options.layoutLocks && num && options.numLock
  readonly property bool icon: !tiny && !full && options.showIcon
  readonly property string title: full ? languageName : mode === "classic" && options.showLabel ? caption : ""
  readonly property int textWidth: Math.min(unit(240), Math.ceil(metrics.advanceWidth))
  property real titleSpace: title ? textWidth + gap : 0
  property real badgeSpace: (Number(capsBadge) + Number(numBadge)) * (unit(24) + gap)
  property real iconSpace: icon ? unit(24) + gap : 0
  property real paddingSize: pad
  component Morph: NumberAnimation { duration: card.speed; easing.type: Easing.OutCubic }
  Behavior on titleSpace { Morph {} }
  Behavior on badgeSpace { Morph {} }
  Behavior on iconSpace { Morph {} }
  Behavior on paddingSize { Morph {} }
  implicitWidth: Math.ceil(borderLeft + borderRight + 2 * paddingSize + track.width + iconSpace + titleSpace + badgeSpace)
  implicitHeight: Math.ceil(borderTop + borderBottom + 2 * paddingSize + track.height)
  color: tones.paper
  radius: Math.min(rounding, height / 2)
  Behavior on radius { Morph {} }
  borderSpec: Border.surfaceSpec("popups", "border", tones.outline, Math.max(1, Style.space(1)))
  Local.ThemePalette {
    id: tones
    animate: card.moving
    material: card.options.material
    custom: Object.prototype.hasOwnProperty.call(card.options.colors, card.labels[card.selection]) ? card.options.colors[card.labels[card.selection]] : ""
  }
  TextMetrics {
    id: metrics
    font.family: Style.font.family
    font.pixelSize: card.body
    text: card.title
  }
  component Label: Text {
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: card.body
    color: tones.text
    horizontalAlignment: Text.AlignHCenter
    elide: Text.ElideRight
  }
  // Keep the keyboard sequence in XKB order in both writing directions.
  function start(offset, length) {
    const reverse = rtl !== full
    const ratio = Screen.devicePixelRatio || 1
    const x = reverse ? width - borderRight - paddingSize - offset - length : borderLeft + paddingSize + offset
    return Math.round(x * ratio) / ratio
  }
  Label {
    x: card.start(0, width)
    width: Math.max(0, card.iconSpace - card.gap)
    text: "󰌌"
    font.pixelSize: Math.round(card.body * 1.4)
  }
  Label {
    x: card.start(card.iconSpace, width)
    width: Math.max(0, card.titleSpace - card.gap)
    text: card.title
  }
  Local.PillTrack {
    id: track
    x: card.start(card.iconSpace + card.titleSpace, width)
    anchors.verticalCenter: parent.verticalCenter
    names: card.names
    current: card.selection
    tones: card.colors
    compact: card.compact
    motion: card.options.motion
    duration: card.speed
    rounding: card.rounding
    fontSize: card.full ? Math.round(card.body * 1.23) : card.body
    cellHeight: Math.max(card.unit(27), fontSize + card.unit(10))
    inset: card.unit(3)
    Behavior on cellHeight { Morph {} }
  }
  Repeater {
    model: 2
    Label {
      required property int index
      visible: index === 0 ? card.capsBadge : card.numBadge
      x: card.start(card.iconSpace + card.titleSpace + track.width + card.gap
        + (index && card.capsBadge ? width + card.gap : 0), width)
      width: card.unit(24)
      text: index === 0 ? "󰘲" : "󰎠"
      color: tones.readable(tones.paper, index === 0 && card.options.lockColors ? Commons.Color.warning : Commons.Color.accent)
      font.pixelSize: Math.round(card.body * 1.4)
    }
  }
  Rectangle {
    id: line
    visible: card.options.progress && !Style.reduceMotion && card.options.animationsEnabled
    x: card.paddingSize + card.borderLeft
    y: card.height - height - card.borderBottom - 1
    width: Math.max(0, card.width - 2 * x) * fraction
    height: card.unit(2)
    color: tones.highlight
    property real fraction: 1
    NumberAnimation { id: countdown; target: line; property: "fraction"; from: 1; to: 0; duration: Style.duration(card.dwell) }
  }
  readonly property var colors: tones
  function restart() { if (line.visible) countdown.restart() }
  onSequenceChanged: Qt.callLater(restart)
  onAnimateChanged: if (!animate) countdown.stop()
  Component.onCompleted: restart()
}
