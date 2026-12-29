import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// pick the speaker/headset and the microphone
PopupWindow {
    id: menu
    implicitWidth: 344
    // sized for the tallest tab, so switching does not resize the window
    implicitHeight: 90 + Math.max(appsPage.height, outputPage.height, inputPage.height)
    color: "transparent"
    grabFocus: true

    readonly property var devices:
        Pipewire.nodes.values.filter(n => n.audio !== null && !n.isStream)
    readonly property PwNode source: Pipewire.defaultAudioSource

    // apps that are playing sound
    readonly property var streams:
        Pipewire.nodes.values.filter(n => n.audio !== null && n.isStream && n.isSink
            && !n.name.startsWith("speech-dispatcher"))

    property string tab: "Apps"

    PwObjectTracker { objects: [menu.source, ...menu.streams] }

    component AppVolume: Item {
        id: app
        required property PwNode modelData
        readonly property var audio: modelData.audio
        width: 304; height: 46

        Text {
            anchors { left: parent.left; right: percent.left; leftMargin: 8; rightMargin: 8; top: parent.top; topMargin: 4 }
            elide: Text.ElideRight
            textFormat: Text.PlainText
            font.pixelSize: Theme.fontSize
            color: app.audio?.muted ? Qt.alpha(Theme.text, 0.5) : Theme.text
            text: {
                const p = app.modelData.properties;
                const name = p["application.name"] || app.modelData.name;
                const title = p["media.name"];
                return title ? name + ": " + title : name;
            }
        }
        // click the percentage to mute this app
        Text {
            id: percent
            anchors { right: parent.right; rightMargin: 8; top: parent.top; topMargin: 4 }
            font.pixelSize: Theme.fontSize
            color: Theme.text
            text: app.audio?.muted ? "muted" : Math.round((app.audio?.volume ?? 0) * 100) + "%"
            MouseArea {
                anchors { fill: parent; margins: -6 }
                onClicked: if (app.audio) app.audio.muted = !app.audio.muted
            }
        }
        Item {
            id: slider
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8 }
            height: 18

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 8; radius: 4
                color: Theme.surface
                Rectangle {
                    width: parent.width * Math.min(1, app.audio?.volume ?? 0)
                    height: parent.height; radius: 4
                    color: Theme.accent
                }
                Rectangle {
                    x: (parent.width - width) * Math.min(1, app.audio?.volume ?? 0)
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16; height: 16; radius: 8
                    color: Theme.text
                }
            }
            MouseArea {
                anchors.fill: parent
                preventStealing: true
                function set(x) {
                    if (app.audio) app.audio.volume = Math.max(0, Math.min(1, x / width));
                }
                onPressed: mouse => set(mouse.x)
                onPositionChanged: mouse => { if (pressed) set(mouse.x); }
            }
        }
    }

    component Entry: Rectangle {
        id: entry
        property string label
        property bool current: false
        signal picked()

        width: 304; height: 34; radius: 17
        color: area.containsMouse ? Theme.surface : "transparent"

        // filled dot marks the device in use
        Rectangle {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 12; height: 12; radius: 6
            color: entry.current ? Theme.accent : "transparent"
            border.color: entry.current ? Theme.accent : Qt.alpha(Theme.text, 0.4)
        }
        Text {
            anchors { fill: parent; leftMargin: 32; rightMargin: 10 }
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
            font.pixelSize: Theme.fontSize
            color: Theme.text
            text: entry.label
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: entry.picked()
        }
    }

    Rectangle {
        anchors { fill: parent; topMargin: 8 }
        radius: 16
        color: Qt.alpha(Theme.bg, 0.97)
        border.color: Qt.alpha(Theme.text, 0.12)

        // tabs
        Row {
            id: tabs
            anchors { top: parent.top; topMargin: 10; horizontalCenter: parent.horizontalCenter }
            spacing: 4

            Repeater {
                model: ["Apps", "Output", "Input"]
                Rectangle {
                    id: tabButton
                    required property string modelData
                    readonly property bool current: menu.tab === modelData
                    width: 104; height: 32; radius: 16
                    color: current ? Theme.accent
                        : tabArea.containsMouse ? Theme.surface : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: tabButton.modelData
                        font.pixelSize: Theme.fontSize
                        color: tabButton.current ? Theme.accentText : Theme.text
                    }
                    MouseArea {
                        id: tabArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: menu.tab = tabButton.modelData
                    }
                }
            }
        }

        MenuCard {
            anchors { top: tabs.bottom; topMargin: 10; bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
            width: 320

            Column {
                id: appsPage
                x: 8; y: 8
                visible: menu.tab === "Apps"
                Repeater {
                    model: menu.streams
                    AppVolume {}
                }
                Text {
                    visible: menu.streams.length === 0
                    width: 304; height: 34
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: Qt.alpha(Theme.text, 0.6)
                    font.pixelSize: Theme.fontSize
                    text: "Nothing is playing"
                }
            }

            Column {
                id: outputPage
                x: 8; y: 8
                visible: menu.tab === "Output"
                Repeater {
                    model: menu.devices.filter(n => n.isSink)
                    Entry {
                        required property PwNode modelData
                        label: modelData.description || modelData.name
                        current: modelData === Pipewire.defaultAudioSink
                        onPicked: Pipewire.preferredDefaultAudioSink = modelData
                    }
                }
            }

            Column {
                id: inputPage
                x: 8; y: 8
                visible: menu.tab === "Input"
                Repeater {
                    model: menu.devices.filter(n => !n.isSink)
                    Entry {
                        required property PwNode modelData
                        label: modelData.description || modelData.name
                        current: modelData === menu.source
                        onPicked: Pipewire.preferredDefaultAudioSource = modelData
                    }
                }
                Rectangle { width: 304; height: 1; color: Qt.alpha(Theme.text, 0.12) }
                Item {
                    visible: menu.source?.audio != null
                    width: 304; height: 36

                    Text {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Mute microphone"
                        color: Theme.text
                        font.pixelSize: Theme.fontSize
                    }
                    RoundSwitch {
                        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        on: menu.source?.audio?.muted ?? false
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: menu.source.audio.muted = !menu.source.audio.muted
                    }
                }
            }
        }
    }
}
