import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.Commons
import "../Config.js" as Config

Controls.Popup {
  id: help
  required property var panel
  property string key: ""
  property bool copied: false
  readonly property var source: visible && !panel.scope ? panel.sourceFor(key) : null
  readonly property bool editable: !!(Config.choices[key] || Config.numbers[key] || Config.has(Config.switches,key))
  readonly property bool canTry: editable && !Config.globals.includes(key) && !["freeX","freeY","preference","languageSound","hidden"].includes(key)
  function show(option) {
    key = option
    copied = false
    scroll.contentY = 0
    open()
    closeButton.forceActiveFocus()
  }
  parent: panel
  width: Math.min(panel.width-panel.pad*2,Style.space(435))
  height: Math.min(panel.height-panel.pad*2,body.height+2*padding)
  x: (panel.width-width)/2
  y: (panel.height-height)/2
  focus:true
  modal:true
  padding:Style.space(15)
  background: Rectangle { color:help.panel.color; radius:Style.cornerRadius; border.color:help.panel.accent }
  component Line: Label {
    width:parent.width
    wrapMode:Text.Wrap
    color:help.panel.muted
    font.pixelSize:Style.font.body
  }
  component Button: Action {
    width:parent.width
    alignLeft:true
    textSize:Style.font.body
    onActiveFocusChanged: if (activeFocus) {
      const top = mapToItem(body,0,0).y
      scroll.contentY = Math.max(0,top+height-scroll.height,Math.min(top,scroll.contentY))
    }
  }
  contentItem:Flickable {
    id:scroll
    clip:true; boundsBehavior:Flickable.StopAtBounds
    contentWidth:width; contentHeight:body.height
    Controls.ScrollBar.vertical:Controls.ScrollBar {}
    Column {
      id:body
      width:scroll.width
      spacing:Style.space(5)
      Row {
        width:parent.width
        Label {
          width:parent.width-closeButton.width; height:Math.max(closeButton.height,implicitHeight)
          text:help.key ? help.panel.t(help.key) : ""
          wrapMode:Text.Wrap; font.bold:true
        }
        Action { id:closeButton; width:height; icon:"󰅖"; tip:help.panel.t("panel.cancel"); onClicked:help.close() }
      }
      Line { text:help.panel.describe(help.key); visible:!!text; bottomPadding:Style.space(6) }
      Line {
        visible:!!text
        text:["typingEffect","hideOnType","typingTrigger"].includes(help.key) ? help.panel.t("triggerAdvice")
          : Config.numbers[help.key] ? help.panel.t("valueRange")+": "+Config.numbers[help.key].slice(1).join(" – ") : ""
      }
      Line {
        visible:help.editable
        text:help.panel.t("currentValue")+": "+help.panel.format(help.key,help.panel.opts[help.key])+
          "   ·   "+help.panel.t("factory")+": "+help.panel.format(help.key,help.panel.defaults[help.key])
        color:help.panel.ink
      }
      Line { visible:!!help.panel.scope; text:help.panel.t("inheritHelp") }
      Line {
        visible:!!help.source
        text:!help.source ? "" : help.panel.t("fromSource").arg(help.panel.t(help.source.group === "profiles" ? "apps" : help.source.group)+" › "+help.source.id)+
          "\n"+help.panel.t("effective")+": "+help.panel.format(help.key,help.source.value)+" · "+help.panel.t("globalValue")+": "+
          help.panel.format(help.key,help.panel.prefs.values[help.key] ?? help.panel.defaults[help.key])
      }
      Button {
        visible:!!help.source && !help.panel.draft
        text:help.panel.t("openProfile"); icon:"󰅂"
        onClicked:{
          const s = help.source
          help.close()
          if (s.group === "themes") help.panel.navigate("themes")
          else help.panel.navigate("profile",s.group,s.id)
        }
      }
      Button {
        objectName:"trySetting"
        visible:help.canTry && !help.panel.draft
        text:help.panel.t("tryValue"); icon:"󰐊"; selected:true
        onClicked:{ help.close(); help.panel.trySetting(help.key) }
      }
      Button {
        visible:help.editable && !help.panel.draft && !["preference","languageSound","hidden","settingsLanguage"].includes(help.key)
        readonly property bool starred:help.panel.opts.favorites.includes(help.key)
        text:help.panel.t(starred ? "starRemove" : "starAdd"); icon:starred ? "󰓎" : "󰓏"
        onClicked:help.panel.favorite({key:help.key})
      }
      Button {
        visible:help.editable && !help.panel.draft
        text:help.panel.t("resetValue"); icon:"󰦛"
        onClicked:{ help.close(); help.panel.resetOption(help.key) }
      }
      Button {
        text:(help.copied ? help.panel.t("copied") : help.panel.t("copyKey"))+" · "+help.key
        icon:"󰆏"
        onClicked:{ Quickshell.clipboardText = help.key; help.copied = true }
      }
    }
  }
}
