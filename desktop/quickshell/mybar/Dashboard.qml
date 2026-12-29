import Quickshell
import QtQuick

// dropdown under the clock: calendar and notification history
PopupWindow {
    id: dash
    implicitWidth: 380
    implicitHeight: body.implicitHeight + 40
    color: "transparent"
    grabFocus: true // clicking elsewhere closes it

    property date today: new Date()
    property int month: today.getMonth()
    property int year: today.getFullYear()

    onVisibleChanged: if (visible) {
        today = new Date();
        month = today.getMonth();
        year = today.getFullYear();
    }

    function step(by) {
        const d = new Date(year, month + by, 1);
        month = d.getMonth();
        year = d.getFullYear();
    }

    Rectangle {
        anchors { fill: parent; topMargin: 8 }
        radius: 16
        color: Qt.alpha(Theme.bg, 0.97)
        border.color: Qt.alpha(Theme.text, 0.15)

        Column {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 10

            Stats {
                width: parent.width
                active: dash.visible
            }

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
                        width: body.width / 7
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

                        width: body.width / 7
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

            // fixed height, so the dropdown never has to resize while open
            ListView {
                id: list
                width: parent.width
                height: 240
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
