import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick

// network status from NetworkManager; click for the settings
MouseArea {
    id: net
    property string kind: "none"   // "wired", "wifi" or "none"
    property int signalStrength: 0

    implicitWidth: 20
    implicitHeight: 20
    onClicked: Quickshell.execDetached(["kcmshell6", "kcm_networkmanagement"])

    readonly property string iconName: {
        if (kind === "wired") return "network-wired-activated";
        if (kind === "none") return "network-wired-disconnected";
        if (signalStrength >= 75) return "network-wireless-signal-excellent";
        if (signalStrength >= 50) return "network-wireless-signal-good";
        if (signalStrength >= 25) return "network-wireless-signal-ok";
        return "network-wireless-signal-weak";
    }

    IconImage {
        anchors.fill: parent
        source: Quickshell.iconPath(net.iconName, "network-wired")
    }

    // prints "kind:signal"; a cable wins over Wi-Fi
    Process {
        id: check
        running: true
        command: ["sh", "-c",
            "s=$(LC_ALL=C nmcli -t -f TYPE,STATE device); " +
            "if echo \"$s\" | grep -q '^ethernet:connected'; then echo wired:0; " +
            "elif echo \"$s\" | grep -q '^wifi:connected'; then " +
            "echo wifi:$(LC_ALL=C nmcli -t -f IN-USE,SIGNAL device wifi list --rescan no | awk -F: '$1==\"*\"{print $2; exit}'); " +
            "else echo none:0; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(":");
                net.kind = parts[0] || "none";
                net.signalStrength = Number(parts[1]) || 0;
            }
        }
    }

    // refresh every 10 seconds
    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: check.running = true
    }
}
