import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import QtQuick

// one notification, used by both the popups and the history list
Rectangle {
    id: card
    property var note
    property bool floating: false // true for pop-ups, which sit over windows

    implicitHeight: Math.max(texts.implicitHeight, 32) + 20
    radius: floating ? 16 : 12
    color: floating ? Qt.alpha(Theme.bg, 0.97) : Qt.alpha(Theme.surface, 0.35)
    border.color: note?.urgency === NotificationUrgency.Critical
        ? Theme.accent : Qt.alpha(Theme.text, floating ? 0.12 : 0.08)

    // click: run the default action if there is one, then dismiss
    MouseArea {
        anchors.fill: parent
        onClicked: {
            const action = card.note.actions.find(a => a.identifier === "default");
            if (action) action.invoke();
            else card.note.dismiss();
        }
    }

    IconImage {
        id: picture
        anchors { left: parent.left; top: parent.top; margins: 10 }
        implicitSize: 32
        source: {
            if (!card.note) return "";
            if (card.note.image) return card.note.image;
            const icon = card.note.appIcon;
            if (icon.startsWith("/") || icon.startsWith("file:")) return icon;
            return Quickshell.iconPath(icon || "dialog-information", "dialog-information");
        }
    }

    Column {
        id: texts
        anchors {
            left: picture.right; leftMargin: 10
            right: parent.right; rightMargin: 34
            top: parent.top; topMargin: 10
        }
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: card.note?.summary || card.note?.appName || ""
            color: Theme.text
            font { pixelSize: Theme.fontSize; bold: true }
        }
        Text {
            width: parent.width
            visible: text !== ""
            wrapMode: Text.Wrap
            maximumLineCount: 4
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: (card.note?.body ?? "").replace(/<[^>]*>/g, "")
            color: Theme.text
            font.pixelSize: Theme.fontSize - 1
        }
    }

    // round close button
    Rectangle {
        anchors { right: parent.right; top: parent.top; margins: 8 }
        width: 22; height: 22; radius: 11
        color: closeArea.containsMouse ? Theme.surface : "transparent"

        Text {
            anchors.centerIn: parent
            text: "✕"
            color: Theme.text
        }
        MouseArea {
            id: closeArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: card.note.dismiss()
        }
    }
}
