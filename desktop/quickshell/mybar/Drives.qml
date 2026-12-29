import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick

// USB drives: icon appears when one is plugged in
MouseArea {
    id: root
    property var drives: []
    visible: drives.length > 0
    implicitWidth: 20
    implicitHeight: 20
    onClicked: popup.visible = !popup.visible
    onVisibleChanged: if (!visible) popup.visible = false

    function parse(json) {
        const found = [];
        for (const disk of JSON.parse(json).blockdevices) {
            if (disk.tran !== "usb") continue;
            const parts = (disk.children ?? [disk]).filter(p => p.fstype);
            for (const p of parts)
                found.push({ path: p.path, disk: disk.path,
                             name: (p.label || disk.model || p.name) + "  (" + p.size + ")" });
        }
        // only update on a real change, so the menu does not flicker
        if (JSON.stringify(found) !== JSON.stringify(drives)) drives = found;
    }

    Process {
        id: scan
        command: ["lsblk", "-J", "-o", "NAME,PATH,LABEL,MODEL,SIZE,TRAN,FSTYPE"]
        stdout: StdioCollector { onStreamFinished: root.parse(this.text) }
    }
    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: scan.running = true
    }

    // mount if needed, then open in the file manager
    function openDrive(path) {
        popup.visible = false;
        Quickshell.execDetached(["sh", "-c", [
            'm=$(lsblk -no MOUNTPOINT "$1")',
            '[ -n "$m" ] || udisksctl mount -b "$1" || { notify-send "Could not mount drive" "$1"; exit 1; }',
            'xdg-open "$(lsblk -no MOUNTPOINT "$1" | head -n1)"'
        ].join("\n"), "sh", path]);
    }

    // unmount every partition, and only power off if all of them succeed
    function eject(disk) {
        popup.visible = false;
        Quickshell.execDetached(["sh", "-c", [
            'for p in $(lsblk -nrpo NAME "$1"); do',
            '  [ -z "$(lsblk -dno MOUNTPOINT "$p")" ] && continue',
            '  udisksctl unmount -b "$p" || { notify-send "Do not unplug yet" "$p is still in use"; exit 1; }',
            'done',
            'udisksctl power-off -b "$1" && notify-send "Safe to unplug" "$1" || notify-send "Do not unplug yet" "Eject failed"'
        ].join("\n"), "sh", disk]);
    }

    IconImage {
        anchors.fill: parent
        source: Quickshell.iconPath("drive-removable-media-usb", "drive-removable-media")
    }

    PopupWindow {
        id: popup
        visible: false
        grabFocus: true
        color: "transparent"
        implicitWidth: 300
        implicitHeight: list.height + 24
        anchor { item: root; edges: Edges.Bottom | Edges.Right; gravity: Edges.Bottom | Edges.Left }

        Rectangle {
            anchors { fill: parent; topMargin: 8 }
            radius: 12
            color: Qt.alpha(Theme.bg, 0.97)
            border.color: Qt.alpha(Theme.text, 0.15)

            Column {
                id: list
                anchors.centerIn: parent

                Repeater {
                    model: root.drives

                    Column {
                        id: drive
                        required property var modelData
                        Text {
                            width: 280; leftPadding: 10; topPadding: 4
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            color: Qt.alpha(Theme.text, 0.6)
                            font.pixelSize: Theme.fontSize
                            text: drive.modelData.name
                        }
                        DockButton {
                            width: 280
                            label: "Open"
                            onPicked: root.openDrive(drive.modelData.path)
                        }
                        DockButton {
                            width: 280
                            label: "Eject whole drive"
                            onPicked: root.eject(drive.modelData.disk)
                        }
                    }
                }
            }
        }
    }
}
