import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import QtQuick

// one notification, used by both the popups and the history list
Rectangle {
    id: card
    property var note

    implicitHeight: Math.max(texts.implicitHeight, 32) + 20
    radius: 12
    color: Qt.alpha(Theme.bg, 0.97)
    border.color: note?.urgency === NotificationUrgency.Critical
        ? Theme.accent : Qt.alpha(Theme.text, 0.15)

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

    Text {
        anchors { right: parent.right; top: parent.top; margins: 10 }
        text: "✕"
        color: Theme.text
        MouseArea {
            anchors { fill: parent; margins: -6 }
            onClicked: card.note.dismiss()
        }
    }
}
