const test = require("node:test")
const assert = require("node:assert/strict")
const timeline = require("../Timeline")
const config = require("../Config")
const guide = require("../settings/Guide")
const placement = require("../Placement")

test("typing removes just the layout and respects independent lock deadlines", () => {
  const o = config.resolve({hideOnType:true})
  const caps = timeline.view(null,"A",["caps"],0,500,o)
  const layout = timeline.view(caps,"A",["layout"],100,1200,o,true)
  const all = timeline.view(layout,"A",["num"],150,800,o)
  const keys = timeline.typing(all,o,true,true,250)
  assert.deepEqual(keys.rows,[{kind:"caps",until:500},{kind:"num",until:950}])
  assert.equal(timeline.deadline([keys]),500)
  assert.equal(timeline.advance([keys],951)[0].active,false)
  assert.equal(timeline.typing(keys,o,true,true,300),keys)
})

test("an edit-only observer ignores arrow movement and cannot resurrect an expired row", () => {
  const o = config.resolve({typingTrigger:"edits",hideOnType:true,typingEffect:"quickFade"})
  const v = timeline.view(null,"A",["layout"],0,800,o)
  assert.equal(timeline.typing(v,o,false,true,10),v)
  const out = timeline.typing(v,o,true,false,30)
  assert.equal(out.active,false)
  assert.equal(out.typingExit,"quickFade")
  const lock = timeline.view(out,"A",["num"],40,600,o)
  assert.deepEqual(lock.rows,[{kind:"num",until:640}])
  assert.equal(timeline.deadline([out,lock]),640)
})

test("a collapsed tag requires geometry and resets on the next switch", () => {
  const o = config.resolve({hideOnType:true,typingEffect:"collapseTag"})
  const v = timeline.view(null,"A",["layout"],0,900,o)
  assert.equal(timeline.typing(v,o,false,false,200).active,false)
  const tag = timeline.typing(v,o,false,true,200)
  assert.equal(tag.tag,true)
  assert.equal(timeline.deadline([tag]),900)
  const again = timeline.view(tag,"A",["layout"],250,900,o)
  assert.equal(again.tag,false)
  assert.equal(again.active,true)
})

test("legacy behavior, profile scope and panel-only import boundaries", () => {
  assert.equal(config.resolve({}).hideOnType,false)
  assert.equal(config.resolve({hideOnType:true}).typingEffect,"instant")
  const values = {hideOnType:true,profiles:{foot:{hideOnType:false},code:{typingTrigger:"edits"}},helpLevel:"fullHelp"}
  assert.deepEqual(config.validate(values).errors,[])
  assert.equal(config.resolve(values,"","foot").hideOnType,false)
  assert.equal(config.resolve(values,"","code").typingTrigger,"edits")
  assert.equal(config.gallery({Test:{style:"ring",helpLevel:"fullHelp"}}),null)
  assert.equal(config.snapshot(config.resolve(values)).rememberPage,undefined)
  assert.deepEqual(config.validate({profiles:{foot:{density:"compact"}},typingTrigger:"all"}).errors,["density","typingTrigger"])
})

test("bilingual setting explanations, query correction and nested change history", () => {
  const values = config.resolve({})
  for (const [k,v] of Object.entries(values)) {
    if (typeof v === "object") continue
    for (const lang of ["en","ru"]) assert.ok(guide.hint(k,lang),k)
  }
  assert.equal(guide.swap("rehcjh"),"курсор")
  assert.equal(guide.swap("pder"),"звук")
  for (const [q,k] of [["pder","soundEnabled"],["мешает печатать","hideOnType"],["возле текста","placement"],["слишком долго","displayDuration"]])
    assert.ok(guide.rank(q,k,[])>0,q)
  const changes = guide.differences({profiles:{foot:{hideOnType:true}}},{profiles:{foot:{hideOnType:false}}},5)
  assert.deepEqual(changes,[{path:["profiles","foot","hideOnType"],from:false,to:true}])
})

test("smart placement tolerates a one-pixel movement at the edge and keeps the new line clear", () => {
  const o = config.resolve({placement:"caret",smartSide:true,pointerGap:10})
  const at = (x,y,old) => placement.place(o,500,400,120,40,null,{x,y,h:18},[],1,"caret",null,old)
  assert.ok(at(240,51,{x:235,y:49}).y > 51)
  assert.ok(at(25,142,{x:440,y:124}).y < 142-40)
})
