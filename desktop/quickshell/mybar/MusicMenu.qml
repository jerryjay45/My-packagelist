import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

// dropdown music player with cover art, seek bar and visualiser
PopupWindow {
    id: menu
    property MprisPlayer player: null
    property var levels: []
    implicitWidth: 420
    implicitHeight: 228
    color: "transparent"
    grabFocus: true

    function time(seconds) {
        const s = Math.max(0, Math.floor(seconds));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // the position is not pushed by players, so ask while the menu is open
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: menu.visible && (menu.player?.isPlaying ?? false)
        onTriggered: menu.player.positionChanged()
    }

    // cava only runs while the menu is open and something is playing
    Process {
        running: menu.visible && (menu.player?.isPlaying ?? false)
        command: ["sh", "-c", [
            'f="${XDG_RUNTIME_DIR:-/tmp}/mybar-cava.conf"',
            'printf "%s\\n" "[general]" "bars = 32" "framerate = 30" "[output]" "method = raw" "raw_target = /dev/stdout" "data_format = ascii" "ascii_max_range = 100" > "$f"',
            'exec cava -p "$f"'
        ].join("\n")]
        stdout: SplitParser {
            onRead: line => menu.levels = line.split(";").slice(0, 32).map(Number)
        }
        onRunningChanged: if (!running) menu.levels = []
    }

    Rectangle {
        anchors { fill: parent; topMargin: 8 }
        radius: 16
        color: Qt.alpha(Theme.bg, 0.97)
        border.color: Qt.alpha(Theme.text, 0.15)

        Rectangle {
            id: cover
            x: 16; y: 16; width: 110; height: 110; radius: 10
            color: Theme.surface
            Image {
                anchors.fill: parent
                source: menu.player?.trackArtUrl ?? ""
                sourceSize: Qt.size(220, 220)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        Column {
            anchors { left: cover.right; leftMargin: 14; right: parent.right; rightMargin: 16; top: cover.top }
            spacing: 6

            Text {
                width: parent.width
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: menu.player?.trackTitle ?? "Nothing playing"
                color: Theme.text
                font.pixelSize: Theme.fontSize + 2
                font.bold: true
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: menu.player?.trackArtist ?? ""
                color: Qt.alpha(Theme.text, 0.65)
                font.pixelSize: Theme.fontSize
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14
                topPadding: 14
                MediaButton {
                    icon: "media-skip-backward"
                    enabled: menu.player?.canGoPrevious ?? false
                    onPressed: menu.player.previous()
                }
                MediaButton {
                    icon: menu.player?.isPlaying ? "media-playback-pause" : "media-playback-start"
                    enabled: menu.player?.canTogglePlaying ?? false
                    onPressed: menu.player.togglePlaying()
                }
                MediaButton {
                    icon: "media-skip-forward"
                    enabled: menu.player?.canGoNext ?? false
                    onPressed: menu.player.next()
                }
            }
        }

        // seek bar
        Item {
            id: seek
            readonly property real length: menu.player?.lengthSupported ? menu.player.length : 0
            anchors { left: parent.left; right: parent.right; leftMargin: 16; rightMargin: 16; top: cover.bottom; topMargin: 8 }
            height: 30

            Rectangle {
                width: parent.width; height: 6; radius: 3; y: 4
                color: Theme.surface
                Rectangle {
                    width: seek.length > 0 ? parent.width * Math.min(1, menu.player.position / seek.length) : 0
                    height: parent.height; radius: 3
                    color: Theme.accent
                }
            }
            Text {
                anchors.bottom: parent.bottom
                text: menu.time(menu.player?.position ?? 0)
                color: Theme.text; font.pixelSize: Theme.fontSize - 3
            }
            Text {
                anchors { bottom: parent.bottom; right: parent.right }
                text: menu.time(seek.length)
                color: Theme.text; font.pixelSize: Theme.fontSize - 3
            }
            MouseArea {
                width: parent.width; height: 16
                enabled: (menu.player?.canSeek ?? false) && seek.length > 0
                onClicked: mouse => menu.player.position = seek.length * mouse.x / width
            }
        }

        // visualiser
        Row {
            anchors { bottom: parent.bottom; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
            height: 36
            spacing: 4
            Repeater {
                model: 32
                Rectangle {
                    required property int index
                    anchors.bottom: parent.bottom
                    width: 8; radius: 2
                    height: 3 + 33 * (menu.levels[index] ?? 0) / 100
                    color: Theme.accent
                }
            }
        }
    }
}
