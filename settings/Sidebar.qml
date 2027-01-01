import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons

Item {
  id: sidebar
  required property var panel
  readonly property var pages: panel.tabs
  property var folded: []
  readonly property var groups: [
    ["groupQuick","quick","favorites","search","changed"],
    ["groupDesign","appearance","designer","motion","position"],
    ["groupRules","behavior","cursor","apps","indicators","bar","sounds"],
    ["groupPersonal","profileList","presets","gallery"],
    ["groupTools","interfacePage","tools","diagnostics","news","about"]
  ]
  readonly property var icons: ({quick:"󰒓",favorites:"󰓎",search:"󰍉",changed:"󰋚",appearance:"󰏘",designer:"󰅩",
    motion:"󱖏",position:"󰍹",behavior:"󰒓",cursor:"󰗧",apps:"󰉋",indicators:"󰌌",bar:"󰍹",sounds:"󰕾",
    profileList:"󰕰",presets:"󰸖",gallery:"󰋩",interfacePage:"󰒓",tools:"󰔷",diagnostics:"󰓙",news:"󰎟",about:"󰋽"})
  readonly property var entries: panel.basic ? ["quick","cursor","favorites","bar","sounds","search","interfacePage","about"]
    : groups.reduce((list,g) => list.concat(panel.narrow ? g.slice(1) : folded.includes(g[0]) ? [g[0]] : g),[])
  function choose(key) {
    if (key.startsWith("group")) {
      folded = folded.includes(key) ? folded.filter(k => k !== key) : folded.concat(key)
    } else if (key === "search") panel.search()
    else if (pages.includes(key)) go(pages.indexOf(key))
    else {
      const tab = ["cursor"].includes(key) ? 1 : key === "sounds" ? 3 :
        ["apps","bar","profileList","diagnostics","tools","news","about"].includes(key) ? 4 : 0
      panel.go(tab,key)
    }
  }
  function go(i) {
    panel.go((i + pages.length) % pages.length,"")
    shortcuts.itemAt(entries.indexOf(pages[panel.tab]))?.forceActiveFocus()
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
    id: secondary
    y: Style.space(6)
    x: Style.space(10)
    width: parent.width - 2*x
    Repeater {
      id: shortcuts
      model: sidebar.entries
      Action {
        required property int index
        required property string modelData
        width: parent.width
        readonly property bool group:modelData.startsWith("group")
        height: Style.space(group ? 26 : sidebar.panel.opts.density === "comfortable" ? 36 : 28)
        icon: group ? sidebar.folded.includes(modelData) ? "󰅂" : "󰅀" : sidebar.icons[modelData]
        selected: (sidebar.panel.section || sidebar.pages[sidebar.panel.tab]) === modelData
        activeFocusOnTab: selected || activeFocus || index === 0
        Keys.onDownPressed:shortcuts.itemAt((index+1)%shortcuts.count).forceActiveFocus()
        Keys.onUpPressed:shortcuts.itemAt((index+shortcuts.count-1)%shortcuts.count).forceActiveFocus()
        alignLeft: !sidebar.panel.narrow
        text: alignLeft ? group ? sidebar.panel.t(modelData).toUpperCase() :
          sidebar.panel.t(["cursor","quick"].includes(modelData) ? modelData+"Nav" : modelData) : ""
        tip: sidebar.panel.t(modelData) + (sidebar.pages.includes(modelData) ? "  Ctrl+"+(sidebar.pages.indexOf(modelData)+1) : modelData === "search" ? "  Ctrl+F" : "")
        function scrollIntoView() {
          const top = secondary.y+y
          scroller.contentY = Math.max(top+height-scroller.height, Math.min(scroller.contentY,top))
        }
        onActiveFocusChanged: if (activeFocus) scrollIntoView()
        onSelectedChanged: if (selected) Qt.callLater(scrollIntoView)
        textSize: group ? Style.font.bodySmall : Style.font.body
        ink: selected ? sidebar.panel.accent : group ? sidebar.panel.muted : sidebar.panel.ink
        onClicked: sidebar.choose(modelData)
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
