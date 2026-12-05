pragma ComponentBehavior: Bound
import QtCore as Core
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons as Commons
import "Workspaces.js" as Workspaces

Item {
    id: root

    property var shell: null
    property bool opened: false
    property alias showAll: preferences.showAll
    property alias iconsOnly: preferences.iconsOnly
    property ShellScreen output: null
    property var blocks: ({})
    property var targets: []
    property var windowTiles: []
    property var selection: null
    property var lastMove: null
    property var dragged: null
    property var dragImage: null
    property point dragPoint
    property var dropTarget: null
    property string hoveredTitle: ""
    property string message: ""

    readonly property bool commandPending: workspaceProcess.running
    readonly property int gap: Commons.Style.space(8)
    readonly property color ink: Commons.Color.menu.text
    readonly property color quiet: Qt.alpha(ink, 0.68)
    readonly property color accent: Commons.Color.accent
    readonly property var previewTiles: opened && !iconsOnly ? Workspaces.visiblePreviews(windowTiles) : []
    readonly property var groups: opened
        ? Workspaces.monitorGroups(Hyprland.monitors.values, Array.from(Hyprland.workspaces.values), blocks) : []
    readonly property var windows: {
        const items = []
        if (!opened) return items
        const toplevels = Hyprland.toplevels.values
        for (let i = 0; i < toplevels.length; i++) {
            const window = toplevels[i]
            const data = window.lastIpcObject
            const workspace = window.workspace
            if (!workspace || !data || !/^0x[\da-f]+$/i.test(data.address)
                || (workspace.id < 1 && workspace.name !== Workspaces.scratchpad)) continue
            items.push({
                address: data.address,
                source: workspace.id > 0 ? String(workspace.id) : Workspaces.scratchpad,
                monitor: workspace.monitor?.name || "",
                title: window.title || String(data.class || "Window"),
                app: String(data.class || data.initialClass || ""),
                captureSource: window.wayland,
                capturePixels: Workspaces.previewPixels(data.size, window.monitor?.scale)
            })
        }
        return items
    }

    function open() {
        const focused = Hyprland.focusedMonitor
        output = Quickshell.screens.find(screen => screen.name === focused?.name)
            || Quickshell.screens[0] || null
        if (!output) return
        selection = null
        hoveredTitle = ""
        message = ""
        Hyprland.refreshMonitors()
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
        opened = true
        Qt.callLater(() => surface.forceActiveFocus())
    }

    function close() {
        opened = false
        cancelDrag()
    }

    function dismiss() {
        if (dragged) {
            cancelDrag()
            return
        }
        close()
        if (shell) shell.hide("io.github.naman1402.workspace-mover")
    }

    function iconPath(app) {
        const name = /^[\w.-]+$/.test(app) ? app : "application-x-executable"
        const desktop = DesktopEntries.heuristicLookup(name)
        return Quickshell.iconPath(desktop?.icon || name, "application-x-executable")
    }

    function updateDrag(window, point, tile) {
        const started = !dragged
        dragged = window
        dragPoint = point
        if (started && !iconsOnly) {
            tile.grabToImage(result => {
                if (root.dragged === window) root.dragImage = result
            })
        }
        updateDropTarget()
    }

    function updateDropTarget() {
        const inViewport = viewport.mapFromItem(surface, dragPoint)
        dropTarget = viewport.contains(inViewport) ? targets.find(target =>
            target.destination.key !== dragged.source && target.contains(target.mapFromItem(surface, dragPoint))) || null : null
    }

    function cancelDrag() {
        dragged = null
        dragImage = null
        dropTarget = null
    }

    function move(window, destination) {
        if (!window || !destination) return
        const move = {
            address: window.address,
            origin: { key: window.source, monitor: window.monitor },
            destination: destination.key
        }
        runWorkspaceCommand(Workspaces.moveScript(move.address, move.origin.key, destination),
            "Could not move this window. Check its current workspace and try again.",
            () => root.lastMove = move)
    }

    function undoMove() {
        if (!lastMove) return
        runWorkspaceCommand(Workspaces.moveScript(lastMove.address, lastMove.destination, lastMove.origin),
            "Could not undo the move. The window or workspace may have changed.",
            () => root.lastMove = null)
    }

    function activateDestination(destination) {
        if (selection) move(selection, destination)
        else if (destination.key !== Workspaces.scratchpad)
            runWorkspaceCommand(Workspaces.focusScript(destination), "Could not switch to this workspace.")
    }

    function runWorkspaceCommand(script, errorMessage, onSuccess) {
        if (!script || commandPending) return
        selection = null
        hoveredTitle = ""
        message = ""
        workspaceProcess.errorMessage = errorMessage
        workspaceProcess.successCallback = onSuccess
        workspaceProcess.command = ["hyprctl", "eval", script]
        workspaceProcess.running = true
    }

    Core.Settings {
        id: preferences
        location: Qt.resolvedUrl((Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
            + "/omarchy/io.github.naman1402.workspace-mover.ini")
        property bool showAll: false
        property bool iconsOnly: true
    }

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
            + "/omarchy/monitor-workspaces"
        watchChanges: true
        printErrors: false
        onLoaded: root.blocks = Workspaces.monitorBlocks(text())
        onFileChanged: reload()
        onLoadFailed: root.blocks = ({})
    }

    Process {
        id: workspaceProcess
        property string errorMessage: ""
        property var successCallback: null
        stdout: StdioCollector { id: commandOutput }
        onExited: function(exitCode) {
            if (exitCode !== 0 || commandOutput.text.trim() !== "ok")
                root.message = errorMessage
            else if (successCallback)
                successCallback()
            successCallback = null
            Hyprland.refreshMonitors()
            Hyprland.refreshWorkspaces()
            Hyprland.refreshToplevels()
        }
    }

    component Label: Text {
        textFormat: Text.PlainText
        color: root.ink
        font.family: Commons.Style.font.family
        font.pixelSize: Commons.Style.font.body
    }

    component ViewToggle: Controls.Button {
        id: toggle
        checkable: true
        horizontalPadding: root.gap
        verticalPadding: root.gap / 2
        contentItem: Label { text: toggle.text; color: toggle.checked ? root.accent : root.quiet }
        background: Rectangle {
            radius: root.gap / 2
            color: Commons.Color.menu.selectedBackground
            border.color: toggle.activeFocus || toggle.hovered ? root.accent : Qt.alpha(root.ink, 0.16)
        }
        onActiveFocusChanged: if (activeFocus) viewport.reveal(toggle)
    }

    component WindowPreview: Item {
        id: previewFrame
        required property var captureSource
        readonly property alias hasContent: copy.hasContent

        ScreencopyView {
            id: copy
            anchors.centerIn: parent
            captureSource: previewFrame.captureSource
            constraintSize: Qt.size(previewFrame.width, previewFrame.height)
            width: implicitWidth
            height: implicitHeight
            paintCursor: false
            opacity: hasContent ? 1 : 0
            Behavior on opacity {
                NumberAnimation { duration: Commons.Style.duration(130); easing.type: Easing.OutCubic }
            }
        }
    }

    component WindowTile: Rectangle {
        id: tile
        required property var window
        required property real previewWidth
        property alias previewArea: previewArea
        readonly property bool selected: root.selection?.address === window.address
        readonly property bool inViewport: viewport.intersectsTile(tile)
        readonly property int previewPriority: pointer.containsMouse ? 2 : activeFocus ? 1 : 0

        width: root.iconsOnly ? Commons.Style.space(30) : previewWidth
        height: root.iconsOnly ? width : Math.round(width * 0.62)
        radius: root.gap / 2
        activeFocusOnTab: true
        color: selected || pointer.containsMouse || activeFocus ? Qt.alpha(root.accent, 0.22)
            : root.iconsOnly ? "transparent" : Qt.alpha(root.ink, 0.06)
        border.color: !root.iconsOnly && (selected || pointer.containsMouse || activeFocus)
            ? root.accent : "transparent"
        opacity: root.dragged?.address === window.address ? 0.35 : 1
        Accessible.role: Accessible.Button
        Accessible.name: window.title
        Accessible.onPressAction: activate()
        onActiveFocusChanged: {
            if (!activeFocus) return
            root.hoveredTitle = window.title
            viewport.reveal(tile)
        }
        Keys.onReturnPressed: activate()
        Keys.onSpacePressed: activate()

        function activate() {
            if (root.commandPending) return
            root.selection = selected ? null : window
            root.message = ""
        }

        Item {
            id: previewArea
            anchors.fill: parent
            anchors.margins: 3
        }

        Image {
            anchors.centerIn: parent
            width: Commons.Style.space(root.iconsOnly ? 23 : 32)
            height: width
            visible: !(previewArea.children[0] as WindowPreview)?.hasContent
            source: root.iconPath(tile.window.app)
            fillMode: Image.PreserveAspectFit
        }

        MouseArea {
            id: pointer
            anchors.fill: parent
            enabled: !root.commandPending
            hoverEnabled: true
            preventStealing: true
            cursorShape: root.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
            property point pressPoint
            property bool moved: false
            onEntered: root.hoveredTitle = tile.window.title
            onExited: if (root.hoveredTitle === tile.window.title) root.hoveredTitle = ""
            onPressed: mouse => {
                pressPoint = Qt.point(mouse.x, mouse.y)
                moved = false
            }
            onPositionChanged: mouse => {
                if (!pressed) return
                if (!moved && Math.hypot(mouse.x - pressPoint.x, mouse.y - pressPoint.y) < root.gap)
                    return
                moved = true
                root.updateDrag(tile.window, mapToItem(surface, mouse.x, mouse.y), tile)
            }
            onReleased: mouse => {
                if (moved && root.dragged?.address === tile.window.address) {
                    root.updateDrag(tile.window, mapToItem(surface, mouse.x, mouse.y), tile)
                    const target = root.dropTarget?.destination
                    root.cancelDrag()
                    root.move(tile.window, target)
                } else if (!moved && containsMouse) {
                    tile.forceActiveFocus()
                    tile.activate()
                }
            }
            onCanceled: if (root.dragged?.address === tile.window.address) root.cancelDrag()
        }
        Component.onCompleted: root.windowTiles = [...root.windowTiles, tile]
        Component.onDestruction: {
            root.windowTiles = root.windowTiles.filter(item => item !== tile)
            if (root.dragged?.address === window.address) root.cancelDrag()
        }
    }

    component WorkspaceCard: Rectangle {
        id: card
        required property var destination
        readonly property var items: root.windows.filter(window => window.source === destination.key)
        readonly property bool targeted: root.dropTarget === card
        readonly property bool isScratchpad: destination.key === Workspaces.scratchpad

        implicitHeight: Math.max(Commons.Style.space(root.iconsOnly || isScratchpad ? 74 : 145),
            content.implicitHeight + root.gap * 2)
        Layout.fillWidth: true
        radius: root.gap
        color: targeted ? Qt.alpha(root.accent, 0.26) : Commons.Color.menu.selectedBackground
        border.color: targeted || activeFocus || destination.active ? root.accent : Qt.alpha(root.ink, 0.16)
        Behavior on color { ColorAnimation { duration: Commons.Style.duration(110) } }
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: isScratchpad ? "Scratchpad" : destination.monitor + " workspace " + destination.label
        Accessible.onPressAction: root.activateDestination(destination)
        onActiveFocusChanged: if (activeFocus) viewport.reveal(card)
        Keys.onReturnPressed: root.activateDestination(destination)
        Keys.onSpacePressed: root.activateDestination(destination)
        Component.onCompleted: root.targets.push(card)
        Component.onDestruction: {
            if (root.dropTarget === card) root.dropTarget = null
            root.targets = root.targets.filter(target => target !== card)
        }

        MouseArea {
            anchors.fill: parent
            enabled: !root.commandPending && (!card.isScratchpad || root.selection !== null)
            cursorShape: Qt.PointingHandCursor
            onClicked: root.activateDestination(card.destination)
        }

        ColumnLayout {
            id: content
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: root.gap
            spacing: root.gap / 2

            RowLayout {
                Layout.fillWidth: true
                Label {
                    text: card.destination.label
                    font.bold: true
                    color: card.destination.active || card.targeted ? root.accent : root.ink
                }
                Item { Layout.fillWidth: true }
                Label {
                    visible: card.destination.active || card.isScratchpad
                    text: card.isScratchpad ? String(card.items.length) : "●"
                    color: card.destination.active ? root.accent : root.quiet
                }
            }

            Flow {
                id: tiles
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(Commons.Style.space(30), implicitHeight)
                spacing: root.gap / 4
                Repeater {
                    model: card.items
                    WindowTile {
                        required property var modelData
                        window: modelData
                        previewWidth: Math.max(1, Math.min(Commons.Style.space(208),
                            Math.floor(card.items.length === 1
                                ? tiles.width : (tiles.width - tiles.spacing) / 2)))
                    }
                }
            }
        }
    }

    PanelWindow {
        id: panel
        screen: root.output
        visible: root.opened
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "omarchy-workspace-mover"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        FocusScope {
            id: surface
            anchors.fill: parent
            Keys.onEscapePressed: root.dismiss()
            Keys.onPressed: event => {
                if (!event.matches(StandardKey.Undo)) return
                event.accepted = true
                if (!event.isAutoRepeat && !root.dragged) root.undoMove()
            }

            Rectangle {
                anchors.fill: parent
                color: Commons.Color.menu.scrim
                MouseArea { anchors.fill: parent; onClicked: root.dismiss() }
            }

            Rectangle {
                id: frame
                anchors.centerIn: parent
                width: Math.min(Commons.Style.space(root.iconsOnly ? 780 : 1240), surface.width - root.gap * 4)
                height: Math.min(body.implicitHeight + root.gap * 4, surface.height - root.gap * 4)
                radius: Math.max(root.gap, Commons.Style.cornerRadius)
                color: Commons.Color.menu.background
                border.color: Qt.alpha(root.ink, 0.22)
                Behavior on width {
                    enabled: root.opened
                    NumberAnimation { duration: Commons.Style.duration(170); easing.type: Easing.OutCubic }
                }
                Behavior on height {
                    enabled: root.opened
                    NumberAnimation { duration: Commons.Style.duration(170); easing.type: Easing.OutCubic }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: root.commandPending ? Qt.BusyCursor : Qt.ArrowCursor
                }

                ColumnLayout {
                    id: body
                    anchors.fill: parent
                    anchors.margins: root.gap * 2
                    spacing: root.gap

                    Flickable {
                        id: viewport
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: stacks.implicitHeight
                        contentWidth: width
                        contentHeight: stacks.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        clip: true

                        readonly property real dragScrollStep: {
                            if (!root.dragged || contentHeight <= height) return 0
                            const point = mapFromItem(surface, root.dragPoint)
                            if (!contains(point)) return 0
                            const edge = Math.min(height / 2, Commons.Style.space(36))
                            const step = Commons.Style.space(9)
                            if (point.y < edge && contentY > 0) return -step
                            if (point.y > height - edge && contentY < contentHeight - height) return step
                            return 0
                        }

                        function boundedContentY(y) {
                            return Math.max(0, Math.min(y, contentHeight - height))
                        }

                        function intersectsTile(tile) {
                            let x = 0
                            let y = 0
                            let item = tile
                            while (item && item !== contentItem) {
                                x += item.x
                                y += item.y
                                item = item.parent
                            }
                            return item === contentItem && tile.visible && tile.width > 0 && tile.height > 0
                                && x < contentX + width && x + tile.width > contentX
                                && y < contentY + height && y + tile.height > contentY
                        }

                        function reveal(item) {
                            const top = item.mapToItem(contentItem, 0, 0).y
                            const bottom = top + item.height
                            if (top < contentY || item.height > height)
                                contentY = boundedContentY(top)
                            else if (bottom > contentY + height)
                                contentY = boundedContentY(bottom - height)
                        }

                        onContentYChanged: if (root.dragged) root.updateDropTarget()

                        Timer {
                            interval: 16
                            repeat: true
                            running: viewport.dragScrollStep !== 0
                            onTriggered: viewport.contentY = viewport.boundedContentY(viewport.contentY + viewport.dragScrollStep)
                        }

                        ColumnLayout {
                            id: stacks
                            width: viewport.width
                            spacing: root.gap * 2

                            Repeater {
                                model: root.groups
                                ColumnLayout {
                                    id: section
                                    required property int index
                                    required property var modelData
                                    readonly property var visibleSlots: root.showAll ? modelData.slots
                                        : modelData.slots.filter((slot, index) => slot.slot ? slot.slot <= 5 : index < 5)
                                    readonly property var hiddenActive: root.showAll ? undefined : modelData.slots.find(slot =>
                                        slot.active && !visibleSlots.some(visible => visible.key === slot.key))
                                    Layout.fillWidth: true
                                    spacing: root.gap

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Label {
                                            text: root.groups.filter(group => group.label === section.modelData.label).length > 1
                                                ? section.modelData.name : section.modelData.label
                                            font.bold: true
                                        }
                                        Label {
                                            visible: section.hiddenActive !== undefined
                                            text: section.hiddenActive ? "● " + section.hiddenActive.label : ""
                                            color: root.accent
                                        }
                                        Item { Layout.fillWidth: true }
                                        ViewToggle {
                                            visible: section.index === 0
                                            text: "Icons only"
                                            checked: root.iconsOnly
                                            onClicked: {
                                                root.iconsOnly = checked
                                                viewport.contentY = 0
                                            }
                                        }
                                        ViewToggle {
                                            visible: section.index === 0
                                            text: root.showAll ? "Show fewer" : "Show all"
                                            checked: root.showAll
                                            onClicked: root.showAll = checked
                                        }
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: Math.max(1, Math.min(5, Math.floor(stacks.width / Commons.Style.space(120))))
                                        uniformCellWidths: true
                                        rowSpacing: root.gap
                                        columnSpacing: root.gap
                                        Repeater {
                                            model: section.visibleSlots
                                            WorkspaceCard {
                                                required property var modelData
                                                destination: modelData
                                            }
                                        }
                                    }
                                }
                            }

                            WorkspaceCard {
                                destination: ({ key: Workspaces.scratchpad, label: "Scratchpad", active: false })
                            }
                        }
                    }

                    Label {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Commons.Style.space(20)
                        elide: Text.ElideRight
                        color: root.message ? Commons.Color.urgent : root.quiet
                        text: root.commandPending ? "Applying workspace change…"
                            : root.message || root.hoveredTitle || (root.selection
                            ? "Moving " + root.selection.title : "")
                    }
                }
            }

            // constraintSize scales display only. This pool bounds the source-size capture contexts.
            Repeater {
                model: root.opened && !root.iconsOnly ? Workspaces.maxPreviews : 0
                Item {
                    id: slot
                    required property int index
                    readonly property var tile: root.previewTiles[index] ?? null

                    WindowPreview {
                        parent: slot.tile?.previewArea ?? slot
                        anchors.fill: parent
                        captureSource: slot.tile?.window.captureSource ?? null
                    }
                }
            }

            Image {
                x: root.dragPoint.x - width / 2
                y: root.dragPoint.y - height / 2
                width: Commons.Style.space(root.dragImage ? 138 : 32)
                height: root.dragImage ? Commons.Style.space(86) : width
                source: root.dragImage ? root.dragImage.url : root.dragged ? root.iconPath(root.dragged.app) : ""
                visible: root.dragged !== null
                fillMode: Image.PreserveAspectFit
                z: 2
            }
        }
    }
}
