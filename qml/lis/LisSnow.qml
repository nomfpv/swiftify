pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Particles
import Swiftify

// snow over the whole window (life is strange theme), as it fell that
// october: on october days, some days at random, or for a song that calls it.
Item {
    id: root

    readonly property bool falling: Lis.store.snowFall && Lis.ambient && visible

    ParticleSystem {
        id: flakes
        anchors.fill: parent
        running: root.falling
    }
    ImageParticle {
        system: flakes
        source: "qrc:///particleresources/fuzzydot.png"
        color: Lis.dark ? "#f4f6ff" : "#c9d3e6"
        alpha: Lis.dark ? 0.8 : 0.9
        // what has already fallen goes at once when it is switched off
        opacity: root.falling ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }
    Emitter {
        system: flakes
        anchors.left: parent.left
        anchors.right: parent.right
        y: -20
        height: 10
        enabled: root.falling
        emitRate: Math.max(12, root.width / 40)
        lifeSpan: 11000
        size: 8
        sizeVariation: 6
        velocity: AngleDirection { angle: 95; angleVariation: 15; magnitude: 55; magnitudeVariation: 30 }
    }
    Wander {
        system: flakes
        xVariance: 50
        pace: 60
    }
}
