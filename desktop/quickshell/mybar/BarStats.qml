import Quickshell.Io
import QtQuick

// small CPU and RAM bars for the right pill
MouseArea {
    id: root
    property var lastCpu: null
    property real cpu: 0
    property real ram: 0

    implicitWidth: column.width
    implicitHeight: column.height

    function parse(text) {
        let total = 0;
        for (const line of text.trim().split("\n")) {
            const f = line.trim().split(/\s+/);
            if (f[0] === "cpu") {
                const n = f.slice(1, 9).map(Number);
                const now = { all: n.reduce((a, b) => a + b, 0), idle: n[3] + n[4] };
                if (lastCpu && now.all > lastCpu.all)
                    cpu = 1 - (now.idle - lastCpu.idle) / (now.all - lastCpu.all);
                lastCpu = now;
            } else if (f[0] === "MemTotal:") total = Number(f[1]);
            else if (f[0] === "MemAvailable:") ram = 1 - Number(f[1]) / total;
        }
    }

    Process {
        id: read
        command: ["sh", "-c", "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo"]
        stdout: StdioCollector { onStreamFinished: root.parse(this.text) }
    }
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: true
        onTriggered: read.running = true
    }

    Column {
        id: column
        spacing: 2

        Repeater {
            model: ["CPU", "RAM"]

            Row {
                id: row
                required property string modelData
                spacing: 6

                Text {
                    width: 24
                    text: row.modelData
                    color: Theme.text
                    font.pixelSize: 10
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40; height: 5; radius: 3
                    color: Qt.alpha(Theme.text, 0.2)

                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, row.modelData === "CPU" ? root.cpu : root.ram))
                        height: parent.height; radius: 3
                        color: Theme.accent
                    }
                }
            }
        }
    }
}
