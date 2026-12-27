pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// a picture from the journal pinned up for a moment (life is strange theme):
// a map, a poster, a photo, swung in at a slant with a strip of tape and
// max's caption under it. a click takes it down.
Item {
    id: root

    property url source
    property string caption
    property real shown: 0

    visible: shown > 0.001

    function show(image: string, words: string) {
        source = Lis.asset(image)
        caption = words
        pin.restart()
    }

    SequentialAnimation {
        id: pin
        NumberAnimation { target: root; property: "shown"; from: 0; to: 1; duration: 650; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
        PauseAnimation { duration: 6500 }
        NumberAnimation { target: root; property: "shown"; to: 0; duration: 500; easing.type: Easing.InCubic }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.35 * root.shown)
    }

    NumberAnimation { id: takeDown; target: root; property: "shown"; to: 0; duration: 300 }

    Item {
        id: photo
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.5, picture.sourceSize.width > 0 && picture.sourceSize.height > 0
                        ? Math.min(560, parent.height * 0.62 * picture.sourceSize.width / picture.sourceSize.height) : 480)
        height: picture.sourceSize.width > 0 ? width * picture.sourceSize.height / picture.sourceSize.width : width
        rotation: -4 + 10 * (1 - root.shown)
        scale: 0.7 + 0.3 * root.shown
        opacity: root.shown

        // only the picture takes a click: the window behind goes on working
        // while it hangs there
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                pin.stop()
                takeDown.start()
            }
        }

        SoftShadow {
            anchors.fill: parent
            radius: 2
            blur: 22
            offset: Qt.vector2d(0, 10)
            color: Qt.rgba(0, 0, 0, 0.45)
        }
        Image {
            id: picture
            anchors.fill: parent
            source: root.source
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
        }
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            y: -height / 2
            width: parent.width * 0.35
            height: width * 0.19
            rotation: 3
            source: Lis.asset("tape.png")
        }

        Rectangle {
            anchors.top: parent.bottom
            anchors.topMargin: 14
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.caption.length > 0
            width: words.implicitWidth + 26
            height: words.implicitHeight + 12
            rotation: 3
            color: "#fbf6e8"
            antialiasing: true

            StyledText {
                id: words
                anchors.centerIn: parent
                text: root.caption
                color: "#2e2a26"
                font.pixelSize: Appearance.fontSize.larger
            }
        }
    }
}
