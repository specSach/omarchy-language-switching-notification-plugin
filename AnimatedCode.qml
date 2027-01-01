import QtQuick
import qs.Commons

LetterMotion {
  id: label
  required property color ink
  required property int pixels
  implicitWidth: row.implicitWidth
  implicitHeight: row.implicitHeight
  Row {
    id: row
    anchors.centerIn: parent
    Repeater {
      model: Array.from(label.value)
      Text {
        id: glyph
        required property int index
        required property string modelData
        readonly property real t: Math.max(0, Math.min(1, label.phase*1.6-index*0.6/Math.max(1,label.value.length-1)))
        text: modelData; textFormat: Text.PlainText
        font.family: Style.font.family; font.pixelSize: label.pixels; font.bold: true
        color: label.ink
        opacity: label.effect === "typewriter" ? Number(label.phase >= (index+1)/(label.value.length+1))
          : label.effect === "reel" ? t : 1
        transform: Translate {
          x: label.effect === "divide" ? (glyph.index < label.value.length/2 ? -1 : 1)*label.pixels*(1-label.phase) : 0
          y: label.effect === "reel" ? label.pixels*(1-glyph.t) : 0
        }
      }
    }
  }
}
