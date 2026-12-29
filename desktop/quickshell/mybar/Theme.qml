pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// colours follow the theme selected in Kvantum Manager,
// falling back to the KDE colour scheme
Singleton {
    id: root

    SystemPalette { id: pal; colorGroup: SystemPalette.Active }
    property var kv: ({})

    function pick(key, fallback) { return kv[key] ?? fallback; }

    readonly property color bg: Qt.alpha(pick("window.color", pal.window), 0.65) // lower = more see-through
    readonly property color surface: pick("button.color", pal.button)
    readonly property color text: pick("window.text.color", pick("text.color", pal.windowText))
    readonly property color accent: pick("highlight.color", pal.highlight)
    readonly property color accentText: pick("highlight.text.color", pal.highlightedText)
    readonly property int barHeight: 36
    readonly property int fontSize: 14

    function parse(content) {
        const found = {};
        let inColors = false;
        for (const raw of content.split("\n")) {
            const line = raw.trim();
            if (line.startsWith("[")) { inColors = line === "[GeneralColors]"; continue; }
            const eq = line.indexOf("=");
            if (!inColors || eq < 0) continue;
            let value = line.slice(eq + 1).trim();
            // Kvantum writes #RRGGBBAA, QML expects #AARRGGBB, so drop the alpha
            if (value.startsWith("#") && value.length === 9) value = value.slice(0, 7);
            found[line.slice(0, eq).trim()] = value;
        }
        kv = found;
    }

    // reload when you change theme in Kvantum Manager
    FileView {
        path: Quickshell.env("HOME") + "/.config/Kvantum/kvantum.kvconfig"
        watchChanges: true
        onFileChanged: { reload(); loader.running = true; }
    }

    Process {
        id: loader
        running: true
        command: ["sh", "-c", [
            'n=$(sed -n "s/^theme=//p" "$HOME/.config/Kvantum/kvantum.kvconfig")',
            'for d in "$HOME/.config/Kvantum" "$HOME/.local/share/Kvantum" /usr/share/Kvantum; do',
            '  for f in "$d/$n/$n.kvconfig" "$d/${n%Dark}/$n.kvconfig"; do',
            '    [ -f "$f" ] && exec cat "$f"',
            '  done',
            'done'
        ].join("\n")]
        stdout: StdioCollector { onStreamFinished: root.parse(this.text) }
    }
}
