import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick
import org.kde.kirigami as Kirigami

// dropdown music player with cover art, seek bar and visualiser
PopupWindow {
    id: menu
    property MprisPlayer player: null
    property var levels: []
    implicitWidth: 560
    implicitHeight: 166
    color: "transparent"
    grabFocus: true

    function time(seconds) {
        const s = Math.max(0, Math.floor(seconds));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    component Control: Rectangle {
        id: control
        property string icon
        property bool primary: false
        signal pressed

        anchors.verticalCenter: parent.verticalCenter
        width: primary ? 32 : 28; height: width; radius: width / 2
        color: primary ? Theme.accent : Qt.alpha(Theme.surface, hover.containsMouse ? 0.9 : 0)
        opacity: !enabled ? 0.4 : hover.containsMouse && primary ? 0.85 : 1

        Kirigami.Icon {
            anchors.centerIn: parent
            width: 16; height: 16
            source: control.icon
            isMask: true
            color: control.primary ? Theme.accentText : Theme.text
        }
        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            onClicked: control.pressed()
        }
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
            'printf "%s\\n" "[general]" "bars = 16" "framerate = 30" "[output]" "method = raw" "raw_target = /dev/stdout" "data_format = ascii" "ascii_max_range = 100" > "$f"',
            'exec cava -p "$f"'
        ].join("\n")]
        stdout: SplitParser {
            onRead: line => menu.levels = line.split(";").slice(0, 16).map(Number)
        }
        onRunningChanged: if (!running) menu.levels = []
    }

    Rectangle {
        anchors { fill: parent; topMargin: 8 }
        radius: 16
        color: Qt.alpha(Theme.bg, 1)
        border.color: Qt.alpha(Theme.accent, 1)

        MenuCard { x: 12; y: 12; width: 398; height: 134 }
        MenuCard { id: bars; x: 422; y: 12; width: 126; height: 134 }

        // cover art, with a note icon when the player sends none
        ClippingRectangle {
            id: cover
            x: 24; y: 24; width: 110; height: 110; radius: 14
            color: Theme.surface
            IconImage {
                anchors.centerIn: parent
                implicitSize: 40
                visible: art.status !== Image.Ready
                source: Quickshell.iconPath("audio-x-generic")
            }
            Image {
                id: art
                anchors.fill: parent
                source: menu.player?.trackArtUrl ?? ""
                sourceSize: Qt.size(220, 220)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        // track, seek bar and buttons
        Item {
            id: info
            anchors { left: cover.right; leftMargin: 14; top: cover.top; bottom: cover.bottom }
            width: 250

            Text {
                id: heading
                text: "Now playing"
                color: Qt.alpha(Theme.text, 0.75)
                font.pixelSize: Theme.fontSize - 3
            }
            Text {
                id: title
                anchors.top: heading.bottom
                width: parent.width
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: menu.player?.trackTitle ?? "Nothing playing"
                color: Theme.text
                font.pixelSize: Theme.fontSize + 1
                font.bold: true
            }
            Text {
                anchors.top: title.bottom
                width: parent.width
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: menu.player?.trackArtist ?? ""
                color: Qt.alpha(Theme.text, 0.65)
                font.pixelSize: Theme.fontSize - 1
            }

            Item {
                id: seek
                readonly property real length: menu.player?.lengthSupported ? menu.player.length : 0
                y: 52
                width: parent.width
                height: 24

                Rectangle {
                    width: parent.width; height: 5; radius: 3; y: 3
                    color: Theme.surface
                    Rectangle {
                        width: seek.length > 0 ? parent.width * Math.min(1, menu.player.position / seek.length) : 0
                        height: parent.height; radius: 3
                        color: Theme.accent
                    }
                }
                // round handle at the current position
                Rectangle {
                    visible: seek.length > 0
                    x: seek.length > 0 ? (parent.width - width) * Math.min(1, menu.player.position / seek.length) : 0
                    width: 11; height: 11; radius: 6
                    color: Theme.text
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
                    width: parent.width; height: 12
                    enabled: (menu.player?.canSeek ?? false) && seek.length > 0
                    onClicked: mouse => menu.player.position = seek.length * mouse.x / width
                }
            }

            Row {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                height: 32
                spacing: 14
                Control {
                    icon: "media-skip-backward-symbolic"
                    enabled: menu.player?.canGoPrevious ?? false
                    onPressed: menu.player.previous()
                }
                Control {
                    primary: true
                    icon: menu.player?.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
                    enabled: menu.player?.canTogglePlaying ?? false
                    onPressed: menu.player.togglePlaying()
                }
                Control {
                    icon: "media-skip-forward-symbolic"
                    enabled: menu.player?.canGoNext ?? false
                    onPressed: menu.player.next()
                }
            }
        }

        // visualiser
        Row {
            anchors { horizontalCenter: bars.horizontalCenter; bottom: cover.bottom }
            height: 100
            spacing: 2
            Repeater {
                model: 16
                Rectangle {
                    required property int index
                    anchors.bottom: parent.bottom
                    width: 5; radius: 3
                    height: 5 + 95 * (menu.levels[index] ?? 0) / 100
                    color: Theme.accent
                }
            }
        }
    }
}
