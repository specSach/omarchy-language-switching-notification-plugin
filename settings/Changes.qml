import QtQuick
import qs.Commons
import "../Config.js" as Config
import "Guide.js" as Guide

Column {
  id:changes
  required property var panel
  readonly property bool recent:panel.section === "recentChanges"
  readonly property var entries: {
    const now = panel.prefs.values
    if (!recent) return Guide.differences(Config.resolve(now),panel.defaults,512)
    const list = []
    let data = now
    for (const entry of panel.prefs.journal) {
      list.push(...Guide.differences(Config.resolve(data),Config.resolve(entry.data),40-list.length))
      data = entry.data
      if (list.length >= 40) break
    }
    return list
  }
  Action {
    width:parent.width; alignLeft:true
    icon:"󰋚"; text:changes.panel.t(changes.recent ? "history" : "recentChanges")
    onClicked:changes.panel.navigate(changes.recent ? "history" : "recentChanges")
  }
  Label { visible:!changes.entries.length; text:changes.panel.t("noEdits"); color:changes.panel.muted }
  Repeater {
    model:changes.entries
    Action {
      required property var modelData
      readonly property var path:modelData.path
      readonly property string key:path.length === 3 ? path[2] : path[0]
      readonly property string group:path[0] === "profiles" ? "apps" : path[0]
      readonly property string name:path.length > 1 ? changes.panel.t(group)+" › "+path[1]+(path.length > 2 ? " › "+changes.panel.t(key) : "") : changes.panel.t(key === "parts" ? "partOrder" : key)
      width:parent.width; height:Math.max(changes.panel.rowHeight,caption.implicitHeight+Style.space(12))
      Accessible.name:caption.text
      onActiveFocusChanged:changes.panel.follow(this)
      Label {
        id:caption
        x:Style.space(8); width:parent.width-2*x; anchors.verticalCenter:parent.verticalCenter
        wrapMode:Text.Wrap; font.pixelSize:Style.font.body
        text:parent.name+"   ·   "+changes.panel.format(parent.key,parent.modelData.from)+" → "+changes.panel.format(parent.key,parent.modelData.to)
      }
      onClicked:{
        if (path.length > 1 && ["profiles","screens","workspaces","languages"].includes(path[0]))
          changes.panel.navigate("profile",path[0],path[1])
        else if (path[0] === "themes") changes.panel.navigate("themes")
        else if (path[0] === "userPresets") changes.panel.navigate("presets")
        else if (key === "settingsLanguage") changes.panel.navigate("interfacePage")
        else changes.panel.openKey(key)
      }
    }
  }
}
