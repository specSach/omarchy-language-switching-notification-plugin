import QtQuick
import qs.Commons
import "../Config.js" as Config

Flow {
  id: chooser
  required property var panel
  required property string selectedIcon
  signal chosen(string icon)
  width: parent.width
  Repeater {
    model: Config.icons
    Action {
      required property string modelData
      width: height
      icon: modelData
      tip: chooser.panel.t("glyphs")+" "+icon
      selected: chooser.selectedIcon === icon
      onClicked: chooser.chosen(icon)
      onActiveFocusChanged: chooser.panel.follow(this)
    }
  }
}
