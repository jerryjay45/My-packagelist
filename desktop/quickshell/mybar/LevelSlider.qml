import QtQuick
import org.kde.kirigami as Kirigami

// icon, draggable pill and percentage; level runs from 0 to 1
Item {
    id: root
    property string icon
    property real level: 0
    property bool live: true // false: only report when the mouse is released
    signal moved(real value)

    property real dragged: -1
    readonly property real shown: dragged >= 0 ? dragged : level

    height: 22

    Kirigami.Icon {
        width: 18; height: 18
        anchors.verticalCenter: parent.verticalCenter
        source: root.icon
        isMask: true
        color: Theme.text
    }

    Rectangle {
        id: track
        x: 28
        width: parent.width - 28 - 46
        height: 8; radius: 4
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.surface

        Rectangle {
            width: parent.width * Math.min(1, root.shown)
            height: parent.height; radius: 4
            color: Theme.accent
        }
        Rectangle {
            x: (parent.width - width) * Math.min(1, root.shown)
            anchors.verticalCenter: parent.verticalCenter
            width: 16; height: 16; radius: 8
            color: Theme.text
        }
        MouseArea {
            anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
            preventStealing: true

            function at(x) { return Math.max(0, Math.min(1, x / width)); }
            function drag(x) {
                root.dragged = at(x);
                if (root.live) root.moved(root.dragged);
            }

            onPressed: mouse => drag(mouse.x)
            onPositionChanged: mouse => drag(mouse.x)
            onReleased: {
                if (!root.live) root.moved(root.dragged);
                root.dragged = -1;
            }
            onCanceled: root.dragged = -1
        }
    }

    Text {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: Math.round(root.shown * 100) + "%"
        color: Theme.text
        font.pixelSize: Theme.fontSize - 2
    }
}
