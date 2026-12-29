import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQml.Models
import org.kde.taskmanager as TaskManager
import org.kde.kirigami as Kirigami

PanelWindow {
    id: dock

    // "dodge": hides only while a window is in the way
    // "autohide": always hidden until you touch the bottom edge
    property string mode: "dodge"

    property int blockers: 0
    property var menuItem: null // the icon whose menu is open
    property bool dragging: false
    readonly property bool wanted: hover.hovered || dragging || menuItem !== null || (mode === "dodge" && blockers === 0)
    property bool shown: true

    onWantedChanged: {
        if (wanted) {
            hideTimer.stop();
            shown = true;
        } else {
            hideTimer.restart();
        }
    }
    Component.onCompleted: if (!wanted) hideTimer.start()

    Timer {
        id: hideTimer
        interval: 350
        onTriggered: dock.shown = false
    }

    // only anchored to the bottom, so it sits centred
    anchors.bottom: true
    implicitWidth: icons.implicitWidth + 36
    implicitHeight: 78
    exclusiveZone: 0 // windows can use the space under the dock
    color: "transparent"

    // while hidden, only a thin strip at the screen edge takes the mouse
    mask: Region { item: dock.shown ? content : trigger }

    // blur behind the dock, following it as it slides
    BackgroundEffect.blurRegion: Region {
        y: slider.y + 8
        width: dock.width
        height: 62
        radius: 31
    }

    TaskManager.VirtualDesktopInfo { id: desktops }

    // every window on its own, to check which ones overlap the dock
    TaskManager.TasksModel {
        id: windows
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: true
        virtualDesktop: desktops.currentDesktop
    }

    Instantiator {
        model: windows

        delegate: QtObject {
            required property var model

            readonly property bool overlaps: {
                const g = model.Geometry;
                if (!model.IsWindow || model.IsMinimized || !g) return false;
                const left = dock.screen.x + (dock.screen.width - dock.width) / 2;
                const bottom = dock.screen.y + dock.screen.height;
                return g.x < left + dock.width && g.x + g.width > left
                    && g.y < bottom && g.y + g.height > bottom - dock.height;
            }
            property bool counted: false

            function update() {
                if (overlaps === counted) return;
                counted = overlaps;
                dock.blockers += counted ? 1 : -1;
            }
            onOverlapsChanged: update()
            Component.onCompleted: update()
            Component.onDestruction: if (counted) dock.blockers -= 1
        }
    }

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupApplications
        sortMode: TaskManager.TasksModel.SortManual
        separateLaunchers: false

        launcherList: Pins.list
    }

    Item {
        id: trigger
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 2
    }

    Item {
        id: content
        anchors.fill: parent
        HoverHandler { id: hover }

        // slides down off the screen when hidden
        Item {
            id: slider
            width: parent.width
            height: 70 // leaves the same 8px gap below as the bar has above
            y: dock.shown ? 0 : content.height
            Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            // the rounded background
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 62
                radius: height / 2
                color: Theme.bg
                border.color: Qt.alpha(Theme.text, 0.12)
            }

            Row {
                id: icons
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
                spacing: 8

                Repeater {
                    model: tasks

                    MouseArea {
                        id: item
                        required property var model
                        required property int index

                        width: 48
                        height: 52
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                        // drag to reorder
                        property real pressX: 0
                        property real dragX: 0
                        property bool moved: false
                        z: moved ? 1 : 0
                        preventStealing: true

                        onPressed: mouse => { pressX = mouse.x; dragX = 0; moved = false; }
                        onPositionChanged: mouse => {
                            if (!(pressedButtons & Qt.LeftButton)) return;
                            if (!moved && Math.abs(mouse.x - pressX) < 12) return;
                            moved = true;
                            dock.dragging = true;
                            dragX = mouse.x - pressX;
                        }
                        onReleased: {
                            if (!moved) return;
                            dock.dragging = false;
                            const slots = Math.round(dragX / (width + icons.spacing));
                            const target = Math.max(0, Math.min(tasks.count - 1, item.index + slots));
                            dragX = 0;
                            if (target === item.index) return;
                            tasks.move(item.index, target);
                            tasks.syncLaunchers();
                            Pins.reorder(tasks.launcherList);
                        }
                        onCanceled: { dock.dragging = false; dragX = 0; }

                        // scroll to move through this app's windows
                        onWheel: wheel => {
                            if (item.model.IsLauncher || wheel.angleDelta.y === 0) return;
                            if (item.model.IsGroupParent) cycle(wheel.angleDelta.y > 0 ? -1 : 1);
                            else show(tasks.makeModelIndex(item.index));
                        }

                        function cycle(step) {
                            const count = item.model.ChildCount;
                            let current = -1;
                            for (let i = 0; i < count; i++)
                                if (tasks.data(tasks.makeModelIndex(item.index, i), TaskManager.AbstractTasksModel.IsActive))
                                    current = i;
                            const next = current < 0 ? 0 : (current + step + count) % count;
                            show(tasks.makeModelIndex(item.index, next));
                        }

                        // the app's own shortcuts, from its .desktop file
                        readonly property string appId: String(item.model.AppId ?? "").replace(/\.desktop$/, "")
                        readonly property var actions:
                            (DesktopEntries.byId(appId) ?? DesktopEntries.heuristicLookup(appId))?.actions ?? []

                        function activate() {
                            const row = tasks.makeModelIndex(item.index);

                            // pinned app that isn't running: start it
                            if (item.model.IsLauncher) {
                                tasks.requestActivate(row);
                                return;
                            }

                            // several windows: go to the next one each click
                            if (item.model.IsGroupParent) {
                                cycle(1);
                                return;
                            }

                            // one window: minimise if focused, otherwise bring it up
                            if (item.model.IsActive)
                                tasks.requestToggleMinimized(row);
                            else
                                show(row);
                        }

                        function show(target) {
                            if (tasks.data(target, TaskManager.AbstractTasksModel.IsMinimized))
                                tasks.requestToggleMinimized(target);
                            tasks.requestActivate(target);
                        }

                        onClicked: mouse => {
                            if (item.moved) return;
                            const row = tasks.makeModelIndex(item.index);
                            if (mouse.button === Qt.MiddleButton)
                                tasks.requestNewInstance(row);
                            else if (mouse.button === Qt.RightButton)
                                dock.menuItem = item;
                            else
                                activate();
                        }

                        // position of this app among the pins, -1 if not pinned
                        function pinPosition() {
                            return tasks.launcherPosition(item.model.LauncherUrlWithoutIcon);
                        }

                        Component.onDestruction: if (dock.menuItem === item) dock.menuItem = null

                        // name shown on hover
                        PopupWindow {
                            visible: item.containsMouse && dock.menuItem === null && !dock.dragging && dock.shown
                            anchor { item: item; edges: Edges.Top; gravity: Edges.Top }
                            implicitWidth: tip.implicitWidth + 20
                            implicitHeight: tip.implicitHeight + 24
                            color: "transparent"
                            mask: Region {} // never takes the mouse

                            Rectangle {
                                width: parent.width
                                height: parent.height - 12
                                radius: 8
                                color: Qt.alpha(Theme.bg, 0.95)

                                Text {
                                    id: tip
                                    anchors.centerIn: parent
                                    text: item.model.AppName || item.model.display || ""
                                    font.pixelSize: Theme.fontSize
                                    color: Theme.text
                                }
                            }
                        }

                        // right-click menu
                        PopupWindow {
                            id: menu
                            visible: dock.menuItem === item
                            grabFocus: true // clicking elsewhere closes it
                            anchor { item: item; edges: Edges.Top; gravity: Edges.Top }
                            implicitWidth: entries.width + 12
                            implicitHeight: entries.height + 24
                            color: "transparent"

                            onVisibleChanged: if (!visible && dock.menuItem === item) dock.menuItem = null

                            Rectangle {
                                width: parent.width
                                height: parent.height - 12
                                radius: 16
                                color: Qt.alpha(Theme.bg, 0.97)
                                border.color: Qt.alpha(Theme.text, 0.12)

                                Column {
                                    id: entries
                                    anchors.centerIn: parent

                                    Repeater {
                                        model: item.actions
                                        DockButton {
                                            required property var modelData
                                            label: modelData.name
                                            onPicked: {
                                                dock.menuItem = null;
                                                modelData.execute();
                                            }
                                        }
                                    }
                                    Rectangle {
                                        visible: item.actions.length > 0
                                        width: 230; height: 1
                                        color: Qt.alpha(Theme.text, 0.12)
                                    }

                                    DockButton {
                                        // skip if the app's own actions already offer it
                                        visible: item.model.IsLauncher
                                            || !item.actions.some(a => /^new window$/i.test(a.name))
                                        label: item.model.IsLauncher ? "Open" : "New window"
                                        onPicked: {
                                            tasks.requestNewInstance(tasks.makeModelIndex(item.index));
                                            dock.menuItem = null;
                                        }
                                    }
                                    DockButton {
                                        readonly property bool pinned: menu.visible && item.pinPosition() !== -1
                                        label: pinned ? "Unpin from dock" : "Pin to dock"
                                        onPicked: {
                                            const at = item.pinPosition();
                                            const url = String(item.model.LauncherUrlWithoutIcon);
                                            dock.menuItem = null;
                                            if (at !== -1) Pins.remove(Pins.list[at]);
                                            else Pins.add(url);
                                        }
                                    }
                                    DockButton {
                                        visible: !item.model.IsLauncher
                                        label: item.model.IsGroupParent ? "Close all windows" : "Close"
                                        onPicked: {
                                            tasks.requestClose(tasks.makeModelIndex(item.index));
                                            dock.menuItem = null;
                                        }
                                    }
                                }
                            }
                        }

                        Kirigami.Icon {
                            // hop while the app is asking for attention
                            property real hop: 0
                            transform: Translate { x: item.dragX; y: -icon.hop }
                            id: icon
                            SequentialAnimation on hop {
                                running: item.model.IsDemandingAttention === true
                                loops: Animation.Infinite
                                alwaysRunToEnd: true
                                NumberAnimation { to: 12; duration: 250; easing.type: Easing.OutQuad }
                                NumberAnimation { to: 0; duration: 250; easing.type: Easing.InQuad }
                                PauseAnimation { duration: 500 }
                            }
                            width: 44
                            height: 44
                            anchors.horizontalCenter: parent.horizontalCenter
                            source: item.model.decoration
                            transformOrigin: Item.Bottom
                            scale: item.containsMouse ? 1.2 : 1
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        }

                        // dot under running apps, wider when focused
                        Rectangle {
                            visible: !item.model.IsLauncher
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                            width: item.model.IsActive ? 16 : 5
                            height: 5
                            radius: 3
                            color: item.model.IsActive ? Theme.accent : Theme.text
                        }
                    }
                }
            }
        }
    }
}
