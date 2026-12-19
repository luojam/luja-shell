pragma ComponentBehavior: Bound

import QtQuick
import "../../../../config"

Item {
    id: root

    required property string entryId
    readonly property real previewWidth: image.status === Image.Ready ? image.paintedWidth : width

    ClipboardHistory.Preview {
        id: preview
        entryId: root.entryId
    }

    Image {
        id: image

        anchors.fill: parent
        source: preview.source
        asynchronous: true
        cache: false
        autoTransform: true
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
        sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
    }

    Text {
        anchors.centerIn: parent
        visible: image.status !== Image.Ready
        text: preview.failed || image.status === Image.Error ? "Preview unavailable" : "Loading preview…"
        color: Theme.colors.mutedText
        font.family: Theme.typography.fontFamily
        font.pointSize: Theme.typography.menuFontPointSize
        renderType: Theme.typography.textRenderType
    }
}
