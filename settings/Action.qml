import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "." as Local

Rectangle {
  id: action
  property string text: ""
  property string icon: ""
  property string tip: ""
  property bool selected: false
  property bool alignLeft: false
  property int textSize: Style.font.subtitle
  property color ink: selected ? Commons.Color.accent : Commons.Color.popups.text
  readonly property bool hovered: hit.containsMouse
  signal clicked()
  signal resetRequested()
  implicitHeight: Style.space(36)
  implicitWidth: Math.max(height, caption.implicitWidth + Style.space(icon ? 51 : 22))
  radius: Math.min(Style.cornerRadius, height / 2)
  color: hit.pressed ? Util.alpha(Commons.Color.accent, 0.24)
    : selected ? Util.alpha(Commons.Color.accent, hovered ? 0.21 : 0.15)
    : Util.alpha(Commons.Color.popups.text, hovered ? 0.075 : 0)
  Behavior on color { ColorAnimation { duration: Style.duration(90) } }
  border.color: Commons.Color.accent
  border.width: activeFocus ? Style.space(1) : 0
  opacity: enabled ? 1 : 0.48
  activeFocusOnTab: true
  Accessible.role: Accessible.Button
  Accessible.name: text || tip
  Accessible.onPressAction: clicked()
  Keys.onSpacePressed: clicked()
  Keys.onReturnPressed: clicked()
  Keys.onEnterPressed: clicked()
  MouseArea {
    id: hit
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: mouse => {
      action.forceActiveFocus(Qt.MouseFocusReason)
      if (mouse.button === Qt.RightButton) action.resetRequested()
      else action.clicked()
    }
  }
  Row {
    id: content
    x: action.alignLeft ? Style.space(12) : Math.round((parent.width - width) / 2)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(9)
    Local.Label {
      visible: !!action.icon
      width: Style.space(20)
      height: action.height
      horizontalAlignment: Text.AlignHCenter
      text: action.icon
      color: action.ink
      font.pixelSize: Style.space(18)
      Accessible.ignored: true
    }
    Local.Label {
      id: caption
      visible: !!action.text
      width: Math.min(implicitWidth,Math.max(0,action.width - Style.space(action.icon ? 51 : 22)))
      height: action.height
      text: action.text
      color: action.ink
      font.bold: action.selected
      font.pixelSize: action.textSize
    }
  }
  Ui.PanelToolTip {
    visible: !!action.tip && action.hovered && !hit.pressed
    text: action.tip.replace(/[<>]/g,"")
  }
}
