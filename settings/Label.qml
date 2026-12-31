import QtQuick
import qs.Commons
import qs.Commons as Commons

Text {
  textFormat: Text.PlainText
  font.family: Style.font.family
  font.pixelSize: Style.font.subtitle
  color: Commons.Color.popups.text
  verticalAlignment: Text.AlignVCenter
  elide: Text.ElideRight
}
