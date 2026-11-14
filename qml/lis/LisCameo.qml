pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// a song from the game's soundtrack (life is strange theme): a few seconds in,
// max's selfie rises from the window's corner with a text from her, holds,
// and sinks back. once each time such a song plays.
Item {
    id: root

    property real lift: 0
    property real seenInstance: -1
    /// what max says to it
    property string line: "Wowser, this song! ♥"

    /// a line for the songs the game has a moment for, or one for the rest
    function lineFor(song: var): string {
        const title = (song.name || "").toLowerCase()
        if (title.startsWith("to all of you")) return "Headphones on. Blackwell hallway, here I come."
        if (title.startsWith("obstacles")) return "Chloe and me. Wherever this goes."
        if (title.startsWith("spanish sahara")) return "This song... I'm getting goosebumps."
        if (title.startsWith("santa monica dream")) return "Pirates of Arcadia Bay, forever."
        if (title.startsWith("mt. washington")) return "Perfect Blackwell campus song."
        return ["Wowser, this song! ♥", "Chloe would totally love this one.", "This is SO Arcadia Bay.",
                "Hella good taste, me."][Math.floor(Math.random() * 4)]
    }

    /// the soundtrack, the score, and the licensed songs the game is known for
    function isFromTheGame(song: var): bool {
        const album = (song.albumName || "").toLowerCase()
        const artist = (song.artists || "").toLowerCase()
        const title = (song.name || "").toLowerCase()
        if (album.includes("life is strange") || artist.includes("syd matters") || artist.includes("jonathan morali")) {
            return true
        }
        const songs = [["to all of you", "syd matters"], ["obstacles", "syd matters"], ["mt. washington", "local natives"],
                       ["spanish sahara", "foals"], ["crosses", "josé gonzález"], ["crosses", "jose gonzalez"],
                       ["lua", "bright eyes"], ["something good", "alt-j"], ["santa monica dream", "angus & julia stone"],
                       ["piano fire", "sparklehorse"], ["kids", "mgmt"], ["got to keep on", "the chemical brothers"],
                       ["the sun", "mogwai"], ["youth", "daughter"]]
        return songs.some(pair => title.startsWith(pair[0]) && artist.includes(pair[1]))
    }

    function check() {
        if (!Lis.effects || !Lis.store.cameo || !Player.hasSong || Player.positionMs < 6000
                || Player.currentSong.instanceId === seenInstance || !isFromTheGame(Player.currentSong)) {
            return
        }
        seenInstance = Player.currentSong.instanceId
        line = lineFor(Player.currentSong)
        rise.restart()
        Lis.find("soundtrack")
    }

    Connections {
        target: Player
        enabled: Lis.effects
        function onPositionChanged() { root.check() }
    }

    SequentialAnimation {
        id: rise
        NumberAnimation { target: root; property: "lift"; to: 1; duration: 700; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
        PauseAnimation { duration: 6000 }
        NumberAnimation { target: root; property: "lift"; to: 0; duration: 600; easing.type: Easing.InCubic }
    }

    visible: lift > 0.001
    // sized to what it holds; the window's edge hides the photo below it
    width: Math.max(selfie.width + 40, bubble.width + 24)
    height: selfie.height + bubble.height + 30

    Image {
        id: selfie
        width: 190
        height: width * 500 / 447
        x: parent.width - width - 18
        y: parent.height - height * root.lift + 30 * (1 - root.lift)
        rotation: -6
        source: Lis.asset("photo_max_selfie.png")
        smooth: true
        mipmap: true
    }

    // her text, above the photo, on the orange of her messages
    Rectangle {
        id: bubble
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.bottom: selfie.top
        anchors.bottomMargin: 6
        width: Math.min(words.implicitWidth, 320) + 24
        height: words.implicitHeight + 14
        color: "#f39a24"
        opacity: root.lift

        StyledText {
            id: words
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 320)
            text: root.line
            wrapMode: Text.Wrap
            color: "white"
            font.pixelSize: Appearance.fontSize.normal
        }
    }
}
