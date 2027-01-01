import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import ".." as Plugin
import "../Config.js" as Config

Controls.Popup {
  id: popup
  required property var panel
  property string option: ""
  property var trigger: null
  readonly property bool styles: option === "style"
  readonly property bool presets: option === "preset"
  readonly property bool actions: option === "more"
  readonly property var values: actions ? ["settingsLanguage","undo","redo","news","about","import","export","open","reset"]
    : presets ? Object.keys(Config.presets).concat(Object.keys(panel.opts.userPresets))
    : option === "monitor" ? [""].concat(panel.controller.monitors)
    : option === "preferred" ? panel.labels : option === "compareStyle" ? Config.styles
    : Config.choices[option] || []
  readonly property int cell: Style.space(styles ? 52 : presets ? 56 : 38)
  readonly property int current: values.indexOf(presets ? Config.matchingPreset(panel.opts) : panel.opts[option])
  parent: panel
  focus: true
  modal: true
  dim: false
  padding: Style.space(5)
  width: Math.min(panel.width - panel.pad * 2, Style.space(styles ? 344 : presets ? 374 : 268))
  height: Math.min(panel.height - panel.pad * 2, cell * Math.min(values.length,styles ? 5 : actions ? 9 : 7) + 2 * padding)
  function show(item, key) {
    trigger = item
    option = key
    const anchor = item.mapToItem(panel, item.width, item.height)
    x = Math.max(panel.pad, Math.min(panel.width - panel.pad - width, anchor.x))
    const below = anchor.y + Style.space(3)
    const above = anchor.y - item.height - height - Style.space(3)
    y = styles ? panel.height - panel.pad - height : below + height <= panel.height - panel.pad ? below
      : above >= panel.pad ? above : panel.height - panel.pad - height
    open()
    list.currentIndex = Math.max(0, current)
    list.positionViewAtIndex(list.currentIndex,ListView.Contain)
    list.forceActiveFocus()
  }
  function accept(index) {
    if (index < 0 || index >= values.length) return
    const key = option, value = values[index]
    close()
    if (key === "more") panel.action(value)
    else panel.set(key, value)
  }
  function highlight(index) {
    list.currentIndex = index
    if (styles) panel.tentativeStyle = values[index] || ""
  }
  onClosed: {
    panel.tentativeStyle = ""
    if (trigger && !panel.confirmation) trigger.forceActiveFocus()
    trigger = null
  }
  enter: Transition {
    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Style.duration(120); easing.type: Easing.OutCubic }
  }
  background: Rectangle {
    radius: Style.cornerRadius
    color: popup.panel.color
    border.color: Util.mix(popup.panel.color, popup.panel.ink, 0.4)
  }
  contentItem: ListView {
    id: list
    clip: true
    focus: true
    model: popup.visible ? popup.values : []
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: 0
    keyNavigationEnabled: false
    Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }
    Keys.onPressed: event => {
      if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) popup.highlight((currentIndex + count - 1) % count)
      else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) popup.highlight((currentIndex + 1) % count)
      else if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) popup.accept(currentIndex)
      else if (event.key === Qt.Key_Escape) popup.close()
      else return
      event.accepted = true
    }
    delegate: Rectangle {
      id: entry
      required property int index
      required property string modelData
      objectName: "entry." + modelData
      readonly property bool chosen: index === popup.current
      readonly property bool reset: popup.actions && modelData === "reset"
      readonly property color ink: reset ? Commons.Color.urgent : chosen ? popup.panel.accent : popup.panel.ink
      width: list.width
      height: popup.cell
      radius: Style.cornerRadius
      color: Util.alpha(popup.panel.accent, ListView.isCurrentItem ? 0.15 : 0)
      Accessible.role: Accessible.MenuItem
      Accessible.name: name.text
      Accessible.selected: chosen
      Accessible.onPressAction: popup.accept(index)
      Rectangle { visible: entry.reset; height: 1; width: parent.width; color: popup.panel.hairline }
      Label {
        x: Style.space(12)
        height: parent.height
        visible: popup.actions
        text: ["󰗊","󰕌","󰑎","󰎟","󰋽","󰇚","󰕒","󰘦","󰦛"][entry.index] || ""
        font.pixelSize: Style.space(17)
        color: entry.ink
      }
      Label {
        id: name
        x: Style.space(popup.actions ? 42 : 12)
        width: parent.width - x - Style.space(popup.styles ? 174 : 36)
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: popup.presets ? -Style.space(10) : 0
        text: popup.actions && entry.modelData === "settingsLanguage"
          ? (popup.panel.opts.settingsLanguage === "ru" ? "English" : "Русский")
          : popup.panel.label(popup.option, entry.modelData)
        color: entry.ink
        font.bold: entry.chosen
      }
      Label {
        visible: popup.presets
        x: name.x
        width: parent.width - x * 2
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Style.space(11)
        text: popup.presets && Config.has(popup.panel.opts.userPresets,entry.modelData)
          ? popup.panel.t("presets") : popup.panel.t("panel." + entry.modelData)
        color: popup.panel.muted
        font.pixelSize: Style.font.bodySmall
      }
      Loader {
        active: popup.styles
        anchors.right: parent.right
        anchors.rightMargin: Style.space(42)
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(125); height: parent.height
        sourceComponent: Item {
          Plugin.LayoutIndicator {
            anchors.centerIn: parent
            options: Object.assign({},popup.panel.opts,{designer:false})
            translations: popup.panel.controller.translations
            labels: popup.panel.labels
            mode: entry.modelData
            animate: false
            scale: Math.min(0.65, parent.width / width, (parent.height - Style.space(10)) / height)
          }
        }
      }
      Label {
        visible: entry.chosen
        height: parent.height
        anchors.right: parent.right
        anchors.rightMargin: Style.space(10)
        text: "󰄬"
        font.pixelSize: Style.space(18)
        color: popup.panel.accent
      }
      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: popup.highlight(entry.index)
        onExited: if (popup.styles) popup.panel.tentativeStyle = ""
        onClicked: popup.accept(entry.index)
      }
    }
  }
}
