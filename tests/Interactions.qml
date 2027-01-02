import QtQuick
import QtTest
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "Plugin" as Plugin

// Inject events only into the isolated offscreen window, using a temporary store.
Item {
  id: root
  required property var panel
  property var snapshot
  Component {
    id: anotherPanel
    Plugin.SettingsPane {
      controller: root.panel.controller
      width: preferredWidth
      height: preferredHeight
      visible: false
    }
  }
  function reopen(expected) {
    const pane = anotherPanel.createObject(root)
    check(pane.currentPage === expected,"reopen: "+expected)
    pane.destroy()
  }
  TestEvent { id: events }
  TestResult { id: result }
  // QtTest crops a window grab in device pixels. Include the popup overlay
  // as well as the scene when rendering at fractional or HiDPI scale.
  width: Math.round(parent.width * Screen.devicePixelRatio)
  height: Math.round(parent.height * Screen.devicePixelRatio)
  function capture(path) { result.grabImage(root).save(path) }
  function named(item, name) {
    if (item.objectName === name) return item
    for (const child of item.children) {
      const found = named(child, name)
      if (found) return found
    }
    return null
  }
  function check(condition, message) {
    if (!condition) {
      console.error("Bad interaction:", message)
      Qt.quit()
    }
  }
  function click(name) {
    const target = named(panel, name)
    check(target && target.visible, "missing " + name)
    const y = target.mapToItem(panel, 0, target.height / 2).y
    check(y > 0 && y < panel.height, "offscreen " + name)
    events.mouseClick(target, target.width / 2, target.height / 2, Qt.LeftButton, Qt.NoModifier, 0)
  }
  function key(code, mods) { events.keyClick(code, mods || Qt.NoModifier, 0) }
  function step(index) {
    switch (index) {
    case 0:
      snapshot = panel.prefs.values
      click("style")
      break
    case 1:
      const item = named(panel.Window.window.contentItem, "entry.minimal")
      check(!!item, "style miniature")
      events.mouseMove(item, 10, 10, 0, Qt.NoButton, Qt.NoModifier)
      check(panel.tentativeStyle === "minimal" && panel.opts.style === "dynamic", "hover changed preferences")
      key(Qt.Key_Up)
      check(panel.tentativeStyle === "classic" && panel.opts.style === "dynamic", "preview changed preferences")
      break
    case 2:
      key(Qt.Key_Escape)
      check(!panel.tentativeStyle && panel.opts.style === "dynamic", "cancel style")
      events.mouseMove(panel, 1, 1, 0, Qt.NoButton, Qt.NoModifier)
      click("style")
      key(Qt.Key_Down)
      key(Qt.Key_Return)
      check(panel.opts.style === "classic" && named(panel, "showLabel").visible, "commit style")
      break
    case 3:
      click("sizeInput")
      key(Qt.Key_A, Qt.ControlModifier)
      for (const c of "113") key(c.charCodeAt(0))
      key(Qt.Key_Return)
      check(panel.opts.size === 113, "exact size")
      key(Qt.Key_2, Qt.ControlModifier)
      check(panel.tab === 1, "section shortcut")
      break
    case 4:
      const currentCell = named(panel,"grid.bottom-right")
      for (let i=0; i<10 && !currentCell.activeFocus; ++i) key(Qt.Key_Tab)
      check(currentCell.activeFocus,"grid tab navigation")
      key(Qt.Key_Left)
      check(panel.opts.position === "bottom" && !named(panel, "marginX").visible, "monitor navigation")
      break
    case 5:
      click("more")
      break
    case 6:
      key(Qt.Key_Up)
      key(Qt.Key_Return)
      check(panel.confirmation === "reset", "reset prompt")
      break
    case 7:
      key(Qt.Key_Return)
      check(!panel.confirmation && panel.opts.size === 113, "safe default")
      panel.prefs.apply(snapshot, true)
      panel.action("export")
      break
    case 8:
      check(panel.prefs.notice === "exported", "export")
      panel.action("reset")
      key(Qt.Key_Right)
      key(Qt.Key_Return)
      check(Object.keys(panel.prefs.values).length === 0, "confirmed reset")
      break
    case 9:
      panel.action("import")
      key(Qt.Key_Right)
      key(Qt.Key_Return)
      check(JSON.stringify(panel.prefs.values) === JSON.stringify(snapshot), "import")
      panel.width = 510
      panel.height = 415
      Style.cornerRadius = 0
      Style.reduceMotion = true
      Commons.Color.loadColors(parent.lightColors)
      key(Qt.Key_1, Qt.ControlModifier)
      break
    case 10:
      click("preset")
      break
    case 11:
      key(Qt.Key_Escape)
      check(!panel.prefs.saving && !panel.prefs.problem, "save")
      panel.width = Qt.binding(() => panel.preferredWidth)
      panel.height = Qt.binding(() => panel.preferredHeight)
      key(Qt.Key_3, Qt.ControlModifier)
      break
    case 12:
      click("advanced")
      break
    case 13:
      click("animationOutInput")
      check(named(panel, "animationOutInput").activeFocus, "expanded group not visible")
      key(Qt.Key_Escape)
      named(panel, "animationsEnabled").forceActiveFocus()
      click("animationsEnabled")
      check(!panel.opts.animationsEnabled && named(panel, "motion").blocked, "reduced motion")
      const effect = panel.opts.motion
      click("motion")
      check(panel.highlight === "animationsEnabled" && panel.opts.motion === effect,"blocked control links to dependency")
      panel.prefs.apply(snapshot, true)
      break
    case 14:
      panel.action("export")
      key(Qt.Key_4, Qt.ControlModifier)
      break
    case 15:
      check(panel.prefs.notice === "exported", "repeat export")
      click("capsLock")
      check(!panel.opts.capsLock && panel.opts.numLock, "independent lock switches")
      panel.prefs.apply(snapshot, true)
      break
    case 16:
      check(!panel.prefs.saving && !panel.prefs.problem, "final save")
      panel.navigate("palette")
      panel.set("customLook",true)
      break
    case 17:
      panel.set("backgroundColor","#112233")
      key(Qt.Key_Z,Qt.ControlModifier)
      check(!panel.opts.backgroundColor,"undo")
      key(Qt.Key_Z,Qt.ControlModifier|Qt.ShiftModifier)
      check(panel.opts.backgroundColor === "#112233","redo")
      panel.navigate("layouts")
      break
    case 18:
      panel.navigate("presets")
      break
    case 19:
      panel.navigate("themes")
      break
    case 20:
      panel.navigate("apps")
      break
    case 21:
      panel.navigate("profile","profiles","foot")
      panel.set("style","keycap")
      check(panel.opts.style === "keycap" && panel.controller.options.style === "dynamic","app isolation")
      break
    case 22:
      panel.navigate("screens")
      break
    case 23:
      panel.navigate("tuning")
      panel.set("easing","bezier")
      panel.replay()
      break
    case 24:
      panel.navigate("sounds")
      break
    case 25:
      panel.navigate("devices")
      break
    case 26:
      panel.navigate("about")
      break
    case 27:
      key(Qt.Key_2,Qt.ControlModifier)
      panel.set("placement","free")
      break
    case 28: {
      const surface = named(panel,"dragSurface")
      check(!!surface,"missing free drag")
      events.mousePress(surface,10,10,Qt.LeftButton,0,0)
      events.mouseMove(surface,surface.width*.8,surface.height*.7,0,Qt.LeftButton,0)
      events.mouseRelease(surface,surface.width*.8,surface.height*.7,Qt.LeftButton,0,0)
      check(panel.opts.freeX > 70 && panel.opts.freeY > 60,"free drag")
      break
    }
    case 29:
      panel.navigate("zones")
      break
    case 30: {
      const surface = named(panel,"dragSurface")
      events.mousePress(surface,10,10,Qt.LeftButton,0,0)
      events.mouseRelease(surface,110,60,Qt.LeftButton,0,0)
      check(panel.opts.zones.length === 1,"zone creation")
      break
    }
    case 31:
      panel.navigate("avoidance")
      key(Qt.Key_F,Qt.ControlModifier)
      break
    case 32:
      for (const c of "VOLUME") key(c.charCodeAt(0))
      key(Qt.Key_Return)
      break
    case 33:
      check(panel.section === "sounds","search selection")
      panel.prefs.apply(snapshot,true)
      panel.navigate("")
      key(Qt.Key_1,Qt.ControlModifier)
      break
    case 34:
      panel.locate("freeX",1,"")
      break
    case 35:
      check(named(panel,"placement").activeFocus,"hidden result should focus placement")
      panel.set("placement","free")
      break
    case 36:
      click("move")
      break
    case 37:
      check(panel.placing,"desktop placement")
      key(Qt.Key_Right,Qt.ShiftModifier)
      key(Qt.Key_Escape)
      check(!panel.placing && panel.opts.freeX === 50,"desktop cancel")
      break
    case 38:
      click("move")
      break
    case 39:
      key(Qt.Key_Left)
      key(Qt.Key_Return)
      check(!panel.placing && panel.opts.freeX < 50,"desktop keyboard commit")
      panel.navigate("themes")
      panel.mapValue("themes","catppuccin",{style:"status"})
      panel.set("size",125)
      check(panel.opts.style === "status" && panel.opts.size === 125 && !panel.prefs.values.size,"theme isolation")
      panel.controller.theme = "other"
      check(panel.opts.size === 100 && panel.opts.style === "dynamic","theme switch")
      panel.controller.theme = "catppuccin"
      panel.navigate("presets")
      panel.mapValue("userPresets","Test",{style:"split",freeX:6.25})
      panel.prefs.exportPreset("Test")
      break
    case 40:
      check(panel.prefs.notice === "exported","preset export")
      panel.mapValue("userPresets","Test",undefined)
      panel.prefs.importPreset()
      check(panel.opts.userPresets.Test?.style === "split","preset import")
      panel.set("preset","Test")
      check(panel.opts.style === "split" && panel.opts.freeX === 6.25,"preset apply")
      panel.prefs.importPreset()
      check(panel.prefs.problem === "Test","preset conflict")
      panel.prefs.apply(snapshot,true)
      panel.locate("animationOut",2,"")
      break
    case 41:
      check(named(panel,"animationOut").visible,"collapsed result")
      panel.navigate("")
      break
    case 43:
      check(!panel.prefs.saving && !panel.prefs.problem, "restored fixture")
      Style.reduceMotion = false
      Style.cornerRadius = 10
      panel.navigate("news")
      break
    case 44:
      check(!panel.updates.unread,"unread marker")
      click("release.3.2.1")
      break
    case 46:
      check(named(panel,"release.3.2.1").Accessible.expanded,"release accordion")
      panel.navigate("about")
      break
    case 47:
      click("updates")
      check(panel.updates.available,"update action")
      break
    case 48:
      click("updateGuide")
      check(named(panel,"updateInstructions").visible && panel.updates.available,"read-only update guide")
      click("updateGuide")
      check(!named(panel,"updateInstructions").visible,"collapse update guide")
      break
    case 49:
      panel.locate("caretFallback",1,"")
      panel.set("placement","caret")
      break
    case 51:
      check(named(panel,"caretFallback").activeFocus,"caret search focus")
      click("caretFallback")
      check(!!named(panel.Window.window.contentItem,"entry.recent"),"caret menu")
      key(Qt.Key_Down)
      key(Qt.Key_Return)
      check(panel.opts.caretFallback === "recent","caret fallback: "+panel.opts.caretFallback)
      panel.set("caretFallback","free")
      panel.savePosition(21,72)
      check(panel.opts.placement === "caret" && panel.opts.freeX === 21,"edit free fallback without changing mode")
      panel.prefs.apply(snapshot,true)
      break
    case 54:
      panel.navigate("bar")
      click("barStock")
      check(panel.opts.barStock && !named(panel,"barStyle").visible,"stock widget")
      click("barStock")
      break
    case 55:
      panel.navigate("designer")
      panel.write({designer:true,parts:["title","code"]})
      break
    case 56:
      panel.navigate("compare")
      panel.set("style","ring")
      check(panel.opts.style === "ring" && panel.controller.options.style !== "ring","draft isolation")
      panel.finish(false)
      check(panel.opts.designer,"cancel")
      panel.stage({style:"island",designer:false})
      panel.finish(true)
      check(panel.opts.style === "island" && !panel.opts.designer,"apply draft")
      break
    case 57:
      panel.navigate("gallery")
      break
    case 58:
      panel.navigate("mini")
      check(!panel.opts.miniEnabled,"mini default")
      panel.set("miniStyle","dot")
      break
    case 59:
      panel.navigate("tools")
      break
    case 60:
      panel.navigate("stats")
      break
    case 61:
      panel.navigate("diagnostics")
      break
    case 62:
      panel.navigate("history")
      check(panel.prefs.journal.length>0,"journal")
      break
    case 63:
      panel.navigate("workspaces")
      break
    case 64:
      panel.navigate("profile","workspaces","2")
      panel.set("style","edge")
      check(panel.opts.style === "edge","workspace")
      panel.back()
      break
    case 65:
      panel.navigate("profile","languages","RU")
      panel.set("languageSound","pop")
      check(panel.opts.languageSound === "pop" && panel.controller.options.languageSound === "inherit","sound profile")
      break
    case 66:
      panel.navigate("stream")
      break
    case 67:
      panel.navigate("wizard")
      panel.set("style","keyboardMini")
      break
    case 68:
      panel.finish(false)
      panel.favorite({key:"barStyle"})
      panel.navigate("favorites")
      check(panel.starred.length === 1,"favorite")
      break
    case 69:
      panel.navigate("tuning")
      panel.set("letters","divide")
      panel.set("progress",true)
      panel.set("progressStyle","perimeter")
      panel.replay()
      break
    case 73:
      panel.set("convertEnabled",true)
      panel.navigate("convert")
      break
    case 74: {
      const input = named(panel,"convertInput")
      Quickshell.clipboardText = "untouched"
      input.text = "a".repeat(8193)
      check(!named(panel,"convertPreview").enabled && input.text.length === 8193,"reject without truncating")
      input.text = "Ghbdtn"
      click("convertPreview")
      input.text = "Ghbdtn!"
      break
    }
    case 76:
      check(!panel.controller.converter.waiting && !named(panel,"convertCopy").visible,"ignore stale result")
      click("convertPreview")
      break
    case 77:
      check(Quickshell.clipboardText === "untouched","preview must not copy")
      check(panel.controller.converter.preview === "Привет!","layout conversion")
      click("convertCopy")
      check(Quickshell.clipboardText === "Привет!" && named(panel,"convertInput").text === "Ghbdtn!","explicit copy only")
      panel.navigate("")
      panel.prefs.apply(snapshot,true)
      break
    case 78:
      check(!panel.controller.converter.preview && !panel.controller.converter.value,"clear conversion session")
      panel.navigate("gallery")
      check(Object.keys(named(panel,"galleryView").items).length >= 5,"bundled gallery")
      named(panel,"galleryView").run("encode")
      break
    case 82:
      check(named(panel,"galleryView").status === "copied","export share code")
      named(panel,"galleryView").run("decode")
      break
    case 86:
      check(named(panel,"galleryView").items.OSD_nt?.style === panel.opts.style,"import share code")
      panel.navigate("designer")
      panel.write({parts:["symbol","code","title"],designer:true})
      break
    case 87: {
      const tile = named(panel,"part.symbol")
      events.mousePress(tile,15,12,Qt.LeftButton,0,0)
      events.mouseMove(tile,tile.width+15,12,0,Qt.LeftButton,0)
      events.mouseRelease(tile,15,12,Qt.LeftButton,0,0)
      check(panel.opts.parts.join(",")==="code,symbol,title","designer reorder")
      panel.navigate("")
      panel.prefs.apply(snapshot,true)
      break
    }
    case 90:
      panel.go(1,"cursor")
      panel.write({placement:"caret",hideOnType:true,typingTrigger:"edits"})
      break
    case 91: {
      const lab = named(panel,"checkInput")
      lab.run("switchDemo")
      lab.input(false)
      check(lab.shown,"edits ignore arrows")
      const input = named(panel,"sampleEditor")
      input.forceActiveFocus()
      key(Qt.Key_A)
      check(!lab.shown && input.text.length === 1,"first edit dismisses")
      panel.set("typingEffect","collapseTag")
      lab.run("switchDemo")
      key(Qt.Key_B)
      check(lab.shown && lab.tag,"collapse on input")
      panel.go(0,"quick")
      break
    }
    case 92:
      named(panel,"style").forceActiveFocus()
      key(Qt.Key_F1)
      break
    case 93: {
      const btn = named(panel.Window.window.contentItem,"trySetting")
      check(!!btn && btn.visible,"F1 contextual help")
      events.mouseClick(btn,btn.width/2,btn.height/2,Qt.LeftButton,0,0)
      check(panel.trial,"trial opened")
      panel.set("style","hud")
      check(panel.opts.style === "hud" && panel.controller.options.style !== "hud","trial preview")
      panel.endTrial(false)
      check(panel.section === "quick" && panel.opts.style !== "hud","trial cancel")
      panel.go(0,"interfacePage")
      break
    }
    case 94:
      panel.set("density","comfortable")
      panel.set("helpLevel","fullHelp")
      panel.set("rememberPage",true)
      check(panel.prefs.lastPage.page === "interfacePage","page memory")
      break
    case 95:
      panel.resetSection()
      check(!panel.opts.rememberPage && panel.opts.density === "regular" && panel.opts.hideOnType,"isolated reset")
      panel.prefs.history(false)
      check(panel.opts.density === "comfortable","undo reset")
      panel.navigate("changed")
      break
    case 96:
      panel.navigate("recentChanges")
      break
    case 97:
      key(Qt.Key_Left,Qt.AltModifier)
      check(panel.section === "changed","history back")
      key(Qt.Key_Right,Qt.AltModifier)
      check(panel.section === "recentChanges","history forward")
      panel.set("settingsMode","basicMode")
      check(panel.basic && panel.section === "quick","basic mode")
      break
    case 98:
      panel.width = 500
      panel.height = 466
      panel.go(1,"cursor")
      break
    case 99:
      panel.width = Qt.binding(() => panel.preferredWidth)
      panel.height = Qt.binding(() => panel.preferredHeight)
      panel.prefs.apply(snapshot,true)
      panel.go(0,"")
      break
    case 101:
      panel.mapValue("workspaces","2",{style:"ring",typingEffect:"quickFade"})
      panel.go(4,"profileList")
      check(panel.sourceFor("style").value === "ring","active profile source")
      panel.explain("style")
      break
    case 102:
      key(Qt.Key_Escape)
      panel.prefs.apply(snapshot,true)
      panel.go(0,"")
      panel.search()
      break
    case 103:
      for (const c of "REHCJH") key(c.charCodeAt(0))
      key(Qt.Key_Return)
      break
    case 104:
      check(panel.section === "cursor","wrong layout search")
      panel.set("rightClick","contextMenu")
      panel.go(0,"quick")
      break
    case 105: {
      const target = named(panel,"hideOnType")
      events.mouseClick(target,target.width/2,target.height/2,Qt.RightButton,Qt.NoModifier,0)
      check(!panel.opts.hideOnType && named(panel.Window.window.contentItem,"trySetting").visible,"right-click menu")
      key(Qt.Key_Escape)
      panel.prefs.apply(snapshot,true)
      panel.go(0,"")
      break
    }
    case 107:
      click("nav.cursor")
      check(panel.section === "cursor","cursor navigation")
      break
    case 108:
      click("tab.mini")
      panel.set("rememberPage",true)
      panel.mapValue("profiles","foot",{hideOnType:false,style:"hud"})
      panel.set("typingEffect","quickFade")
      panel.set("size",115)
      click("basicMode")
      panel.saveRoute()
      check(panel.basic && panel.prefs.lastPage.page === "mini","save advanced tab separately")
      break
    case 109:
      check(panel.opts.size === 115 && panel.opts.settingsMode === "basicMode","simple keeps values")
      reopen("quick")
      key(Qt.Key_Z,Qt.ControlModifier)
      check(panel.opts.size === 100 && panel.basic,"mode is not an edit")
      click("advancedMode")
      check(panel.section === "mini" && panel.opts.settingsMode === "advancedMode","restore advanced page")
      reopen("mini")
      key(Qt.Key_Z,Qt.ControlModifier|Qt.ShiftModifier)
      check(panel.opts.size === 115 && !panel.basic,"redo survives mode switch")
      click("basicMode")
      break
    case 110:
      click("resetBasic")
      key(Qt.Key_Right)
      key(Qt.Key_Return)
      check(panel.opts.size === 100 && panel.opts.typingEffect === "quickFade" &&
        panel.prefs.values.profiles.foot.style === "hud","isolated essentials reset")
      click("searchButton")
      break
    case 111:
      for (const c of "VOLUME") key(c.charCodeAt(0))
      key(Qt.Key_Return)
      break
    case 112:
      check(panel.section === "sounds" && named(panel,"nav.motion").selected &&
        panel.opts.settingsMode === "basicMode","search opens temporary advanced category")
      reopen("quick")
      click("basicMode")
      panel.width = 400
      panel.height = 435
      break
    case 113:
      named(panel,"basicMode").forceActiveFocus()
      key(Qt.Key_Right)
      check(!panel.basic && panel.section === "sounds","keyboard mode switch")
      break
    case 114:
      key(Qt.Key_Left)
      check(panel.basic && panel.opts.settingsMode === "basicMode","keyboard simple mode")
      panel.width = Qt.binding(() => panel.preferredWidth)
      panel.height = Qt.binding(() => panel.preferredHeight)
      panel.prefs.apply(snapshot,true)
      panel.go(0,"")
      break
    case 117:
      return true
    }
    return false
  }
}
