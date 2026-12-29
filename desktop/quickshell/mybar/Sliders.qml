import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick

// volume, plus one brightness slider per monitor KDE can control
Column {
    id: root
    spacing: 8
    property var displays: []
    readonly property PwNode sink: Pipewire.defaultAudioSink

    function refresh() { list.running = true; }

    function setBrightness(index, level) {
        const all = displays.slice();
        const d = all[index];
        // never below 5%, so a screen can't be dragged to black
        const value = Math.round(d.max * Math.max(0.05, level));
        all[index] = { name: d.name, label: d.label, value: value, max: d.max };
        displays = all;
        // the flag 1 asks KDE not to show its pop-up
        Quickshell.execDetached(["busctl", "--user", "call", "org.kde.ScreenBrightness",
            "/org/kde/ScreenBrightness/" + d.name, "org.kde.ScreenBrightness.Display",
            "SetBrightness", "iu", String(value), "1"]);
    }

    // prints one line per monitor: name|label|brightness|max
    Process {
        id: list
        command: ["sh", "-c", [
            's=org.kde.ScreenBrightness; p=/org/kde/ScreenBrightness',
            'get() { busctl --user get-property $s "$p/$1" $s.Display "$2" | cut -d" " -f2- | tr -d \\"; }',
            'for n in $(busctl --user get-property $s $p $s DisplaysDBusNames | cut -d" " -f3- | tr -d \\"); do',
            '  echo "$n|$(get $n Label)|$(get $n Brightness)|$(get $n MaxBrightness)"',
            'done'
        ].join("\n")]
        stdout: StdioCollector {
            onStreamFinished: root.displays = this.text.trim().split("\n").filter(l => l).map(l => {
                const f = l.split("|");
                return { name: f[0], label: f[1], value: Number(f[2]), max: Number(f[3]) };
            })
        }
    }

    PwObjectTracker { objects: [root.sink] }

    LevelSlider {
        width: parent.width
        icon: "audio-volume-high-symbolic"
        level: root.sink?.audio?.volume ?? 0
        onMoved: value => { if (root.sink?.audio) root.sink.audio.volume = value; }
    }

    Repeater {
        model: root.displays

        Column {
            id: monitor
            required property var modelData
            required property int index
            width: root.width

            Text {
                text: monitor.modelData.label
                width: parent.width
                elide: Text.ElideRight
                textFormat: Text.PlainText
                color: Qt.alpha(Theme.text, 0.6)
                font.pixelSize: Theme.fontSize - 3
            }
            LevelSlider {
                width: parent.width
                icon: "brightness-high-symbolic"
                live: false // monitors are slow to respond over DDC/CI
                level: monitor.modelData.max > 0 ? monitor.modelData.value / monitor.modelData.max : 0
                onMoved: value => root.setBrightness(monitor.index, value)
            }
        }
    }
}
