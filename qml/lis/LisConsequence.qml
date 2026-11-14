pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// "this action will have consequences" (life is strange theme): changing the
// library (Library.consequential) brings the butterfly to the top corner,
// fluttering, with the game's words beside it, as its hud does after a choice.
Item {
    id: root

    property real shown: 0

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    visible: shown > 0.001
    opacity: shown

    Connections {
        target: Library
        enabled: Lis.effects && Lis.store.consequences
        function onConsequential() {
            appear.restart()
            butterfly.flutter()
        }
        // a like is a photo, unless photos are off
        function onPhotographed(song: var) {
            if (!Lis.store.photos) {
                appear.restart()
                butterfly.flutter()
            }
        }
    }

    SequentialAnimation {
        id: appear
        NumberAnimation { target: root; property: "shown"; to: 1; duration: 380; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 2800 }
        NumberAnimation { target: root; property: "shown"; to: 0; duration: 700; easing.type: Easing.InOutSine }
    }

    Row {
        id: row
        spacing: 12
        x: -18 * (1 - root.shown)

        LisButterfly {
            id: butterfly
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 52
            flapping: root.visible && Lis.ambient
            beat: 900
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("This action will have consequences...")
            color: "white"
            style: Text.Outline
            styleColor: Qt.rgba(0.05, 0.05, 0.07, 0.6)
            font.pixelSize: Appearance.fontSize.larger
        }
    }
}
