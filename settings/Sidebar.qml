import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons

Item {
  id: sidebar
  required property var panel
  readonly property var pages: ["appearance", "position", "motion", "indicators", "behavior"]
  function go(i) {
    if (panel.section) panel.navigate("")
    panel.tab = (i + pages.length) % pages.length
    buttons.itemAt(panel.tab).forceActiveFocus()
  }
  Rectangle { width: 1; height: parent.height; x: parent.width - 1; color: sidebar.panel.hairline }
  Flickable {
    id: scroller
    anchors.fill: parent
    anchors.bottomMargin: status.height + Style.space(14)
    clip: true
    contentWidth: width
    contentHeight: secondary.y + secondary.height
    boundsBehavior: Flickable.StopAtBounds
    Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }
  Column {
    id: primary
    x: Style.space(10)
    y: Style.space(sidebar.panel.shortPanel ? 8 : 16)
    width: parent.width - 2 * x
    spacing: Style.space(4)
    Repeater {
      id: buttons
      model: sidebar.pages
      Action {
        required property int index
        required property string modelData
        width: parent.width
        height: Style.space(sidebar.panel.shortPanel ? 34 : 32)
        selected: sidebar.panel.tab === index && !sidebar.panel.section
        onActiveFocusChanged: if (activeFocus) scroller.contentY = 0
        alignLeft: !sidebar.panel.narrow
        icon: ["󰏘", "󰍹", "󱖏", "󰌌", "󰒓"][index]
        text: alignLeft ? sidebar.panel.t(modelData) : ""
        tip: sidebar.panel.t(modelData) + "  Ctrl+" + (index + 1)
        activeFocusOnTab: sidebar.panel.tab === index || activeFocus
        Accessible.role: Accessible.PageTab
        Accessible.selected: selected
        onClicked: sidebar.go(index)
        Keys.onDownPressed: sidebar.go(index + 1)
        Keys.onUpPressed: sidebar.go(index - 1)
      }
    }
  }
  Column {
    id: secondary
    y: primary.y + primary.height + Style.space(8)
    x: Style.space(10)
    width: parent.width - 2*x
    Repeater {
      id: shortcuts
      model: ["favorites","bar","sounds","apps","presets","gallery","tools","search","news","about"]
      Action {
        required property int index
        required property string modelData
        width: parent.width
        height: Style.space(sidebar.panel.shortPanel ? 32 : 28)
        icon: ["󰓎","󰍹","󰕾","󰉋","󰸖","󰋩","󰒓","󰍉","󰎟","󰋽"][index]
        selected: sidebar.panel.section === modelData
        activeFocusOnTab: index === 0 || activeFocus
        Keys.onDownPressed:shortcuts.itemAt((index+1)%shortcuts.count).forceActiveFocus()
        Keys.onUpPressed:shortcuts.itemAt((index+shortcuts.count-1)%shortcuts.count).forceActiveFocus()
        alignLeft: !sidebar.panel.narrow
        text: alignLeft ? sidebar.panel.t(modelData) : ""
        tip: sidebar.panel.t(modelData) + (modelData === "search" ? "  Ctrl+F" : modelData === "about" && sidebar.panel.updates.available ? " · "+sidebar.panel.t("updateReady") : "")
        onActiveFocusChanged: if (activeFocus) {
          const top = secondary.y+y
          scroller.contentY = Math.max(top+height-scroller.height, Math.min(scroller.contentY,top))
        }
        textSize: Style.font.body
        ink: sidebar.panel.section === modelData ? sidebar.panel.accent : sidebar.panel.muted
        onClicked: if (modelData === "search") sidebar.panel.search(); else sidebar.panel.navigate(modelData)
        Rectangle {
          readonly property bool badge: parent.modelData === "news" && !sidebar.panel.narrow
          visible: parent.modelData === "news" ? sidebar.panel.updates.unread : parent.modelData === "about" && sidebar.panel.updates.available && !updateLink.visible
          anchors.right: parent.right
          anchors.rightMargin: Style.space(sidebar.panel.narrow ? 2 : 8)
          anchors.verticalCenter: parent.verticalCenter
          anchors.verticalCenterOffset: sidebar.panel.narrow ? -Style.space(9) : 0
          width: Style.space(badge ? 36 : 7); height: Style.space(badge ? 18 : 7)
          radius: badge ? Math.min(Style.cornerRadius,Style.space(5)) : width/2
          color: badge ? Util.alpha(sidebar.panel.accent,0.17) : sidebar.panel.accent
          Label {
            visible: parent.badge; anchors.centerIn: parent
            text: "NEW"; color: sidebar.panel.accent; font.bold: true; font.pixelSize: Style.font.bodySmall
          }
        }
      }
    }
    Action {
      id: updateLink
      visible: sidebar.panel.updates.available && sidebar.height >= Style.space(472) && sidebar.panel.section !== "about"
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
  Action {
    id: status
    readonly property var prefs: sidebar.panel.prefs
    readonly property string message: prefs.problem ? sidebar.panel.t("error")
      : prefs.saving ? sidebar.panel.t("panel.saving")
      : hide.running && prefs.notice ? sidebar.panel.t("panel." + prefs.notice) : sidebar.panel.t("panel.saved")
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Style.space(10)
    anchors.horizontalCenter: parent.horizontalCenter
    width: parent.width - Style.space(20)
    alignLeft: !sidebar.panel.narrow
    textSize: Style.font.bodySmall
    text: alignLeft ? message : ""
    icon: prefs.problem ? "󰗖" : prefs.saving ? "󰠘" : "󰗡"
    ink: prefs.problem ? Commons.Color.warning : sidebar.panel.muted
    readonly property string description: prefs.problem || (prefs.notice ? sidebar.panel.t(prefs.notice) : sidebar.panel.t("autosave"))
    tip: details.visible ? "" : description
    Accessible.name: message
    Accessible.description: description
    onClicked: details.visible = !details.visible
    onActiveFocusChanged: if (!activeFocus) details.visible = false
    Rectangle {
      id: details
      visible: false
      width: Math.min(sidebar.panel.width - Style.space(40), Style.space(340))
      height: info.implicitHeight + Style.space(24)
      anchors.bottom: parent.top
      color: sidebar.panel.color
      border.color: sidebar.panel.accent
      radius: Style.cornerRadius
      Label {
        id: info
        width: parent.width - Style.space(24)
        anchors.centerIn: parent
        wrapMode: Text.Wrap
        maximumLineCount: 6
        text: status.description
      }
    }
    Connections {
      target: status.prefs
      function onNoticeChanged() { details.visible = false; hide.restart() }
      function onProblemChanged() { details.visible = !!status.prefs.problem; hide.restart() }
    }
    Timer { id: hide; interval: 3800; onTriggered: details.visible = false }
  }
}
