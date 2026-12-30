import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Local

BorderSurface {
  id: card
  required property var options
  required property var labels
  required property int selection
  required property string caption
  property bool animateSwitch: true
  readonly property int pad: Style.space(9)
  readonly property int inset: Style.space(3)
  readonly property int cellHeight: Math.max(Style.space(27), Style.font.body + Style.space(10))
  readonly property int cellWidth: Math.max(Style.space(39), Math.ceil(metrics.advanceWidth) + Style.space(12))
  readonly property int rounding: options.followSystemCorners ? Style.cornerRadius : Style.space(10)
  readonly property bool rtl: Commons.I18n.rightToLeft
  readonly property bool hasTitle: options.showIcon || options.showLabel
  implicitWidth: borderLeft + borderRight + 2 * pad + track.width + (hasTitle ? title.width + Style.space(18) : 0)
  implicitHeight: borderTop + borderBottom + 2 * pad + Math.max(track.height, title.height)
  color: palette.paper
  radius: Math.min(rounding, height / 2)
  borderSpec: Border.surfaceSpec("popups", "border", palette.outline, Math.max(1, Style.space(1)))
  Local.ThemePalette { id: palette; animate: card.options.animationsEnabled }
  TextMetrics {
    id: metrics
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    font.bold: true
    text: "WWW"
  }
  Row {
    id: title
    anchors.verticalCenter: parent.verticalCenter
    x: card.rtl ? track.x + track.width + Style.space(13) : card.borderLeft + card.pad + Style.space(5)
    layoutDirection: card.rtl ? Qt.RightToLeft : Qt.LeftToRight
    spacing: Style.space(9)
    Text {
      visible: card.options.showIcon
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: "󰌌"
      font.family: Style.font.family
      font.pixelSize: Style.font.heading
      width: Math.max(implicitWidth, Style.space(21))
      horizontalAlignment: Text.AlignHCenter
      color: palette.text
    }
    Text {
      visible: card.options.showLabel
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: card.caption
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      color: palette.text
    }
  }

  component Codes: Row {
    required property color ink
    Repeater {
      model: card.labels
      Text {
        required property string modelData
        width: card.cellWidth
        height: card.cellHeight
        textFormat: Text.PlainText
        text: modelData
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        fontSizeMode: Text.Fit
        minimumPixelSize: Style.font.caption
        color: parent.ink
      }
    }
  }
  Rectangle {
    id: track
    x: card.rtl ? card.borderLeft + card.pad : card.width - card.borderRight - card.pad - width
    anchors.verticalCenter: parent.verticalCenter
    width: card.labels.length * card.cellWidth + 2 * card.inset
    height: card.cellHeight + 2 * card.inset
    radius: Math.min(height / 2, card.rounding * 1.65)
    color: palette.track
    Codes { x: card.inset; y: card.inset; ink: palette.idle }
    Rectangle {
      id: pill
      x: card.inset + card.selection * card.cellWidth
      y: card.inset
      width: card.cellWidth
      height: card.cellHeight
      radius: Math.max(0, track.radius - card.inset)
      color: palette.highlight
      visible: card.labels.length > 0
      clip: true
      // Reveal the high-contrast copy only beneath the moving highlight.
      Codes { x: card.inset - pill.x; ink: palette.selected }
      Behavior on x {
        enabled: card.animateSwitch && card.options.animationsEnabled
        NumberAnimation { duration: Style.duration(card.options.animationSwitch); easing.type: Easing.OutCubic }
      }
    }
  }
}
