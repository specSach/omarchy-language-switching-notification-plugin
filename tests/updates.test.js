const test = require("node:test")
const assert = require("node:assert/strict")
const notes = require("../Releases")
const anchor = require("../Anchors")
const config = require("../Config")

test("release catalog matches manifest and keeps the newest stable release first", () => {
  assert.equal(notes.current,require("../manifest.json").version)
  for (const [i,r] of notes.releases.entries()) {
    assert.ok(notes.valid(r.version))
    if (i) assert.ok(notes.newer(notes.releases[i-1].version,r.version))
    for (const [kind,ru,en] of r.notes) {
      assert.ok(["added","fixed","improved"].includes(kind))
      assert.ok(ru && en)
    }
  }
})

test("only newer stable versions qualify; refresh at 24h or after clock rollback", () => {
  for (const v of ["2.10.0","2.9.1","3.0.0"]) assert.ok(notes.newer(v,"2.9.0"))
  for (const v of ["2.9.0","2.8.9","v3.0.0","3.0.0-beta.1","3.0.0/","03.0.0",null])
    assert.equal(notes.newer(v,"2.9.0"),false)
  assert.ok(!notes.due(500,86400499))
  assert.ok(notes.due(500,86400500))
  assert.ok(notes.due(500,200))
})

test("AT-SPI coordinates are confined to the focused process and window", () => {
  const win = {pid:23,at:[-1200,100],size:[1120,700]}
  const local = {x:170,y:50,h:20}
  const info = {...local,local,pid:23}
  assert.deepEqual(anchor.fromAccess(info,win),{x:-1030,y:150,h:20})
  assert.deepEqual(anchor.fromAccess({...info,x:-810,y:275},win),{x:-810,y:275,h:20})
  assert.equal(anchor.fromAccess({...info,pid:22},win),null)
  assert.equal(anchor.fromAccess({...info,local:{...local,x:1201}},win),null)
  assert.equal(anchor.fromAccess(info,{}),null)
})

test("caret fallback is explicit, bounded and never changes pointer or grid mode", () => {
  const o = config.resolve({placement:"caret"})
  const p = {x:25,y:100,time:1000}
  assert.equal(anchor.resolve(o,null,null,p,1200),"pointer")
  assert.equal(anchor.resolve(o,p,null,p,1200),"caret")
  assert.equal(anchor.resolve(o,null,null,null,1200),"grid")
  for (const mode of ["hide","free","grid","recent"]) {
    const options = {...o,caretFallback:mode}
    assert.equal(anchor.resolve(options,null,p,p,1400),mode)
    assert.equal(anchor.resolve(options,null,p,p,4001),mode==="recent"?"grid":mode)
  }
  assert.equal(anchor.resolve({...o,placement:"pointer"},p,p,p,1200),"pointer")
  assert.equal(anchor.resolve({...o,placement:"pointer"},p,p,null,1200),"hide")
  assert.ok(config.validate({caretFallback:"bad"}).errors.length)
  assert.ok(config.validate({themes:{test:{autoCheck:true}}}).errors.length)
  assert.equal(config.snapshot(o).autoCheck,undefined)
})

test("reserved bars clamp anchors to the same output, never another monitor", () => {
  const screen = {x:-1536,y:0,width:1536,height:864}, edges = [0,26,10,20]
  assert.deepEqual(anchor.local({x:-130,y:5},screen,edges),{x:1406,y:0,h:0})
  assert.deepEqual(anchor.local({x:-1,y:863,h:22},screen,edges),{x:1525,y:817,h:22})
  assert.equal(anchor.local({x:0,y:500},screen,edges),null)
})
