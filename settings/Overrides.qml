import QtQuick
import qs.Commons
import "../Config.js" as Config

Column {
  id:root
  required property var panel
  width:parent.width
  readonly property var keys: {
    const active = new Set()
    for (const [group,id] of panel.contextLayers) {
      if (!id) continue
      const values = group === "profiles" ? Config.rule(panel.prefs.values,id) : panel.prefs.values[group]?.[id]
      for (const key of Object.keys(values || {})) active.add(key)
    }
    return [...active]
  }
  Label { visible:!root.keys.length; text:root.panel.t("noOverrides"); color:root.panel.muted; font.pixelSize:Style.font.body }
  Repeater {
    model:root.keys
    Action {
      required property string modelData
      readonly property var origin:root.panel.sourceFor(modelData)
      text:!origin ? "" : root.panel.t(modelData === "parts" ? "partOrder" : modelData)+" · "+origin.id+" → "+root.panel.format(modelData,origin.value)
      tip:text
      width:parent.width; alignLeft:true
      onClicked:root.panel.explain(modelData)
      onActiveFocusChanged:root.panel.follow(this)
    }
  }
}
