import QtQuick
import Quickshell
import qs.config
import qs.modules.bar.style

Rectangle {
    id: root

    required property string format

    implicitWidth: timeText.implicitWidth + Theme.bar.widgetPadding * 2
    implicitHeight: Theme.bar.widgetHeight
    radius: Theme.bar.widgetRadius
    color: Theme.colors.barBackground

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    BarText {
        id: timeText

        anchors.centerIn: parent
        text: Qt.formatDateTime(clock.date, root.format)
    }
}
