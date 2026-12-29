pragma Singleton
import Quickshell
import Quickshell.Services.Notifications

// receives notifications, keeps history, tracks which are popped up
Singleton {
    id: root
    readonly property var history: server.trackedNotifications
    property var popups: []

    function hidePopup(n) {
        root.popups = root.popups.filter(p => p !== n);
    }

    function clearAll() {
        for (const n of [...server.trackedNotifications.values]) n.dismiss();
    }

    NotificationServer {
        id: server
        actionsSupported: true
        bodySupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => root.hidePopup(n));
            root.popups = [n, ...root.popups];
        }
    }
}
