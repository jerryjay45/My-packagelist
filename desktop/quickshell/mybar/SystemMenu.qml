import Quickshell
import Quickshell.Bluetooth
import QtQuick
import org.kde.kirigami as Kirigami

// network, Bluetooth and power
PopupWindow {
    id: menu
    implicitWidth: 260
    implicitHeight: entries.height + 32
    color: "transparent"
    grabFocus: true

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    property string confirming: "" // power action waiting for a second click

    onVisibleChanged: confirming = ""

    function run(command) {
        menu.visible = false;
        Quickshell.execDetached(command);
    }

    function confirm(name, action) {
        if (confirming === name) action();
        else confirming = name;
    }

    component Entry: Rectangle {
        id: entry
        property string label
        property string icon
        property bool warn: false // waiting for the second click
        property bool switchable: false
        property bool on: false
        signal picked()

        width: 220; height: 34; radius: 17
        color: warn ? Theme.accent : area.containsMouse ? Theme.surface : "transparent"

        Kirigami.Icon {
            x: 10
            width: 16; height: 16
            anchors.verticalCenter: parent.verticalCenter
            source: entry.icon
            isMask: true
            color: entry.warn ? Theme.accentText : Theme.text
        }
        Text {
            x: 36
            anchors.verticalCenter: parent.verticalCenter
            text: entry.label
            color: entry.warn ? Theme.accentText : Theme.text
            font.pixelSize: Theme.fontSize
        }
        RoundSwitch {
            visible: entry.switchable
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            on: entry.on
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
            id: entries
            anchors.centerIn: parent
            spacing: 8

            MenuCard {
                width: 236; height: links.height + 16

                Column {
                    id: links
                    x: 8; y: 8

                    Entry {
                        label: "Network settings"
                        icon: "network-wired-symbolic"
                        onPicked: menu.run(Session.settingsCommand("network"))
                    }
                    Entry {
                        visible: menu.adapter !== null
                        label: "Bluetooth"
                        icon: "bluetooth-symbolic"
                        switchable: true
                        on: menu.adapter?.enabled ?? false
                        onPicked: menu.adapter.enabled = !menu.adapter.enabled
                    }
                    Entry {
                        label: "Bluetooth devices"
                        icon: "preferences-system-bluetooth-symbolic"
                        onPicked: menu.run(Session.settingsCommand("bluetooth"))
                    }
                }
            }

            MenuCard {
                width: 236; height: session.height + 16

                Column {
                    id: session
                    x: 8; y: 8

                    Entry {
                        label: "Lock"
                        icon: "system-lock-screen-symbolic"
                        onPicked: menu.run(["loginctl", "lock-session"])
                    }
                    Entry {
                        label: "Sleep"
                        icon: "system-suspend-symbolic"
                        onPicked: menu.run(["systemctl", "suspend"])
                    }
                    Entry {
                        warn: menu.confirming === "logout"
                        label: warn ? "Click again to log out" : "Log out"
                        icon: "system-log-out-symbolic"
                        onPicked: menu.confirm("logout", () => menu.run(Session.endCommand("logout")))
                    }
                    Entry {
                        warn: menu.confirming === "reboot"
                        label: warn ? "Click again to restart" : "Restart"
                        icon: "system-reboot-symbolic"
                        onPicked: menu.confirm("reboot", () => menu.run(Session.endCommand("reboot")))
                    }
                    Entry {
                        warn: menu.confirming === "off"
                        label: warn ? "Click again to shut down" : "Shut down"
                        icon: "system-shutdown-symbolic"
                        onPicked: menu.confirm("off", () => menu.run(Session.endCommand("off")))
                    }
                }
            }
        }
    }
}
