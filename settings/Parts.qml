import QtQuick
import qs.Commons
import "../Config.js" as Config

Column {
  id: editor
  required property var panel
  width:parent.width
  readonly property var parts:panel.opts.parts
  function move(from,to) {
    if (from === to || to < 0 || to >= parts.length) return
    const next = parts.slice()
    next.splice(to,0,next.splice(from,1)[0])
    panel.write({parts:next,designer:true})
  }
  Row {
    width:parent.width
    Repeater {
      model:editor.parts
      Rectangle {
        id: tile
        objectName:"part."+modelData
        required property int index
        required property string modelData
        width:parent.width/editor.parts.length; height:editor.panel.rowHeight
        radius:Style.cornerRadius
        color:Util.alpha(editor.panel.accent,drag.pressed ? 0.4 : 0.12)
        border.color:activeFocus ? editor.panel.accent : editor.panel.color
        activeFocusOnTab:true
        Keys.onLeftPressed:editor.move(index,index-1)
        Keys.onRightPressed:editor.move(index,index+1)
        z:drag.pressed ? 1 : 0
        transform:Translate { x:drag.dx }
        Label { anchors.centerIn:parent; width:parent.width-8; horizontalAlignment:Text.AlignHCenter; text:editor.panel.t(tile.modelData) }
        MouseArea {
          id:drag
          anchors.fill:parent
          preventStealing:true
          cursorShape:pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
          property real start:0
          property real dx:0
          onPressed:mouse => { tile.forceActiveFocus(); start = mapToItem(editor,mouse.x,0).x }
          onPositionChanged:mouse => dx = mapToItem(editor,mouse.x,0).x-start
          onCanceled:dx = 0
          onReleased:{
            const target = Math.max(0,Math.min(editor.parts.length-1,tile.index+Math.round(dx/width)))
            dx = 0
            editor.move(tile.index,target)
          }
        }
      }
    }
  }
  Flow {
    width:parent.width
    Repeater {
      model:Config.pieces
      Action {
        required property string modelData
        selected:editor.parts.includes(modelData)
        text:(selected ? "− " : "+ ")+editor.panel.t(modelData)
        enabled:!selected || editor.parts.some(k => k !== modelData && k !== "locks")
        onClicked:editor.panel.write({designer:true,parts:selected ? editor.parts.filter(k => k !== modelData) : editor.parts.concat(modelData)})
      }
    }
  }
}
