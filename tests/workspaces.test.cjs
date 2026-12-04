const assert = require("node:assert/strict")
const { test } = require("node:test")
const { monitorBlocks, monitorGroups, focusScript, moveScript, scratchpad } = require("../Workspaces.js")

test("local slot numbers map to distinct workspace IDs", () => {
    const laptop = { name: "eDP-1", x: 1920, y: 0, activeWorkspace: { id: 1 } }
    const external = { name: "HDMI-A-1", x: 0, y: 0, activeWorkspace: { id: 13 } }
    const blocks = monitorBlocks("0\teDP-1\tlaptop\n1\tHDMI-A-1\texternal\ninvalid\tBAD")
    const groups = monitorGroups([laptop, external], [], blocks)
    assert.equal(groups[0].slots[2].key, "13")
    assert.equal(groups[0].slots[2].active, true)
    assert.equal(groups[1].slots[2].key, "3")
    assert.equal(groups[1].slots[9].label, "0")
    assert.equal(blocks.BAD, undefined)
})

test("a workspace on another output is offered only where it is live", () => {
    const laptop = { name: "eDP-1", x: 0, y: 0 }
    const external = { name: "HDMI-A-1", x: 1920, y: 0 }
    const workspaces = [{ id: 13, monitor: laptop }, { id: -99, monitor: laptop }]
    const groups = monitorGroups([laptop, external], workspaces, monitorBlocks("0\teDP-1\n1\tHDMI-A-1"))
    assert.equal(groups[1].slots.some(slot => slot.key === "13"), false)
    assert.equal(groups[0].slots.filter(slot => slot.key === "13").length, 1)
    assert.equal(groups[0].slots.some(slot => slot.key === "-99"), false)
})

test("move instructions validate addresses and workspace targets", () => {
    const target = { key: "13", monitor: "HDMI-A-1" }
    assert.equal(moveScript('0x0"); return', "1", target), "")
    assert.equal(moveScript("0xabc", '1"; return', target), "")
    assert.equal(moveScript("0xabc", "1", { key: "13", monitor: 'bad"' }), "")
    assert.equal(moveScript("0xabc", "13", target), "")
    assert.match(moveScript("0xabc", "1", target), /follow = false/)
    assert.match(moveScript("0xabc", scratchpad, target), /window\.workspace\.name == "special:scratchpad"/)
    assert.match(moveScript("0xabc", "1", { key: scratchpad }), /local dest = "special:scratchpad"/)
})

test("workspace activation validates the destination and can open an empty slot", () => {
    const target = { key: "13", slot: 3, monitor: "HDMI-A-1" }
    assert.equal(focusScript({ ...target, monitor: 'bad"' }), "")
    assert.equal(focusScript({ ...target, key: scratchpad }), "")
    assert.match(focusScript(target), /o\.workspaces\.focus\(3, output\)/)
    assert.match(focusScript({ key: "24", monitor: "HDMI-A-1" }), /Destination workspace no longer exists/)
})

test("workspace activation records the cursor before focusing and restores it after", () => {
    const script = focusScript({ key: "3", slot: 3, monitor: "eDP-1" })
    const record = script.indexOf("local pointer = hl.get_cursor_pos()")
    const focusExisting = script.indexOf("hl.dsp.focus({ workspace = dest })")
    const focusEmpty = script.indexOf("o.workspaces.focus(3, output)")
    const restore = script.indexOf("hl.dsp.cursor.move({ x = pointer.x, y = pointer.y })")
    assert.ok(record >= 0 && record < focusExisting)
    assert.ok(focusExisting < focusEmpty && focusEmpty < restore)
})
