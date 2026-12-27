pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// "optional photo found" (life is strange theme): the first time an easter
// egg turns up, the game's hud says so in the corner, with the photo as a
// little polaroid and how many of them have been found. the day's objective
// done is said the same way. more than one waits its turn.
Item {
    id: root

    /// what is shown: a heading, a line, a small one after it, and a picture
    property var item: null
    property real shown: 0
    property var waiting: []
    /// the window shows; hidden, what arrives waits until it does again
    property bool onScreen: true
    onOnScreenChanged: next()

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    visible: shown > 0.001
    opacity: shown

    function next() {
        if (!onScreen || waiting.length === 0 || appear.running) {
            return
        }
        item = waiting[0]
        waiting = waiting.slice(1)
        appear.restart()
    }

    Connections {
        target: Lis
        function onEggFound(found: var) {
            root.waiting = root.waiting.concat([{
                heading: qsTr("Optional Photo found!"), line: found.title, image: found.image,
                small: Lis.foundCount + "/" + Lis.eggs.length
            }])
            root.next()
        }
        function onObjectiveCompleted(objective: var) {
            root.waiting = root.waiting.concat([{
                heading: qsTr("Objective complete!"), line: objective.text, image: "sticker_priority.png", small: ""
            }])
            root.next()
        }
    }

    SequentialAnimation {
        id: appear
        NumberAnimation { target: root; property: "shown"; to: 1; duration: 350; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 3600 }
        NumberAnimation { target: root; property: "shown"; to: 0; duration: 600; easing.type: Easing.InOutSine }
        ScriptAction { script: root.next() }
    }

    Row {
        id: row
        spacing: 14
        x: -20 * (1 - root.shown)

        Rectangle {
            width: 58
            height: 68
            rotation: -6
            color: "#fbf8f1"
            antialiasing: true

            Image {
                x: 5
                y: 5
                width: 48
                height: 48
                source: root.item ? Lis.asset(root.item.image) : ""
                fillMode: root.item && root.item.image.startsWith("sticker_") ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                smooth: true
                mipmap: true
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Row {
                spacing: 8
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 19
                    source: Lis.asset("sticker_camera.png")
                    smooth: true
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.item ? root.item.heading : ""
                    color: "white"
                    style: Text.Outline
                    styleColor: Qt.rgba(0.05, 0.05, 0.07, 0.6)
                    font.pixelSize: Appearance.fontSize.larger
                }
            }
            StyledText {
                text: root.item ? root.item.line + (root.item.small.length > 0 ? "   " + root.item.small : "") : ""
                color: "white"
                style: Text.Outline
                styleColor: Qt.rgba(0.05, 0.05, 0.07, 0.6)
                font.pixelSize: Appearance.fontSize.normal
            }
        }
    }
}
