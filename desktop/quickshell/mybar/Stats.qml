import Quickshell
import Quickshell.Io
import QtQuick

// CPU, RAM, GPU and disk usage; only reads while active
Column {
    id: root
    property bool active: false
    property var lastCpu: null
    property var values: ({})
    spacing: 4

    onActiveChanged: if (!active) lastCpu = null

    function parse(text) {
        const next = {};
        let total = 0;
        for (const line of text.trim().split("\n")) {
            const f = line.trim().split(/\s+/);
            if (f[0] === "cpu") {
                const n = f.slice(1, 9).map(Number);
                const now = { all: n.reduce((a, b) => a + b, 0), idle: n[3] + n[4] };
                if (lastCpu && now.all > lastCpu.all)
                    next.CPU = 1 - (now.idle - lastCpu.idle) / (now.all - lastCpu.all);
                lastCpu = now;
            } else if (f[0] === "MemTotal:") total = Number(f[1]);
            else if (f[0] === "MemAvailable:") next.RAM = 1 - Number(f[1]) / total;
            else if (f[0] === "gpu") next.GPU = Number(f[1]) / 100;
            else if (f[0] === "disk") next[f[1]] = parseInt(f[2]) / 100;
        }
        values = next;
    }

    Process {
        id: read
        command: ["sh", "-c", [
            'head -n1 /proc/stat',
            'grep -E "^(MemTotal|MemAvailable):" /proc/meminfo',
            'for f in /sys/class/drm/card*/device/gpu_busy_percent; do',
            '  [ -r "$f" ] && { echo "gpu $(cat "$f")"; break; }',
            'done',
            'for d in / /home; do df -P "$d" | awk -v d="$d" \'NR==2 { print "disk", d, $5 }\'; done'
        ].join("\n")]
        stdout: StdioCollector { onStreamFinished: root.parse(this.text) }
    }
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: root.active
        onTriggered: read.running = true
    }

    Repeater {
        model: ["CPU", "RAM", "GPU", "/", "/home"]

        Item {
            id: row
            required property string modelData
            readonly property var value: root.values[modelData]
            width: root.width
            height: 18

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData
                color: Theme.text
                font.pixelSize: Theme.fontSize - 1
            }
            Rectangle {
                anchors { left: parent.left; leftMargin: 56; right: parent.right; rightMargin: 48; verticalCenter: parent.verticalCenter }
                height: 6; radius: 3
                color: Theme.surface
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, row.value ?? 0))
                    height: parent.height; radius: 3
                    color: Theme.accent
                }
            }
            Text {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: row.value === undefined ? "--" : Math.round(row.value * 100) + "%"
                color: Theme.text
                font.pixelSize: Theme.fontSize - 1
            }
        }
    }
}
