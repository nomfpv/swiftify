pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtQuick.Particles
import Swiftify

// the immersive player's backdrop under the life is strange theme: arcadia
// bay as the journal paints it (the lighthouse, the doe in the woods, the
// coast at sunset...), one per album, drifting slowly closer, darkened for
// the words over it. snow falls on the dark side, as it did that october;
// on the light side, specks of sun. now and then the chalk doe stands in the
// corner, and on the dark side the storm is sketched into the sky.
Item {
    id: root

    property bool shown: true
    readonly property bool moving: Lis.ambient && shown && visible
    readonly property string key: Player.currentSong.albumName.length > 0 ? Player.currentSong.albumName
                                                                            : Player.currentSong.name
    readonly property url painting: Lis.asset(Lis.pick(Lis.paintings, key))
    /// the sky's omens, drawn anew for each song: two moons in the dark,
    /// an eclipse in the light
    property bool moons: false
    property bool eclipse: false
    function omens() {
        // a demo shows them every time
        moons = Lis.store.omens && Lis.dark && (App.demo || Math.random() < 0.2)
        eclipse = Lis.store.omens && !Lis.dark && (App.demo || Math.random() < 0.125)
        if (moons) Lis.find("moons")
        if (eclipse) Lis.find("eclipse")
    }
    Component.onCompleted: omens()
    Connections {
        target: Player
        function onCurrentSongChanged() { root.omens() }
    }

    clip: true

    Rectangle {
        anchors.fill: parent
        color: "#0e0e10"
    }

    // the painting in front, the one before it fading out behind
    property url frontSource: painting
    property url backSource
    onPaintingChanged: {
        backSource = frontSource
        front.opacity = 0
        frontSource = painting
        crossfade.restart()
    }
    NumberAnimation { id: crossfade; target: front; property: "opacity"; to: 1; duration: Appearance.duration(1400); easing.type: Easing.InOutSine }

    Item {
        id: canvas
        anchors.fill: parent
        transformOrigin: Item.Center
        layer.enabled: true
        layer.effect: MultiEffect {
            // a touch only, so the words over it stand out
            blurEnabled: true
            blur: 0.1
            blurMax: 16
            saturation: Lis.dark ? -0.15 : 0.05
        }

        Image {
            anchors.fill: parent
            source: root.backSource
            fillMode: Image.PreserveAspectCrop
            smooth: true
            asynchronous: true
        }

        Image {
            id: front
            anchors.fill: parent
            source: root.frontSource
            fillMode: Image.PreserveAspectCrop
            smooth: true
            asynchronous: true
        }

        SequentialAnimation on scale {
            running: root.moving
            loops: Animation.Infinite
            NumberAnimation { from: 1.04; to: 1.16; duration: 38000; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.16; to: 1.04; duration: 38000; easing.type: Easing.InOutSine }
        }
    }

    // dark enough everywhere for the white words and buttons over it, darker
    // toward the bottom, and darker still in a storm or under the eclipse
    Rectangle {
        id: shade
        anchors.fill: parent
        readonly property real gloom: Lis.storm ? 0.2 : root.eclipse ? 0.25 : 0
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0.03, 0.03, 0.05, 0.5 + shade.gloom) }
            GradientStop { position: 0.55; color: Qt.rgba(0.03, 0.03, 0.05, 0.58 + shade.gloom) }
            GradientStop { position: 1; color: Qt.rgba(0.03, 0.03, 0.05, 0.8) }
        }
    }

    // two moons, one of the storm's omens
    Item {
        visible: root.moons
        x: parent.width * 0.68
        y: parent.height * 0.08
        width: 160
        height: 110

        Repeater {
            model: [{ x: 0, y: 18, size: 74 }, { x: 70, y: 0, size: 52 }]
            Rectangle {
                required property var modelData
                x: modelData.x
                y: modelData.y
                width: modelData.size
                height: width
                radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: "#fffdf2" }
                    GradientStop { position: 1; color: "#d8d6cc" }
                }
                opacity: 0.85
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: "#fff6d8"
                    shadowBlur: 1
                    blurMax: 40
                    shadowOpacity: 0.9
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                }
            }
        }
    }

    // the freak eclipse: a black sun in its ring of light
    Rectangle {
        visible: root.eclipse
        x: parent.width * 0.7
        y: parent.height * 0.08
        width: 96
        height: width
        radius: width / 2
        color: "#050507"
        border.width: 3
        border.color: "#fff3cf"
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#ffe9b0"
            shadowBlur: 1
            blurMax: 60
            shadowOpacity: 1
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
        }
    }

    // the storm, sketched into the dark sky
    Image {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        visible: Lis.dark || Lis.storm
        width: parent.width * 0.9
        height: width * 400 / 896
        source: Lis.asset("sketch_tornado.png")
        smooth: true
        mipmap: true
        opacity: Lis.storm ? 0.28 : 0.1
        layer.enabled: true
        layer.effect: ShaderEffect {
            fragmentShader: "qrc:/shaders/lis_chalk.frag.qsb"
        }
    }

    ParticleSystem {
        id: weather
        anchors.fill: parent
        running: root.moving
    }

    // october snow on the dark side
    ImageParticle {
        system: weather
        groups: ["snow"]
        source: "qrc:///particleresources/fuzzydot.png"
        color: "#f4f6ff"
        alpha: 0.85
        colorVariation: 0.05
        opacity: Lis.store.snowFall ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }
    Emitter {
        system: weather
        group: "snow"
        enabled: Lis.store.snowFall && !Lis.storm
        anchors.left: parent.left
        anchors.right: parent.right
        y: -20
        height: 10
        emitRate: Math.max(20, root.width / 18)
        lifeSpan: 9000
        size: 9
        sizeVariation: 7
        velocity: AngleDirection { angle: 95; angleVariation: 18; magnitude: 70; magnitudeVariation: 40 }
    }
    Wander {
        system: weather
        groups: ["snow"]
        xVariance: 60
        pace: 70
    }

    // rain, slanting, when the storm is up
    ImageParticle {
        system: weather
        groups: ["rain"]
        source: "qrc:///particleresources/glowdot.png"
        color: "#b8c8e8"
        alpha: 0.5
        entryEffect: ImageParticle.None
    }
    Emitter {
        system: weather
        group: "rain"
        enabled: Lis.storm
        x: -root.width * 0.2
        y: -30
        width: root.width * 1.3
        height: 10
        emitRate: Math.max(60, root.width / 6)
        lifeSpan: 1600
        size: 5
        endSize: 3
        velocity: AngleDirection { angle: 105; angleVariation: 4; magnitude: 900; magnitudeVariation: 200 }
    }

    // specks of sun on the light side
    ImageParticle {
        system: weather
        groups: ["sun"]
        source: "qrc:///particleresources/glowdot.png"
        color: "#ffe2a8"
        alpha: 0.45
        colorVariation: 0.08
    }
    Emitter {
        system: weather
        group: "sun"
        enabled: !Lis.dark && !Lis.storm && !Lis.store.snowFall
        anchors.fill: parent
        emitRate: Math.max(8, root.width / 90)
        lifeSpan: 7000
        lifeSpanVariation: 2000
        size: 14
        sizeVariation: 12
        velocity: AngleDirection { angle: -80; angleVariation: 40; magnitude: 12; magnitudeVariation: 8 }
    }

    // the doe, now and then
    Image {
        id: doe
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: parent.width * 0.04
        anchors.bottomMargin: parent.height * 0.06
        width: Math.min(parent.width * 0.3, 420)
        height: width * 350 / 470
        source: Lis.asset("chalk_doe.png")
        smooth: true
        mipmap: true
        opacity: 0

        // clicked, it is gone
        TapHandler {
            enabled: doe.opacity > 0.15
            onTapped: {
                doeVisit.stop()
                doeLeaves.start()
                UiState.showCatchphrase(qsTr("Where did you come from...?"))
                Lis.find("doe")
            }
        }
        HoverHandler {
            enabled: doe.opacity > 0.15
            cursorShape: Qt.PointingHandCursor
        }
    }
    NumberAnimation { id: doeLeaves; target: doe; property: "opacity"; to: 0; duration: 900 }
    Timer {
        running: root.moving
        repeat: true
        interval: 30000
        onTriggered: if (Math.random() < 0.4) doeVisit.restart()
    }
    SequentialAnimation {
        id: doeVisit
        NumberAnimation { target: doe; property: "opacity"; to: 0.5; duration: 2500; easing.type: Easing.InOutSine }
        PauseAnimation { duration: 9000 }
        NumberAnimation { target: doe; property: "opacity"; to: 0; duration: 3000; easing.type: Easing.InOutSine }
    }
}
