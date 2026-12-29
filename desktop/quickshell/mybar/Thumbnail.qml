import QtQuick
import org.kde.pipewire as PipeWire
import org.kde.taskmanager as TaskManager

// live picture of one window, the same way Plasma's taskbar does it
Item {
    id: root
    property string uuid

    TaskManager.ScreencastingRequest { id: request; uuid: root.uuid }
    PipeWire.PipeWireSourceItem {
        anchors.fill: parent
        nodeId: request.nodeId
    }
}
