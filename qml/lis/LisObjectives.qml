pragma ComponentBehavior: Bound
import QtQuick
import Swiftify

// what the day's objective waits for (life is strange theme): it listens to
// the player, the library and the window, and tells Lis what happened (the
// lyrics panel and the butterflies tell it themselves). it draws nothing,
// and counts under performance mode too.
Item {
    id: root

    Connections {
        target: Player
        enabled: Lis.active
        function onCurrentSongChanged() {
            if (Player.hasSong) {
                heard.restart()
            } else {
                heard.stop()
            }
        }
        function onRewound() { Lis.progress("rewind") }
        function onShuffleChanged() { if (Player.shuffle) Lis.progress("shuffle") }
        function onRepeatModeChanged() { if (Player.repeatMode !== Player.RepeatMode.Off) Lis.progress("repeat") }
    }
    // a song counts once it has played a while, not each one skipped past
    Timer {
        id: heard
        interval: 20000
        onTriggered: {
            if (!Player.playing) {
                restart()
                return
            }
            Lis.progress("song")
            if (Lis.isFromTheGame(Player.currentSong)) {
                Lis.progress("soundtrack")
            }
        }
    }
    Connections {
        target: Library
        enabled: Lis.active
        function onPhotographed(song: var) { Lis.progress("photo") }
        function onAddedToPlaylist() { Lis.progress("playlist") }
        function onSearchChanged() {
            const text = (Library.searchQuery || "").toLowerCase()
            if (text.includes("two whales") || text.includes("diner")) {
                Lis.progress("diner")
            }
        }
    }
    Connections {
        target: UiState
        enabled: Lis.active
        function onImmersiveOpenChanged() {
            if (UiState.immersiveOpen) {
                Lis.progress("immersive")
            }
        }
    }

    Component.onCompleted: {
        if (Lis.store.objectivesSince === 0) {
            Lis.store.objectivesSince = Lis.dayNumber
        }
    }
}
