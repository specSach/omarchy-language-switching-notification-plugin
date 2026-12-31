import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Local

BorderSurface {
  id: card
  required property var options
  required property var notice
  required property var translations
  property bool animate: true
  property int sequence: 0
  readonly property bool moving: animate && options.animationsEnabled && !Style.reduceMotion
  readonly property bool both: !!notice?.both
  readonly property bool lastCaps: notice?.kind === "caps"
  readonly property int body: Math.round(Style.font.body * options.size / 100)
  function unit(n) { return Style.space(n * options.size / 100) }
  readonly property int pad: unit(10)
  readonly property int rowHeight: Math.max(unit(32), body + unit(14))
  readonly property int rounding: options.followSystemCorners ? Style.cornerRadius : unit(10)
  readonly property int pillWidth: Math.ceil(Math.max(unit(56), onSize.advanceWidth + 2 * pad, offSize.advanceWidth + 2 * pad))
  readonly property real stride: rowHeight + unit(6)
  property real expansion: both ? 1 : 0
  Behavior on expansion { NumberAnimation { duration: card.moving ? Style.duration(180) : 0; easing.type: Easing.OutCubic } }
  implicitWidth: borderLeft + borderRight + 5 * pad + rowHeight + Math.ceil(titleSize.advanceWidth) + pillWidth
  implicitHeight: Math.ceil(borderTop + borderBottom + 2 * pad + rowHeight + stride * expansion)
  color: tones.paper
  radius: Math.min(rounding, height / 2)
  borderSpec: Border.surfaceSpec("popups", "border", tones.outline, Math.max(1, Style.space(1)))
  Local.ThemePalette { id: tones; animate: card.moving; material: card.options.material }
  component Measure: TextMetrics {
    font.family: Style.font.family
    font.pixelSize: card.body
    font.bold: true
  }
  Measure { id: onSize; text: card.translations.t("on") }
  Measure { id: offSize; text: card.translations.t("off") }
  Measure { id: titleSize; text: "Caps Lock" }
  component Label: Text {
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: card.body
    anchors.verticalCenter: parent.verticalCenter
    color: tones.text
  }
  component Tint: ColorAnimation {
    duration: card.moving ? Style.duration(160) : 0
    easing.type: Easing.OutCubic
  }
  component LockRow: Item {
    id: row
    required property bool caps
    readonly property bool activeKey: caps === card.lastCaps
    readonly property bool isOn: !!(caps ? card.notice?.device.capsLock : card.notice?.device.numLock)
    readonly property color accent: caps && card.options.lockColors ? Commons.Color.warning : Commons.Color.accent
    readonly property color tint: tones.contrast(tones.paper, accent) >= 2 ? accent : Util.mix(accent, tones.text, 0.7)
    height: card.rowHeight
    width: card.width - card.borderLeft - card.borderRight - 2 * card.pad
    x: card.borderLeft + card.pad
    y: card.borderTop + card.pad + (caps ? 0 : card.stride * card.expansion)
    visible: activeKey || card.both
    // Let the first row move clear before fading in the newly added one.
    opacity: !card.both ? 1 : activeKey ? Math.max(0, 3 * card.expansion - 2) : 0.8
    LayoutMirroring.enabled: Commons.I18n.rightToLeft
    LayoutMirroring.childrenInherit: true
    Label {
      id: glyph
      anchors.left: parent.left
      width: card.rowHeight
      horizontalAlignment: Text.AlignHCenter
      text: row.caps ? "󰘲" : "󰎠"
      font.pixelSize: Math.round(card.body * 1.65)
      color: row.isOn ? tones.readable(tones.paper, row.tint) : tones.idle
      Behavior on color { Tint {} }
    }
    Label {
      anchors.left: glyph.right
      anchors.leftMargin: card.pad
      text: row.caps ? "Caps Lock" : "Num Lock"
      font.bold: row.activeKey
    }
    Rectangle {
      id: pill
      anchors.right: parent.right
      height: parent.height
      width: card.pillWidth
      radius: Math.min(card.rounding, height / 2)
      color: row.isOn ? row.tint : Util.mix(tones.paper, tones.text, 0.14)
      Behavior on color { Tint {} }
      Label {
        id: value
        anchors.horizontalCenter: parent.horizontalCenter
        text: row.isOn ? onSize.text : offSize.text
        font.bold: true
        color: tones.readable(pill.color, row.isOn ? tones.paper : tones.text)
      }
    }
    ParallelAnimation {
      id: pulse
      NumberAnimation { target: glyph; property: "scale"; from: 0.95; to: 1; duration: Style.duration(160); easing.type: Easing.OutCubic }
      NumberAnimation { target: value; property: "opacity"; from: 0.55; to: 1; duration: Style.duration(140); easing.type: Easing.OutCubic }
    }
    function highlight() {
      pulse.stop()
      glyph.scale = 1
      value.opacity = 1
      if (activeKey && card.moving) pulse.start()
    }
  }
  LockRow { id: capsRow; caps: true }
  LockRow { id: numRow; caps: false }
  Rectangle {
    id: line
    visible: card.options.progress && card.moving
    x: card.borderLeft + card.pad
    y: card.height - card.borderBottom - card.unit(5)
    height: card.unit(2)
    color: tones.highlight
    property real fraction: 1
    width: (card.width - 2 * x) * fraction
    NumberAnimation { id: timer; target: line; property: "fraction"; from: 1; to: 0; duration: Style.duration(card.options.lockDuration) }
  }
  function restart() {
    capsRow.highlight()
    numRow.highlight()
    if (line.visible) timer.restart()
    else timer.stop()
  }
  onSequenceChanged: Qt.callLater(restart)
  onMovingChanged: Qt.callLater(restart)
}
