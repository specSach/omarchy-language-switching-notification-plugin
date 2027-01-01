import QtQuick
import qs.Commons
import qs.Ui as Ui

Action {
  id: info
  required property var panel
  required property string option
  readonly property string description:panel.describe(option)
  readonly property bool marked:panel.changed(option)
  readonly property var source:!panel.scope && !panel.draft ? panel.sourceFor(option) : null
  width:Style.space(30); height:Math.min(panel.rowHeight,Style.space(32))
  objectName:"info."+option
  visible:!!description
  icon:"󰋽"
  ink:marked || source || hovered ? panel.accent : Util.alpha(panel.ink,0.65)
  Accessible.name:panel.t("detailsTitle")+": "+panel.t(option)
  Accessible.description:description
  onClicked:panel.explain(option)
  onResetRequested:panel.explain(option)
  onActiveFocusChanged:panel.follow(this)
  Rectangle {
    visible:info.marked || !!info.source
    width:Style.space(5); height:width; radius:width/2
    color:info.panel.accent
    x:Style.space(1); y:Style.space(3)
  }
  Ui.PanelToolTip {
    width:Math.min(Style.space(310),info.panel.width-2*info.panel.pad)
    visible:info.visible && info.panel.opts.helpLevel === "standardHelp" && (info.hovered || labelHover.hovered)
    text:(info.description + (info.source ? "\n"+info.panel.t("helpSource").arg(info.source.id) : "") +
      (info.panel.defaults[info.option] === undefined ? "" :
      "\n"+info.panel.t("factory")+": "+info.panel.format(info.option,info.panel.defaults[info.option]))).replace(/[<>]/g,"")
  }
  HoverHandler {
    id:labelHover
    parent:info.parent
    enabled:info.visible && info.panel.opts.helpLevel === "standardHelp"
  }
}
