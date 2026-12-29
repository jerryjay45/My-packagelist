import Quickshell
import Quickshell.Bluetooth
import QtQuick
import org.kde.kirigami as Kirigami

// switch Bluetooth and connect paired devices
PopupWindow {
    id: menu
    implicitWidth: 300
    implicitHeight: body.height + 32
    color: "transparent"
    grabFocus: true

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property var devices: (adapter?.devices.values ?? [])
        .filter(d => d.paired)
        .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))

    component Entry: Rectangle {
        id: entry
        property string label
        property string icon
        property bool on: false
        property string note: ""
        signal picked()

        width: 260; height: 34; radius: 17
        color: area.containsMouse ? Theme.surface : "transparent"

        Kirigami.Icon {
            x: 10; width: 16; height: 16
            anchors.verticalCenter: parent.verticalCenter
            source: entry.icon
            isMask: true
            color: entry.on ? Theme.accent : Theme.text
        }
        Text {
            x: 36; width: 130
            anchors.verticalCenter: parent.verticalCenter
            text: entry.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font.pixelSize: Theme.fontSize
            font.bold: entry.on
        }
        Text {
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: entry.note
            color: Qt.alpha(Theme.text, 0.6)
            font.pixelSize: Theme.fontSize - 3
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: entry.picked()
        }
    }

    Rectangle {
        anchors { fill: parent; topMargin: 8 }
        radius: 16
        color: Qt.alpha(Theme.bg, 1)
        border.color: Qt.alpha(Theme.accent, 1)

        Column {
            id: body
            anchors.centerIn: parent
            spacing: 4

            Entry {
                label: "Bluetooth"
                icon: "bluetooth-symbolic"
                onPicked: if (menu.adapter) menu.adapter.enabled = !menu.adapter.enabled
                RoundSwitch {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    on: menu.adapter?.enabled ?? false
                }
            }

            Repeater {
                model: menu.adapter?.enabled ? menu.devices : []

                Entry {
                    required property var modelData
                    label: modelData.name
                    icon: (modelData.icon || "bluetooth") + "-symbolic"
                    on: modelData.connected
                    note: modelData.state === BluetoothDeviceState.Connecting ? "Connecting…"
                        : !modelData.connected ? ""
                        : modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%"
                        : "Connected"
                    onPicked: modelData.connected ? modelData.disconnect() : modelData.connect()
                }
            }

            Entry {
                label: "Pair or manage devices"
                icon: "configure-symbolic"
                onPicked: {
                    menu.visible = false;
                    Quickshell.execDetached(Session.settingsCommand("bluetooth"));
                }
            }
        }
    }
}
