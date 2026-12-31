import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: row
  required property bool caps
  required property bool isOn
  required property var card
  readonly property var tones: card.colors
  readonly property bool recent: card.latest === (caps ? "caps" : "num")
  readonly property color accent: caps && card.options.lockColors ? Commons.Color.warning : Commons.Color.accent
  readonly property color tint: tones.contrast(tones.paper, accent) >= 2 ? accent : Util.mix(accent, tones.text, 0.7)
  implicitHeight: card.keyHeight
  LayoutMirroring.enabled: card.translations.rtl
  LayoutMirroring.childrenInherit: true
  component Label: Text {
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: row.card.body
    anchors.verticalCenter: parent.verticalCenter
    color: row.tones.text
  }
  component Tint: ColorAnimation {
    duration: row.card.moving ? Style.duration(160) : 0
    easing.type: Easing.OutCubic
  }
  Label {
    id: glyph
    anchors.left: parent.left
    width: row.height
    horizontalAlignment: Text.AlignHCenter
    text: row.caps ? "󰘲" : "󰎠"
    font.pixelSize: Math.round(row.card.body * 1.65)
    color: row.isOn ? row.tones.readable(row.tones.paper, row.tint) : row.tones.idle
    Behavior on color { Tint {} }
  }
  Label {
    anchors.left: glyph.right
    anchors.leftMargin: row.card.unit(10)
    text: row.caps ? "Caps Lock" : "Num Lock"
    font.bold: row.recent
  }
  Rectangle {
    id: pill
    anchors.right: parent.right
    height: parent.height
    width: row.card.pillWidth
    radius: Math.min(row.card.rounding, height / 2)
    color: row.isOn ? row.tint : Util.mix(row.tones.paper, row.tones.text, 0.14)
    Behavior on color { Tint {} }
    Label {
      id: value
      anchors.horizontalCenter: parent.horizontalCenter
      text: row.card.translations.t(row.isOn ? "on" : "off")
      font.bold: true
      color: row.tones.readable(pill.color, row.isOn ? row.tones.paper : row.tones.text)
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
    if (recent && card.moving) pulse.start()
  }
}
