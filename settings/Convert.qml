import QtQuick
import qs.Commons
import Quickshell

Column {
  id: view
  required property var panel
  readonly property var session: panel.controller.converter
  property int from:0
  property int to:1
  spacing:Style.space(8)
  Component.onCompleted:session.start(false)
  Component.onDestruction:if (session) session.clear()
  Label {
    width:parent.width; wrapMode:Text.Wrap
    text:view.panel.t(view.session.problem ? "convertProblem" : view.session.editable ? "selectionHint" : "convertHint")
  }
  Label {
    width:parent.width; visible:!view.session.editable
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
      text:view.panel.t("preview")
      enabled:!!input.text && !view.session.waiting && view.from !== view.to
      onClicked:view.session.send("preview",view.session.layouts[view.from],view.session.layouts[view.to],input.text)
    }
  }
  onFromChanged:session.preview = ""
  onToChanged:session.preview = ""
  Rectangle {
    width:parent.width; height:Style.space(94); color:Util.alpha(view.panel.ink,0.07); radius:Style.cornerRadius
    TextEdit {
      id:input; anchors.fill:parent; anchors.margins:Style.space(8)
      textFormat:TextEdit.PlainText; wrapMode:TextEdit.Wrap; clip:true; selectByMouse:true
      text:view.session.value; readOnly:view.session.editable
      color:view.panel.ink; font.family:Style.font.family; font.pixelSize:Style.font.body
      onTextChanged:{ if (text.length > 8192) remove(8192,text.length); view.session.preview = "" }
    }
  }
  Label {
    width:parent.width; wrapMode:Text.Wrap; maximumLineCount:8
    color:view.panel.accent; text:view.session.preview
  }
  Flow {
    width:parent.width
    Action {
      visible:view.session.editable
      enabled:!!view.session.preview && !view.session.waiting && view.session.preview !== view.session.value
      text:view.panel.t("apply"); selected:true
      onClicked:view.session.send("apply")
    }
    Action { visible:view.session.changed; text:view.panel.t("undo"); onClicked:view.session.send("undo") }
    Action {
      visible:!!view.session.preview
      text:view.panel.t("copyResult"); onClicked:Quickshell.clipboardText = view.session.preview
    }
  }
}
