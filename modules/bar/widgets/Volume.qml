import QtQuick
import Quickshell.Services.Pipewire
import qs.config
import qs.helpers
import qs.modules.bar.style

Rectangle {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNodeAudio audio: sink?.ready ? sink.audio : null
    readonly property int percentage: audio ? Math.round(audio.volume * 100) : 0
    readonly property bool recentlyChanged: feedbackTimer.running
    readonly property bool muted: audio?.muted ?? false
    property real detailProgress: 1
    readonly property string icon: resolveIcon()

    function resolveIcon(): string {
        if (!audio || audio.muted)
            return "\u{f0581}";
        if (percentage === 0)
            return "\u{f057f}";
        return percentage < 50 ? "\u{f0580}" : "\u{f057e}";
    }

    implicitWidth: content.implicitWidth + Theme.bar.widgetPadding * 2
    implicitHeight: Theme.bar.widgetHeight
    radius: Theme.bar.widgetRadius
    color: Theme.colors.barBackground

    PwObjectTracker {
        objects: [root.sink]
    }

    Connections {
        function onVolumeChanged() {
            feedbackTimer.restart();
        }

        function onMutedChanged() {
            feedbackTimer.restart();
        }

        target: root.audio
    }

    Timer {
        id: feedbackTimer

        interval: 2000
    }

    Row {
        id: content

        anchors.centerIn: parent
        height: parent.height

        Text {
            id: volumeIcon

            readonly property rect inkBounds: iconMetrics.tightBoundingRect(text)

            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: height / 2 - baselineOffset - (inkBounds.y + inkBounds.height / 2)
            width: iconMetrics.slotWidth
            horizontalAlignment: Text.AlignLeft
            text: root.icon
            color: Theme.colors.text
            renderType: Theme.typography.textRenderType
            font.family: Theme.typography.iconFontFamily
            font.styleName: Theme.typography.iconFontStyle
            font.pixelSize: Theme.typography.barIconFontPixelSize
            font.hintingPreference: Theme.typography.fontHintingPreference

            transform: Translate {
                x: -volumeIcon.inkBounds.x
            }
        }

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: (Theme.bar.spacing + volumeText.width) * root.detailProgress
            height: parent.height
            visible: width > 0
            clip: true

            BarText {
                id: volumeText

                x: Theme.bar.spacing
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(volumeMetrics.advanceWidth("99%"), volumeMetrics.advanceWidth("MAX"), volumeMetrics.advanceWidth(text))
                horizontalAlignment: Text.AlignRight
                text: {
                    if (!root.audio)
                        return "—";
                    return root.percentage === 100 ? "MAX" : root.percentage + "%";
                }
            }
        }
    }

    FontMetrics {
        id: iconMetrics

        readonly property real slotWidth: calculateSlotWidth()

        function calculateSlotWidth(): real {
            const icons = ["\u{f057f}", "\u{f0580}", "\u{f057e}", "\u{f0581}"];
            let widest = 0;
            for (const glyph of icons)
                widest = Math.max(widest, tightBoundingRect(glyph).width);
            return Math.ceil(widest);
        }

        font: volumeIcon.font
    }

    FontMetrics {
        id: volumeMetrics

        font: volumeText.font
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor

        onClicked: Ghostty.launch(["wiremix"], {
            ghosttyArguments: ["--gtk-single-instance=false", "--class=local.wiremix"]
        })
        onWheel: wheel => {
            if (!root.audio)
                return;
            const delta = wheel.angleDelta.y || wheel.angleDelta.x;
            if (delta !== 0)
                root.audio.volume = Math.max(0, Math.min(1, root.audio.volume + (delta > 0 ? 0.01 : -0.01)));
        }
    }
}
