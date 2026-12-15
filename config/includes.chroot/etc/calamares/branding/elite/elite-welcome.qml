import QtQuick

Rectangle {
    id: root
    color: "#20242a"

    property var hardware: null
    property bool loading: true
    readonly property color ink: "#f2f3f5"
    readonly property color secondaryInk: "#b1b8c2"
    readonly property color champagne: "#e4cda9"
    readonly property int gutter: width >= 980 ? 42 : 22
    // на больших экранах карточки не растягиваются на всю ширину — блок по центру
    readonly property int maxContentWidth: 1180
    readonly property bool wide: width >= 820
    readonly property bool compact: height < 700

    Component.onCompleted: {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            try {
                const report = JSON.parse(xhr.responseText);
                if (Array.isArray(report.disks) && Array.isArray(report.nics))
                    root.hardware = report;
            } catch (error) {
                console.warn("EliteLinux hardware report is unavailable");
            }
            root.loading = false;
        };
        xhr.open("GET", "file:///run/elite/hardware.json");
        xhr.send();
    }

    function warnings() {
        if (!hardware)
            return [];
        const notices = [];
        if (hardware.ramGb > 0 && hardware.ramGb < 3.5)
            notices.push("Оперативной памяти " + hardware.ramGb + " ГБ. Для комфортной работы рекомендуется от 4 ГБ.");
        if (!hardware.disks.length)
            notices.push("Не найдено ни одного диска для установки.");
        else if (hardware.disks.every(disk => parseInt(disk.size) < 60))
            notices.push("Самый большой диск меньше 60 ГБ. Места для системы и файлов может не хватить.");
        return notices;
    }

    component Surface: Item {
        id: surface
        default property alias elements: content.data
        property int inset: 20
        property color topColor: "#2b323c"
        property color bottomColor: "#242a33"
        implicitHeight: content.implicitHeight + 2 * inset
        height: implicitHeight

        Rectangle {
            x: 2; y: 6; width: parent.width - 4; height: parent.height
            radius: 21; color: "#37101318"
        }
        Rectangle {
            anchors.fill: parent
            radius: 19
            border.color: "#3d4754"
            gradient: Gradient {
                GradientStop { position: 0; color: surface.topColor }
                GradientStop { position: 1; color: surface.bottomColor }
            }
        }
        Rectangle {
            x: 19; y: 1; width: parent.width - 38; height: 1; color: "#27ffffff"
        }
        Column {
            id: content
            x: surface.inset; y: surface.inset
            width: parent.width - 2 * surface.inset
            spacing: 11
        }
    }

    component SectionTitle: Text {
        color: root.ink; font.family: "Inter"; font.pixelSize: 18; font.weight: Font.DemiBold
        width: parent.width
        wrapMode: Text.Wrap
    }

    component DataRow: Item {
        id: row
        property string key
        property string value
        width: parent.width
        height: Math.max(name.implicitHeight, dataText.implicitHeight) + (root.compact ? 6 : 10)

        Text {
            id: name
            width: Math.min(130, parent.width * 0.36)
            text: row.key; font.family: "Inter"; font.pixelSize: 14
            color: root.secondaryInk; wrapMode: Text.Wrap
        }
        Text {
            id: dataText
            x: name.width + 10; width: parent.width - x
            text: row.value || "—"; font.family: "Inter"; font.pixelSize: 14
            color: root.ink; wrapMode: Text.Wrap
        }
    }

    Flickable {
        id: viewport
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: Math.max(height, content.height + 2 * root.gutter)
        focus: true
        Keys.onPressed: function(event) {
            let step = 0;
            if (event.key === Qt.Key_Up) step = -40;
            if (event.key === Qt.Key_Down) step = 40;
            if (event.key === Qt.Key_PageUp) step = -height;
            if (event.key === Qt.Key_PageDown) step = height;
            if (step !== 0) {
                contentY = Math.max(0, Math.min(contentHeight - height, contentY + step));
                event.accepted = true;
            }
        }

        Column {
            id: content
            width: Math.min(viewport.width - 2 * root.gutter, root.maxContentWidth)
            x: (viewport.width - width) / 2
            y: Math.max(root.gutter, (viewport.height - height) / 2)
            spacing: root.compact ? 14 : 22

            Surface {
                id: hero
                width: parent.width
                inset: root.compact ? 18 : root.wide ? 26 : 20
                topColor: "#353b45"; bottomColor: "#272e39"

                Item {
                    width: parent.width
                    height: Math.max(heroText.height, iconTile.visible ? iconTile.height : 0)

                    Column {
                        id: heroText
                        width: parent.width - (iconTile.visible ? iconTile.width + 20 : 0)
                        spacing: 9

                        Text {
                            width: parent.width; text: "УСТАНОВКА СИСТЕМЫ"
                            color: root.champagne; font.family: "Inter"; font.pixelSize: 12
                            font.weight: Font.DemiBold; font.letterSpacing: 1.8
                        }
                        Text {
                            width: parent.width; text: "EliteLinux"
                            color: root.ink; font.family: "Inter"; font.pixelSize: root.compact ? 32 : root.wide ? 44 : 33
                            font.weight: Font.DemiBold; wrapMode: Text.Wrap
                        }
                        Text {
                            width: parent.width; text: "Проверьте оборудование перед выбором диска."
                            color: root.secondaryInk; font.family: "Inter"; font.pixelSize: 16
                            wrapMode: Text.Wrap
                        }
                    }

                    Rectangle {
                        id: iconTile
                        visible: parent.width >= 520
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        width: 96; height: 96; radius: 24
                        border.color: "#586170"
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#414958" }
                            GradientStop { position: 1; color: "#2d3440" }
                        }
                        Image {
                            anchors.centerIn: parent
                            width: 63; height: 63; source: "logo.png"; fillMode: Image.PreserveAspectFit
                            sourceSize.width: 126; sourceSize.height: 126
                        }
                    }
                }
            }

            Grid {
                id: specs
                visible: root.hardware !== null
                width: parent.width
                columns: root.wide ? 2 : 1
                spacing: 18
                readonly property real cardWidth: root.wide ? (width - spacing) / 2 : width

                Surface {
                    id: computerCard
                    width: specs.cardWidth
                    height: root.wide ? Math.max(implicitHeight, devicesCard.implicitHeight) : implicitHeight
                    SectionTitle { text: "Компьютер" }
                    DataRow { key: "Процессор"; value: root.hardware ? root.hardware.cpu : "" }
                    DataRow { key: "Память"; value: root.hardware ? root.hardware.ramGb + " ГБ" : "" }
                    DataRow { key: "Графика"; value: root.hardware ? root.hardware.gpu : "" }
                    DataRow { key: "Плата"; value: root.hardware ? root.hardware.board : "" }
                }

                Surface {
                    id: devicesCard
                    width: specs.cardWidth
                    height: root.wide ? Math.max(implicitHeight, computerCard.implicitHeight) : implicitHeight
                    SectionTitle { text: "Диски и сеть" }
                    Repeater {
                        model: root.hardware ? root.hardware.disks : []
                        DataRow {
                            required property var modelData
                            key: modelData.name
                            value: [modelData.size, modelData.type, modelData.model].filter(Boolean).join("  ·  ")
                        }
                    }
                    DataRow {
                        visible: root.hardware !== null && root.hardware.disks.length === 0
                        key: "Диски"; value: "Не обнаружены"
                    }
                    Repeater {
                        model: root.hardware ? root.hardware.nics : []
                        DataRow {
                            required property var modelData
                            key: modelData.name
                            value: modelData.type
                        }
                    }
                    DataRow {
                        visible: root.hardware !== null && root.hardware.nics.length === 0
                        key: "Сеть"; value: "Интерфейсы не обнаружены"
                    }
                }
            }

            Surface {
                id: nextCard
                width: parent.width
                topColor: "#282f3a"; bottomColor: "#242a33"
                SectionTitle { text: "Следующий шаг · Выбор диска" }
                Text {
                    width: parent.width
                    text: root.loading ? "Проверяем оборудование…"
                        : !root.hardware ? "Сводка оборудования недоступна. Список дисков можно проверить на следующем шаге."
                        : "Выберите диск и способ установки. Изменения на диске начнутся после подтверждения."
                    color: root.secondaryInk; font.family: "Inter"; font.pixelSize: 14
                    wrapMode: Text.Wrap
                }
                Repeater {
                    model: root.warnings()
                    Text {
                        required property string modelData
                        width: parent.width; wrapMode: Text.Wrap
                        text: "⚠  " + modelData
                        color: root.champagne; font.family: "Inter"; font.pixelSize: 14
                    }
                }
            }
        }
    }
}
