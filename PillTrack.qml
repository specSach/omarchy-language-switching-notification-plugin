import QtQuick
import qs.Commons

Rectangle {
  id: track
  required property var names
  required property int current
  required property var tones
  required property bool compact
  required property string motion
  required property int duration
  required property int rounding
  required property int fontSize
  required property int cellHeight
  required property int inset
  property bool ready: false
  readonly property int ms: ready ? duration : 0
  readonly property bool liquid: motion === "liquid"
  readonly property int cellWidth: Math.ceil(Math.max(cellHeight * 1.4, metrics.advanceWidth + cellHeight * 0.54))
  readonly property int targetWidth: cellWidth * (compact ? 1 : Math.max(1, names.length)) + 2 * inset
  TextMetrics {
    id: metrics
    font.family: Style.font.family
    font.pixelSize: track.fontSize
    font.bold: true
    text: track.names.reduce((longest, label) => label.length > longest.length ? label : longest, "EN")
  }
  property real spread: compact ? 0 : 1
  Behavior on spread { NumberAnimation { duration: track.ms; easing.type: Easing.OutCubic } }
  readonly property real goal: current * cellWidth
  // Two followers with different speeds stretch toward the new selection.
  // Bound the deformation even when crossing several groups at once.
  property real head: goal
  property real tail: goal
  Behavior on head {
    NumberAnimation { duration: track.compact || track.motion === "fade" ? 0 : Math.round(track.ms * (track.liquid ? 0.74 : 1)); easing.type: Easing.OutCubic }
  }
  Behavior on tail {
    NumberAnimation { duration: track.compact || !track.liquid ? 0 : track.ms; easing.type: Easing.OutQuad }
  }
  readonly property real origin: head * (1 - spread)
  readonly property real stretch: liquid ? Math.max(-cellWidth * 0.24, Math.min(cellWidth * 0.24, tail - head)) * spread : 0
  width: Math.round(cellWidth * (1 + (Math.max(1, names.length) - 1) * spread)) + 2 * inset
  height: cellHeight + 2 * inset
  radius: Math.min(height / 2, rounding * 1.65)
  color: tones.track
  clip: true
  component Codes: Row {
    required property color ink
    Repeater {
      model: track.names
      Text {
        required property string modelData
        width: track.cellWidth
        height: track.cellHeight
        textFormat: Text.PlainText
        text: modelData
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: Style.font.family
        font.pixelSize: track.fontSize
        font.bold: true
        fontSizeMode: Text.Fit
        minimumPixelSize: Math.round(track.fontSize * 0.7)
        color: parent.ink
      }
    }
  }
  Codes { x: track.inset - track.origin; y: track.inset; ink: track.tones.idle; opacity: track.spread }
  Rectangle {
    id: pill
    x: track.inset + track.head - track.origin + Math.min(0, track.stretch)
    y: track.inset
    width: track.cellWidth + Math.abs(track.stretch)
    height: track.cellHeight
    radius: Math.max(0, track.radius - track.inset)
    color: track.tones.highlight
    clip: true
    opacity: track.compact ? 1 : track.phase
    Codes {
      x: track.inset - pill.x - track.origin
      ink: track.tones.selected
      visible: track.spread > 0
    }
    component Code: Text {
      width: track.cellWidth
      height: track.cellHeight
      textFormat: Text.PlainText
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      font.family: Style.font.family
      font.pixelSize: track.fontSize
      font.bold: true
      color: track.tones.selected
    }
    Item {
      anchors.fill: parent
      visible: track.spread === 0
      Code { id: old; opacity: 1 - track.phase; y: track.motion === "fade" ? 0 : -height * track.phase }
      Code { id: now; opacity: track.phase; y: track.motion === "fade" ? 0 : height * (1 - track.phase) }
    }
  }
  readonly property string value: names[current] || ""
  property real phase: 1
  NumberAnimation { id: rolling; target: track; property: "phase"; from: 0; to: 1; easing.type: Easing.OutCubic }
  onValueChanged: if (ready) {
    rolling.stop()
    old.text = now.text
    now.text = value
    phase = 1
    if (ms && old.text && (motion === "fade" || (compact && (motion === "roll" || motion === "liquid")))) {
      rolling.duration = Math.min(145, ms)
      rolling.start()
    }
  }
  Component.onCompleted: { now.text = value; ready = true }
}
