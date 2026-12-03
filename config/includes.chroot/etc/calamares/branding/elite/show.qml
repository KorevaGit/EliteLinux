import QtQuick
import calamares.slideshow 1.0

Presentation {
    Slide {
        Rectangle { anchors.fill: parent; color: "#20242a" }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 620)
            height: description.implicitHeight + 48
            radius: 16
            color: "#171a20"
            border.color: "#323841"

            Column {
                id: description
                anchors.centerIn: parent
                width: parent.width - 48
                spacing: 12

                Image {
                    source: "logo.png"; width: 48; height: 48
                    fillMode: Image.PreserveAspectFit
                }
                Text {
                    width: parent.width; wrapMode: Text.Wrap
                    text: "Установка EliteLinux"
                    font.family: "Inter"; font.pixelSize: 26; font.weight: Font.DemiBold
                    color: "#f2f3f5"
                }
                Rectangle { width: 42; height: 3; color: "#e4cda9"; radius: 1.5 }
                Text {
                    width: parent.width; wrapMode: Text.Wrap
                    text: "Оставьте флешку подключённой и не выключайте компьютер."
                    font.family: "Inter"; font.pixelSize: 16
                    color: "#aab0ba"
                }
                Text {
                    width: parent.width; wrapMode: Text.Wrap
                    text: "Установщик сообщит, когда можно извлечь флешку и перезагрузить компьютер."
                    font.family: "Inter"; font.pixelSize: 16
                    color: "#aab0ba"
                }
            }
        }
    }

    function onActivate() {}
    function onLeave() {}
}
