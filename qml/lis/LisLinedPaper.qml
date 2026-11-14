pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// a page of lined notebook paper (life is strange theme), as max tears them
// out and tapes them into her journal: faint blue rules, the red margin, the
// punched holes down the side. on the black cover it is a page of dark paper
// with the rules in chalk.
Rectangle {
    id: root

    property bool dark: Lis.dark
    property real lineSpacing: 30
    property real marginX: 44
    property bool taped: true

    radius: 2
    antialiasing: true
    color: dark ? "#1f1f23" : "#fbf8ef"

    Image {
        anchors.fill: parent
        visible: !root.dark
        source: Lis.asset("parchment.jpg")
        fillMode: Image.PreserveAspectCrop
        opacity: 0.22
    }

    Repeater {
        model: Math.max(0, Math.floor((root.height - 50) / root.lineSpacing))

        Rectangle {
            required property int index
            x: 8
            y: 50 + index * root.lineSpacing
            width: root.width - 16
            height: 1
            color: root.dark ? Qt.rgba(0.6, 0.66, 0.85, 0.16) : Qt.rgba(0.36, 0.55, 0.82, 0.32)
        }
    }

    Rectangle {
        x: root.marginX
        width: 1.5
        height: root.height
        color: root.dark ? Qt.rgba(0.9, 0.4, 0.45, 0.25) : Qt.rgba(0.86, 0.3, 0.32, 0.45)
    }

    Repeater {
        model: Math.max(0, Math.floor(root.height / 120))

        Rectangle {
            required property int index
            x: 13
            y: 60 + index * 120
            width: 13
            height: 13
            radius: 6.5
            color: root.dark ? "#141416" : Qt.rgba(0.78, 0.74, 0.66, 0.6)
        }
    }

    Image {
        visible: root.taped
        anchors.horizontalCenter: parent.horizontalCenter
        y: -height / 2
        width: Math.min(130, parent.width * 0.4)
        height: width * 0.19
        rotation: -2
        source: Lis.asset("tape.png")
    }
}
