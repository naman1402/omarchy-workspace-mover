import QtQuick
import qs.Ui as Ui

Ui.BarWidget {
    id: root
    moduleName: "io.github.naman1402.workspace-mover"
    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    Ui.BarIconButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        text: "󰕰"
        tooltipText: "Workspace Mover"
        onPressed: function(buttonCode) {
            if (buttonCode === Qt.LeftButton)
                root.bar.shell.toggle(root.moduleName, "")
        }
    }
}
