pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// the life is strange theme's easter eggs, over the window: what sets each off
// (a song's name, rewinding too much, the time and the day, a search, a word
// typed anywhere, a like, shuffle, repeat, the queue's end) and what each
// does. every one found becomes an optional photo in max's journal.
Item {
    id: root

    /// the butterflies, for the swarms
    property LisButterflies butterflies

    // --- songs --------------------------------------------------------------------

    /// the surprises are on: off in the settings, none of them happens, not
    /// only the photos for them
    readonly property bool eggs: Lis.effects && Lis.store.easterEggs

    // whole words of the title (Lis.titleMentions)
    readonly property var butterflyWords: ["butterfly", "butterflies", "papillon", "schmetterling", "schmetterlinge", "wings",
                                           "fly away", "flügel"]
    readonly property var timeWords: ["time", "times", "rewind", "clock", "clocks", "again", "go back", "going back", "turn back",
                                      "yesterday", "zeit", "zeiten", "zurück", "gestern"]
    readonly property var stormWords: ["storm", "storms", "stormy", "tornado", "rain", "raining", "rainy", "thunder",
                                       "thunderstorm", "hurricane", "wind", "winds", "sturm", "regen", "gewitter"]
    readonly property var snowWords: ["snow", "snowing", "snowfall", "winter", "cold", "frost", "schnee", "kalt"]
    readonly property var pirateWords: ["pirate", "pirates", "piraten", "sea", "seas", "ocean", "oceans", "boat", "boats",
                                        "sail", "sailing", "sailor", "meer", "ozean"]

    property bool timeSong: false
    // the day's own weather, decided as the app opens
    readonly property bool stormDay: Lis.day.getDay() === 5
    readonly property bool snowDay: Lis.day.getMonth() === 9 || Math.random() < 0.1

    function songChanged() {
        if (!Lis.effects || !Player.hasSong) {
            return
        }
        const mentions = words => Lis.titleMentions(Player.currentSong.name, words)
        if (eggs && mentions(butterflyWords)) {
            if (butterflies) butterflies.swarm(12)
            Lis.find("swarm")
        }
        timeSong = eggs && mentions(timeWords)
        if (timeSong) Lis.find("spiral")
        // a demo's tour brings the storm itself
        if (!App.demo) Lis.storm = Lis.store.storm && (stormDay || mentions(stormWords) || Math.random() < 1 / 15)
        if (Lis.storm) Lis.find("storm")
        // it snows only once asked for in the settings; then always
        if (Lis.store.snowFall && (snowDay || mentions(snowWords))) Lis.find("snow")
        if (eggs && mentions(pirateWords)) {
            once("pirates", () => pinup.show("egg_pirates.jpg", qsTr("Max & Chloe, pirates of Arcadia Bay")))
            Lis.find("pirates")
        }
    }

    Connections {
        target: Player
        enabled: Lis.effects
        function onCurrentSongChanged() { root.songChanged() }

        // rewinding: three in a short while makes her nose bleed; enough in a
        // session and chloe has a word to say
        function onRewound() {
            const now = Date.now()
            root.rewinds = root.rewinds.filter(at => now - at < 20000).concat([now])
            ++root.sessionRewinds
            if (Lis.store.nosebleed && root.rewinds.length >= 3 && now - root.lastNosebleed > 30000) {
                root.lastNosebleed = now
                nosebleed.restart()
                UiState.showCatchphrase(qsTr("Max... slow down."))
                Lis.find("nosebleed")
            }
            if (root.eggs && root.sessionRewinds === 6 && Lis.firstToday("chloerewind")) {
                Lis.text({ from: "Chloe", avatar: "avatar_chloe.png", text: "is it too late to rewind" })
                Lis.find("chloerewind")
            }
        }
        function onRewindRefused() {
            if (!root.eggs) {
                return
            }
            UiState.showCatchphrase(qsTr("I can't go back that far. Smart ass."))
            Lis.find("toofar")
        }
        function onVolumeChanged() {
            if (root.eggs && Player.volume > 0.9 && Lis.firstToday("truck")) {
                Lis.text({ from: "Chloe", avatar: "avatar_chloe.png", text: "now THAT's how you blast it in my truck" })
                Lis.find("truck")
            }
        }
        function onShuffleChanged() {
            if (root.eggs && Player.shuffle) {
                note.show("episode3.jpg", qsTr("Episode 3"), qsTr("Chaos Theory"))
                Lis.find("chaos")
            }
        }
        function onRepeatModeChanged() {
            // one card as it comes on, not another for each way of repeating
            const repeating = Player.repeatMode !== Player.RepeatMode.Off
            if (root.eggs && repeating && !root.repeating) {
                note.show("episode2.jpg", qsTr("Major Groundhog Day-ja vue."), qsTr("Again. And again."))
                Lis.find("groundhog")
            }
            root.repeating = repeating
        }
        function onQueueFinished() {
            if (root.eggs) {
                continued.play()
                Lis.find("continued")
            }
        }
        // the listener's own queue is over and autoplay goes on from it: the
        // same words, on a card, as the music does not stop for them
        function onAutoplayTookOver() {
            if (root.eggs) {
                root.once("continued", () => note.show("episode5.jpg", qsTr("To be continued..."), qsTr("Similar songs from here on.")))
                Lis.find("continued")
            }
        }
    }
    property var rewinds: []
    property int sessionRewinds: 0
    property real lastNosebleed: 0
    /// repeat was on when it last changed, set rather than bound
    property bool repeating: false
    Component.onCompleted: repeating = Player.repeatMode !== Player.RepeatMode.Off

    // paused a while: chloe wonders where max went
    Timer {
        running: root.eggs && Player.hasSong && !Player.playing
        interval: 300000
        onTriggered: {
            if (Lis.firstToday("madmax")) Lis.text({ from: "Chloe", avatar: "avatar_chloe.png", text: "u there mad max" })
            Lis.find("madmax")
        }
    }

    // --- the library --------------------------------------------------------------

    property int photos: 0
    Connections {
        target: Library
        enabled: Lis.effects
        function onPhotographed(song: var) {
            // with photos off, the consequences say it instead (LisConsequence)
            if (!Lis.store.photos) {
                return
            }
            ++root.photos
            snapshot.song = song
            snapshot.number = root.photos
            snap.restart()
            if (root.photos === 5) {
                Lis.find("photographer")
            }
        }
        function onSearchChanged() { root.searched(Library.searchQuery) }
    }
    Connections {
        target: UiState
        enabled: Lis.effects
        function onCreatePlaylistRequested() { root.mixtape() }
        function onCreateLocalPlaylistRequested(first: var) { root.mixtape() }
    }
    function mixtape() {
        if (!eggs) {
            return
        }
        if (Lis.firstToday("mixtape")) Lis.text({ from: "Chloe", avatar: "avatar_chloe.png", text: "make it a mixtape for my truck" })
        Lis.find("mixtape")
    }

    /// does `action` the first time it is asked to for `key`, once a run
    property var doneOnce: ({})
    function once(key: string, action: var) {
        if (!doneOnce[key]) {
            doneOnce[key] = true
            action()
        }
    }
    function searched(query: string) {
        if (!eggs) {
            return
        }
        const text = (query || "").toLowerCase().trim()
        if (text.includes("arcadia") || text.includes("lighthouse")) {
            once("map", () => { pinup.show("egg_map.jpg", qsTr("Arcadia Bay, Oregon")); Lis.find("map") })
        } else if (text === "chloe" || text.startsWith("chloe ")) {
            once("chloe", () => { Lis.text({ from: "Chloe", avatar: "avatar_chloe.png", text: "you rang, hippie?" }); Lis.find("searchchloe") })
        } else if (text.includes("blackwell")) {
            once("blackwell", () => { pinup.show("egg_brochure.png", qsTr("Blackwell Academy, since 1910")); Lis.find("blackwell") })
        } else if (text.includes("two whales") || text.includes("diner")) {
            once("menu", () => { pinup.show("egg_menu.jpg", qsTr("Breakfast is a go!")); Lis.find("menu") })
        } else if (text === "rachel" || text.startsWith("rachel amber")) {
            once("rachel", () => { pinup.show("egg_missing.jpg", qsTr("Have you seen this girl?")); Lis.find("missing") })
        }
    }

    // --- words typed anywhere -----------------------------------------------------

    function hella() {
        Lis.text({ from: "Chloe", avatar: "avatar_chloe.png", text: "hella yeah!" })
        Lis.find("hella")
    }
    function maxine() {
        UiState.showCatchphrase(qsTr("Max, never Maxine."))
        Lis.find("maxine")
    }
    function wowser() {
        if (root.butterflies) root.butterflies.swarm(16)
        UiState.showCatchphrase(qsTr("Wowser."))
        Lis.find("wowser")
    }
    Connections {
        target: Lis
        enabled: root.eggs
        function onTyped(word: string) {
            if (word === "hella") root.hella()
            else if (word === "max") root.maxine()
            else if (word === "wowser") root.wowser()
            else if (word === "party") root.party()
            else if (word === "continued") continued.play()
            else if (word === "map") pinup.show("egg_map.jpg", qsTr("Arcadia Bay, Oregon"))
            else if (word === "nosebleed") {
                nosebleed.restart()
                UiState.showCatchphrase(qsTr("Max... slow down."))
                Lis.find("nosebleed")
            }
        }
    }

    Shortcut {
        sequence: "H,E,L,L"
        enabled: root.eggs
        onActivated: root.hella()
    }
    Shortcut {
        sequence: "M,A,X"
        enabled: root.eggs
        onActivated: root.maxine()
    }
    Shortcut {
        sequence: "R,E,W,I"
        enabled: root.eggs
        onActivated: {
            Lis.rewindRequested()
            Lis.find("typerewind")
        }
    }
    Shortcut {
        sequence: "W,O,W,S"
        enabled: root.eggs
        onActivated: root.wowser()
    }

    // --- the time and the day -----------------------------------------------------

    // each comes once a day, however often the app is opened; a demo's tour
    // shows its own instead
    function onceToday(key: string, action: var) {
        if (Lis.firstToday(key)) {
            action()
        }
    }
    Timer {
        running: root.eggs && !App.demo
        interval: 15000
        repeat: true
        onTriggered: {
            const now = new Date()
            const hour = now.getHours()
            if (hour >= 7 && hour < 10) {
                root.onceToday("diner", () => {
                    // the first time the game's own words, after that any of hers
                    Lis.text(Lis.isFound("diner") ? Lis.textFrom("Chloe")
                                                  : { from: "Chloe", avatar: "avatar_chloe.png", text: "meet me at the diner in 40" })
                    Lis.find("diner")
                })
            } else if (hour >= 23 || hour < 4) {
                root.onceToday("latenight", () => {
                    Lis.text(Lis.isFound("latenight") ? Lis.textFrom("Chloe")
                                                      : { from: "Chloe", avatar: "avatar_chloe.png", text: "max??? hello???" })
                    Lis.find("latenight")
                })
            }
            if (now.getDay() === 4 && hour >= 18) {
                root.onceToday("party", () => root.party())
            }
            // the 21st of any month until it has been found, then max's own
            // birthday, in september
            if (now.getDate() === 21 && (now.getMonth() === 8 || !Lis.isFound("birthday"))) {
                root.onceToday("birthday", () => {
                    pinup.show("egg_birthday.jpg", qsTr("Happy 18th, Max!"))
                    Lis.text({ from: "Mom", avatar: "avatar_mom.png", text: "HAPPY BIRTHDAY MAXINE! We can't believe it's been 18 whole years since you were brought to us! XO" })
                    Lis.text({ from: "Dad", avatar: "avatar_dad.png", text: "You're an adult now but you're still our little girl.\nCheck your account. Don't blow it all at once." })
                    Lis.find("birthday")
                })
            }
        }
    }
    // the song already playing as the theme came on
    Timer {
        running: Lis.effects
        interval: 15000
        onTriggered: root.songChanged()
    }
    function party() {
        pinup.show("egg_party.png", qsTr("Vortex Club: End of the World Party"))
        Lis.text({ from: "Warren", avatar: "avatar_warren.png", text: "Yo yo, where are you, Maxwell?" })
        Lis.find("party")
    }

    // --- what they look like --------------------------------------------------------

    LisSnow {
        anchors.fill: parent
    }

    // a song about time: the spiral turns in the corner while it plays
    Image {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 26
        anchors.topMargin: 54
        width: 70
        height: width * 249 / 484
        visible: opacity > 0.01
        opacity: root.timeSong && Player.playing ? 0.85 : 0
        source: Lis.asset("spiral.png")
        smooth: true
        mipmap: true

        Behavior on opacity {
            NumberAnimation { duration: 600 }
        }
        NumberAnimation on rotation {
            running: root.timeSong && Lis.ambient
            from: 360
            to: 0
            duration: 9000
            loops: Animation.Infinite
        }
    }

    // the nosebleed: the screen reddens and blood spatters across it
    Item {
        id: bleed
        anchors.fill: parent
        property real amount: 0
        visible: amount > 0.001

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0.45, 0, 0.02, 0.35 * bleed.amount) }
                GradientStop { position: 0.5; color: Qt.rgba(0.45, 0, 0.02, 0.12 * bleed.amount) }
                GradientStop { position: 1; color: Qt.rgba(0.45, 0, 0.02, 0.4 * bleed.amount) }
            }
        }
        Image {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -parent.width * 0.12
            width: parent.width * 0.55
            height: width * 268 / 584
            source: Lis.asset("splatter.png")
            opacity: bleed.amount
            scale: 0.85 + 0.15 * bleed.amount
            smooth: true
        }
    }
    SequentialAnimation {
        id: nosebleed
        NumberAnimation { target: bleed; property: "amount"; to: 1; duration: 260; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 1800 }
        NumberAnimation { target: bleed; property: "amount"; to: 0; duration: 1400; easing.type: Easing.InOutSine }
    }

    // a photo taken: the flash, then the polaroid drops in the corner
    Rectangle {
        id: flash
        anchors.fill: parent
        color: "white"
        opacity: 0
        visible: opacity > 0.001
    }
    Item {
        id: snapshot
        property var song: ({})
        property int number: 0
        property real dropped: 0
        anchors.right: parent.right
        anchors.rightMargin: 40
        y: parent.height - 170 - height * dropped
        width: 150
        height: 184
        visible: dropped > 0.001
        rotation: 8 - 14 * dropped

        SoftShadow {
            anchors.fill: parent
            radius: 2
            blur: 16
            offset: Qt.vector2d(0, 6)
            color: Qt.rgba(0, 0, 0, 0.35)
        }
        Rectangle {
            anchors.fill: parent
            color: "#fbf8f1"

            ArtworkImage {
                x: 10
                y: 10
                width: parent.width - 20
                height: width
                radius: 1
                source: snapshot.song && snapshot.song.artworkUrl ? snapshot.song.artworkUrl : ""
            }
            StyledText {
                x: 8
                width: parent.width - 16
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 8
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: qsTr("Optional Photo %1").arg(snapshot.number)
                color: "#2e2a26"
                font.pixelSize: Appearance.fontSize.normal
            }
        }
    }
    SequentialAnimation {
        id: snap
        NumberAnimation { target: flash; property: "opacity"; from: 0.85; to: 0; duration: 420; easing.type: Easing.OutCubic }
        NumberAnimation { target: snapshot; property: "dropped"; from: 0; to: 1; duration: 600; easing.type: Easing.OutBack }
        PauseAnimation { duration: 2600 }
        NumberAnimation { target: snapshot; property: "dropped"; to: 0; duration: 500; easing.type: Easing.InCubic }
    }

    LisNoteCard {
        id: note
        x: 24
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 110
    }

    LisTexts {
        onScreen: root.visible
        anchors.right: parent.right
        anchors.rightMargin: 20
        y: 110
    }

    LisPhotoFound {
        onScreen: root.visible
        anchors.horizontalCenter: parent.horizontalCenter
        y: 70
    }

    LisPinup {
        id: pinup
        anchors.fill: parent
    }

    LisContinued {
        id: continued
        anchors.fill: parent
    }
}
