import QtQuick
import calamares.slideshow 1.0

Presentation {
    id: presentation
    property var hardware: ({})
    property bool active: false

    // Slide has smaller default dimensions than the Qt Quick view.
    Rectangle { anchors.fill: parent; z: -1; color: "#20242a" }

    function onActivate() {
        active = true;
        const request = new XMLHttpRequest();
        request.onreadystatechange = function() {
            if (request.readyState !== XMLHttpRequest.DONE || !request.responseText)
                return;
            try {
                presentation.hardware = JSON.parse(request.responseText);
            } catch (error) {
                console.warn("EliteLinux: unable to read hardware information", error);
            }
        };
        request.open("GET", "file:///run/elite/hardware.json");
        request.send();
    }

    function onLeave() { active = false; }

    Timer {
        interval: 12000
        running: presentation.active && presentation.slides.length > 1
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    component InfoSlide: Slide {
        id: info
        required property string heading
        required property var rows
        anchors.fill: parent

        Flickable {
            id: scroll
            anchors.fill: parent
            anchors.margins: Math.min(32, parent.width / 16)
            contentWidth: width
            contentHeight: Math.max(card.height, height)
            clip: true

            // карточка в стиле экрана приветствия: тень, кромка, градиент, блик по верху
            Item {
                id: card
                width: Math.min(scroll.width, 680)
                height: information.height + 2 * inset
                x: (scroll.width - width) / 2
                y: Math.max(0, (scroll.height - height) / 2)
                readonly property int inset: width >= 520 ? 28 : 20

                Rectangle {
                    x: 2; y: 6; width: parent.width - 4; height: parent.height
                    radius: 21; color: "#37101318"
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 19
                    border.color: "#3d4754"
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#2f3540" }
                        GradientStop { position: 1; color: "#252b34" }
                    }
                }
                Rectangle { x: 19; y: 1; width: parent.width - 38; height: 1; color: "#27ffffff" }

                Column {
                    id: information
                    property real labelWidth: 0
                    property real valueWidth: 0
                    readonly property real labelColumn: Math.min(labelWidth, width * 0.4)
                    readonly property real valueColumn: Math.min(valueWidth, width - labelColumn - 16)
                    x: card.inset; y: card.inset
                    width: card.width - 2 * card.inset
                    spacing: 14

                    Text {
                        width: parent.width
                        text: info.heading
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        font.family: "Inter"
                        font.pixelSize: 26
                        font.weight: Font.DemiBold
                        color: "#e4cda9"
                    }
                    Rectangle { width: parent.width; height: 1; color: "#3d4754" }
                    Repeater {
                        model: info.rows
                        Row {
                            x: (information.width - information.labelColumn - spacing - information.valueColumn) / 2
                            spacing: 16
                            Text {
                                width: information.labelColumn
                                text: modelData[0]
                                horizontalAlignment: Text.AlignRight
                                wrapMode: Text.Wrap
                                font.family: "Inter"
                                font.pixelSize: 16
                                color: "#aab0ba"
                                onImplicitWidthChanged: information.labelWidth = Math.max(information.labelWidth, implicitWidth)
                            }
                            Text {
                                width: information.valueColumn
                                text: modelData[1]
                                onImplicitWidthChanged: information.valueWidth = Math.max(information.valueWidth, implicitWidth)
                                wrapMode: Text.Wrap
                                font.family: "Inter"
                                font.pixelSize: 16
                                color: "#f2f3f5"
                            }
                        }
                    }
                }
            }
        }
    }

    InfoSlide {
        heading: "Паспорт компьютера"
        rows: [
            ["Процессор", hardware.cpu || "—"],
            ["Потоков", hardware.cores || "—"],
            ["Память", hardware.ramGb ? hardware.ramGb + " ГБ" : "—"],
            ["Видеокарта", hardware.gpu || "—"],
            ["Плата", hardware.board || "—"],
            ["Серийный №", hardware.serial || "—"]
        ]
    }
    InfoSlide {
        heading: "Диски и сеть"
        rows: {
            const devices = (hardware.disks || []).map(disk =>
                ["Диск " + disk.name, [disk.size, disk.type, disk.model].filter(Boolean).join(" · ")])
                .concat((hardware.nics || []).map(nic =>
                    ["Сеть " + nic.name, [nic.type, nic.mac].filter(Boolean).join(" · ")]));
            return devices.length ? devices : [["Устройства", "Данные недоступны"]];
        }
    }
    InfoSlide {
        heading: "После установки"
        rows: [
            ["Учётные записи", "Менеджер и Администратор"],
            ["Паспорт ПК", "Сохраняется в /etc/elite/hardware.txt"],
            ["Флешка", "Извлеките её, когда установщик предложит перезагрузить компьютер"]
        ]
    }
}
