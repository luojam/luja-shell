pragma ComponentBehavior: Bound

import QtQuick
import "../../../config"
import ".."
import "clipboard"

FocusScope {
    id: root

    property var filteredEntries: []
    property var savedSelection: null
    readonly property var selectedEntry: filteredEntries[page.listView.currentIndex]

    signal closeRequested

    function filterEntries(): var {
        const term = page.query.trim().toLowerCase();
        if (!term)
            return history.entries;

        return history.entries.filter(entry => entry.preview.toLowerCase().includes(term));
    }

    function reset(): void {
        savedSelection = null;
        page.reset();
    }

    function activate(): void {
        page.activate();
    }

    function updateEntries(): void {
        const selection = selectedEntry ? {
            id: selectedEntry.id,
            index: page.listView.currentIndex
        } : savedSelection;
        savedSelection = history.active ? null : selection;
        filteredEntries = filterEntries();
        if (!selection || filteredEntries.length === 0)
            return;

        const index = filteredEntries.findIndex(entry => entry.id === selection.id);
        page.listView.currentIndex = index >= 0 ? index : Math.min(selection.index, filteredEntries.length - 1);
        page.listView.positionViewAtIndex(page.listView.currentIndex, ListView.Contain);
    }

    ClipboardHistory {
        id: history

        active: root.visible
        onEntriesChanged: root.updateEntries()
        onCopied: root.closeRequested()
    }

    MenuPage {
        id: page

        anchors.fill: parent
        searchObjectName: "clipboardSearch"
        listView.objectName: "clipboardEntries"
        placeholder: "Search clipboard history…"
        model: root.filteredEntries
        entryHeight: index => root.filteredEntries[index]?.image ? Theme.menu.clipboardImageRowHeight : Theme.menu.rowHeight
        errorMessage: history.errorMessage
        emptyMessage: {
            if (history.loading)
                return "Loading clipboard history…";
            if (query.trim())
                return "No matching clipboard entries";
            return "Clipboard history is empty";
        }
        onQueryChanged: {
            root.savedSelection = null;
            root.filteredEntries = root.filterEntries();
        }
        onAccepted: history.copy(root.selectedEntry)
        onSearchKeyPressed: event => {
            if (event.key === Qt.Key_Delete && (event.modifiers & Qt.AltModifier) && (event.modifiers & Qt.ShiftModifier)) {
                history.clear();
                event.accepted = true;
            } else if (event.key === Qt.Key_Delete && (query.length === 0 || (event.modifiers & Qt.AltModifier))) {
                history.remove(root.selectedEntry);
                event.accepted = true;
            } else if (event.key === Qt.Key_P && (event.modifiers & Qt.AltModifier)) {
                history.togglePin(root.selectedEntry);
                event.accepted = true;
            }
        }

        delegate: Rectangle {
            id: row

            required property var modelData
            required property int index

            width: page.listView.width
            height: page.entryHeight(index)
            radius: Theme.menu.rowRadius
            color: ListView.isCurrentItem ? Theme.colors.menuSelection : Theme.colors.transparent

            Row {
                id: statusIcons

                anchors.left: parent.left
                anchors.leftMargin: Theme.menu.rowPadding
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Text {
                    objectName: "clipboardCurrentIndicator"

                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.modelData.id === history.currentEntryId
                    text: "\uf0ea"
                    color: Theme.colors.workspaceSelected
                    font.family: Theme.typography.iconFontFamily
                    font.pointSize: Theme.typography.menuFontPointSize
                    renderType: Theme.typography.textRenderType
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.modelData.pinned
                    text: "\uf08d"
                    color: Theme.colors.clipboardPinned
                    font.family: Theme.typography.iconFontFamily
                    font.pointSize: Theme.typography.menuFontPointSize
                    renderType: Theme.typography.textRenderType
                }
            }

            Item {
                anchors.fill: parent
                anchors.leftMargin: Theme.menu.rowPadding + (statusIcons.width > 0 ? statusIcons.width + 6 : 0)
                anchors.rightMargin: Theme.menu.rowPadding

                Loader {
                    id: imagePreview

                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.topMargin: Theme.menu.rowPadding
                    anchors.bottomMargin: Theme.menu.rowPadding
                    width: parent.width * 0.6
                    active: root.visible && row.modelData.image !== null
                    sourceComponent: ClipboardImage {
                        entryId: row.modelData.id
                    }
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: row.modelData.image ? ((imagePreview.item as ClipboardImage)?.previewWidth ?? imagePreview.width) + Theme.menu.rowPadding : 0
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    verticalAlignment: Text.AlignVCenter
                    text: {
                        const image = row.modelData.image;
                        return image ? image.format.toUpperCase() + " · " + image.width + " × " + image.height + " · " + image.size : row.modelData.preview;
                    }
                    textFormat: Text.PlainText
                    color: Theme.colors.text
                    font.family: Theme.typography.fontFamily
                    font.pointSize: Theme.typography.menuFontPointSize
                    elide: Text.ElideRight
                    renderType: Theme.typography.textRenderType
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    page.listView.currentIndex = row.index;
                    history.copy(row.modelData);
                }
            }
        }
    }
}
