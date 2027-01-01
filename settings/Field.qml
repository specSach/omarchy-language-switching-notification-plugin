import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: row
  required property var panel
  required property string option
  required property string value
  property string title: panel.t(option)
  property string placeholder: ""
  property int limit: 32
  property bool paint: false
  property var valid: text => true
  property bool immediate: false
  signal commit(string value)
  signal reset()
  objectName: option
  width: parent.width
  height: note.y + (note.visible ? note.implicitHeight : 0)
  Info { id:info; panel:row.panel; option:row.option; y:(panel.rowHeight-height)/2 }
  Label {
    id:note
    visible:info.visible && row.panel.opts.helpLevel === "fullHelp"
    x:info.width; width:row.width-x; y:row.panel.rowHeight+(row.paint ? Style.space(32) : 0)
    text:info.description; color:row.panel.muted; wrapMode:Text.Wrap
    font.pixelSize:Style.font.bodySmall; bottomPadding:Style.space(6)
  }
  function apply() {
    const data = field.text.trim()
    if (valid(data) && data !== value) commit(data)
    field.text = Qt.binding(() => row.value)
  }
  Label {
    x: info.visible ? info.width+Style.space(3) : Style.space(9)
    height: row.panel.rowHeight
    width: box.x - x - Style.space(5)
    text: row.title
    color: row.panel.highlight === row.option ? row.panel.accent : row.panel.ink
  }
  Rectangle {
    id: box
    anchors.right: resetAction.left
    anchors.rightMargin: Style.space(6)
    y: Style.space(3)
    height: row.panel.rowHeight - 2*y
    width: Math.min(Style.space(260),row.width*0.49)
    radius: Math.min(Style.cornerRadius,Style.space(6))
    color: Util.alpha(row.panel.ink,0.07)
    border.width: field.activeFocus || !field.good ? 1 : 0
    border.color: field.good ? row.panel.accent : Commons.Color.warning
    Rectangle {
      visible: row.paint
      x: Style.space(6)
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(16); height: width; radius: width/2
      color: /^#[\da-f]{6}$/i.test(field.text) ? field.text : row.panel.accent
    }
    TextInput {
      id: field
      objectName: row.option+"Field"
      readonly property bool good: row.valid(text.trim())
      anchors.fill: parent
      anchors.leftMargin: Style.space(row.paint ? 30 : 8)
      anchors.rightMargin: Style.space(8)
      verticalAlignment: Text.AlignVCenter
      text: row.value
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      color: row.panel.ink
      selectByMouse: true
      maximumLength: row.limit
      activeFocusOnTab: true
      clip: true
      Accessible.name: row.title
      onTextEdited: if (row.immediate && good) row.commit(text)
      onActiveFocusChanged: {
        if (activeFocus) { selectAll(); row.panel.follow(field) }
        else row.apply()
      }
      Keys.onReturnPressed: if (good) row.forceActiveFocus()
      Keys.onEnterPressed: if (good) row.forceActiveFocus()
      Keys.onEscapePressed: { text = row.value; row.forceActiveFocus() }
      Label {
        visible: !field.text && !field.activeFocus
        anchors.fill: parent
        text: row.placeholder
        font.pixelSize: Style.font.bodySmall
        color: row.panel.muted
      }
    }
  }
  Action {
    id: resetAction
    width: height; height: row.panel.rowHeight
    anchors.right: parent.right
    icon: "󰦛"
    tip: row.panel.t("reset")
    onClicked: row.reset()
    onActiveFocusChanged: row.panel.follow(this)
  }
  Row {
    visible: row.paint
    y: row.panel.rowHeight
    anchors.right: parent.right
    anchors.rightMargin: Style.space(5)
    spacing: Style.space(4)
    Repeater {
      model: row.paint ? [row.panel.accent.toString().slice(-6), "89b4fa","94e2d5","a6e3a1","f9e2af","fab387","f38ba8","cba6f7","cdd6f4","1e1e2e"] : []
      Action {
        required property string modelData
        width: Math.min(Style.space(25), (row.width-Style.space(50))/10)
        height: Style.space(25)
        tip: "#"+modelData
        onClicked: row.commit(tip)
        onActiveFocusChanged: row.panel.follow(this)
        Rectangle {
          anchors.centerIn: parent
          width: Style.space(16); height: width; radius: height/2
          color: parent.tip
          border.color: Util.alpha(row.panel.ink,0.36)
        }
      }
    }
  }
}
