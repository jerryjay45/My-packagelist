pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// colours follow the KDE colour scheme (and accent colour) in ~/.config/kdeglobals
Singleton {
    id: root

    SystemPalette { id: pal; colorGroup: SystemPalette.Active }
    property var kde: ({})

    function pick(key, fallback) { return kde[key] ?? fallback; }

    readonly property color bg: Qt.alpha(pick("Window/BackgroundNormal", pal.window), 0.65) // lower = more see-through
    readonly property color surface: pick("Button/BackgroundNormal", pal.button)
    readonly property color text: pick("Window/ForegroundNormal", pal.windowText)
    readonly property color accent: pick("Selection/BackgroundNormal", pal.highlight)
    readonly property color accentText: pick("Selection/ForegroundNormal", pal.highlightedText)
    readonly property int barHeight: 36
    readonly property int fontSize: 14

    // KDE writes colours as "r,g,b"
    function parse(content) {
        const found = {};
        let group = "";
        for (const raw of content.split("\n")) {
            const line = raw.trim();
            if (line.startsWith("[")) {
                const m = line.match(/^\[Colors:(\w+)\]$/);
                group = m ? m[1] : "";
                continue;
            }
            const eq = line.indexOf("=");
            if (!group || eq < 0) continue;
            const c = line.slice(eq + 1).split(",").map(Number);
            if (c.length >= 3 && c.every(n => !isNaN(n)))
                found[group + "/" + line.slice(0, eq)] = Qt.rgba(c[0] / 255, c[1] / 255, c[2] / 255, 1);
        }
        kde = found;
    }

    // reload when you change the colour scheme or accent
    FileView {
        path: Quickshell.env("HOME") + "/.config/kdeglobals"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parse(text())
    }
}
