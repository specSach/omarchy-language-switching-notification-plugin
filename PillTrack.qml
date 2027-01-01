import QtQuick
import qs.Commons

Rectangle {
  id: track
  property string letters: "none"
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
  required property string mode
  required property var curve
  readonly property bool underline: mode === "underline"
  readonly property bool dot: mode === "dot" || mode === "status"
  readonly property bool terminal: mode === "terminal"
  readonly property bool keycap: mode === "keycap"
  readonly property bool single: dot || terminal || keycap
  property bool ready: false
  readonly property int ms: ready ? duration : 0
  readonly property bool liquid: motion === "liquid"
  readonly property int cellWidth: dot ? Math.round(cellHeight * 0.52) : Math.ceil(Math.max(cellHeight * 1.4, metrics.advanceWidth + cellHeight * 0.54))
  readonly property int targetWidth: cellWidth * (compact || single ? 1 : Math.max(1, names.length)) + 2 * inset
  TextMetrics {
    id: metrics
    font.family: Style.font.family
    font.pixelSize: track.fontSize
    font.bold: true
    text: (track.terminal ? "> layout: _" : "") + track.names.reduce((longest, label) => label.length > longest.length ? label : longest, "EN")
  }
  property real spread: compact || single ? 0 : 1
  Behavior on spread { NumberAnimation { duration: track.ms; easing.type: Easing.Bezier; easing.bezierCurve: track.curve } }
  readonly property real goal: current * cellWidth
  // Two followers with different speeds stretch toward the new selection.
  // Bound the deformation even when crossing several groups at once.
  property real head: goal
  property real tail: goal
  Behavior on head {
    NumberAnimation { duration: track.compact || track.motion === "fade" ? 0 : Math.round(track.ms * (track.liquid ? 0.74 : 1)); easing.type: Easing.Bezier; easing.bezierCurve: track.curve }
  }
  Behavior on tail {
    NumberAnimation { duration: track.compact || !track.liquid ? 0 : track.ms; easing.type: Easing.OutQuad }
  }
  readonly property real origin: head * (1 - spread)
  readonly property real stretch: liquid ? Math.max(-cellWidth * 0.24, Math.min(cellWidth * 0.24, tail - head)) * spread : 0
  width: Math.round(cellWidth * (1 + (Math.max(1, names.length) - 1) * spread)) + 2 * inset
  height: dot ? width : keycap ? cellHeight * 1.45 + 2*inset : cellHeight + 2 * inset
  radius: Math.min(height / 2, rounding * (keycap || mode === "split" ? 0.6 : 1.65))
  color: single || underline ? "transparent" : tones.track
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
  Codes { x: track.inset - track.origin; y: track.inset; ink: track.tones.idle; opacity: track.spread; visible: !track.single }
  Rectangle {
    anchors.fill: parent
    visible: track.keycap
    radius: track.radius
    color: track.tones.accent
  }
  Rectangle {
    visible: track.single
    width: parent.width
    height: parent.height - (track.keycap ? track.inset : 0)
    radius: track.dot ? height/2 : track.radius
    color: track.dot ? track.tones.highlight : track.terminal ? "transparent" : track.tones.track
    y: track.keycap ? track.inset * (1-track.phase) : 0
    scale: track.dot ? 0.83 + 0.17 * track.phase : 1
    Text {
      anchors.centerIn: parent
      visible: !track.dot && (track.letters === "none" || track.terminal)
      textFormat: Text.PlainText
      font.family: Style.font.family
      font.pixelSize: track.fontSize
      font.bold: true
      color: track.tones.readable(track.tones.paper, track.tones.accent)
      text: track.terminal ? "> layout: " + track.value + "_" : track.value
      opacity: track.terminal ? 0.55 + 0.45 * track.phase : 1
    }
  }
  Rectangle {
    id: pill
    visible: !track.single
    x: track.inset + track.head - track.origin + Math.min(0, track.stretch)
    y: track.inset
    width: track.cellWidth + Math.abs(track.stretch)
    height: track.cellHeight
    radius: Math.max(0, track.radius - track.inset)
    color: track.underline ? "transparent" : track.tones.highlight
    Rectangle {
      visible: track.underline
      anchors.bottom: parent.bottom
      width: parent.width; height: Math.max(2,track.inset)
      color: track.tones.highlight
    }
    clip: true
    opacity: track.compact ? 1 : track.phase
    Codes {
      x: track.inset - pill.x - track.origin
      ink: track.underline ? track.tones.text : track.tones.selected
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
      color: track.underline ? track.tones.text : track.tones.selected
    }
    Item {
      anchors.fill: parent
      visible: track.spread === 0 && track.letters === "none"
      Code { id: old; opacity: 1 - track.phase; y: track.motion === "fade" ? 0 : -height * track.phase }
      Code { id: now; opacity: track.phase; y: track.motion === "fade" ? 0 : height * (1 - track.phase) }
    }
  }
  Loader {
    anchors.centerIn:parent
    active:track.letters !== "none" && !track.dot && !track.terminal
    sourceComponent: AnimatedCode {
      value:track.value; effect:track.letters; duration:track.ms
      pixels:track.fontSize
      ink:track.single || track.underline ? track.tones.text : track.tones.selected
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
    if (ms && old.text && (single || motion === "fade" || (compact && (motion === "roll" || motion === "liquid")))) {
      rolling.duration = Math.min(145, ms)
      rolling.start()
    }
  }
  Component.onCompleted: { now.text = value; ready = true }
}
