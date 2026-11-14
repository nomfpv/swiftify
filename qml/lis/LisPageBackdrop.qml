pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import Swiftify

// on the journal's right-hand page (life is strange theme; LisBook draws the
// paper): the storm sketched while it is up, the spiral, and on the dark side
// the chalk doe standing in the corner and the watercolour butterfly above.
Item {
    id: root

    // the storm, sketched across the top of the page while it is up
    Image {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: parent.width * 0.85
        height: width * 400 / 896
        visible: Lis.storm
        source: Lis.asset("sketch_tornado.png")
        smooth: true
        mipmap: true
        opacity: 0.16
        layer.enabled: Lis.dark
        layer.effect: ShaderEffect {
            fragmentShader: "qrc:/shaders/lis_chalk.frag.qsb"
        }
    }

    Image {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 24
        anchors.bottomMargin: 96
        visible: Lis.dark
        width: Math.min(parent.width * 0.38, 470)
        height: width * 350 / 470
        source: Lis.doe
        smooth: true
        mipmap: true
        opacity: 0.28
    }

    Image {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: parent.width * 0.16
        anchors.topMargin: 70
        visible: Lis.dark
        width: Math.min(parent.width * 0.2, 240)
        height: width * 272 / 399
        source: Lis.butterfly
        smooth: true
        mipmap: true
        rotation: 12
        opacity: 0.22
    }

    Image {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 18
        anchors.bottomMargin: 110
        width: Math.min(parent.width * 0.22, 260)
        height: width * 249 / 484
        source: Lis.asset("spiral.png")
        smooth: true
        mipmap: true
        rotation: -8
        opacity: Lis.dark ? 0.16 : 0.12
        layer.enabled: Lis.dark
        layer.effect: MultiEffect {
            brightness: 1
        }
    }
}
