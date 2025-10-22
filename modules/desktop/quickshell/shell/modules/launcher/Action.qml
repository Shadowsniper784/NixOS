// Action.qml
import QtQuick

QtObject {
    required property string name
    required property string desc
    required property string icon

    function onClicked(list): void {
        // This function should be overridden by specific actions
    }
}