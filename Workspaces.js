const scratchpad = "special:scratchpad"
const maxPreviews = 4
const previewPixelBudget = 16 * 1024 * 1024

function previewPixels(size, scale) {
    const width = size?.[0]
    const height = size?.[1]
    if (![width, height, scale].every(value => Number.isFinite(value) && value > 0)) return 0
    const factor = Math.max(1, scale)
    return Math.ceil(width * factor) * Math.ceil(height * factor)
}

function visiblePreviews(tiles) {
    const eligible = tiles.filter(tile => tile?.inViewport && tile.window.captureSource && tile.window.capturePixels > 0)
    eligible.sort((a, b) => b.previewPriority - a.previewPriority)
    const selected = new Set()
    let remaining = previewPixelBudget
    for (const tile of eligible) {
        if (selected.size === maxPreviews) break
        if (tile.window.capturePixels > remaining) continue
        selected.add(tile)
        remaining -= tile.window.capturePixels
    }
    return tiles.filter(tile => selected.has(tile))
}

function monitorBlocks(text) {
    const blocks = Object.create(null)
    for (const line of String(text || "").split("\n")) {
        const [block, connector] = line.split("\t")
        if (/^\d+$/.test(block) && Number.isSafeInteger(Number(block) * 10 + 10) && connector)
            blocks[connector] = Number(block)
    }
    return blocks
}

function monitorGroups(monitors, workspaces, blocks) {
    return Array.from(monitors).sort((a, b) => a.x - b.x || a.y - b.y).map(monitor => {
        const activeId = monitor.activeWorkspace?.id
        const block = blocks[monitor.name]
        const slots = []
        if (block !== undefined) {
            for (let slot = 1; slot <= 10; slot++) {
                const id = block * 10 + slot
                const assigned = workspaces.find(workspace => workspace.id === id)
                if (!assigned || assigned.monitor?.name === monitor.name)
                    slots.push({ key: String(id), slot, label: String(slot % 10), monitor: monitor.name, active: id === activeId })
            }
        }

        for (const workspace of workspaces) {
            if (workspace.id < 1 || workspace.monitor?.name !== monitor.name) continue
            const key = String(workspace.id)
            if (!slots.some(slot => slot.key === key))
                slots.push({ key, label: key, monitor: monitor.name, active: workspace.id === activeId })
        }
        const label = /^(eDP|LVDS|DSI)-/i.test(monitor.name) ? "Laptop" : "External display"
        return { name: monitor.name, label, slots }
    })
}

function isWorkspace(key) {
    return typeof key === "string" && /^[1-9]\d*$/.test(key) && Number.isSafeInteger(Number(key))
}

function isMonitor(name) {
    return typeof name === "string" && /^[\w.:-]+$/.test(name)
}

function focusScript(destination) {
    if (!isWorkspace(destination.key) || !isMonitor(destination.monitor)) return ""
    const slot = Number.isInteger(destination.slot) && destination.slot >= 1 && destination.slot <= 10
        ? destination.slot : null
    return [
        'local dest = "' + destination.key + '"',
        'local output = "' + destination.monitor + '"',
        'local monitor = hl.get_monitor(output)',
        'assert(monitor, "Destination display disconnected")',
        // Workspace focus can warp the pointer away from the still-open overlay.
        'local pointer = hl.get_cursor_pos()',
        'local workspace = hl.get_workspace(dest)',
        'if workspace then',
        '  assert(workspace.monitor and workspace.monitor.name == output, "Destination workspace moved")',
        '  if not monitor.active_workspace or monitor.active_workspace.id ~= workspace.id then',
        '    hl.dispatch(hl.dsp.focus({ workspace = dest }))',
        '  elseif not monitor.focused then',
        '    hl.dispatch(hl.dsp.focus({ monitor = output }))',
        '  end',
        'else',
        ...(slot === null ? ['  error("Destination workspace no longer exists")'] : [
            '  assert(o.workspaces.workspace_id(monitor, ' + slot + ') == tonumber(dest), "Destination slot changed")',
            '  hl.dispatch(o.workspaces.focus(' + slot + ', output))'
        ]),
        'end',
        'local current = hl.get_cursor_pos()',
        'if current.x ~= pointer.x or current.y ~= pointer.y then',
        '  hl.dispatch(hl.dsp.cursor.move({ x = pointer.x, y = pointer.y }))',
        'end'
    ].join("\n")
}

function moveScript(address, source, destination) {
    if (!/^0x[\da-f]+$/i.test(address) || !destination || source === destination.key)
        return ""
    const isTargetScratchpad = destination.key === scratchpad
    if ((!isWorkspace(source) && source !== scratchpad)
        || (!isTargetScratchpad && (!isWorkspace(destination.key) || !isMonitor(destination.monitor))))
        return ""

    const sourceMatch = source === scratchpad ? 'window.workspace.name == "special:scratchpad"'
        : 'window.workspace.id == ' + source
    const destinationMatch = isTargetScratchpad ? 'window.workspace.name == "special:scratchpad"'
        : 'window.workspace.id == ' + destination.key

    return [
        'local selector = "address:' + address + '"',
        'local dest = "' + destination.key + '"',
        'local window = hl.get_window(selector)',
        'assert(window and window.workspace and (' + sourceMatch + '), "Window is no longer at the source")',
        ...(!isTargetScratchpad ? [
            'local output = "' + destination.monitor + '"',
            'assert(hl.get_monitor(output), "Destination display disconnected")',
            'local before = hl.get_workspace(dest)',
            'assert(not before or (before.monitor and before.monitor.name == output), "Destination workspace moved")'
        ] : []),
        'hl.dispatch(hl.dsp.window.move({ window = selector, workspace = dest, follow = false }))',
        'window = hl.get_window(selector)',
        'assert(window and window.workspace and (' + destinationMatch + '), "Window move was rejected")',
        ...(!isTargetScratchpad ? [
            'local after = window.workspace',
            'if not before and after.monitor and after.monitor.name ~= output then',
            '  hl.dispatch(hl.dsp.workspace.move({ workspace = dest, monitor = output }))',
            'end',
            'after = hl.get_workspace(dest)',
            'if not after or not after.monitor or after.monitor.name ~= output then',
            '  hl.dispatch(hl.dsp.window.move({ window = selector, workspace = "' + source + '", follow = false }))',
            '  error("Could not assign the workspace to its display")',
            'end'
        ] : [])
    ].join("\n")
}

if (typeof module !== "undefined") module.exports = {
    scratchpad, maxPreviews, previewPixels, visiblePreviews, monitorBlocks, monitorGroups, focusScript, moveScript
}
