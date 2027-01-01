import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../Config.js" as Config
import "../Releases.js" as Releases

Column {
  id: library
  required property var panel
  readonly property var opts: panel.opts
  readonly property string section: panel.section
  readonly property string theme: panel.controller.theme || ""
  readonly property string map: section === "apps" ? "profiles" : ["languages","workspaces"].includes(section) ? section : "screens"
  readonly property var identifiers: map === "profiles" ? panel.applicationNames : map === "languages" ? panel.labels
    : map === "workspaces" ? [panel.controller.automation?.workspace || "1"] : panel.controller.monitors
  readonly property string repo: Releases.repo
  property string draft: ""
  property string glyph: Config.icons[0]
  property string editing: ""
  property bool copying: false
  property bool copied: false
  property string error: ""
  function save() {
    const name = draft.trim()
    if (!Config.validName(name)) { error = panel.t("invalid"); return }
    if ((editing !== name || copying) && Config.has(opts.userPresets,name)) { error = panel.t("nameTaken"); return }
    const data = Object.assign({},opts.userPresets)
    const item = Object.assign({},editing ? data[editing] : Config.snapshot(opts), {presetIcon:glyph})
    if (editing && !copying) delete data[editing]
    data[name] = item
    if (panel.prefs.update("userPresets",data)) cancel()
  }
  function cancel() { editing = ""; copying = false; draft = ""; glyph = Config.icons[0]; error = "" }
  function edit(name,copy) {
    editing = name
    copying = copy
    draft = copy ? name.slice(0,32)+" 2" : name
    glyph = opts.userPresets[name]?.presetIcon || Config.icons[0]
    panel.reveal(nameField)
  }
  component Note: Label {
    width: parent.width - Style.space(18)
    x: Style.space(9)
    topPadding: Style.space(8); bottomPadding: topPadding
    wrapMode: Text.Wrap
    font.pixelSize: Style.font.body
    color: library.panel.muted
  }
  component Link: Action {
    width: parent.width
    alignLeft: true
    onActiveFocusChanged: library.panel.follow(this)
  }
  component Small: Action {
    width: height
    onActiveFocusChanged: library.panel.follow(this)
  }
  Column {
    width: parent.width
    visible: library.section === "presets"
    Link { icon:"󰋩"; text:library.panel.t("gallery"); onClicked:library.panel.navigate("gallery") }
    Field {
      id: nameField
      panel: library.panel
      option: "name"
      limit: 36
      immediate: true
      value: library.draft
      placeholder: panel.t("name")
      onCommit: text => { library.draft = text; library.error = "" }
      onReset: library.cancel()
    }
    IconChooser { panel: library.panel; selectedIcon: library.glyph; onChosen: icon => library.glyph = icon }
    Link {
      icon: "󰠘"
      selected: true
      text: library.panel.t(library.editing ? (library.copying ? "duplicate" : "save") : "newPreset")
      onClicked: library.save()
    }
    Note { visible: !!library.error; text: library.error; color: Commons.Color.warning }
    Repeater {
      model: library.section === "presets" ? Object.keys(library.opts.userPresets) : []
      Row {
        required property string modelData
        id: entry
        width: parent.width
        Link {
          width: parent.width-5*height
          tip: library.panel.t("apply")+": "+entry.modelData
          icon: library.opts.userPresets[entry.modelData]?.presetIcon || Config.icons[0]
          selected: Config.matchingPreset(library.opts) === entry.modelData
          Label {
            x: Style.space(42); height: parent.height; width: Math.max(0,parent.width-x-5)
            text: entry.modelData
          }
          onClicked: library.panel.set("preset",entry.modelData)
        }
        Small { icon:"󰍉"; tip: library.panel.t("compare"); onClicked: library.panel.stage(Config.presetData(library.opts,entry.modelData)) }
        Small { icon:"󰏫"; tip: library.panel.t("rename"); onClicked: library.edit(entry.modelData,false) }
        Small { icon:"󰆏"; tip: library.panel.t("duplicate"); onClicked: library.edit(entry.modelData,true) }
        Small { icon:"󰕒"; tip: library.panel.t("export"); onClicked: library.panel.prefs.exportPreset(entry.modelData) }
        Small { icon:"󰅖"; tip: library.panel.t("remove"); onClicked: { library.cancel(); library.panel.mapValue("userPresets",entry.modelData,undefined) } }
      }
    }
    Link { objectName:"presetImport"; icon: "󰇚"; text: library.panel.t("presetImport"); onClicked: library.panel.prefs.importPreset() }
    Note { text: library.panel.t("presetHint") }
  }
  Column {
    visible: ["apps","screens","workspaces","languages"].includes(library.section)
    width: parent.width
    Note { text: library.panel.t("inherited") }
    Row {
      visible: ["apps","workspaces"].includes(library.section)
      width: parent.width
      Field {
        width: parent.width - Style.space(44)
        panel: library.panel; option: library.map === "workspaces" ? "workspaceId" : "appId"; limit: 100; immediate: true
        value: library.draft
        onCommit: text => library.draft = text
        onReset: library.draft = ""
      }
      Small {
        icon: "󰐕"; tip: library.panel.t("add")
        enabled: /^[\w. :+-]{1,100}$/.test(library.draft) && !(library.draft.toLowerCase() in Object.prototype)
        onClicked: library.panel.navigate("profile",library.map,library.map === "profiles" ? library.draft.toLowerCase() : library.draft)
      }
    }
    Note { text: library.panel.t("configured"); visible: Object.keys(library.opts[library.map]).length > 0 }
    Repeater {
      model: parent.visible ? Object.keys(library.opts[library.map]) : []
      Link {
        required property string modelData
        icon: "󰏫"
        tip: modelData
        Label { x: Style.space(42); width: parent.width-x; height: parent.height; text: parent.modelData }
        onClicked: library.panel.navigate("profile",library.map,modelData)
      }
    }
    Note { text: library.panel.t(library.map === "profiles" ? "running" : library.map === "screens" ? "screenCount" : library.map) }
    Repeater {
      model: parent.visible ? library.identifiers.filter(k => !Config.has(library.opts[library.map],k)) : []
      Link {
        required property string modelData
        icon: "󰐕"
        tip: modelData
        Label { x: Style.space(42); width: parent.width-x; height: parent.height; text: parent.modelData }
        onClicked: library.panel.navigate("profile",library.map,modelData)
      }
    }
  }
  Column {
    visible: library.section === "themes"
    width: parent.width
    Note { text: library.panel.t("currentTheme")+": "+library.theme+"\n"+library.panel.t("themeHint") }
    Repeater {
      model: library.section === "themes" ? Object.keys(library.opts.themes) : []
      Link {
        required property string modelData
        icon: "󰅖"
        tip: library.panel.t("remove")
        Label { x: Style.space(42); width: parent.width-x; height: parent.height; text: parent.modelData }
        onClicked: library.panel.mapValue("themes",modelData,undefined)
      }
    }
    Note { text: library.panel.t("bindTheme") }
    Repeater {
      model: library.section === "themes" ? Object.keys(Config.presets).concat(Object.keys(library.opts.userPresets)) : []
      Link {
        required property string modelData
        icon: "󰏘"
        enabled: !!library.theme
        text: library.panel.label("preset",modelData)
        onClicked: library.panel.mapValue("themes",library.theme,Config.presetData(library.opts,modelData))
      }
    }
  }
  Column {
    visible: library.section === "about"
    width: parent.width
    Loader {
      width: parent.width
      active: library.section === "about"
      sourceComponent: UpdateCard { panel: library.panel }
    }
    Link { icon: "󰎟"; text: library.panel.t("news"); onClicked: library.panel.navigate("news") }
    Link { icon: "󰒓"; text: library.panel.t("diagnostics"); onClicked: library.panel.navigate("diagnostics") }
    Note { text: library.panel.t("diagnosticTitle"); font.bold: true; color: library.panel.accent }
    Note { text: visible && library.section === "about" ? library.report() : ""; lineHeight: 1.32 }
    Link {
      objectName: "diagnose"
      icon: "󰆏"
      text: library.panel.t(library.copied ? "copied" : "diagnose")
      onClicked: {
        Quickshell.clipboardText = "Language OSD_nt "+Releases.current+"\n"+library.report()
        library.copied = true
      }
    }
    Link {
      icon: "󰈙"; text: library.panel.t("docs")
      onClicked: Qt.openUrlExternally(library.repo+"/blob/main/README"+(library.opts.settingsLanguage === "ru" ? "" : ".en")+".md")
    }
    Link { icon: "󰊤"; text: "GitHub · specSach"; onClicked: Qt.openUrlExternally(library.repo) }
    Note { text: "Ctrl+F · "+library.panel.t("search")+"    Ctrl+Z · "+library.panel.t("undo")+"    Ctrl+Shift+Z · "+library.panel.t("redo")+"\n"+library.panel.t(library.opts.rightClick === "contextMenu" ? "contextHint" : "resetHint") }
  }
  function report() {
    const c = panel.controller
    const source = c.sensors?.caretSource || "unchecked"
    return [panel.t("keyboardCount")+": "+(c.devices?.length || 0)+"  ·  "+panel.t("screenCount")+": "+c.monitors.length,
      panel.t("style")+": "+panel.label("style",opts.style)+"  ·  "+panel.t("placement")+": "+panel.label("placement",opts.placement),
      panel.t("caretSource")+": "+(["AT-SPI","Wayland"].includes(source) ? source : panel.t(source)),
      ...(c.sensors?.lastFallback ? [panel.t(c.sensors.lastFallback)] : []),
      panel.t("bridge")+": "+panel.t(c.sensors?.bridge || "unchecked"),
      "AT-SPI: "+panel.t(c.sensors?.listening ? "on" : "off"),
      "XKB: "+(c.fastHits || 0)+" / "+(c.reads || 0),"JSON: "+(panel.prefs.problem ? "error" : "OK")].join("\n")
  }
}
