import QtQuick

FocusScope {
    required property string target
    required property string title

    signal reset
    signal closeRequested
}
