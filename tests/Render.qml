import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "Plugin" as Plugin
import "Plugin/Config.js" as Config

// Offscreen fixture: no global IPC, no keyboard listeners, no desktop changes.
ShellRoot {
  id: root
  property int frame: 0
  property string out: Quickshell.env("NT_OUTPUT")
  property var preferences: store
  property var translations: strings
  property var options: Config.resolve(store.values, "")
  property var codes: ["EN","RU"]
  property var monitors: ["eDP-1"]
  property bool settingsOpen: true
  property bool ready: false
  function demo() {}
  function preview() {}
  Translations { id: strings; directory: Qt.resolvedUrl("Plugin/i18n") }
  Plugin.Preferences { id: store; directory: root.out + "/" }
  WatchedFile { id: dark; path: Quickshell.env("OMARCHY_PATH") + "/themes/catppuccin/colors.toml" }
  WatchedFile { id: light; path: Quickshell.env("OMARCHY_PATH") + "/themes/catppuccin-latte/colors.toml" }
  FloatingWindow {
    implicitWidth: 700
    implicitHeight: 700
    Rectangle {
      id: scene
      anchors.fill: parent
      color: Util.mix(Commons.Color.background, Commons.Color.accent, 0.1)
      Plugin.SettingsPane {
        id: pane
        visible: root.frame < 4 || root.frame === 33
        width: 620
        height: 630
        anchors.centerIn: parent
        controller: root
      }
      Rectangle {
        id: gallery
        visible: !pane.visible && root.frame < 33
        anchors.centerIn: parent
        width: 600
        height: 440
        color: scene.color
        Column {
          anchors.centerIn: parent
          spacing: 10
          Repeater {
            model: Config.styles
            Item {
              required property string modelData
              width: 540
              height: 70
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
                anchors.horizontalCenterOffset: 68
                options: root.options
                mode: parent.modelData
                labels: root.codes
                selection: root.frame >= 10 && root.frame < 21 ? 1 : 0
                caption: strings.t("layout")
                languageName: strings.t(selection ? "lang.RU" : "lang.EN")
                expanded: root.frame >= 6 && root.frame < 25
                onImplicitWidthChanged: if (root.ready && (implicitWidth > 385 || implicitWidth < 1)) console.error("Bad width", mode)
              }
            }
          }
        }
      }
      Rectangle {
        id: locks
        visible: root.frame >= 34
        anchors.centerIn: parent
        width: 400
        height: 320
        color: scene.color
        Column {
          anchors.centerIn: parent
          spacing: 18
          Repeater {
            model: 3
            Plugin.LockIndicator {
              required property int index
              anchors.horizontalCenter: parent.horizontalCenter
              options: root.options
              translations: strings
              notice: ({kind: index ? "num" : "caps", both: index === 2,
                device: {capsLock: index === 0, numLock: index !== 0}})
              onImplicitWidthChanged: if (root.ready && (implicitWidth > 395 || implicitWidth < 1)) console.error("Bad width", index)
            }
          }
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
      root.ready = true
      tick.start()
    }
  }
  Timer {
    id: tick
    interval: root.frame < 5 || root.frame >= 32 ? 320 : 24
    onTriggered: {
      const target = pane.visible ? scene : locks.visible ? locks : gallery
      target.grabToImage(image => {
        const path = root.out + "/" + String(root.frame).padStart(2, "0") + ".png"
        if (!image.saveToFile(path)) console.error("Could not save frame", path)
        if (++root.frame === 36) { console.log("NT_RENDER_OK"); Qt.quit(); return }
        if (root.frame < 4) pane.tab = root.frame
        if (root.frame === 32) Commons.Color.loadColors(light.text)
        if (root.frame === 33) { Commons.Color.loadColors(dark.text); pane.tab = 4 }
        if (root.frame === 35) { Style.reduceMotion = true; Commons.Color.loadColors(light.text) }
        tick.restart()
      })
    }
  }
}
