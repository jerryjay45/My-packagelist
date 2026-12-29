import QtQuick

// one row in the dock's right-click menu
Rectangle {
    id: button
    property string label
    signal picked

    width: 180
    height: 30
    radius: 8
    color: area.containsMouse ? Theme.accent : "transparent"

    Text {
        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
        text: button.label
        font.pixelSize: Theme.fontSize
        color: Theme.text
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: button.picked()
    }
}
