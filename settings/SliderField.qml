import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../Config.js" as Config

Item {
  id: row
  required property var panel
  required property string option
  property string unit: panel.t("panel.ms")
  property int step: 1
  readonly property int value: panel.opts[option]
  readonly property var limits: Config.numbers[option]
  readonly property bool stacked: width < Style.space(350) || title.implicitWidth + Style.space(250) > width
  objectName: option
  width: parent.width
  readonly property int controlHeight:panel.rowHeight + (stacked ? panel.rowHeight : 0)
  height: controlHeight + (note.visible ? note.implicitHeight : 0)
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: row.panel.context(row.option) }
  Info { id:info; panel:row.panel; option:row.option; y:(panel.rowHeight-height)/2 }
  Label {
    id:note
    visible:row.panel.opts.helpLevel === "fullHelp"
    x:title.x; width:row.width-x; y:row.controlHeight
    text:info.description; color:row.panel.muted; wrapMode:Text.Wrap
    font.pixelSize:Style.font.bodySmall; bottomPadding:Style.space(6)
  }
  function put(n) {
    const v = Math.max(limits[1], Math.min(limits[2], n))
    if (v !== value) panel.set(option, v)
  }
  Label {
    id: title
    x: info.width+Style.space(3)
    width:Math.min(implicitWidth,row.width-x)
    text: row.panel.t(row.option)
    height: row.panel.rowHeight
  }
  Ui.PanelSlider {
    id: slider
    anchors.left: parent.left
    anchors.leftMargin: row.stacked ? title.x : Math.max(row.width * 0.43, title.x + title.width + Style.space(8))
    anchors.right: field.left
    anchors.rightMargin: Style.space(14)
    y:row.controlHeight-height
    height: row.panel.rowHeight
    minimum: row.limits[1]
    maximum: row.limits[2]
    step: row.step
    integer: true
    activeFocusOnTab: true
    value: row.value
    fillColor: row.panel.accent
    trackColor: Util.alpha(row.panel.ink, 0.18)
    knobColor: activeFocus ? row.panel.ink : row.panel.accent
    Accessible.role: Accessible.Slider
    Accessible.name: title.text
    Accessible.description: value + " " + row.unit
    Accessible.onIncreaseAction: row.put(value + step)
    Accessible.onDecreaseAction: row.put(value - step)
    onActiveFocusChanged: row.panel.follow(slider)
    onDraggingChanged: if (dragging) row.panel.prefs.begin(); else row.panel.prefs.end()
    onRightClicked: row.panel.context(row.option)
    onMoved: n => { slider.forceActiveFocus(); row.put(Math.round(n / step) * step) }
    Keys.onLeftPressed: row.put(value - step)
    Keys.onRightPressed: row.put(value + step)
    Rectangle {
      anchors.fill: parent
      visible: slider.activeFocus
      color: "transparent"
      radius: Style.cornerRadius
      border.color: row.panel.accent
    }
  }
  Rectangle {
    id: field
    anchors.right: parent.right
    anchors.rightMargin: Style.space(9)
    anchors.verticalCenter: slider.verticalCenter
    width: Style.space(row.unit === "%" ? 64 : 86)
    height: Style.space(28)
    color: Util.alpha(row.panel.ink, 0.055)
    radius: Math.min(Style.space(6), Style.cornerRadius)
    border.width: input.activeFocus ? 1 : 0
    border.color: input.acceptableInput ? row.panel.accent : Commons.Color.warning
    TextInput {
      id: input
      objectName: row.option + "Input"
      anchors.left: parent.left
      anchors.leftMargin: Style.space(4)
      anchors.right: suffix.left
      anchors.rightMargin: Style.space(4)
      height: parent.height
      horizontalAlignment: Text.AlignRight
      verticalAlignment: Text.AlignVCenter
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      color: row.panel.ink
      selectionColor: row.panel.accent
      selectedTextColor: row.panel.color
      activeFocusOnTab: true
      selectByMouse: true
      Accessible.name: title.text + " " + row.unit
      validator: IntValidator { bottom: row.limits[1]; top: row.limits[2]; locale: "C" }
      maximumLength: String(row.limits[2]).length
      text: String(row.value)
      onActiveFocusChanged: {
        if (activeFocus) { selectAll(); row.panel.follow(input) }
        else {
          if (acceptableInput && /^\d+$/.test(text)) row.put(Number(text))
          text = Qt.binding(() => String(row.value))
        }
      }
      Keys.onEscapePressed: { text = String(row.value); slider.forceActiveFocus() }
      Keys.onReturnPressed: if (acceptableInput) slider.forceActiveFocus()
      Keys.onEnterPressed: if (acceptableInput) slider.forceActiveFocus()
      Keys.onUpPressed: row.put(row.value + 1)
      Keys.onDownPressed: row.put(row.value - 1)
    }
    Label {
      id: suffix
      height: parent.height
      anchors.right: parent.right
      anchors.rightMargin: Style.space(8)
      text: row.unit
      font.pixelSize: Style.font.bodySmall
      color: row.panel.muted
    }
  }
}
