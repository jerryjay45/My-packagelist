import QtQuick

// shows on/off; the row around it handles the click
Rectangle {
    id: root
    property bool on: false

    width: 36; height: 20; radius: 10
    color: on ? Theme.accent : Qt.alpha(Theme.text, 0.25)

    Rectangle {
        x: root.on ? 18 : 2
        y: 2
        width: 16; height: 16; radius: 8
        color: root.on ? Theme.accentText : Theme.text
        Behavior on x { NumberAnimation { duration: 120 } }
    }
}
