import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import "Navigation.js" as Nav

Item {
  id: sidebar
  required property var panel
  objectName: "sidebar"
  readonly property var entries: Nav.groups.concat([
    {label:"favorites",icon:"󰓎"}, {label:"changed",icon:"󰋚"}, {label:"diagnostics",icon:"󰓙"}
  ])
  function go(i) {
    panel.openPage(panel.tabs[i])
    const index = Nav.groups.findIndex(group => group.label === panel.category?.label)
    if (index >= 0) shortcuts.itemAt(index)?.forceActiveFocus()
  }
  Rectangle { width: 1; height: parent.height; x: parent.width - 1; color: sidebar.panel.hairline }
  Flickable {
    id: scroller
    anchors.fill: parent
    anchors.bottomMargin: status.height + Style.space(14)
    clip: true
    contentWidth: width
    contentHeight: column.y + column.height
    boundsBehavior: Flickable.StopAtBounds
    Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }
    Column {
      id: column
      y: Style.space(12); x: Style.space(10)
      width: parent.width - 2*x
      spacing: Style.space(5)
      Repeater {
        id: shortcuts
        model: sidebar.entries
        Action {
          required property int index
          required property var modelData
          readonly property string page: modelData.tabs ? modelData.tabs[0][0] : modelData.label
          readonly property int shortcut: sidebar.panel.tabs.indexOf(page)
          objectName: "nav." + page
          width: parent.width
          height: Style.space(sidebar.panel.opts.density === "comfortable" ? 43 : sidebar.panel.opts.density === "compact" ? 32 : 38)
          icon: modelData.icon
          selected: modelData.tabs ? sidebar.panel.category?.label === modelData.label &&
            !["favorites","changed","diagnostics","recentChanges"].includes(sidebar.panel.section)
            : sidebar.panel.section === page || (page === "changed" && sidebar.panel.section === "recentChanges")
          activeFocusOnTab: selected || activeFocus
          Keys.onDownPressed: shortcuts.itemAt((index+1)%shortcuts.count).forceActiveFocus()
          Keys.onUpPressed: shortcuts.itemAt((index+shortcuts.count-1)%shortcuts.count).forceActiveFocus()
          alignLeft: !sidebar.panel.narrow
          text: alignLeft ? sidebar.panel.t(modelData.label) : ""
          tip: sidebar.panel.t(modelData.label) + (shortcut < 0 ? "" : "  Ctrl+"+(shortcut+1))
          textSize: Style.font.body
          onClicked: sidebar.panel.openPage(page)
          function scrollIntoView() {
            const top = column.y+y
            scroller.contentY = Math.max(top+height-scroller.height, Math.min(scroller.contentY,top))
          }
          onActiveFocusChanged: if (activeFocus) scrollIntoView()
          onSelectedChanged: if (selected) Qt.callLater(scrollIntoView)
          Rectangle {
            visible: parent.index === Nav.groups.length
            y: -Style.space(3); height: 1; width: parent.width
            color: sidebar.panel.hairline
          }
        }
      }
      Action {
        visible: sidebar.panel.updates.available && sidebar.panel.section !== "about"
        width: parent.width
        alignLeft: !sidebar.panel.narrow
        selected: true
        icon: "󰚰"
        text: alignLeft ? "v"+sidebar.panel.updates.latest : ""
        tip: sidebar.panel.t("updateReady")
        onClicked: sidebar.panel.navigate("about")
      }
    }
  }
  SaveStatus {
    id: status
    panel: sidebar.panel
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Style.space(10)
    anchors.horizontalCenter: parent.horizontalCenter
    width: parent.width - Style.space(20)
  }
}
