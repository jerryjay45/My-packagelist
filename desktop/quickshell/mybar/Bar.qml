import Quickshell
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import QtQuick
import QtQml.Models
import org.kde.taskmanager as TaskManager
import QtQuick.Layouts

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    // floats normally; goes flat and full width when a window here touches it
    readonly property bool flat: {
        for (let i = 0; i < watchers.count; i++)
            if (watchers.objectAt(i)?.covers) return true;
        return false;
    }
    margins { top: bar.flat ? 0 : 8; left: bar.flat ? 0 : 10; right: bar.flat ? 0 : 10 }

    TaskManager.VirtualDesktopInfo { id: desktops }
    TaskManager.TasksModel {
        id: openWindows
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        virtualDesktop: desktops.currentDesktop
    }
    Instantiator {
        id: watchers
        model: openWindows
        delegate: QtObject {
            required property var model
            readonly property bool covers: {
                const g = model.Geometry;
                if (!model.IsWindow || model.IsMinimized || !g) return false;
                if (model.IsMaximized || model.IsFullScreen) {
                    const x = g.x + g.width / 2 - bar.screen.x;
                    const y = g.y + g.height / 2 - bar.screen.y;
                    return x >= 0 && x < bar.screen.width && y >= 0 && y < bar.screen.height;
                }
                // or the window's top edge reaches the bar on this monitor.
                // 12 = the 8px float gap plus a little slack
                const top = g.y - bar.screen.y;
                return g.x < bar.screen.x + bar.screen.width && g.x + g.width > bar.screen.x
                    && top > -g.height && top <= Theme.barHeight + 12
                    && g.y < bar.screen.y + bar.screen.height;
            }
        }
    }

    color: "transparent"

    // only one dropdown open at a time
    function toggle(menu) {
        const open = !menu.visible;
        for (const other of [musicMenu, dashboard, audioMenu, networkMenu, bluetoothMenu, systemMenu])
            other.visible = false;
        menu.visible = open;
    }

    component Pill: Rectangle {
        visible: !bar.flat
        height: bar.height
        radius: height / 2
        color: Theme.bg
        border.color: Qt.alpha(Theme.accent, 1)
    }

    // one strip when flat, three pills when floating
    Rectangle {
        visible: bar.flat
        anchors.fill: parent
        color: Qt.alpha(Theme.bg, 0.92)
        border.color: Qt.alpha(Theme.accent, 1)
    }
    Pill {
        id: leftPill
        width: media.visible ? media.x + media.width + 14 : 46
    }
    Pill {
        id: middlePill
        x: (bar.width - width) / 2
        width: clockText.width + 36
    }
    Pill {
        id: rightPill
        x: bar.width - width
        width: status.width + 24
    }

    // blur only behind what is drawn
    BackgroundEffect.blurRegion: bar.flat ? flatBlur : pillBlur
    Region { id: flatBlur; width: bar.width; height: bar.height }
    Region {
        id: pillBlur
        Region { width: leftPill.width; height: bar.height; radius: bar.height / 2 }
        Region { x: middlePill.x; width: middlePill.width; height: bar.height; radius: bar.height / 2 }
        Region { x: rightPill.x; width: rightPill.width; height: bar.height; radius: bar.height / 2 }
    }

    // launcher button: left click opens rofi, right click switches list/grid
    Rectangle {
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        width: 34; height: 28; radius: 14
        color: launchArea.containsMouse ? Theme.surface : "transparent"

        IconImage {
            anchors.centerIn: parent
            implicitSize: 20
            source: Quickshell.iconPath("start-here-kde", "view-app-grid")
        }
        MouseArea {
            id: launchArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                const script = Quickshell.env("HOME") + "/.local/bin/rofi-launch";
                Quickshell.execDetached(mouse.button === Qt.RightButton ? [script, "toggle"] : [script]);
            }
        }
    }

    // media controls: follows whichever player is playing
    Row {
        id: media
        readonly property MprisPlayer player:
            Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null

        visible: player !== null
        spacing: 2
        anchors { left: parent.left; leftMargin: 52; verticalCenter: parent.verticalCenter }

        MediaButton {
            icon: "media-skip-backward"
            enabled: media.player?.canGoPrevious ?? false
            onPressed: media.player.previous()
        }
        MediaButton {
            icon: media.player?.isPlaying ? "media-playback-pause" : "media-playback-start"
            enabled: media.player?.canTogglePlaying ?? false
            onPressed: media.player.togglePlaying()
        }
        MediaButton {
            icon: "media-skip-forward"
            enabled: media.player?.canGoNext ?? false
            onPressed: media.player.next()
        }

        // click the track name for the full player
        Text {
            id: track
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 8
            width: Math.min(implicitWidth, 320)
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: Theme.text
            font.pixelSize: Theme.fontSize
            text: {
                const p = media.player;
                if (!p) return "";
                return p.trackArtist ? p.trackArtist + " - " + p.trackTitle : p.trackTitle;
            }
            MouseArea {
                anchors.fill: parent
                onClicked: bar.toggle(musicMenu)
            }
        }
    }

    MusicMenu {
        id: musicMenu
        visible: false
        player: media.player
        anchor { item: media; edges: Edges.Bottom | Edges.Left; gravity: Edges.Bottom | Edges.Right }
    }

    // clock
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Text {
        id: clockText
        anchors.centerIn: parent
        color: Theme.text
        font.pixelSize: Theme.fontSize
        text: Qt.formatDateTime(clock.date, "ddd d MMM  h:mm AP")

        // click the clock for the calendar and notifications
        MouseArea {
            anchors { fill: parent; margins: -8 }
            onClicked: bar.toggle(dashboard)
        }
    }

    Dashboard {
        id: dashboard
        visible: false
        anchor { item: clockText; edges: Edges.Bottom; gravity: Edges.Bottom }
    }

    RowLayout {
        id: status
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 12

        BarStats { onClicked: bar.toggle(dashboard) }

        // system tray
        Repeater {
            model: SystemTray.items

            MouseArea {
                id: trayItem
                required property SystemTrayItem modelData
                implicitWidth: 20
                implicitHeight: 20
                acceptedButtons: Qt.LeftButton | Qt.RightButton

                function openMenu() {
                    const p = trayItem.mapToItem(null, 0, trayItem.height);
                    modelData.display(bar, p.x, p.y);
                }

                onClicked: mouse => {
                    if (modelData.hasMenu && (mouse.button === Qt.RightButton || modelData.onlyMenu))
                        openMenu();
                    else
                        modelData.activate();
                }

                IconImage {
                    anchors.fill: parent
                    source: trayItem.modelData.icon
                }
            }
        }

        // clipboard history
        MediaButton {
            icon: "edit-paste"
            onPressed: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/rofi-launch", "clip"])
        }

        MediaButton {
            id: bluetooth
            visible: Bluetooth.defaultAdapter !== null
            icon: Bluetooth.defaultAdapter?.enabled ? "network-bluetooth" : "network-bluetooth-inactive"
            onPressed: bar.toggle(bluetoothMenu)
        }

        Network { id: network; onClicked: bar.toggle(networkMenu) }

        Drives {}

        // volume: scroll to change, click for devices, middle click to mute
        Item {
            id: volume
            readonly property PwNode sink: Pipewire.defaultAudioSink
            readonly property bool ready: sink !== null && sink.audio !== null
            readonly property int percent: ready ? Math.round(sink.audio.volume * 100) : 0
            readonly property string iconName:
                !ready || sink.audio.muted || percent === 0 ? "audio-volume-muted"
                : percent < 34 ? "audio-volume-low"
                : percent < 67 ? "audio-volume-medium"
                : "audio-volume-high"

            implicitWidth: volumeRow.implicitWidth
            implicitHeight: volumeRow.implicitHeight

            PwObjectTracker { objects: [volume.sink] }

            Row {
                id: volumeRow
                spacing: 4

                IconImage {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 20
                    source: Quickshell.iconPath(volume.iconName)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.text
                    font.pixelSize: Theme.fontSize
                    text: volume.ready ? volume.percent + "%" : "--"
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton)
                        bar.toggle(audioMenu);
                    else if (volume.ready)
                        volume.sink.audio.muted = !volume.sink.audio.muted;
                }
                onWheel: wheel => {
                    if (!volume.ready || wheel.angleDelta.y === 0) return;
                    const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                    volume.sink.audio.volume = Math.max(0, Math.min(1, volume.sink.audio.volume + step));
                }
            }
        }

        // opens network, Bluetooth and power options
        MediaButton {
            id: power
            icon: "system-shutdown"
            onPressed: bar.toggle(systemMenu)
        }
    }

    AudioMenu {
        id: audioMenu
        visible: false
        anchor {
            item: volume
            edges: Edges.Bottom | Edges.Right
            gravity: Edges.Bottom | Edges.Left
        }
    }

    NetworkMenu {
        id: networkMenu
        visible: false
        anchor {
            item: network
            edges: Edges.Bottom | Edges.Right
            gravity: Edges.Bottom | Edges.Left
        }
    }

    BluetoothMenu {
        id: bluetoothMenu
        visible: false
        anchor {
            item: bluetooth
            edges: Edges.Bottom | Edges.Right
            gravity: Edges.Bottom | Edges.Left
        }
    }

    SystemMenu {
        id: systemMenu
        visible: false
        anchor {
            item: power
            edges: Edges.Bottom | Edges.Right
            gravity: Edges.Bottom | Edges.Left
        }
    }
}
