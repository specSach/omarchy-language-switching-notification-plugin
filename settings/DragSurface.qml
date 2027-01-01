import QtQuick
import qs.Commons
import ".." as Plugin
import "../Placement.js" as Place

Item {
  id: surface
  objectName: "dragSurface"
  required property var panel
  property bool desktopMode: false
  readonly property bool draw: !desktopMode && panel.section === "zones"
  property real fx: panel.opts.freeX
  property real fy: panel.opts.freeY
  readonly property real ratio: desktopMode ? Math.min(1,width/card.width,height/card.height)
    : Math.min(0.52,width*0.32/card.width,height*0.2/card.height)
  readonly property real dx: Math.max(0,width-card.width*ratio)
  readonly property real dy: Math.max(0,height-card.height*ratio)
  readonly property bool staging: desktopMode || mouse.pressed
  readonly property real cx: dx*(staging ? fx : panel.opts.freeX)/100
  readonly property real cy: dy*(staging ? fy : panel.opts.freeY)/100
  readonly property bool guides: !draw && panel.opts.snap && mouse.pressed && !mouse.bypass
  activeFocusOnTab: true
  Accessible.role: Accessible.Pane
  Accessible.name: panel.t(draw ? "zones" : "move")
  function setPoint(x,y,snap) {
    const distance = snap && panel.opts.snap ? Style.space(desktopMode ? 12 : 5) : 0
    fx = Place.percent(Place.snap(x,dx,distance),dx)
    fy = Place.percent(Place.snap(y,dy,distance),dy)
  }
  function finish(save) {
    if (save && !draw) panel.savePosition(fx,fy)
    if (desktopMode) panel.placing = false
  }
  Keys.onPressed: e => {
    if (e.key === Qt.Key_Escape && desktopMode) finish(false)
    else if (desktopMode && [Qt.Key_Return,Qt.Key_Enter].includes(e.key)) finish(true)
    else if (!draw && [Qt.Key_Left,Qt.Key_Right,Qt.Key_Up,Qt.Key_Down].includes(e.key)) {
      const step = e.modifiers & Qt.ShiftModifier ? 10 : 1
      setPoint(cx + (e.key === Qt.Key_Left ? -step : e.key === Qt.Key_Right ? step : 0),
        cy + (e.key === Qt.Key_Up ? -step : e.key === Qt.Key_Down ? step : 0), false)
      if (!desktopMode) finish(true)
    } else return
    e.accepted = true
  }
  Rectangle { anchors.fill: parent; color: surface.desktopMode ? Util.alpha(surface.panel.color,0.22) : "transparent" }
  Repeater {
    model: surface.panel.opts.zones
    Rectangle {
      required property var modelData
      x: modelData.x * surface.width / 100
      y: modelData.y * surface.height / 100
      width: modelData.w * surface.width / 100
      height: modelData.h * surface.height / 100
      color: Util.alpha(surface.panel.accent,0.16)
      border.color: surface.panel.accent
    }
  }
  Repeater {
    model: 3
    Item {
      required property int index
      anchors.fill: parent
      visible: surface.guides
      Rectangle {
        x: (parent.width-width)*parent.index/2; width: 1; height: parent.height
        color: surface.panel.accent; opacity: Math.abs(surface.fx-parent.index*50)<0.01 ? 1 : 0.25
      }
      Rectangle {
        y: (parent.height-height)*parent.index/2; width: parent.width; height: 1
        color: surface.panel.accent; opacity: Math.abs(surface.fy-parent.index*50)<0.01 ? 1 : 0.25
      }
    }
  }
  Plugin.LayoutIndicator {
    id: card
    visible: !surface.draw
    x: Math.round(surface.cx); y: Math.round(surface.cy)
    transformOrigin: Item.TopLeft
    scale: surface.ratio
    options: surface.panel.opts
    translations: surface.panel.controller.translations
    labels: surface.panel.labels
    selection: Math.min(labels.length-1, surface.panel.controller.index || 0)
    animate: false
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    property real startX
    property real startY
    property bool bypass: false
    preventStealing: true
    cursorShape: surface.draw ? Qt.CrossCursor : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    function drag(e) {
      bypass = !!(e.modifiers & Qt.ShiftModifier)
      if (!surface.draw) surface.setPoint(e.x-startX,e.y-startY,!bypass)
    }
    onPressed: e => {
      surface.forceActiveFocus()
      if (!surface.desktopMode) { surface.fx = surface.panel.opts.freeX; surface.fy = surface.panel.opts.freeY }
      const onCard = card.contains(card.mapFromItem(mouse,e.x,e.y))
      startX = surface.draw ? e.x : onCard ? e.x-surface.cx : card.width*surface.ratio/2
      startY = surface.draw ? e.y : onCard ? e.y-surface.cy : card.height*surface.ratio/2
      drag(e)
    }
    onPositionChanged: e => { if (pressed) drag(e) }
    onReleased: e => {
      if (surface.draw) {
        const x1 = Math.round(Place.percent(startX,width)), x2 = Math.round(Place.percent(e.x,width))
        const y1 = Math.round(Place.percent(startY,height)), y2 = Math.round(Place.percent(e.y,height))
        if (x1 !== x2 && y1 !== y2 && surface.panel.opts.zones.length < 8)
          surface.panel.set("zones",surface.panel.opts.zones.concat([{x:Math.min(x1,x2),y:Math.min(y1,y2),w:Math.abs(x1-x2),h:Math.abs(y1-y2)}]))
      } else {
        drag(e)
        if (!surface.desktopMode) surface.finish(true)
      }
    }
    Rectangle {
      visible: surface.draw && mouse.pressed
      x: Math.min(mouse.startX,mouse.mouseX); y: Math.min(mouse.startY,mouse.mouseY)
      width: Math.abs(mouse.startX-mouse.mouseX); height: Math.abs(mouse.startY-mouse.mouseY)
      color: Util.alpha(surface.panel.accent,0.25); border.color: surface.panel.accent
    }
  }
  Rectangle {
    visible: surface.desktopMode
    y: surface.fy > 65 ? Style.space(20) : parent.height-height-Style.space(20)
    anchors.horizontalCenter: parent.horizontalCenter
    width: toolbar.width + Style.space(18); height: toolbar.height + Style.space(14)
    radius: Style.cornerRadius
    color: surface.panel.color
    border.color: surface.panel.accent
    Row {
      id: toolbar
      anchors.centerIn: parent
      spacing: Style.space(8)
      Label { height: Style.space(36); text: surface.fx.toFixed(1)+"%  ×  "+surface.fy.toFixed(1)+"%" }
      Action { objectName:"cancelButton"; text: surface.panel.t("panel.cancel")+"  Esc"; onClicked: surface.finish(false) }
      Action { objectName:"saveButton"; text: surface.panel.t("save")+"  Enter"; selected: true; onClicked: surface.finish(true) }
    }
  }
}
