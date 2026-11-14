pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Swiftify

// the immersive player's transport as the game's hud (life is strange theme):
// what can be done, written in white beside chalk arrows, the way the game
// labels what max can use; play in a chalk circle, and a circle sketched round
// whatever the pointer is on.
Row {
    id: root

    property real controlsOpacity: 1
    /// white over the game's world; pencil on the journal's page
    property color ink: "white"
    readonly property bool chalk: ink.hslLightness > 0.5

    spacing: 26
    opacity: controlsOpacity
    enabled: controlsOpacity > 0

    component Prompt: Item {
        id: prompt

        property string label
        property int arrow: 0   // -1 points left, 1 points right, 0 none
        property bool toggled: false
        property bool available: true
        signal clicked()

        implicitWidth: line.implicitWidth + 24
        implicitHeight: 52
        opacity: available ? 1 : 0.4

        Row {
            id: line
            anchors.centerIn: parent
            spacing: 6

            Image {
                anchors.verticalCenter: parent.verticalCenter
                visible: prompt.arrow < 0
                width: 20
                height: 20
                rotation: 180
                source: Lis.asset("chalk_arrow.png")
                smooth: true
                layer.enabled: !root.chalk
                layer.effect: MultiEffect { brightness: -0.85 }
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: prompt.label
                color: root.ink
                style: root.chalk ? Text.Raised : Text.Normal
                styleColor: Qt.rgba(0, 0, 0, 0.5)
                font.pixelSize: Appearance.fontSize.larger
                font.underline: prompt.toggled
            }
            Image {
                anchors.verticalCenter: parent.verticalCenter
                visible: prompt.arrow > 0
                width: 20
                height: 20
                source: Lis.asset("chalk_arrow.png")
                smooth: true
                layer.enabled: !root.chalk
                layer.effect: MultiEffect { brightness: -0.85 }
            }
        }

        LisSketchCircle {
            anchors.centerIn: parent
            width: parent.width + 10
            height: parent.height
            color: root.ink
            strokeWidth: 1.6
            visible: hover.hovered && prompt.available
            boiling: true
            seed: prompt.label.length * 13
        }

        HoverHandler {
            id: hover
            cursorShape: prompt.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        }
        TapHandler {
            enabled: prompt.available
            onTapped: prompt.clicked()
        }
    }

    Prompt {
        anchors.verticalCenter: parent.verticalCenter
        label: qsTr("shuffle")
        toggled: Player.shuffle
        available: Player.hasSong
        onClicked: Player.toggleShuffle()
    }
    Prompt {
        anchors.verticalCenter: parent.verticalCenter
        label: qsTr("rewind")
        arrow: -1
        available: Player.canSkipBackward
        onClicked: Player.skipBackward()
    }

    // play, in its chalk circle
    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: 76
        height: 76

        LisSketchCircle {
            anchors.fill: parent
            color: root.ink
            strokeWidth: 2.2
            boiling: Player.playing
            seed: 21
        }
        StyledText {
            anchors.centerIn: parent
            text: Player.playing ? qsTr("pause") : qsTr("play")
            color: root.ink
            style: root.chalk ? Text.Raised : Text.Normal
            styleColor: Qt.rgba(0, 0, 0, 0.5)
            font.pixelSize: Appearance.fontSize.huge
        }
        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            enabled: Player.hasSong
            onTapped: Player.togglePlayback()
        }
    }

    Prompt {
        anchors.verticalCenter: parent.verticalCenter
        label: qsTr("skip")
        arrow: 1
        available: Player.canSkipForward
        onClicked: Player.skipForward()
    }
    Prompt {
        anchors.verticalCenter: parent.verticalCenter
        label: Player.repeatMode === Player.RepeatMode.One ? qsTr("repeat one") : qsTr("repeat")
        toggled: Player.repeatMode !== Player.RepeatMode.Off
        available: Player.hasSong
        onClicked: Player.cycleRepeatMode()
    }
}
