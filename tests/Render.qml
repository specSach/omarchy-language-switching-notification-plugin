import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.services as Services
import "Plugin" as Plugin
import "Plugin/settings" as Editor
import "Plugin/Config.js" as Config
import "Plugin/Timeline.js" as Timeline

// Offscreen fixture: no global IPC, no keyboard listeners, no desktop changes.
ShellRoot {
  id: root
  property int frame: 0
  property string out: Quickshell.env("NT_OUTPUT")
  property var preferences: store
  property var translations: strings
  property var automation: ({workspace:"2",days:{}})
  property bool locked:false
  property string layout:"us,ru"
  property var converter:conversion
  Plugin.Selection { id:conversion; host:root }
  property QtObject updates: QtObject {
    property bool unread: true
    property bool available: false
    property string latest: "2.2.0"
    property string installed: ""
    property string problem: ""
    property bool busy: false
    property double checked: 1798770000000
    function markRead() { unread = false }
    function start(install) {
      if (install) installed = latest
      available = !install
    }
  }
  property var options: Config.resolve(store.values, "", "", theme)
  property var codes: ["EN","RU"]
  property var monitors: ["eDP-1"]
  property var applications: ["foot","firefox"]
  property string theme: "catppuccin"
  property bool settingsOpen: true
  property bool ready: false
  function demo() {}
  function preview() {}
  function findText(item, text) {
    if (item.text === text) return item
    for (const child of item.children) {
      const hit = findText(child, text)
      if (hit) return hit
    }
    return null
  }
  function titles(item) {
    if (item.objectName === "titleA" || item.objectName === "titleB") return [item]
    let result = []
    for (const child of item.children) result = result.concat(titles(child))
    return result
  }
  Plugin.PluginStrings { id: strings; preference: root.options.uiLanguage }
  Plugin.Preferences { id: store; directory: root.out + "/" }
  WatchedFile { id:manifest; path:decodeURIComponent(Qt.resolvedUrl("Plugin/manifest.json").toString().replace(/^file:\/\//,"")) }
  Services.PluginRegistry {
    id:registry
    pluginsDir:root.out+"/plugins"
    property var mock:({bar:{layout:{centerEnd:[{id:"omarchy.keyboard-layout",settings:{custom:true}}]}},plugins:[{id:"osd.language_nt"}]})
    shellConfigProvider:() => mock
    shellConfigMutator:fn => fn(mock)
  }
  function lifecycle() {
    const id = "osd.language_nt", stock = "omarchy.keyboard-layout"
    registry.installedPlugins = {[id]:JSON.parse(manifest.text),[stock]:{id:stock,kinds:["bar-widget"],__isFirstParty:true}}
    for (let i=0;i<2;++i) {
      registry.setEnabled(id,true)
      registry.setEnabled(id,true)
      const entries = registry.mock.bar.layout.centerEnd
      interactions.check(entries.length === 1 && entries[0].id === id && registry.isEnabled(id),"replace in place")
      registry.setEnabled(id,false)
      interactions.check(entries.length === 1 && entries[0].id === stock && entries[0].settings.custom &&
        !registry.isEnabled(id) && registry.isEnabled(stock),"restore stock widget")
    }
  }
  WatchedFile { id: dark; path: Quickshell.env("OMARCHY_PATH") + "/themes/catppuccin/colors.toml" }
  WatchedFile { id: light; path: Quickshell.env("OMARCHY_PATH") + "/themes/catppuccin-latte/colors.toml" }
  FloatingWindow {
    implicitWidth: 956
    implicitHeight: 722
    Rectangle {
      id: scene
      readonly property string lightColors: light.text
      anchors.fill: parent
      color: Util.mix(Commons.Color.background, Commons.Color.accent, 0.1)
      Plugin.SettingsPane {
        id: pane
        visible: root.frame < 4 || root.frame === 33 || root.frame > 100
        width: preferredWidth
        height: preferredHeight
        anchors.centerIn: parent
        controller: root
      }
      Interactions { id: interactions; panel: pane }
      Loader {
        anchors.fill: parent
        focus: active
        active: pane.placing
        sourceComponent: Editor.DragSurface { panel: pane; desktopMode: true; focus:true }
      }
      Rectangle {
        id: gallery
        visible: !pane.visible && root.frame < 33
        anchors.centerIn: parent
        width: 840
        height: 640
        color: scene.color
        Grid {
          anchors.centerIn: parent
          rows: 10
          columns: 2
          flow: Grid.TopToBottom
          Repeater {
            model: Config.styles
            Item {
              required property string modelData
              width: 420
              height: 63
              Text {
                anchors.verticalCenter: parent.verticalCenter
                x: 24
                textFormat: Text.PlainText
                text: modelData[0].toUpperCase() + modelData.slice(1)
                color: Commons.Color.foreground
                font.family: Style.font.family
                font.pixelSize: 14
              }
              Plugin.LayoutIndicator {
                id: card
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: 52
                options: root.options
                mode: parent.modelData
                labels: root.codes
                selection: root.frame >= 10 && root.frame < 21 ? 1 : 0
                translations: strings
                expanded: root.frame >= 6 && root.frame < 25
                scale:Math.min(1,60/height)
                onImplicitWidthChanged: if (root.ready && (implicitWidth > 310 || implicitWidth < 1)) console.error("Bad width", mode)
              }
            }
          }
        }
      }
      Rectangle {
        id: locks
        visible: root.frame >= 34 && root.frame < 36
        anchors.centerIn: parent
        width: 400
        height: 320
        color: scene.color
        Column {
          anchors.centerIn: parent
          spacing: 18
          Repeater {
            model: 3
            Plugin.LayoutIndicator {
              required property int index
              anchors.horizontalCenter: parent.horizontalCenter
              options: root.options
              translations: strings
              rows: index === 2 ? ["caps","num"] : [index ? "num" : "caps"]
              caps: index === 0
              num: index !== 0
              onImplicitWidthChanged: if (root.ready && (implicitWidth > 395 || implicitWidth < 1)) console.error("Bad width", index)
            }
          }
        }
      }
      Rectangle {
        id: motion
        visible: root.frame >= 36 && root.frame <= 100
        anchors.centerIn: parent
        color: scene.color
        width: 400
        height: 224
        Plugin.LayoutIndicator {
          id: stack
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.margins: 34
          options: root.options
          mode: "typography"
          translations: strings
          labels: root.codes
          selection: root.frame >= 60 && root.frame < 74 ? 0 : 1
          rows: root.frame < 42 ? ["caps"] : root.frame < 52 ? ["caps","layout"]
            : root.frame < 60 ? ["caps","layout","num"] : root.frame < 68 ? ["caps","num","layout"]
            : root.frame < 80 ? ["num","layout"] : root.frame < 90 ? ["layout"] : ["layout","caps"]
          caps: root.frame < 80
          num: true
        }
      }
    }
  }
  Timer {
    interval: 450; running: true
    onTriggered: {
      Style.cornerRadius = 10
      Style.reduceMotion = false
      Commons.Color.loadShell("")
      Commons.Color.loadColors(dark.text)
      root.lifecycle()
      root.ready = true
      tick.start()
    }
  }
  Timer {
    id: tick
    // Let the theme and the lock row tints both settle after switching back
    // from the light gallery before capturing the reference preview.
    interval: root.frame >= 120 ? 140 : root.frame === 33 ? 620
      : root.frame < 5 || (root.frame >= 32 && root.frame <= 36) || root.frame > 100 ? 320 : 24
    onTriggered: {
      const target = pane.visible ? scene : locks.visible ? locks : motion.visible ? motion : gallery
      if (root.frame <= 102 && strings.language !== Quickshell.env("NT_EXPECTED")) console.error("Bad locale", strings.language)
      if (pane.visible && root.frame <= 102) {
        const english = (Quickshell.env("NT_EXPECTED") === "en") !== (root.frame > 100)
        if (!root.findText(pane, english ? "Advanced" : "Расширенный") ||
            pane.t("uiLanguage") !== (english ? "Indicator language" : "Язык индикатора"))
          console.error("Bad locale: settings", root.frame)
        if ((root.frame === 33 || root.frame === 101) &&
            (pane.tab !== 3 || !root.findText(pane, strings.t("on")) || !root.findText(pane, strings.t("off"))))
          console.error("Bad locale: lock preview", root.frame)
      }
      if (motion.visible) {
        const labels = root.titles(stack)
        if (labels.length !== 2) console.error("Bad width: missing Typography labels")
        if (!labels.some(label => label.text === strings.t(stack.selection ? "lang.RU" : "lang.EN")))
          console.error("Bad title", root.frame)
        for (const label of labels) {
          if (label.truncated || label.contentWidth > label.width + 1)
            console.error("Bad width", label.text, root.frame)
        }
      }
      target.grabToImage(image => {
        const path = root.out + "/" + String(root.frame).padStart(2, "0") + ".png"
        if (!image.saveToFile(path)) console.error("Could not save frame", path)
        if ([103,104,108,113,134,195].includes(root.frame)) interactions.capture(path)
        ++root.frame
        if (root.frame === 1) {
          interactions.check(pane.basic && pane.section === "quick","default simple mode")
          interactions.check(!interactions.named(pane,"sidebar").visible,"simple mode hides navigation")
          const scroll = interactions.named(pane,"settingsScroll")
          interactions.check(scroll.contentHeight <= scroll.height+1,"essentials fit at default size: "+scroll.contentHeight+"/"+scroll.height)
          interactions.click("advancedMode")
          interactions.check(!pane.basic && pane.currentPage === "appearance","advanced header switch")
        }
        if (root.frame >= 103 && interactions.step(root.frame - 103)) {
          console.log("NT_RENDER_OK"); Qt.quit(); return
        }
        if (root.frame === 101) {
          const button = root.findText(pane, root.options.settingsLanguage === "ru" ? "EN" : "RU")
          if (!button || !button.clicked) { console.error("Bad locale: missing switch"); Qt.quit(); return }
          button.clicked()
        }
        if (root.frame === 102) pane.tab = 0
        if (root.frame > 1 && root.frame < 4) pane.tab = root.frame === 3 ? 4 : root.frame
        if (root.frame === 32) Commons.Color.loadColors(light.text)
        if (root.frame === 33) { Commons.Color.loadColors(dark.text); pane.tab = 3 }
        if (root.frame === 35) { Style.reduceMotion = true; Commons.Color.loadColors(light.text) }
        if (root.frame === 36) { Style.reduceMotion = false; Commons.Color.loadColors(dark.text) }
        tick.restart()
      })
    }
  }
}
