import Quickshell
import QtQuick

PanelWindow {
    id: window
    anchors { top: true; right: true }
    margins { top: 8; right: 8 }
    exclusiveZone: 0
    implicitWidth: 360
    implicitHeight: Math.max(1, stack.implicitHeight)
    color: "transparent"
    visible: Notifs.popups.length > 0

    Column {
        id: stack
        width: parent.width
        spacing: 8

        Repeater {
            // ScriptModel keeps existing cards when a new one arrives
            model: ScriptModel { values: Notifs.popups.slice(0, 4) }

            NotificationCard {
                id: popup
                required property var modelData
                note: modelData
                floating: true
                width: stack.width

                // critical ones stay until you close them
                Timer {
                    running: popup.modelData.urgency !== 2
                    interval: 6000
                    onTriggered: {
                        const n = popup.modelData;
                        Notifs.hidePopup(n);
                        if (n.transient) n.expire();
                    }
                }
            }
        }
    }
}
