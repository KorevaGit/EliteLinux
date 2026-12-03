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
            contentHeight: information.height
            clip: true

            Column {
                id: information
                width: Math.min(scroll.width, 760)
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14

                Text {
                    width: parent.width
                    text: info.heading
                    wrapMode: Text.Wrap
                    font.family: "Inter"
                    font.pixelSize: 28
                    font.weight: Font.DemiBold
                    color: "#e4cda9"
                }
                Repeater {
                    model: info.rows
                    Row {
                        width: information.width
                        spacing: 12
                        Text {
                            width: Math.min(180, parent.width * 0.34)
                            text: modelData[0]
                            wrapMode: Text.Wrap
                            font.pixelSize: 16
                            color: "#aab0ba"
                        }
                        Text {
                            width: parent.width - parent.children[0].width - parent.spacing
                            text: modelData[1]
                            wrapMode: Text.Wrap
                            font.pixelSize: 16
                            color: "#f2f3f5"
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
