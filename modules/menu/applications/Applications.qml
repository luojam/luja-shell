pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../../../config"
import ".."

FocusScope {
    id: root

    signal closeRequested

    function reset(): void {
        page.reset();
    }

    function activate(): void {
        page.activate();
    }

    ApplicationLauncher {
        id: launcher
        query: page.query
    }

    MenuPage {
        id: page

        anchors.fill: parent
        searchObjectName: "applicationSearch"
        resultsObjectName: "applications"
        placeholder: "Search applications…"
        model: launcher.results
        emptyMessage: query.trim() ? "No matching applications" : "No applications found"
        onAccepted: index => {
            const entry = launcher.results[index];
            if (!entry)
                return;

            root.closeRequested();
            launcher.launch(entry);
        }

        delegate: Rectangle {
            id: row

            required property DesktopEntry modelData
            required property int index

            width: ListView.view.width
            height: Theme.menu.rowHeight
            radius: Theme.menu.rowRadius
            color: ListView.isCurrentItem ? Theme.colors.menuSelection : Theme.colors.transparent

            Image {
                id: icon

                readonly property string iconName: row.modelData.icon || "application-x-executable"

                anchors.left: parent.left
                anchors.leftMargin: Theme.menu.rowPadding
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.menu.iconSize
                height: Theme.menu.iconSize
                // Use the installed PNG sizes to avoid Qt's SVG clipping limitations.
                sourceSize.width: iconName === "application-x-executable" ? 16 : 128
                sourceSize.height: iconName === "application-x-executable" ? 16 : 128
                source: Quickshell.iconPath(iconName, "application-x-executable")
                fillMode: Image.PreserveAspectFit
                mipmap: true
            }

            Text {
                anchors.left: icon.right
                anchors.leftMargin: Theme.menu.rowPadding
                anchors.right: parent.right
                anchors.rightMargin: Theme.menu.rowPadding
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.name
                textFormat: Text.PlainText
                color: Theme.colors.text
                font.family: Theme.typography.fontFamily
                font.pointSize: Theme.typography.menuFontPointSize
                elide: Text.ElideRight
                renderType: Theme.typography.textRenderType
            }

            MouseArea {
                anchors.fill: parent
                onClicked: page.accept(row.index)
            }
        }
    }
}
