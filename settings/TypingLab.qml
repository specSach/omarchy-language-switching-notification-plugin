import QtQuick
import qs.Commons
import ".." as Plugin
import "../Placement.js" as Placement

Column {
  id:lab
  objectName:"checkInput"
  required property var panel
  readonly property var opts:panel.opts
  width:parent.width
  spacing:Style.space(4)
  property string scene:"switchDemo"
  property int index:0
  property int sequence:0
  property bool shown:true
  property bool tag:false
  property bool mixed:false
  property bool simulated:false
  property int repeats:0
  property bool wrapped:false
  readonly property var point:simulated || !editor.text.length ? scene === "edgeDemo" && simulated ? {x:box.width-10,y:8,h:20}
    : scene === "wrapDemo" && simulated ? wrapped ? {x:12,y:box.height*0.62,h:20} : {x:box.width-22,y:box.height*0.4,h:20}
    : {x:box.width*0.5,y:box.height*0.35,h:Style.space(17)}
    : {x:editor.x+editor.cursorRectangle.x,y:editor.y+editor.cursorRectangle.y,h:editor.cursorRectangle.height}
  function show(n) {
    sequence++
    index = n%panel.labels.length
    shown = true
    tag = opts.miniEnabled && opts.miniReplace
    timeout.restart()
  }
  function run(name) {
    scene = name
    wrapped = false
    simulate.stop()
    simulated = ["wrapDemo","edgeDemo","fullDemo"].includes(name)
    mixed = name === "mixedDemo" && opts.combineLayout && opts.capsLock
    show(index+1)
    repeats = name === "rapidDemo" ? 3 : name === "typeDemo" || name === "wrapDemo" ? 1 : 0
    if (repeats) simulate.restart()
  }
  function input(edited) {
    simulated = false
    if (!edited && opts.typingTrigger === "edits") return
    if (opts.hideOnType && shown) {
      tag = opts.typingEffect === "collapseTag"
      shown = tag
    } else if (opts.miniEnabled && opts.miniHide && tag) shown = false
  }
  Timer { id:timeout; interval:lab.opts.displayDuration; onTriggered:{ lab.shown = false; lab.mixed = false } }
  Timer {
    id:simulate; interval:Math.min(190,lab.opts.displayDuration/2)
    onTriggered:{
      if (lab.scene === "typeDemo") lab.input(true)
      else if (lab.scene === "wrapDemo") lab.wrapped = true
      else lab.show(lab.index+1)
      if (--lab.repeats > 0) restart()
    }
  }
  Rectangle {
    id:box
    width:parent.width; height:Style.space(lab.panel.shortPanel ? 118 : 156)
    radius:Style.cornerRadius; clip:true
    color:Util.mix(lab.panel.color,lab.panel.accent,0.07)
    border.color:editor.activeFocus ? lab.panel.accent : lab.panel.hairline
    TextEdit {
      id:editor
      objectName:"sampleEditor"
      x:Style.space(12); width:parent.width-2*x
      y:Style.space(7); height:parent.height-2*y
      verticalAlignment:TextEdit.AlignVCenter
      horizontalAlignment:TextEdit.AlignHCenter
      wrapMode:TextEdit.Wrap; textFormat:TextEdit.PlainText
      font.family:Style.font.family; font.pixelSize:Style.font.subtitle
      color:lab.panel.ink; selectByMouse:true; activeFocusOnTab:true
      Accessible.name:lab.panel.t("checkInput")
      onTextChanged:if (activeFocus) lab.input(true)
      onCursorPositionChanged:if (activeFocus) lab.input(false)
      onActiveFocusChanged:if (activeFocus) { lab.simulated = false; lab.panel.follow(lab) }
      Label {
        visible:!editor.text && !editor.activeFocus && !lab.simulated
        width:parent.width; horizontalAlignment:Text.AlignHCenter
        y:box.height*0.35-editor.y
        text:lab.panel.t("sampleText"); color:lab.panel.muted
      }
    }
    Rectangle {
      visible:lab.simulated; x:lab.point.x; y:lab.point.y; height:lab.point.h; width:2; color:lab.panel.accent
    }
    Item {
      id:sample
      readonly property bool small:lab.tag && lab.shown && !lab.mixed
      width:small ? badge.width : card.width*card.scale
      height:small ? badge.height : card.height*card.scale
      readonly property var pos: Placement.place(Object.assign({},lab.opts,{zones:[]}),box.width,box.height,width,height,
        null,lab.point,[],Style.fontScale,lab.simulated && lab.scene === "fullDemo" && lab.opts.placement === "adaptive" ? "grid" : "caret")
      x:pos.x; y:pos.y
      opacity:lab.shown || lab.mixed ? 1 : 0
      visible:opacity>0
      Behavior on opacity { NumberAnimation { duration:lab.opts.animationsEnabled && lab.opts.typingEffect === "quickFade" ? Style.duration(60) : 0 } }
      Plugin.LayoutIndicator {
        id:card
        visible:!sample.small
        options:lab.opts; labels:lab.panel.labels; selection:lab.index; sequence:lab.sequence
        translations:lab.panel.controller.translations
        rows:lab.mixed ? lab.shown ? ["layout","caps"] : ["caps"] : ["layout"]
        caps:true; animate:lab.shown
        transformOrigin:Item.TopLeft
        scale:Math.min(1,(box.width-12)/Math.max(1,width),box.height*0.32/Math.max(1,height))
      }
      Plugin.MiniTag { id:badge; visible:sample.small; options:lab.opts; code:lab.panel.labels[lab.index] }
      MouseArea {
        anchors.fill:parent
        preventStealing:true; cursorShape:Qt.OpenHandCursor
        onPressed:{ timeout.stop(); if (!lab.panel.draft) lab.panel.prefs.begin() }
        onPositionChanged:mouse => {
          if (!pressed) return
          const p = mapToItem(box,mouse.x,mouse.y)
          const dx = p.x-lab.point.x, dy = p.y-lab.point.y-lab.point.h/2
          const vertical = Math.abs(dy) >= Math.abs(dx)
          const side = vertical ? dy < 0 ? "above" : "below" : dx < 0 ? "left" : "right"
          const gap = vertical ? Math.abs(dy)-(sample.height+lab.point.h)/2 : Math.abs(dx)-sample.width/2
          lab.panel.write({side,pointerGap:Math.max(0,Math.min(96,Math.round(gap/Style.fontScale)))})
        }
        onReleased:{ if (!lab.panel.draft) lab.panel.prefs.end(); timeout.restart() }
        onCanceled:if (!lab.panel.draft) lab.panel.prefs.end()
      }
    }
  }
  Flow {
    width:parent.width
    Repeater {
      model:lab.panel.labels
      Action {
        required property int index
        required property string modelData
        selected:lab.index === index
        text:modelData
        onClicked:{ lab.simulated = false; lab.mixed = false; lab.show(index); editor.forceActiveFocus() }
      }
    }
    Action { text:"Caps"; selected:lab.mixed; onClicked:lab.run("mixedDemo") }
    Action { text:lab.panel.t("erase"); onClicked:{ editor.clear(); editor.forceActiveFocus(); lab.show(lab.index) } }
    Label { height:Style.space(36); text:"  "+lab.opts.pointerGap+" px"; color:lab.panel.muted }
  }
  Flow {
    width:parent.width
    Repeater {
      model:["switchDemo","rapidDemo","typeDemo","mixedDemo","wrapDemo","edgeDemo","fullDemo"]
      Action {
        required property string modelData
        text:lab.panel.t(modelData); textSize:Style.font.bodySmall
        selected:lab.scene === modelData
        onClicked:lab.run(modelData)
        onActiveFocusChanged:lab.panel.follow(this)
      }
    }
  }
  Label { width:parent.width; wrapMode:Text.Wrap; text:lab.panel.t(lab.simulated && lab.scene === "fullDemo" ? "previewFullscreen" : "dragTip"); color:lab.panel.muted; font.pixelSize:Style.font.bodySmall }
}
