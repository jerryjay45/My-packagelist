pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// shared by the dropdowns on every monitor
Singleton {
    id: root
    property bool awake: false
    property bool nightLight: false

    // blocks sleep and screen blanking for as long as this process runs
    Process {
        running: root.awake
        command: ["kde-inhibit", "--power", "--screenSaver", "sleep", "infinity"]
        onExited: root.awake = false
    }

    function refresh() { check.running = true; }

    Process {
        id: check
        command: ["busctl", "--user", "get-property", "org.kde.KWin",
                  "/org/kde/KWin/NightLight", "org.kde.KWin.NightLight", "enabled"]
        stdout: StdioCollector { onStreamFinished: root.nightLight = this.text.trim() === "b true" }
    }

    // "Constant" mode warms the screen straight away, whatever the time
    Process {
        id: apply
        property bool on: false
        command: ["sh", "-c", [
            'kwriteconfig6 --notify --file kwinrc --group NightColor --key Mode Constant',
            'kwriteconfig6 --notify --file kwinrc --group NightColor --key Active "$1"',
            'busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure'
        ].join("\n"), "sh", on ? "true" : "false"]
        onExited: recheck.start()
    }
    Timer { id: recheck; interval: 500; onTriggered: root.refresh() }

    function toggleNightLight() {
        apply.on = !nightLight;
        apply.running = true;
    }
}
