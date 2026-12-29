import Quickshell
import Quickshell.Widgets
import QtQuick

// small round button for the media controls
Rectangle {
    id: button
    property string icon
    signal pressed

    implicitWidth: 26
    implicitHeight: 26
    radius: 13
    color: area.containsMouse ? Theme.surface : "transparent"
    opacity: enabled ? 1 : 0.4

    IconImage {
        anchors.centerIn: parent
        implicitSize: 16
        source: Quickshell.iconPath(button.icon)
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: button.pressed()
    }
}
