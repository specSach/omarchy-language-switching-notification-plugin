import QtQuick
import QtTest
import qs.Commons
import qs.Commons as Commons

// Inject events only into the isolated offscreen window, using a temporary store.
Item {
  id: root
  required property var panel
  property var snapshot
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
      key(Qt.Key_Tab)
      key(Qt.Key_Tab)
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
      panel.width = 792
      panel.height = 600
      key(Qt.Key_3, Qt.ControlModifier)
      break
    case 12:
      click("panel.timings")
      break
    case 13:
      click("animationOutInput")
      check(named(panel, "animationOutInput").activeFocus, "expanded group not visible")
      key(Qt.Key_Escape)
      named(panel, "animationsEnabled").forceActiveFocus()
      click("animationsEnabled")
      check(!panel.opts.animationsEnabled && !named(panel, "motion").enabled, "reduced motion")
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
      return true
    }
    return false
  }
}
