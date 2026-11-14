pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// a little card from the journal (life is strange theme): an episode's photo
// taped beside a line or two of max's writing, for a moment, at the edge of
// the window. shuffle and repeat bring one.
Item {
    id: root

    property url image
    property string heading
    property string line
    property real shown: 0

    implicitWidth: card.width
    implicitHeight: card.height
    visible: shown > 0.001
    opacity: shown

    function show(picture: string, title: string, words: string) {
        image = Lis.asset(picture)
        heading = title
        line = words
        appear.restart()
    }

    SequentialAnimation {
        id: appear
        NumberAnimation { target: root; property: "shown"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 3600 }
        NumberAnimation { target: root; property: "shown"; to: 0; duration: 600; easing.type: Easing.InOutSine }
    }

    Rectangle {
        id: card
        y: 18 * (1 - root.shown)
        width: content.implicitWidth + 28
        height: content.implicitHeight + 24
        rotation: -2
        antialiasing: true
        color: "#fbf6e8"

        Image {
            anchors.fill: parent
            source: Lis.asset("parchment.jpg")
            fillMode: Image.PreserveAspectCrop
            opacity: 0.5
        }

        Row {
            id: content
            x: 14
            y: 12
            spacing: 14

            Image {
                width: 120
                height: 72
                source: root.image
                fillMode: Image.PreserveAspectCrop
                smooth: true

                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -8
                    width: 54
                    height: 11
                    rotation: -5
                    source: Lis.asset("tape.png")
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                StyledText {
                    text: root.heading
                    color: "#2e2a26"
                    font.pixelSize: Appearance.fontSize.larger
                }
                StyledText {
                    text: root.line
                    color: "#5a5248"
                    font.pixelSize: Appearance.fontSize.normal
                }
            }
        }
    }
}
