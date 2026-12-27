pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

Item {
    id: root

    default property alias contentData: content.data
    required property real expansion
    required property rect coreBounds
    required property list<rect> coreItemBounds
    property rect feedbackBounds
    required property bool notched
    property real radius: 0
    property real shoulderRadius: 0
    property color color: "black"
    readonly property real maskPadding: notched ? shoulderRadius : 0

    data: [
        Component {
            id: pillSilhouette

            Item {
                Item {
                    visible: root.expansion < 1

                    Repeater {
                        model: root.coreItemBounds

                        delegate: Pill {
                            required property rect modelData

                            bounds: modelData
                        }
                    }

                    Pill {
                        bounds: root.feedbackBounds
                    }
                }

                Pill {
                    readonly property real origin: root.coreBounds.x + root.coreBounds.width / 2

                    bounds: Qt.rect(origin * (1 - root.expansion), root.coreBounds.y, root.width * root.expansion, root.coreBounds.height)
                }
            }
        },
        Component {
            id: notchSilhouette

            Item {
                Shape {
                    id: expandedShape

                    readonly property real collapsedWidth: Math.max(root.coreBounds.width, root.feedbackBounds.right - root.coreBounds.x)
                    readonly property real cornerRadius: Math.min(root.radius, width / 2, height / 2)
                    readonly property real topInset: -root.shoulderRadius
                    readonly property real topDepth: root.shoulderRadius

                    x: root.coreBounds.x * (1 - root.expansion)
                    width: collapsedWidth + (root.width - collapsedWidth) * root.expansion
                    height: root.height
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeWidth: -1
                        fillColor: Qt.alpha(root.color, 1)
                        startX: expandedShape.topInset
                        startY: 0

                        PathLine {
                            x: expandedShape.width - expandedShape.topInset
                            y: 0
                        }

                        PathQuad {
                            controlX: expandedShape.width
                            controlY: 0
                            x: expandedShape.width
                            y: expandedShape.topDepth
                        }

                        PathLine {
                            x: expandedShape.width
                            y: expandedShape.height - expandedShape.cornerRadius
                        }

                        PathArc {
                            x: expandedShape.width - expandedShape.cornerRadius
                            y: expandedShape.height
                            radiusX: expandedShape.cornerRadius
                            radiusY: expandedShape.cornerRadius
                        }

                        PathLine {
                            x: expandedShape.cornerRadius
                            y: expandedShape.height
                        }

                        PathArc {
                            x: 0
                            y: expandedShape.height - expandedShape.cornerRadius
                            radiusX: expandedShape.cornerRadius
                            radiusY: expandedShape.cornerRadius
                        }

                        PathLine {
                            x: 0
                            y: expandedShape.topDepth
                        }

                        PathQuad {
                            controlX: 0
                            controlY: 0
                            x: expandedShape.topInset
                            y: 0
                        }
                    }
                }
            }
        },
        Loader {
            id: silhouette

            anchors.fill: parent
            sourceComponent: root.notched ? notchSilhouette : pillSilhouette
        },
        ShaderEffectSource {
            id: mask

            x: -root.maskPadding - 1
            y: -1
            width: Math.ceil((root.width + 2 * (root.maskPadding + 1)) * Screen.devicePixelRatio) / Screen.devicePixelRatio
            height: Math.ceil((root.height + 2) * Screen.devicePixelRatio) / Screen.devicePixelRatio
            sourceRect: Qt.rect(x, y, width, height)
            sourceItem: silhouette
            hideSource: true
            opacity: root.color.a
        },
        Item {
            x: mask.x
            y: mask.y
            width: mask.width
            height: mask.height
            layer.enabled: true

            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: mask
                autoPaddingEnabled: false
            }

            Item {
                id: content

                x: -mask.x
                y: -mask.y
                width: root.width
                height: root.height
            }
        }
    ]

    component Pill: Rectangle {
        required property rect bounds

        x: bounds.x
        y: bounds.y
        width: bounds.width
        height: bounds.height
        radius: root.radius
        color: Qt.alpha(root.color, 1)
        visible: width > 0
    }
}
