const test = require("node:test")
const assert = require("node:assert/strict")
const config = require("../Config.js")
const policy = require("../Policy.js")
const anchors = require("../Anchors.js")
const placement = require("../Placement.js")

test("upgrading a v2 profile enables only the bar and history", () => {
  const raw = {placement:"caret",style:"classic",autoCheck:false,profiles:{Foot:"micro"}}
  const {values,errors} = config.validate(raw)
  assert.deepEqual(errors,[])
  const o = config.resolve(values,"","foot")
  assert.equal(o.style,"micro")
  assert.equal(o.placement,"caret")
  assert.equal(o.historyEnabled,true)
  for (const key of ["barStock","miniEnabled","statistics","streaming","convertEnabled","hideOnType","autoCheck"]) assert.equal(o[key],false,key)
  assert.equal(o.memory,"disabled")
  assert.equal(config.styles.length,19)
})

test("language and workspace overrides are independent of global input policy", () => {
  const raw = {screens:{a:{style:"terminal"}},workspaces:{2:{style:"edge",displayDuration:450}},
    profiles:{Foo:{style:"classic",preferred:"en",preference:"warn"}},languages:{ru:{style:"ring",languageSound:"key"}}}
  const {values,errors} = config.validate(raw)
  assert.deepEqual(errors,[])
  const o = config.resolve(values,"a","foo","","2","RU")
  assert.equal(config.profile(o,"foo",false,"RU"),"ring")
  assert.equal(o.preferred,"EN")
  assert.equal(o.displayDuration,450)
  assert.equal(config.resolve(values,"a","bar","","2","EN").style,"edge")
  assert.equal(config.resolve(values,"a","bar","","3","EN").style,"terminal")
  assert.ok(config.validate({languages:{EN:{memory:"window"}}}).errors.length)
})

test("profile exclusions and unavailable groups never trigger XKB commands", () => {
  const memory = {"a:foot":"RU"}
  assert.equal(policy.key({memory:"window"},"Foot","0x2"),"w:0x2")
  assert.equal(policy.key({memory:"application"},"Foot"),"a:foot")
  assert.equal(policy.key({memory:"application",preference:"exclude"},"Foot"),"")
  assert.equal(policy.wanted({},["EN","RU"],memory,"a:foot"),1)
  assert.equal(policy.wanted({preference:"force",preferred:"FR"},["EN","RU"],memory,"a:foot"),-1)
  assert.equal(policy.wanted({preference:"exclude"},["EN","RU"],memory,"a:foot"),-1)
  const k = {layout:"us,ru",name:"keyboard"}
  const devices = [k,{...k,name:"bad;dispatch"},{name:"aux",layout:"de"}]
  assert.deepEqual(policy.commands(devices,k,1),["switchxkblayout keyboard 1"])
  assert.deepEqual(policy.commands(devices,k,2),[])
})

test("DND takes precedence over the presentation style and stats are bounded", () => {
  const o = config.resolve({autoRecord:true,streamMode:"streamStyle",recordingStyle:"hud",dndMode:"hide"})
  assert.equal(policy.quiet(o,true,false).style,"hud")
  assert.equal(policy.quiet(o,true,true).style,"hide")
  assert.equal(policy.quiet(o,false,false).mute,false)
  let days = {}
  for (let i=1;i<=38;i++) days=policy.count(days,new Date(2027,1,i,14).getTime(),"layout","RU",12)
  assert.equal(Object.keys(days).length,31)
  const sum=policy.totals(days,7,new Date(2027,1,38,14))
  assert.equal(sum.layout,7)
  assert.equal(sum.time.RU,84)
  assert.equal(sum.hours[14],7)
})

test("adaptive caret, pointer fallback and window on a negative-coordinate screen", () => {
  const o=config.resolve({placement:"adaptive",position:"center"})
  assert.equal(anchors.resolve(o,{x:10,y:15},null,{x:17,y:50}),"caret")
  assert.equal(anchors.resolve(o,null,null,{x:17,y:50}),"pointer")
  assert.equal(anchors.resolve(o,null,null,null),"grid")
  const win=anchors.windowBox({at:[-900,120],size:[700,400]},{x:-1000,y:0},[0,20])
  const p=placement.place(o,1000,800,100,50,null,null,[],1,"window",win)
  assert.deepEqual([p.x,p.y],[400,275])
  const q=placement.place(o,1000,800,100,50,null,{x:150,y:102,h:18},[],1,"caret",win)
  assert.ok(q.y>=120)
})

test("shared gallery accepts designs only, rejecting markup and malformed controls", () => {
  const gallery = require("../gallery.json")
  assert.deepEqual(config.gallery(gallery),gallery)
  const sample = config.snapshot(config.resolve({historyEnabled:false,convertEnabled:true,statistics:true}))
  assert.deepEqual(config.gallery({Example:sample}),{Example:sample})
  for (const data of [{statistics:true},{memory:"window"},{parts:["code","code"]},{layoutSound:"custom"},
    {barStock:true},{hidden:true},{size:999},{profiles:{}},{style:"<img src=x>"}])
    assert.equal(config.gallery({Sample:data}),null)
  assert.equal(config.gallery({"<img src=x>":{style:"dot"}}),null)
  assert.equal(config.gallery(JSON.parse('{"__proto__":{"style":"dot"}}')),null)
})
