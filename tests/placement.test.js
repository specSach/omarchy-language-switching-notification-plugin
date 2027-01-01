const test = require("node:test")
const assert = require("node:assert/strict")
const config = require("../Config.js")
const {percent, snap, overlaps, place} = require("../Placement.js")
const timeline = require("../Timeline.js")

function position(options, pointer, caret, blocks) {
  const {x,y} = place(config.resolve(options),1000,600,200,50,pointer,caret,blocks,1)
  return [x,y]
}

test("grid margins and center survive missing or off-monitor anchors", () => {
  const cells = ["top-left","top","top-right","left","center","right","bottom-left","bottom","bottom-right"]
  for (const [i,cell] of cells.entries()) {
    const expected = [[20,400,780][i%3],[20,275,530][Math.floor(i/3)]]
    for (const placement of ["grid","pointer","caret"])
      assert.deepEqual(position({position:cell,placement},{x:-1,y:50}),expected)
  }
})

test("every pixel on an 8K output round-trips through JSON percentages", () => {
  for (let x=0;x<=7480;x++) {
    const raw = {placement:"free",freeX:percent(x,7480),freeY:100}
    const {values,errors} = config.validate(raw)
    assert.deepEqual(errors,[])
    const p = place(config.resolve(values),7680,4320,200,50,null,null,[],1)
    assert.equal(p.x,x)
    assert.equal(p.y,4270)
  }
  assert.equal(percent(20,0),50)
  assert.equal(snap(-20,101,0),0)
  assert.equal(snap(49,101,3),50.5)
  assert.equal(snap(49,101,0),49)
  assert.equal(snap(100,101,3),101)
})

test("pointer flips above at the bottom, caret height and side offsets are respected", () => {
  assert.deepEqual(position({placement:"pointer"},{x:500,y:590}),[400,526])
  const caret = {x:800,y:100,h:18}
  assert.deepEqual(position({placement:"caret"},null,caret),[700,132])
  assert.deepEqual(position({placement:"caret",side:"left"},null,caret),[586,84])
  assert.deepEqual(position({placement:"caret",side:"right"},null,caret),[586,84])
  assert.deepEqual(position({placement:"caret",side:"right"},null,{...caret,x:400}),[414,84])
})

test("overlapping obstacles choose the nearest legal edge, or a bounded fallback", () => {
  const opts = {placement:"free",zones:[{x:0,y:40,w:100,h:20}]}
  assert.deepEqual(position(opts,null,null,[{x:0,y:0,w:1000,h:240}]),[400,360])
  assert.deepEqual(position(opts,null,null,[{x:0,y:0,w:1000,h:600}]),[400,275])
  const [x,y] = position({placement:"free",avoidPointer:true},{x:500,y:300})
  assert.equal(overlaps({x,y,w:200,h:50},{x:480,y:280,w:40,h:40}),false)
})

test("invalid zones, paths, nested preferences, identifiers and markup do not import", () => {
  const zone = {x:20,y:10,w:80,h:20}
  assert.deepEqual(config.validate({zones:Array(8).fill(zone),customSound:"Soft key.wav"}).errors,[])
  for (const bad of [{zones:Array(9).fill(zone)},{zones:[{...zone,w:81}]},{zones:[{...zone,h:0}]},
    {zones:[{...zone,x:NaN}]},{customSound:"../a.wav"},{customSound:"a.mp3"},
    {titles:{EN:"<img src=x>"}},{profiles:{CONSTRUCTOR:"hide"}},{userPresets:{"<b>":{}}},
    {userPresets:{original:{}}},{userPresets:{test:{profiles:{}}}},{themes:{light:{settingsLanguage:"en"}}},
    {profiles:{editor:{volume:40}}},{accentColor:"#ffaa"},{freeX:120},{freeY:0.00001}])
    assert.ok(config.validate(bad).errors.length,JSON.stringify(bad))
})

test("profile inheritance respects theme, output, app and legacy rules", () => {
  const {values,errors} = config.validate({style:"classic",size:105,themes:{light:{size:110,style:"dot",placement:"free"}},
    screens:{"DP-1":{style:"split",displayDuration:300}},profiles:{Foot:{size:125,style:"terminal"},OBS:"hide",Code:"minimal"}})
  assert.deepEqual(errors,[])
  const o = config.resolve(values,"DP-1","FOOT","light")
  assert.deepEqual([o.size,o.style,o.placement,o.displayDuration],[125,"terminal","free",300])
  assert.equal(config.resolve(values,"DP-1","","light").style,"split")
  assert.equal(config.resolve(values,"","","light").style,"dot")
  assert.equal(config.resolve(values,"").style,"classic")
  assert.equal(config.resolve(values,"","code").style,"minimal")
  assert.equal(config.resolve(values,"","obs").hidden,true)
})

test("preset snapshots preserve curve and layout limits without importing global settings", () => {
  const saved = config.snapshot(config.resolve({style:"status",volume:90,showAllLayouts:false,settingsLanguage:"en",
    easing:"bezier",x1:14,y1:72,x2:22,y2:95,placement:"free",freeX:27.8315}))
  assert.equal(saved.volume,undefined)
  assert.equal(saved.settingsLanguage,undefined)
  assert.equal(saved.maxVisibleLayouts,4)
  const raw = {userPresets:{"Мой вид":{...saved,presetIcon:"󰌌"}}}
  assert.deepEqual(config.validate(raw).errors,[])
  const data = config.presetData(raw,"Мой вид")
  assert.deepEqual(data,saved)
  assert.deepEqual(config.curve(data),[0.14,0.72,0.22,0.95,1,1])
  assert.equal(config.matchingPreset(config.resolve({...data,...raw})),"Мой вид")
})

test("two monitors collapse and expire independently, disabled locks do not extend a layout", () => {
  const o = config.resolve({})
  const a = timeline.view(null,"A",["layout"],100,900,o,true)
  const b = timeline.view(null,"B",["layout"],100,350,o,true)
  const caps = timeline.view(a,"A",["caps"],220,1200,o,false)
  const ignored = timeline.view(b,"B",[],220,1200,o,false)
  let views = [caps,ignored]
  assert.equal(timeline.deadline(views),450)
  views = timeline.advance(views,450)
  assert.equal(views[1].active,false)
  assert.equal(timeline.deadline(views),760)
  views = timeline.advance(views,760)
  assert.equal(views[0].expanded,false)
  views = timeline.advance(views,1000)
  assert.deepEqual(views[0].rows,[{kind:"caps",until:1420}])
  assert.equal(timeline.deadline(timeline.advance(views,1420)),Infinity)
})
