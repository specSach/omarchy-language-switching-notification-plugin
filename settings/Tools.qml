import QtQuick
import Quickshell.Io
import qs.Commons
import "../Policy.js" as Policy
import "../Releases.js" as Releases

Column {
  id: tools
  required property var panel
  readonly property string section:panel.section
  readonly property var rules:panel.controller.automation
  readonly property var prefs:panel.prefs
  readonly property var sensors:panel.controller.sensors
  readonly property var observed:sensors?.observed || {}
  property string confirm:""
  property int period:7
  property string status:""
  property var info:({})
  readonly property var stats:Policy.totals(rules?.days || {},period,Date.now())
  readonly property string root:decodeURIComponent(Qt.resolvedUrl("../helpers/").toString().replace(/^file:\/\//,""))
  function run(action) {
    if (worker.running) return
    status = action
    worker.command = action === "diagnostics" ? ["python3","-I",root+"diagnose.py"] : ["bash",root+"caret.sh",action]
    worker.running = true
  }
  Process {
    id:worker
    stdout:StdioCollector { id:data; waitForEnd:true }
    onExited:code => {
      if (code !== 0) { tools.status = "probeError"; return }
      if (tools.status === "build") { Qt.callLater(() => tools.run("load")); return }
      if (tools.status === "load") { Qt.callLater(() => tools.run("diagnostics")); return }
      try {
        tools.info = JSON.parse(data.text)
        if (tools.panel.controller.sensors) tools.panel.controller.sensors.bridge = tools.info.Wayland ? "connected" : "missing"
        tools.status = ""
      } catch (_) { tools.status = "probeError" }
    }
  }
  Timer { interval:90000; running:worker.running; onTriggered:worker.running = false }
  component Note:Label {
    width:parent.width; wrapMode:Text.Wrap; color:tools.panel.muted
    topPadding:Style.space(6); bottomPadding:topPadding
  }
  component Button:Action {
    width:parent.width; alignLeft:true
    onActiveFocusChanged:tools.panel.follow(this)
  }
  Column {
    visible:tools.section === "history"; width:parent.width
    Note { text:tools.panel.t("historyHint") }
    Repeater {
      model:parent.visible ? tools.prefs.journal : []
      Button {
        required property var modelData
        icon:"󰕌"
        text:new Date(modelData.time).toLocaleString(Qt.locale(tools.panel.opts.settingsLanguage),"dd MMM yyyy  HH:mm:ss")
          +"   ·   "+tools.panel.label("style",modelData.data.style || "dynamic")
        onClicked:tools.prefs.apply(modelData.data,false)
      }
    }
    Button {
      visible:tools.prefs.journal.length > 0
      text:tools.panel.t(tools.confirm === "history" ? "confirmClear" : "clearAll")
      onClicked:if (tools.confirm === "history") { tools.prefs.clearJournal(); tools.confirm = "" } else tools.confirm = "history"
    }
  }
  Column {
    visible:tools.section === "stats"; width:parent.width
    Note { text:tools.panel.t("statsHint") }
    Row {
      Repeater {
        model:[1,7,30]
        Action {
          required property int modelData
          selected:tools.period === modelData; text:modelData+" "+tools.panel.t("days")
          onClicked:tools.period = modelData
        }
      }
    }
    Note { text:tools.panel.t("layout")+": "+tools.stats.layout+"   ·   Caps: "+tools.stats.caps+"   ·   Num: "+tools.stats.num }
    Row {
      width:parent.width; height:Style.space(68); spacing:Style.space(2)
      Repeater {
        model:tools.stats.daily
        Rectangle {
          required property int modelData
          width:Math.min(Style.space(38),parent.width/tools.period-parent.spacing)
          anchors.bottom:parent.bottom; radius:Math.min(width/3,Style.cornerRadius)
          height:Math.max(1,parent.height*modelData/Math.max(1,...tools.stats.daily))
          color:tools.panel.accent
        }
      }
    }
    Repeater {
      model:[...new Set(Object.keys(tools.stats.time).concat(Object.keys(tools.stats.switches)))]
      Note {
        required property string modelData
        text:modelData+"   ·   "+(tools.stats.switches[modelData] || 0)+" ×   ·   "+Math.round((tools.stats.time[modelData] || 0)/60)+" min"
      }
    }
    Button {
      text:tools.panel.t(tools.confirm === "stats" ? "confirmClear" : "clearAll")
      onClicked:if (tools.confirm === "stats") { tools.rules.clearStats(); tools.confirm = "" } else tools.confirm = "stats"
    }
  }
  Column {
    visible:tools.section === "diagnostics"; width:parent.width
    Note { text:tools.panel.t("health"); font.bold:true; color:tools.panel.accent }
    Note {
      text:["Language OSD_nt "+Releases.current+" · "+tools.panel.t("runningState"),
        tools.panel.t("bar")+": "+tools.panel.t(tools.rules?.widgetReady ? "runningState" : "offState"),
        "Wayland: "+tools.panel.t(tools.sensors?.bridge === "connected" ? "runningState" : "noData"),
        "AT-SPI: "+tools.panel.t(tools.sensors?.listening ? "runningState" : "offState"),
        "JSON: "+(tools.prefs.problem || tools.panel.t(tools.prefs.saving ? "panel.saving" : "panel.saved"))].join("\n")
    }
    Note { text:tools.panel.t("observations"); font.bold:true; color:tools.panel.accent }
    Note {
      text:tools.panel.t("lastApp")+": "+(tools.observed.app || "—")+"\n"+
        tools.panel.t("caretGeo")+": "+(tools.observed.source && !tools.observed.reason ? tools.observed.source : tools.panel.t("noData"))+
        "\n"+[["movement","motion"],["edits","edited"],["editField","editable"]].map(pair =>
          tools.panel.t(pair[0])+": "+tools.panel.t(tools.observed[pair[1]] ? "seenState" : "noData")).join("\n")
    }
    Note {
      visible:!!tools.observed.reason
      text:tools.panel.t(({timedOut:"geoTimeout",noSources:"noProviders"})[tools.observed.reason] || "noGeo")
        .arg(tools.panel.label("placement",tools.observed.placement || "grid"))
    }
    Note { text:tools.panel.t("observationHint") }
    Button { icon:"󰗧"; text:tools.panel.t("cursor"); onClicked:tools.panel.go(1,"cursor") }
    Note { text:tools.panel.t("activeRules"); font.bold:true; color:tools.panel.accent }
    Overrides { panel:tools.panel }
    Button { icon:"󰑓"; text:tools.panel.t("probe"); enabled:!worker.running; onClicked:tools.run("diagnostics") }
    Note {
      visible:!!text
      text:Object.keys(tools.info).map(key => key+": "+(tools.info[key] ? "OK" : "—")).join("\n")
    }
    Button { icon:"󰒓"; text:tools.panel.t("build"); enabled:!worker.running; onClicked:tools.run("build") }
    Note { visible:!!tools.status; text:tools.panel.t(tools.status === "probeError" ? tools.status : "working") }
    Note { text:tools.panel.t("rollbackHint") }
    Button {
      enabled:!tools.panel.updates.busy && !tools.prefs.saving && !tools.prefs.invalidFile
      icon:"󰕌"; text:tools.panel.t(tools.confirm === "rollback" ? "confirmRollback" : "rollback")+" v"+Releases.releases[1].version
      onClicked:if (tools.confirm === "rollback") { tools.panel.updates.rollback(); tools.confirm = "" } else tools.confirm = "rollback"
    }
    Note { visible:!!tools.panel.updates.problem || tools.panel.updates.busy; text:tools.panel.t(tools.panel.updates.problem || "working") }
  }
}
