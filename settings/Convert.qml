import QtQuick
import qs.Commons
import Quickshell

Column {
  id: view
  required property var panel
  readonly property var session: panel.controller.converter
  property int from:0
  property int to:1
  readonly property bool tooLong: input.text.length > 8192 &&
    (input.text.length > 16384 || Array.from(input.text).length > 8192)
  property bool copied:false
  spacing:Style.space(8)
  Component.onCompleted:session.start(false)
  Component.onDestruction:if (session) session.clear()
  Label {
    width:parent.width; wrapMode:Text.Wrap
    text:view.panel.t(view.tooLong ? "convertLimit" : view.session.problem ? "convertProblem"
      : view.session.value ? "selectionHint" : "convertHint")
  }
  Label {
    width:parent.width; visible:!view.session.value
    text:"omarchy-shell osd.language_nt convert"; color:view.panel.accent
  }
  Row {
    width:parent.width
    Action {
      text:view.session.layouts[view.from].toUpperCase()
      onClicked:view.from = (view.from+1)%view.session.layouts.length
    }
    Action { text:"⇄"; onClicked:{ const n = view.from; view.from = view.to; view.to = n } }
    Action {
      text:view.session.layouts[view.to].toUpperCase()
      onClicked:view.to = (view.to+1)%view.session.layouts.length
    }
    Action {
      objectName:"convertPreview"
      text:view.panel.t("preview")
      enabled:!!input.text && !view.tooLong && view.session.active && !view.session.waiting && view.from !== view.to
      onClicked:{
        view.copied = false
        view.session.convert(view.session.layouts[view.from],view.session.layouts[view.to],input.text)
      }
    }
  }
  onFromChanged:session.invalidate()
  onToChanged:session.invalidate()
  Rectangle {
    width:parent.width; height:Style.space(94); color:Util.alpha(view.panel.ink,0.07); radius:Style.cornerRadius
    TextEdit {
      id:input; anchors.fill:parent; anchors.margins:Style.space(8)
      objectName:"convertInput"
      textFormat:TextEdit.PlainText; wrapMode:TextEdit.Wrap; clip:true; selectByMouse:true
      text:view.session.value
      color:view.panel.ink; font.family:Style.font.family; font.pixelSize:Style.font.body
      onTextChanged:view.session.invalidate()
    }
  }
  Action {
    objectName:"convertCopy"
    visible:!!view.session.preview
    selected:true
    text:view.panel.t(view.copied ? "copied" : "copyResult")
    onClicked:{
      Quickshell.clipboardText = view.session.preview
      view.copied = true
    }
  }
  Label {
    visible:!!view.session.preview
    width:parent.width; wrapMode:Text.Wrap; elide:Text.ElideNone
    color:view.panel.accent; text:view.session.preview
  }
}
