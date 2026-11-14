pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// the day's objective (life is strange theme): the yellow sticky note the
// journal has the game's objectives on, a new one each day.
Item {
    id: root

    readonly property int day: Math.floor(Lis.today().getTime() / 86400000)
    readonly property string objective: Lis.objectives[day % Lis.objectives.length]

    implicitWidth: 210
    implicitHeight: note.height
    rotation: hover.hovered ? 0 : 3.5

    Behavior on rotation {
        SpringAnimation { spring: 3; damping: 0.3; epsilon: 0.05 }
    }

    SoftShadow {
        anchors.fill: note
        radius: 1
        blur: hover.hovered ? 14 : 9
        offset: Qt.vector2d(2, hover.hovered ? 7 : 4)
        color: Qt.rgba(0, 0, 0, 0.25)
    }

    Rectangle {
        id: note
        width: root.width
        height: words.implicitHeight + 30
        color: "#f5e64a"

        Column {
            id: words
            x: 14
            y: 12
            width: parent.width - 28
            spacing: 4

            StyledText {
                text: qsTr("Objective")
                color: "#2e2a26"
                font.pixelSize: Appearance.fontSize.larger
            }
            StyledText {
                width: parent.width
                text: root.objective
                wrapMode: Text.Wrap
                color: "#2e2a26"
                font.pixelSize: Appearance.fontSize.normal
            }
        }
    }

    HoverHandler {
        id: hover
    }
}
