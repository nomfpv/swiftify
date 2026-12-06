/*
 * Swiftify, a spotify player for desktop
 * Copyright (C) 2026  shred0s
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import QtMultimedia
import Swiftify

// the playing song's fan edits (Edits) behind the immersive player, silent
// and held to the song: each knows where in it it starts and how sped up or
// slowed it is, so it plays at that rate from that place and its cuts land
// on the beat. past what one edit covers it moves to one that covers it, or
// with none loops the one it has. the song stays spotify's, so the volume,
// the equaliser, the lyrics and the spectrum all go on as ever.
Item {
    id: root

    property bool shown: false

    readonly property var edits: Edits.edits
    property int index: -1
    readonly property var edit: index >= 0 && index < edits.length ? edits[index] : null
    /// the edit plays in time with the song, rather than looping beside it
    property bool synced: false

    // spotify tells where it is a few times a second; between, it is
    // reckoned from the clock, so the video is held to where the song is
    // now rather than where it was
    property real reportedMs: Player.livePositionMs
    property real reportedAt: Date.now()
    onReportedMsChanged: reportedAt = Date.now()
    function songNow(): real {
        return reportedMs + (Player.playing ? Date.now() - reportedAt : 0)
    }

    opacity: shown && edit !== null ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }

    // the edit, if any, that holds this moment of the song
    function covering(ms: real): int {
        for (let i = 0; i < edits.length; ++i) {
            const e = edits[i]
            if (ms >= e.offsetMs && ms < e.offsetMs + e.durationMs * e.speed - 300) {
                return i
            }
        }
        return -1
    }

    function sync() {
        if (!shown || edits.length === 0) {
            video.stop()
            return
        }
        const ms = songNow()
        let at = covering(ms)
        synced = at >= 0
        if (!synced) {
            at = index >= 0 && index < edits.length ? index : 0
        }
        if (at !== index || video.source.toString() !== edits[at].url.toString()) {
            index = at
            video.source = edits[at].url
        }
        // a small drift is eased out by running a touch fast or slow; only
        // a large one (a seek, a new edit) jumps
        let rate = synced ? 1 / edit.speed : 1
        if (synced && video.seekable) {
            const drift = video.position - (ms - edit.offsetMs) / edit.speed
            if (Math.abs(drift) > 700) {
                video.position = (ms - edit.offsetMs) / edit.speed
            } else if (Math.abs(drift) > 40) {
                rate *= 1 - Math.max(-0.06, Math.min(0.06, drift / 3000))
            }
        }
        if (Math.abs(video.playbackRate - rate) > 0.004) {
            video.playbackRate = rate
        }
        if (Player.playing || !synced) {
            video.play()
        } else {
            video.pause()
        }
    }

    onShownChanged: sync()
    onEditsChanged: sync()

    Timer {
        interval: 250
        repeat: true
        running: root.shown
        onTriggered: root.sync()
    }
    Connections {
        target: Player
        function onPlayingChanged() { root.sync() }
        function onCurrentSongChanged() { root.index = -1 }
    }

    // no audio output: the song is spotify's
    MediaPlayer {
        id: video
        videoOutput: output
        loops: MediaPlayer.Infinite
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.LoadedMedia || mediaStatus === MediaPlayer.BufferedMedia) {
                root.sync()
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    // the edit again behind itself, blurred to fill what a portrait video
    // leaves at the sides
    Item {
        anchors.fill: parent
        clip: true
        ShaderEffectSource {
            id: backdropSource
            readonly property real cover: Math.max(root.width / Math.max(1, output.contentRect.width),
                                                   root.height / Math.max(1, output.contentRect.height))
            anchors.centerIn: parent
            width: output.contentRect.width * cover
            height: output.contentRect.height * cover
            sourceItem: output
            sourceRect: output.contentRect
            // blurred anyway: drawn tiny, it costs next to nothing
            textureSize: Qt.size(96, 96 * output.contentRect.height / Math.max(1, output.contentRect.width))
            visible: false
        }
        MultiEffect {
            anchors.fill: backdropSource
            source: backdropSource
            blurEnabled: true
            blur: 1
            blurMax: 16
            brightness: -0.4
            saturation: 0.2
        }
    }

    VideoOutput {
        id: output
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectFit
    }

    // dimmed a little, so what sits over it can be read
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.45) }
            GradientStop { position: 0.3; color: Qt.rgba(0, 0, 0, 0.15) }
            GradientStop { position: 0.7; color: Qt.rgba(0, 0, 0, 0.15) }
            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.55) }
        }
    }
}
