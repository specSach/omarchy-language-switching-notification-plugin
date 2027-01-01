import QtQuick
import qs.Commons
import qs.Commons as Commons

Rectangle {
  id: tag
  required property var options
  required property string code
  readonly property string style: options.miniStyle
  readonly property color ink: options.colors[code] || Commons.Color.accent
  function unit(n) { return Math.max(1,Style.space(n*options.miniSize/100)) }
  implicitWidth: style === "dot" ? unit(9) : style === "underline" ? unit(22) : caption.implicitWidth+unit(12)
  implicitHeight: style === "dot" ? width : style === "underline" ? unit(3) : caption.implicitHeight+unit(5)
  radius: style === "dot" || style === "capsule" ? height/2 : Math.min(unit(4),Style.cornerRadius)
  color: style === "tag" ? Commons.Color.popups.background : ink
  opacity: options.miniOpacity/100
  border.color: ink
  border.width: style === "tag" ? 1 : 0
  Text {
    id: caption
    visible: tag.style === "tag" || tag.style === "capsule"
    anchors.centerIn: parent
    color: tag.style === "tag" ? tag.ink : (tag.ink.r*0.3+tag.ink.g*0.6+tag.ink.b*0.1>0.55 ? "#151515" : "#fafafa")
    text: tag.options.aliases[tag.code] || tag.code
    textFormat: Text.PlainText
    font.family: Style.font.family; font.bold: true; font.pixelSize: tag.unit(13)
  }
}
