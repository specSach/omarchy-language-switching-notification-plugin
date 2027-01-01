import QtQuick
import qs.Commons

Item {
  id: row
  required property var card
  readonly property var o: card.options
  readonly property string style: o.designer ? "designer" : card.mode
  readonly property string code: card.labels[card.selection] || ""
  readonly property string value: o.aliases[code] || code
  readonly property string name: o.titles[code] || card.languageNames[card.selection] || value
  readonly property color ink: card.colors.readable(card.colors.paper,card.colors.accent)
  readonly property int size: Math.max(card.unit(40),letters.implicitWidth+card.unit(14),letters.implicitHeight+card.unit(12))
  readonly property bool custom: style === "designer"
  readonly property bool expanded: style === "island" && card.expanded
  readonly property bool stacked: style === "stack"
  readonly property bool ring: style === "ring"
  readonly property bool key: style === "keyboardMini"
  readonly property int gap: card.unit(7)
  implicitWidth: custom ? Math.max(card.unit(90),parts.implicitWidth) : stacked ? stack.implicitWidth :
    ring ? size : letters.implicitWidth + (expanded ? title.implicitWidth+gap : 0) +
    card.unit(({hud:36,edge:16,island:36,keyboardMini:20,cursorTag:18})[style] || 4)
  implicitHeight: custom ? parts.implicitHeight : stacked ? stack.implicitHeight : ring ? size :
    Math.max(letters.implicitHeight,expanded ? title.implicitHeight : 0)+card.unit(key ? 16 : 7)
  component Caption: Text {
    textFormat: Text.PlainText; color: row.card.colors.text
    font.family: Style.font.family; font.pixelSize: row.card.body
  }
  Rectangle {
    visible: row.ring || row.key
    anchors.fill: parent; radius: row.ring ? width/2 : Math.min(row.card.rounding,row.card.unit(6))
    color: row.key ? row.card.colors.track : "transparent"
    border.color: row.card.colors.highlight; border.width: row.card.unit(2)
    Rectangle {
      visible:row.key; anchors.bottom:parent.bottom; anchors.horizontalCenter:parent.horizontalCenter
      width:parent.width*0.52; height:row.card.unit(5); radius:height/2; color:row.card.colors.highlight
    }
  }
  Rectangle {
    visible: ["island","edge"].includes(row.style)
    anchors.verticalCenter: parent.verticalCenter
    x: row.style === "island" ? row.gap : 0
    width: row.card.unit(row.style === "island" ? 9 : 4)
    height: row.style === "island" ? width : parent.height
    radius:width/2; color:row.card.colors.highlight
  }
  Caption {
    visible:row.style === "hud"; anchors.centerIn: parent
    text:"[ "+" ".repeat(row.value.length)+" ]"; font.bold:true; color:row.ink
    width:parent.width; horizontalAlignment:Text.AlignHCenter; font.pixelSize: row.card.body*1.2
  }
  Caption {
    visible:row.style === "floatingText"
    anchors.centerIn: parent; text:row.value; font.bold:true; font.pixelSize:letters.pixels
    style:Text.Outline; styleColor:row.card.colors.paper
  }
  Caption {
    visible:row.style === "cursorTag"; text:"▏"; color:row.ink
    anchors.verticalCenter:parent.verticalCenter; font.bold:true
  }
  AnimatedCode {
    id: letters
    visible: !row.custom && !row.stacked
    value: row.value; effect:row.o.letters; duration:row.card.speed
    pixels:Math.round(row.card.body*(row.style === "floatingText" ? 1.48 : row.style === "cursorTag" ? 0.86 : 1.05))
    ink:row.style === "floatingText" ? row.card.colors.text : row.ink
    anchors.verticalCenter:parent.verticalCenter
    x:row.style === "island" ? row.card.unit(24) : (row.width-width)/2+(["edge","cursorTag"].includes(row.style) ? row.card.unit(5) : 0)
  }
  Caption {
    id:title; visible:row.expanded; text:row.name
    x:letters.x+letters.width+row.gap; anchors.verticalCenter:parent.verticalCenter
  }
  Column {
    id: stack; visible:row.stacked; spacing:row.card.unit(2)
    Repeater {
      model:row.stacked ? row.card.labels : []
      Caption {
        required property int index
        required property string modelData
        text:(index === row.card.selection ? "› " : "  ")+(row.o.aliases[modelData] || modelData)
        font.bold:index === row.card.selection; color:font.bold ? row.ink : row.card.colors.idle
      }
    }
  }
  Row {
    id:parts; visible:row.custom; spacing:row.card.unit(row.o.elementGap)
    x:row.o.alignment === "left" ? 0 : (row.width-width)*(row.o.alignment === "right" ? 1 : 0.5)
    Repeater {
      model:row.custom ? row.o.parts : []
      Caption {
        required property string modelData
        anchors.verticalCenter:parent.verticalCenter
        text:({code:row.value,symbol:row.o.glyphs[row.code] || "󰌌",title:row.name,locks:(row.card.caps?"⇪":"")+(row.card.num?" 123":"")})[modelData]
        visible:!!text; color:modelData === "code" ? row.ink : row.card.colors.text
        font.pixelSize: Math.round(row.card.body*row.o[modelData+"Scale"]/100); font.bold:modelData === "code"
      }
    }
  }
}
