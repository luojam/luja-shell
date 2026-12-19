import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import "../../../../config"

T.AbstractButton {
    id: root

    required property string title
    property string detail: ""
    property string actionText: ""

    implicitHeight: Math.max(Theme.menu.rowHeight, contentItem.implicitHeight + 8)
    leftPadding: Theme.menu.rowPadding
    rightPadding: Theme.menu.rowPadding
    hoverEnabled: true
    font.family: Theme.typography.fontFamily
    font.pixelSize: Theme.typography.barFontPixelSize
    Accessible.name: [title, detail, actionText].filter(Boolean).join(", ")

    background: Rectangle {
        radius: Theme.menu.rowRadius
        color: root.enabled && (root.hovered || root.visualFocus) ? Theme.colors.menuSelection : Theme.colors.transparent
    }

    contentItem: RowLayout {
        spacing: Theme.menu.rowPadding

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.title
                textFormat: Text.PlainText
                font: root.font
                color: Theme.colors.text
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: root.detail
                textFormat: Text.PlainText
                font.family: root.font.family
                font.pixelSize: root.font.pixelSize
                color: Theme.colors.mutedText
                elide: Text.ElideRight
            }
        }

        Text {
            visible: text.length > 0
            text: root.actionText
            textFormat: Text.PlainText
            font: root.font
            color: root.enabled ? Theme.colors.accent : Theme.colors.mutedText
        }
    }
}
