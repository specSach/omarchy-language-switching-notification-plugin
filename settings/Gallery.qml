import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import ".." as Plugin
import "../Config.js" as Config

Column {
  id: gallery
  objectName:"galleryView"
  required property var panel
  property string status:""
  property string operation:""
  property string confirm:""
  property var items: Config.gallery(Config.parse(bundled.text)) || {}
  spacing:Style.space(6)
  readonly property string root:decodeURIComponent(Qt.resolvedUrl("../").toString().replace(/^file:\/\//,""))
  WatchedFile { id:bundled; path:gallery.root+"gallery.json" }
  function run(action) {
    if (worker.running) return
    operation = action
    status = ""
    let data = ""
    if (action === "decode") {
      data = Quickshell.clipboardText.trim()
      if (!/^NT3\.[a-zA-Z0-9_-]{1,22000}$/.test(data)) { status = "invalid"; return }
    } else if (action === "encode") data = JSON.stringify({"OSD_nt":Config.snapshot(panel.opts)})
    worker.command = ["python3","-I",root+"helpers/gallery.py",action]
    worker.running = true
    if (data) worker.write(data+"\n")
  }
  Process {
    id:worker
    stdinEnabled:true
    stdout:StdioCollector { id:response; waitForEnd:true }
    onExited:code => {
      gallery.status = gallery.operation === "fetch" ? "offline" : "invalid"
      if (code !== 0) return
      let data
      try { data = JSON.parse(response.text) } catch (_) { return }
      if (gallery.operation === "encode" && data.code) {
        Quickshell.clipboardText = data.code
        gallery.status = "copied"
        return
      }
      const items = Config.gallery(data.items)
      if (!items) { gallery.status = "invalid"; return }
      gallery.items = gallery.operation === "fetch" ? items : Object.assign({},items,gallery.items,items)
      gallery.confirm = ""
      gallery.status = gallery.operation === "fetch" ? "online" : "preview"
    }
  }
  Timer { interval:8500; running:worker.running; onTriggered:worker.running = false }
  Flow {
    width:parent.width; enabled:!worker.running
    Action { text:gallery.panel.t("online"); icon:"󰑓"; onClicked:gallery.run("fetch") }
    Action { text:gallery.panel.t("share"); onClicked:gallery.run("encode") }
    Action { text:gallery.panel.t("pasteCode"); onClicked:gallery.run("decode") }
  }
  Label {
    width:parent.width; wrapMode:Text.Wrap; color:gallery.panel.muted
    text:gallery.panel.t(worker.running ? "checking" : gallery.status || "galleryHint")
  }
  Repeater {
    model:Object.keys(gallery.items)
    Rectangle {
      id:tile
      required property string modelData
      readonly property var design:gallery.items[modelData]
      readonly property var old:gallery.panel.opts.userPresets[modelData]
      readonly property bool same:JSON.stringify(old) === JSON.stringify(design)
      width:parent.width; height:Style.space(106)
      radius:Style.cornerRadius; color:Util.alpha(gallery.panel.accent,0.07)
      Item {
        width:parent.width*0.39; height:parent.height
        Plugin.LayoutIndicator {
          options:Object.assign({},gallery.panel.opts,tile.design)
          labels:gallery.panel.labels; translations:gallery.panel.controller.translations
          anchors.centerIn:parent
          scale:Math.min(1,(parent.width-12)/width,(parent.height-12)/height)
        }
      }
      Column {
        width:parent.width*0.61; anchors.right:parent.right; anchors.verticalCenter:parent.verticalCenter
        Label { width:parent.width; text:tile.modelData; font.bold:true }
        Flow {
          width:parent.width
          Action {
            text:gallery.panel.t("compare"); textSize:Style.font.bodySmall
            onClicked:{
              const settings = Object.assign({},tile.design)
              delete settings.presetIcon
              gallery.panel.stage(settings)
            }
          }
          Action {
            textSize:Style.font.bodySmall
            text:gallery.panel.t(tile.same ? "panel.saved" : gallery.confirm === tile.modelData ? "replacePreset" : tile.old ? "install" : "save")
            enabled:!tile.same; selected:enabled
            onClicked:{
              if (tile.old && gallery.confirm !== tile.modelData) { gallery.confirm = tile.modelData; return }
              gallery.panel.mapValue("userPresets",tile.modelData,tile.design)
              gallery.confirm = ""
            }
          }
        }
      }
    }
  }
}
