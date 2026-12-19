import QtQuick
import "../../../config"

Text {
    color: Theme.colors.text
    renderType: Theme.typography.textRenderType
    font.family: Theme.typography.fontFamily
    font.styleName: Theme.typography.barFontStyle
    font.pixelSize: Theme.typography.barFontPixelSize
    font.hintingPreference: Theme.typography.fontHintingPreference
    font.features: Theme.typography.fontFeatures
}
