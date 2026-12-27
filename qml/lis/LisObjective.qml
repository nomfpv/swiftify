pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Templates as T
import Swiftify

// the day's objective (life is strange theme): the yellow sticky note the
// journal has the game's objectives on, a new one each day, with what does
// it written under it, and crossed off once it is done. a click opens the
// journal at them.
T.AbstractButton {
    id: root

    implicitWidth: 210
    implicitHeight: note.height
    rotation: hovered || visualFocus ? 0 : 3.5
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    text: qsTr("Objective") + ": " + Lis.objective.text
    onClicked: Lis.openJournal("objectives")

    Behavior on rotation {
        SpringAnimation { spring: 3; damping: 0.3; epsilon: 0.05 }
    }

    SoftShadow {
        anchors.fill: note
        radius: 1
        blur: root.hovered ? 14 : 9
        offset: Qt.vector2d(2, root.hovered ? 7 : 4)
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
                text: Lis.objectiveDone ? qsTr("Objective complete!") : qsTr("Objective")
                color: "#2e2a26"
                font.pixelSize: Appearance.fontSize.larger
            }
            StyledText {
                width: parent.width
                text: Lis.objective.text
                wrapMode: Text.Wrap
                color: "#2e2a26"
                font.pixelSize: Appearance.fontSize.normal
                font.strikeout: Lis.objectiveDone
            }
            StyledText {
                visible: !Lis.objectiveDone
                width: parent.width
                text: Lis.objective.hint + (Lis.objective.count > 1 ? "  " + Lis.objectiveCount + "/" + Lis.objective.count : "")
                wrapMode: Text.Wrap
                color: "#6b5f1e"
                font.pixelSize: Appearance.fontSize.smaller
            }
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }
}
