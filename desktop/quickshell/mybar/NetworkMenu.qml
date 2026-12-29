import Quickshell
import Quickshell.Io
import QtQuick
import org.kde.kirigami as Kirigami

// Wi-Fi, wired and VPN, through nmcli
PopupWindow {
    id: menu
    implicitWidth: 300
    implicitHeight: body.height + 32
    color: "transparent"
    grabFocus: true

    property bool hasWifi: false
    property bool wifiOn: false
    property var networks: []
    property var links: []      // wired and VPN connections
    property string asking: ""  // network waiting for a password
    property string status: ""

    onVisibleChanged: {
        asking = "";
        status = "";
        if (visible) refresh();
    }
    function refresh() { list.running = true; }

    // nmcli -t escapes ":" and "\" inside names
    function fields(line) {
        return line.split(/(?<!\\):/).map(f => f.replace(/\\(.)/g, "$1"));
    }

    function parse(text) {
        const found = {}, other = [];
        let wifi = false, on = false;
        for (const line of text.split("\n")) {
            const f = fields(line);
            if (f[0] === "dev") wifi = wifi || f[1] === "wifi";
            else if (f[0] === "radio") on = f[1] === "enabled";
            else if (f[0] === "con" && /ethernet|vpn|wireguard/.test(f[2]))
                other.push({ name: f[1], vpn: !f[2].includes("ethernet"), active: f[3] === "yes" });
            else if (f[0] === "ap" && f[4]) {
                const ap = { active: f[1] === "*", strength: Number(f[2]), secure: f[3] !== "" && f[3] !== "--", name: f[4] };
                const old = found[ap.name];
                if (!old || ap.active || (!old.active && ap.strength > old.strength)) found[ap.name] = ap;
            }
        }
        hasWifi = wifi;
        wifiOn = on;
        links = other;
        networks = Object.values(found)
            .sort((a, b) => (b.active - a.active) || (b.strength - a.strength))
            .slice(0, 8);
    }

    Process {
        id: list
        command: ["sh", "-c", [
            'export LC_ALL=C',
            'nmcli -t -f TYPE device | sed "s/^/dev:/"',
            'echo "radio:$(nmcli radio wifi)"',
            'nmcli -t -f NAME,TYPE,ACTIVE connection show | sed "s/^/con:/"',
            'nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list | sed "s/^/ap:/"'
        ].join("\n")]
        stdout: StdioCollector { onStreamFinished: menu.parse(this.text) }
    }
    Timer {
        interval: 5000; repeat: true
        running: menu.visible && menu.asking === ""
        onTriggered: menu.refresh()
    }

    // one action at a time; a password goes through stdin, not the command line
    Process {
        id: action
        property string secret: ""
        stdinEnabled: true
        onStarted: if (secret !== "") { write(secret + "\n"); secret = ""; }
        onExited: code => {
            menu.status = code === 0 ? "" : "That didn't work. Try Network settings.";
            menu.refresh();
        }
    }
    function run(args, secret) {
        if (action.running) return;
        status = "Working…";
        action.secret = secret ?? "";
        action.command = ["nmcli", "--wait", "20"].concat(secret ? ["--ask"] : [], args);
        action.running = true;
    }

    function pick(ap) {
        if (ap.active) run(["connection", "down", "id", ap.name]);
        else if (ap.secure && !savedWifi.includes(ap.name)) asking = ap.name;
        else run(["device", "wifi", "connect", ap.name]);
    }

    property var savedWifi: []
    Process {
        running: menu.visible
        command: ["sh", "-c", "LC_ALL=C nmcli -t -f TYPE,NAME connection show | sed -n 's/^802-11-wireless://p'"]
        stdout: StdioCollector { onStreamFinished: menu.savedWifi = this.text.split("\n").map(n => n.replace(/\\(.)/g, "$1")) }
    }

    component Entry: Rectangle {
        id: entry
        property string label
        property string icon
        property bool on: false
        property string note: ""
        signal picked()

        width: 260; height: 34; radius: 17
        color: area.containsMouse ? Theme.surface : "transparent"

        Kirigami.Icon {
            x: 10; width: 16; height: 16
            anchors.verticalCenter: parent.verticalCenter
            source: entry.icon
            isMask: true
            color: entry.on ? Theme.accent : Theme.text
        }
        Text {
            x: 36; width: 150
            anchors.verticalCenter: parent.verticalCenter
            text: entry.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font.pixelSize: Theme.fontSize
            font.bold: entry.on
        }
        Text {
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: entry.note
            color: Qt.alpha(Theme.text, 0.6)
            font.pixelSize: Theme.fontSize - 3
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
        color: Qt.alpha(Theme.bg, 1)
        border.color: Qt.alpha(Theme.accent, 1)

        Column {
            id: body
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: menu.links
                Entry {
                    required property var modelData
                    label: modelData.name
                    icon: modelData.vpn ? "network-vpn-symbolic" : "network-wired-symbolic"
                    on: modelData.active
                    note: modelData.active ? "Connected" : ""
                    onPicked: menu.run(["connection", modelData.active ? "down" : "up", "id", modelData.name])
                }
            }

            Entry {
                visible: menu.hasWifi
                label: "Wi-Fi"
                icon: "network-wireless-symbolic"
                onPicked: menu.run(["radio", "wifi", menu.wifiOn ? "off" : "on"])
                RoundSwitch {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    on: menu.wifiOn
                }
            }

            Repeater {
                model: menu.hasWifi && menu.wifiOn ? menu.networks : []
                Entry {
                    required property var modelData
                    label: modelData.name
                    icon: "network-wireless-signal-" + (modelData.strength >= 75 ? "excellent" : modelData.strength >= 50 ? "good" : modelData.strength >= 25 ? "ok" : "weak") + "-symbolic"
                    on: modelData.active
                    note: modelData.active ? "Connected" : modelData.secure ? "Secured" : "Open"
                    onPicked: menu.pick(modelData)
                }
            }

            Rectangle {
                visible: menu.asking !== ""
                width: 260; height: 34; radius: 17
                color: Theme.surface

                TextInput {
                    id: password
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    clip: true
                    color: Theme.text
                    onVisibleChanged: { text = ""; if (visible) forceActiveFocus(); }
                    onAccepted: {
                        menu.run(["device", "wifi", "connect", menu.asking], text);
                        menu.asking = "";
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: password.text === ""
                        width: parent.width
                        elide: Text.ElideRight
                        text: "Password for " + menu.asking + ", then Enter"
                        textFormat: Text.PlainText
                        color: Qt.alpha(Theme.text, 0.6)
                    }
                }
            }

            Text {
                visible: menu.status !== ""
                width: 260
                leftPadding: 10
                wrapMode: Text.WordWrap
                text: menu.status
                color: Theme.text
                font.pixelSize: Theme.fontSize - 2
            }

            Entry {
                label: "Network settings"
                icon: "configure-symbolic"
                onPicked: {
                    menu.visible = false;
                    Quickshell.execDetached(["kcmshell6", "kcm_networkmanagement"]);
                }
            }
        }
    }
}
