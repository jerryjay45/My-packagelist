import Quickshell
import Quickshell.Bluetooth
import QtQuick

// network, Bluetooth and power
PopupWindow {
    id: menu
    implicitWidth: 196
    implicitHeight: entries.height + 24
    color: "transparent"
    grabFocus: true

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    property string confirming: "" // power action waiting for a second click

    onVisibleChanged: confirming = ""

    function run(command) {
        menu.visible = false;
        Quickshell.execDetached(command);
    }

    function kde(method) {
        run(["busctl", "--user", "call", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown", method]);
    }

    function confirm(name, action) {
        if (confirming === name) action();
        else confirming = name;
    }

    Rectangle {
        anchors { fill: parent; topMargin: 8 }
        radius: 12
        color: Qt.alpha(Theme.bg, 0.97)
        border.color: Qt.alpha(Theme.text, 0.15)

        Column {
            id: entries
            anchors.centerIn: parent

            DockButton {
                label: "Network settings"
                onPicked: menu.run(["kcmshell6", "kcm_networkmanagement"])
            }
            DockButton {
                visible: menu.adapter !== null
                label: menu.adapter?.enabled ? "Turn Bluetooth off" : "Turn Bluetooth on"
                onPicked: menu.adapter.enabled = !menu.adapter.enabled
            }
            DockButton {
                label: "Bluetooth devices"
                onPicked: menu.run(["kcmshell6", "kcm_bluetooth"])
            }

            Rectangle { width: 180; height: 1; color: Qt.alpha(Theme.text, 0.15) }

            DockButton {
                label: "Lock"
                onPicked: menu.run(["loginctl", "lock-session"])
            }
            DockButton {
                label: "Sleep"
                onPicked: menu.run(["systemctl", "suspend"])
            }
            DockButton {
                label: menu.confirming === "logout" ? "Click again to log out" : "Log out"
                onPicked: menu.confirm("logout", () => menu.kde("logout"))
            }
            DockButton {
                label: menu.confirming === "reboot" ? "Click again to restart" : "Restart"
                onPicked: menu.confirm("reboot", () => menu.kde("logoutAndReboot"))
            }
            DockButton {
                label: menu.confirming === "off" ? "Click again to shut down" : "Shut down"
                onPicked: menu.confirm("off", () => menu.kde("logoutAndShutdown"))
            }
        }
    }
}
