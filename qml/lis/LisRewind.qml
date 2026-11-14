pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// max's rewind (life is strange theme): when time goes back at the listener's
// hand (Player.rewound), the window twists and drains (lis_rewind.frag), the
// rewind spiral turns against the clock in the corner, as the game's hud has
// it, and max's sketch holds her hand up from the journal.
Item {
    id: root

    /// what twists: the shell, or the immersive player while it is open
    property Item target
    property real strength: 0
    property real time: 0

    visible: strength > 0.001

    Connections {
        target: Player
        enabled: Lis.effects && Lis.store.rewindEffect
        function onRewound() {
            root.time = 0
            rewind.restart()
        }
    }
    Connections {
        target: Lis
        function onRewindRequested() {
            root.time = 0
            rewind.restart()
        }
    }

    SequentialAnimation {
        id: rewind
        ParallelAnimation {
            NumberAnimation { target: root; property: "strength"; from: 0; to: 1; duration: 320; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "time"; from: 0; to: 1.6; duration: 1250 }
            SequentialAnimation {
                PauseAnimation { duration: 520 }
                NumberAnimation { target: root; property: "strength"; to: 0; duration: 730; easing.type: Easing.InOutSine }
            }
        }
    }

    ShaderEffectSource {
        id: snapshot
        sourceItem: root.visible ? root.target : null
        live: true
        hideSource: false
        visible: false
    }

    ShaderEffect {
        anchors.fill: parent
        property var source: snapshot
        property real strength: root.strength
        property real time: root.time
        property point center: Qt.point(0.5, 0.45)
        property point aspect: Qt.point(Math.max(1, root.width / Math.max(1, root.height)), 1)
        fragmentShader: "qrc:/shaders/lis_rewind.frag.qsb"
    }

    // the hud's rewind spiral, turning back
    Image {
        x: 26
        y: 30
        width: 92
        height: width * 249 / 484
        source: Lis.asset("spiral.png")
        smooth: true
        mipmap: true
        opacity: Math.min(1, root.strength * 1.6)
        rotation: -root.time * 300
        scale: 0.8 + 0.3 * root.strength
        layer.enabled: Lis.dark
        layer.effect: ShaderEffect {
            fragmentShader: "qrc:/shaders/lis_chalk.frag.qsb"
        }
    }

    StyledText {
        x: 130
        y: 46
        text: qsTr("rewind")
        opacity: Math.min(1, root.strength * 1.6)
        color: "white"
        style: Text.Outline
        styleColor: Qt.rgba(0, 0, 0, 0.55)
        font.pixelSize: Appearance.fontSize.headline
    }

    // max, her hand up
    Image {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -height * 0.18 * (1 - root.strength)
        height: Math.min(parent.height * 0.42, 380)
        width: height * 474 / 478
        source: Lis.asset("sketch_max_rewind.png")
        smooth: true
        mipmap: true
        opacity: root.strength * 0.92
    }
}
