import QtQuick
import io.calamares.ui 1.0

Rectangle {
    id: sidebar
    color: "#171b22"

    Rectangle {
        anchors.right: parent.right
        width: 1; height: parent.height; color: "#343d49"
    }

    Column {
        x: 12; y: 24; width: parent.width - 24
        spacing: 8

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, 72); height: 72
            source: "logo.png"; fillMode: Image.PreserveAspectFit
        }

        Item { width: 1; height: 12 }

        Repeater {
            model: ViewManager
            delegate: Rectangle {
                required property int index
                required property string display
                readonly property bool current: index === ViewManager.currentStepIndex
                width: parent.width; height: 41; radius: 10
                color: current ? "#413a34" : "transparent"
                border.color: current ? "#685747" : "transparent"

                Rectangle {
                    visible: parent.current
                    x: 0; y: 10; width: 3; height: 21; radius: 1.5
                    color: "#e4cda9"
                }
                Text {
                    anchors.fill: parent; anchors.leftMargin: 13; anchors.rightMargin: 7
                    verticalAlignment: Text.AlignVCenter
                    text: parent.index === 0 ? "EliteLinux" : parent.display
                    color: parent.current ? "#f2dfc2" : "#b1b8c2"
                    font.family: "Inter"; font.pixelSize: 14
                    font.weight: parent.current ? Font.DemiBold : Font.Normal
                    elide: Text.ElideRight
                }
            }
        }
    }
}
