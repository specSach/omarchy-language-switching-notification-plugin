import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Local

Item {
  id: root
  required property var controller
  PanelWindow {
    id: win
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "omarchy-keyboard-panel"
    Rectangle {
      anchors.fill: parent
      LayoutMirroring.enabled: root.controller.translations.rtl
      LayoutMirroring.childrenInherit: true
      color: Util.alpha(Commons.Color.background, 0.47)
      MouseArea { anchors.fill: parent; onClicked: root.controller.settingsOpen = false }
      Local.SettingsPane {
        anchors.centerIn: parent
        width: Math.min(parent.width - Style.space(24), Style.space(620))
        height: Math.min(parent.height - Style.space(36), Style.space(672))
        controller: root.controller
        focus: true
        Keys.onEscapePressed: root.controller.settingsOpen = false
      }
    }
  }
}
