pragma Singleton
import Quickshell
import Quickshell.Io

// pinned apps, shared by both docks and saved between restarts
Singleton {
    readonly property var list: saved.pins

    function add(url) {
        if (saved.pins.includes(url)) return;
        saved.pins = [...saved.pins, url];
        file.writeAdapter();
    }

    function remove(url) {
        saved.pins = saved.pins.filter(p => p !== url);
        file.writeAdapter();
    }

    // save a new order after dragging
    function reorder(urls) {
        saved.pins = [...urls].map(String);
        file.writeAdapter();
    }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/quickshell/mybar/pins.json"
        blockLoading: true
        printErrors: false // the file doesn't exist until you first pin something

        JsonAdapter {
            id: saved
            property var pins: [
                "applications:org.kde.dolphin.desktop",
                "preferred://browser",
                "applications:org.kde.konsole.desktop"
            ]
        }
    }
}
