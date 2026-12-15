import QtQuick
import qs.common
// Standard scrolling page body
Scroll {
    id: root
    default property alias kids: col.data
    property alias spacing: col.spacing
    anchors.fill: parent
    anchors.leftMargin: 22; anchors.rightMargin: 14; anchors.bottomMargin: 10
    Column { id: col; width: root.width - 14; spacing: 12; topPadding: 4; bottomPadding: 20 }
}
