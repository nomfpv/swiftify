pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// a tour of the life is strange theme that plays itself, to be filmed
// (App.demo): the window at 1080p, the library the game's soundtrack, and
// each part of the theme shown in turn with a line of max's handwriting to
// name it. each step is logged as "DEMO <mark> <epoch ms>", so the film can
// be cut by it; a flash of magenta marks the start in the picture itself.
Item {
    id: root

    required property Window window
    required property Item episodeCard
    required property Loader journal
    required property Loader settings

    property string caption: ""
    property real captionShown: 0
    property real titleShown: 0
    property string titleLine: ""
    property string titleSmall: ""
    property string titleDate: ""
    property real clap: 0

    function mark(name: string) {
        console.log("DEMO " + name + " " + Date.now())
    }
    function say(text: string) {
        caption = text
        captionIn.restart()
    }
    function song(index: int): var {
        return Library.recentlyPlayed.at(index % Math.max(1, Library.recentlyPlayed.count))
    }

    // --- the tour -------------------------------------------------------------------

    property int step: 0
    readonly property var steps: [
        // ready: the soundtrack loaded and the account connected
        { wait: 0, until: () => Library.recentlyPlayed.count >= 6 && Session.connected, run: () => {
            root.mark("loaded")
            Settings.themeMode = "light"
            Player.setVolume(0.55)
            Library.showHome()
            root.seed()
            // only the soundtrack: straight to it
            if (App.demoMode === "score") {
                root.step = root.steps.length - 3
                return
            }
            Player.playFromModel(Library.recentlyPlayed, 0)
        } },
        { wait: 6000, run: () => { root.mark("clap"); root.clap = 1 } },
        { wait: 300, run: () => {
            root.clap = 0
            root.titleLine = "Swiftify"
            root.titleSmall = "Life is Strange edition"
            root.titleDate = "Friday, October 11th, 2013"
            root.titleShown = 1
        } },
        { wait: 4400, run: () => { root.mark("intro-out"); root.titleShown = 0 } },
        { wait: 900, run: () => { root.mark("episode"); root.episodeCard.play() } },
        { wait: 4600, run: () => { root.mark("home"); root.say("Friday, October 11th. What could go wrong?") } },
        { wait: 5200, run: () => Lis.text({ from: "Chloe", avatar: "avatar_chloe.png", text: "hey max! u still alive?" }) },
        { wait: 3200, run: () => { root.say("Texts from Chloe & co. ...and a few secrets"); Lis.typed("hella") } },
        { wait: 4200, run: () => { root.mark("album"); Library.goToAlbum(root.song(2)); root.say("Every cover is a polaroid") } },
        { wait: 4200, run: () => { root.say("Liking a song takes a photo"); Library.photographed(root.song(2)) } },
        { wait: 4600, run: () => { root.mark("playlist"); Library.selectPlaylist(Library.playlists.at(0)); root.say("Choices...") } },
        { wait: 2000, run: () => Library.consequential() },
        { wait: 4000, run: () => { root.mark("search"); Library.showSearch(); root.say("Search the journal") } },
        { wait: 900, run: () => root.type("arcadia bay") },
        { wait: 6200, run: () => { root.mark("lyrics"); Library.showHome(); Player.showingLyrics = true; root.say("Lyrics on lined paper") } },
        { wait: 5000, run: () => { root.mark("dark"); Player.showingLyrics = false; Settings.themeMode = "dark"; root.say("The other side of the journal") } },
        { wait: 5200, run: () => {
            root.mark("immersive")
            Lis.store.snowFall = true
            Settings.immersivePlayerPanel = "artwork"
            UiState.immersiveOpen = true
            root.say("Full screen: the paintings from Max's journal")
        } },
        { wait: 6500, run: () => { root.mark("rewind"); root.say("Going back? Max rewinds."); Player.seek(Math.max(0, Player.positionMs - 20000)) } },
        { wait: 4300, run: () => { root.mark("next"); Player.playFromModel(Library.recentlyPlayed, 2); root.say("A new song, a new painting") } },
        { wait: 6500, run: () => {
            root.mark("journal-player")
            Lis.store.journalPlayer = true
            Lis.store.journalPage = "lyrics"
            root.say("Or read along in the journal")
        } },
        { wait: 6500, run: () => {
            root.mark("storm")
            Lis.store.journalPlayer = false
            Lis.storm = true
            Lis.store.snowFall = false
            root.say("October 11th. The storm is here.")
        } },
        { wait: 4800, run: () => { root.mark("nosebleed"); Lis.typed("nosebleed") } },
        { wait: 3800, run: () => {
            root.mark("shell")
            Lis.storm = false
            UiState.immersiveOpen = false
            root.say("Leave it to chance")
        } },
        { wait: 1400, run: () => Player.toggleShuffle() },
        { wait: 4400, run: () => {
            root.mark("journal")
            Lis.journalOpen = true
            root.say("33 Optional Photos to find")
        } },
        { wait: 4800, run: () => { if (root.journal.item) root.journal.item.tab = "sms" } },
        { wait: 3600, run: () => { if (root.journal.item) root.journal.item.tab = "objectives" } },
        { wait: 3200, run: () => {
            root.mark("settings")
            Lis.journalOpen = false
            UiState.settingsRequested()
            root.say("Every effect has its switch")
        } },
        { wait: 400, run: () => { if (root.settings.item) root.settings.item.page = 8 } },
        { wait: 4600, run: () => {
            if (root.settings.item) root.settings.item.close()
            root.mark("wowser")
            root.say("Wowser.")
            Lis.typed("wowser")
        } },
        { wait: 4800, run: () => { root.mark("continued"); root.captionShown = 0; Player.toggleShuffle(); Lis.typed("continued") } },
        { wait: 5200, run: () => { root.titleLine = "Swiftify"; root.titleSmall = "Life is Strange edition"; root.titleDate = "Arcadia Bay survived. Probably."; root.titleShown = 1 } },
        { wait: 4000, run: () => { root.mark("end") } },
        // then the soundtrack for the film, from its first note
        { wait: 1000, run: () => {
            root.titleShown = 0
            Lis.store.butterflies = false
            Player.setVolume(1.0)
            Player.playFromModel(Library.recentlyPlayed, 0)
        } },
        { wait: 0, until: () => Player.playing && Player.positionMs > 0, run: () => root.mark("score") },
        { wait: 130000, run: () => { root.mark("done"); Player.pause() } }
    ]

    Timer {
        id: ticker
        interval: 100
        repeat: true
        running: true
        property real readyAt: 0
        onTriggered: {
            if (root.step >= root.steps.length) {
                stop()
                return
            }
            const current = root.steps[root.step]
            const now = Date.now()
            if (current.until && !current.until()) {
                readyAt = 0
                return
            }
            if (readyAt === 0) {
                readyAt = now + current.wait
            }
            if (now >= readyAt) {
                readyAt = 0
                ++root.step
                current.run()
            }
        }
    }

    // a search typed a letter at a time
    property string typing: ""
    function type(text: string) {
        typing = text
        Library.searchQuery = ""
        typer.restart()
    }
    Timer {
        id: typer
        interval: 110
        repeat: true
        onTriggered: {
            const next = Library.searchQuery.length + 1
            Library.searchQuery = root.typing.slice(0, next)
            if (next >= root.typing.length) {
                stop()
                Lis.typed("map")
            }
        }
    }

    // a journal already well into the game: most photos found, some texts in
    function seed() {
        const shownLive = ["hella", "map", "nosebleed", "chaos", "wowser", "moons", "eclipse", "continued",
                           "soundtrack", "storm", "snow", "party", "birthday"]
        const found = {}
        const day = 86400000
        Lis.eggs.forEach((egg, index) => {
            if (!shownLive.includes(egg.id)) {
                found[egg.id] = Lis.today().getTime() - (index % 4 + 1) * day - index * 3600000
            }
        })
        Lis.store.found = JSON.stringify(found)
        const texts = Lis.texts.slice(0, 9).map((text, index) => Object.assign({ at: Lis.today().getTime() - (9 - index) * 5400000 }, text))
        Lis.store.texts = JSON.stringify(texts)
        const done = {}
        for (let index = 1; index < 8; ++index) {
            if (index !== 4) done[Lis.dayNumber - index] = Lis.today().getTime() - index * day
        }
        Lis.store.objectivesDone = JSON.stringify(done)
        Lis.store.objectiveProgress = "{}"
        Lis.store.objectivesSince = Lis.dayNumber - 30
        Lis.store.said = "{}"
        Lis.store.snowFall = false
        Lis.store.journalPlayer = false
    }

    Component.onCompleted: {
        window.showFullScreen()
        mark("start")
    }

    // --- what it draws over the window ----------------------------------------------

    // the caption: a scrap of paper, max's hand, bottom left
    SequentialAnimation {
        id: captionIn
        NumberAnimation { target: root; property: "captionShown"; to: 0; duration: root.captionShown > 0 ? 220 : 0 }
        PropertyAction { target: captionText; property: "text"; value: root.caption }
        NumberAnimation { target: root; property: "captionShown"; to: 1; duration: 420; easing.type: Easing.OutCubic }
    }
    Item {
        id: scrap
        x: 46
        y: parent.height - height - 128
        width: captionText.implicitWidth + 56
        height: captionText.implicitHeight + 30
        opacity: root.captionShown
        visible: opacity > 0.01
        rotation: -1.6
        transform: Translate { x: -16 * (1 - root.captionShown) }

        SoftShadow {
            anchors.fill: parent
            radius: 2
            blur: 18
            offset: Qt.vector2d(0, 6)
            color: Qt.rgba(0, 0, 0, 0.4)
        }
        Rectangle {
            anchors.fill: parent
            color: "#fbf6ea"
        }
        Image {
            x: -18
            y: -14
            width: 86
            height: width * 0.19
            rotation: -24
            source: Lis.asset("tape.png")
            smooth: true
        }
        StyledText {
            id: captionText
            anchors.centerIn: parent
            color: "#2e2a26"
            font.pixelSize: 30
        }
    }

    // the title card, on the journal's page
    Item {
        anchors.fill: parent
        opacity: root.titleShown
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutSine } }

        Image {
            anchors.fill: parent
            source: Lis.asset("parchment.jpg")
            fillMode: Image.PreserveAspectCrop
        }
        Column {
            anchors.centerIn: parent
            spacing: 6

            LisButterfly {
                anchors.horizontalCenter: parent.horizontalCenter
                implicitWidth: 120
                flapping: root.titleShown > 0
                beat: 1200
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.titleLine
                color: "#2e2a26"
                font.pixelSize: 120
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.titleSmall
                color: "#2a74bd"
                font.pixelSize: 44
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: 18
                text: root.titleDate
                color: "#8a5a3c"
                font.pixelSize: 34
            }
        }
    }

    // the clap the film is cut by
    Rectangle {
        anchors.fill: parent
        color: "#ff00ff"
        visible: root.clap > 0
    }
}
