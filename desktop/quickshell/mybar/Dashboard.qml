import Quickshell
import QtQuick
import org.kde.kirigami as Kirigami

// dropdown under the clock: calendar and notification history
PopupWindow {
    id: dash
    implicitWidth: 740
    implicitHeight: body.height + 40
    color: "transparent"
    grabFocus: true // clicking elsewhere closes it

    property date today: new Date()
    property int month: today.getMonth()
    property int year: today.getFullYear()

    onVisibleChanged: if (visible) {
        Toggles.refresh();
        sliders.refresh();
        today = new Date();
        month = today.getMonth();
        year = today.getFullYear();
    }

    function step(by) {
        const d = new Date(year, month + by, 1);
        month = d.getMonth();
        year = d.getFullYear();
    }

    component Card: Rectangle {
        width: 348
        radius: 12
        color: Qt.alpha(Theme.surface, 0.35)
        border.color: Qt.alpha(Theme.text, 0.08)
    }

    component Toggle: Rectangle {
        id: toggle
        property string label
        property string icon
        property bool on: false
        signal picked()

        width: 168; height: 48; radius: 24
        color: Qt.alpha(Theme.surface, toggleArea.containsMouse ? 0.8 : 0.35)

        Kirigami.Icon {
            x: 14
            width: 18; height: 18
            anchors.verticalCenter: parent.verticalCenter
            source: toggle.icon
            isMask: true
            color: Theme.text
        }
        Text {
            x: 40
            anchors.verticalCenter: parent.verticalCenter
            text: toggle.label
            font.pixelSize: Theme.fontSize - 2
            color: Theme.text
        }
        // round switch
        Rectangle {
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            width: 36; height: 20; radius: 10
            color: toggle.on ? Theme.accent : Qt.alpha(Theme.text, 0.25)

            Rectangle {
                x: toggle.on ? 18 : 2
                y: 2
                width: 16; height: 16; radius: 8
                color: toggle.on ? Theme.accentText : Theme.text
                Behavior on x { NumberAnimation { duration: 120 } }
            }
        }
        MouseArea {
            id: toggleArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: toggle.picked()
        }
    }

    component Action: Rectangle {
        id: action
        property string label
        property string icon
        property var command

        width: 168; height: 48; radius: 24
        color: Qt.alpha(Theme.surface, actionArea.containsMouse ? 0.8 : 0.35)

        Row {
            anchors.centerIn: parent
            spacing: 8
            Kirigami.Icon {
                width: 18; height: 18
                source: action.icon
                isMask: true
                color: Theme.text
            }
            Text {
                text: action.label
                font.pixelSize: Theme.fontSize - 2
                color: Theme.text
            }
        }
        MouseArea {
            id: actionArea
            anchors.fill: parent
            hoverEnabled: true
            // close the dropdown first so it isn't in the picture
            onClicked: {
                dash.visible = false;
                Quickshell.execDetached(["sh", "-c", "sleep 0.3; exec \"$@\"", "sh"].concat(action.command));
            }
        }
    }

    Rectangle {
        anchors { fill: parent; topMargin: 8 }
        radius: 16
        color: Qt.alpha(Theme.bg, 1)
        border.color: Qt.alpha(Theme.accent, 1)

        Row {
            id: body
            anchors { top: parent.top; topMargin: 16; horizontalCenter: parent.horizontalCenter }
            spacing: 12

            // left: system stats and calendar
            Column {
                id: left
                spacing: 12

                Card {
                    height: stats.height + 24
                    Stats {
                        id: stats
                        x: 12; y: 12
                        width: parent.width - 24
                        active: dash.visible
                    }
                }

                Card {
                    height: calendarColumn.height + 24
                    Column {
                        id: calendarColumn
                        x: 12; y: 12
                        width: parent.width - 24
                        spacing: 10

                        Item {
                            width: parent.width
                            height: 24

                            Text {
                                anchors.centerIn: parent
                                text: Qt.formatDate(new Date(dash.year, dash.month, 1), "MMMM yyyy")
                                color: Theme.text
                                font { pixelSize: Theme.fontSize + 2; bold: true }
                            }
                            Text {
                                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                text: "‹"; color: Theme.text; font.pixelSize: 22
                                MouseArea { anchors { fill: parent; margins: -8 } onClicked: dash.step(-1) }
                            }
                            Text {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                text: "›"; color: Theme.text; font.pixelSize: 22
                                MouseArea { anchors { fill: parent; margins: -8 } onClicked: dash.step(1) }
                            }
                        }

                        // weekday names
                        Row {
                            Repeater {
                                model: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

                                Text {
                                    required property string modelData
                                    width: calendarColumn.width / 7
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    color: Qt.alpha(Theme.text, 0.6)
                                }
                            }
                        }

                        // six weeks of days
                        Grid {
                            columns: 7

                            Repeater {
                                model: 42

                                Rectangle {
                                    id: cell
                                    required property int index
                                    readonly property date day: new Date(dash.year, dash.month,
                                        1 - new Date(dash.year, dash.month, 1).getDay() + index)
                                    readonly property bool isToday:
                                        day.toDateString() === dash.today.toDateString()

                                    width: calendarColumn.width / 7
                                    height: 28
                                    radius: 8
                                    color: isToday ? Theme.accent : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: cell.day.getDate()
                                        color: cell.isToday ? Theme.accentText : Theme.text
                                        opacity: cell.day.getMonth() === dash.month ? 1 : 0.35
                                    }
                                }
                            }
                        }
                    }
                }

                Row {
                    visible: Session.kde
                    spacing: 12
                    Toggle {
                        label: "Keep awake"
                        icon: "video-display-symbolic"
                        on: Toggles.awake
                        onPicked: Toggles.awake = !Toggles.awake
                    }
                    Toggle {
                        label: "Night light"
                        icon: "weather-clear-night-symbolic"
                        on: Toggles.nightLight
                        onPicked: Toggles.toggleNightLight()
                    }
                }

                Row {
                    visible: Session.kde
                    spacing: 12
                    Action {
                        label: "Screenshot"
                        icon: "camera-photo-symbolic"
                        command: ["spectacle", "-r"]
                    }
                    Action {
                        label: "Record"
                        icon: "media-record-symbolic"
                        command: ["spectacle", "-R", "region"]
                    }
                }

                Card {
                    height: sliders.height + 24
                    Sliders {
                        id: sliders
                        x: 12; y: 12
                        width: parent.width - 24
                    }
                }
            }

            // right: notification history
            Card {
                id: notesCard
                height: left.height

                Column {
                    x: 12; y: 12
                    width: parent.width - 24
                    spacing: 10

                    Item {
                        width: parent.width
                        height: 24

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Notifications"
                            color: Theme.text
                            font { pixelSize: Theme.fontSize; bold: true }
                        }
                        Text {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            visible: list.count > 0
                            text: "Clear all"
                            color: Theme.text
                            MouseArea { anchors { fill: parent; margins: -6 } onClicked: Notifs.clearAll() }
                        }
                    }

                    // fills the card, so the dropdown never resizes while open
                    ListView {
                        id: list
                        width: parent.width
                        height: notesCard.height - 58
                        clip: true
                        spacing: 8
                        model: Notifs.history

                        Text {
                            visible: list.count === 0
                            text: "Nothing new"
                            color: Qt.alpha(Theme.text, 0.6)
                        }

                        delegate: NotificationCard {
                            required property var modelData
                            note: modelData
                            width: list.width
                        }
                    }
                }
            }
        }
    }
}
