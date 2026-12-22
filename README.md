<div align="center">

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/fork/hero-still.webp">
  <img src="docs/fork/hero.webp" alt="Swiftify, Life is Strange edition: a lighthouse at sunset, polaroids and a blue butterfly" width="100%">
</picture>

<br>

a personal fork of [swiftify-org/swiftify](https://github.com/swiftify-org/swiftify), the Qt + Rust spotify player,<br>
that turns the app into max's journal

[![fork of](https://img.shields.io/badge/fork_of-swiftify--org%2Fswiftify-6750a4?style=for-the-badge&logo=github&logoColor=white&labelColor=1d1b20)](https://github.com/swiftify-org/swiftify)
[![platform](https://img.shields.io/badge/tested_on-windows-0078d4?style=for-the-badge&logo=windows&logoColor=white&labelColor=1d1b20)](#install)
[![license](https://img.shields.io/badge/license-GPL--3.0--or--later-6750a4?style=for-the-badge&labelColor=1d1b20)](LICENSE)

**[what's new](#whats-new)** · **[life is strange theme](#life-is-strange-theme)** · **[edits](#edits)** · **[autoplay](#autoplay)** · **[install](#install)**

<img src="docs/fork/lis-journal.gif" alt="the life is strange theme: the window as max's journal" width="820">

</div>

> [!NOTE]
> this is not the official swiftify. for releases, packages, setup guides and support see
> [swiftify-org/swiftify](https://github.com/swiftify-org/swiftify). this fork sits on top of upstream and gets
> rebased onto its releases.

## what's new

| | what it does | where |
|---|---|---|
| **[life is strange theme](#life-is-strange-theme)** | the whole app as max's journal, with texts, objectives, rewind, the storm and 33 easter eggs | settings → appearance → colours |
| **[edits](#edits)** | a synced fan edit of the song playing behind the immersive player | settings → playback → edits, or `ctrl+e` |
| **[autoplay](#autoplay)** | keeps playing similar songs when the queue runs out | settings → playback → autoplay |

everything else is upstream swiftify as it is.

## life is strange theme

handwritten text, taped polaroids, lined paper, the blue butterfly and chalk drawings on the dark side.
light and dark both work.

<table>
  <tr>
    <td><img src="docs/fork/lis-painting.gif" alt="immersive player over one of max's paintings" width="400"></td>
    <td><img src="docs/fork/lis-now-playing.jpg" alt="the immersive player as the open journal" width="400"></td>
  </tr>
  <tr>
    <td align="center">immersive player over max's paintings</td>
    <td align="center">or read along in the journal</td>
  </tr>
  <tr>
    <td><img src="docs/fork/lis-chloe.gif" alt="a text from chloe" width="400"></td>
    <td><img src="docs/fork/lis-storm.gif" alt="the storm" width="400"></td>
  </tr>
  <tr>
    <td align="center">texts and the day's objective</td>
    <td align="center">october 11th. the storm is here.</td>
  </tr>
</table>

### what happens

| | when |
|---|---|
| **episode card** | on start, the weekday picks the episode (friday is the storm) |
| **texts** from chloe, warren, kate & co. | now and then, all kept in the journal's sms tab |
| **objectives** | a new sticky note every day, crossed off in the journal |
| **rewind** | going back in a song twists the window and spins the rewind spiral |
| **"this action will have consequences"** | changing your library |
| **the storm** | on fridays, for songs that call it, sometimes at random |
| **snow, butterflies, the doe** | ambient, the butterfly rests on the player while paused |
| **optional photos** | 33 easter eggs, set off by song names, searches, typed words, the time, shuffle, repeat... |
| **"to be continued..."** | when the queue runs out |

<details>
<summary><b>more screenshots</b></summary>
<br>

<table>
  <tr>
    <td><img src="docs/fork/lis-home-light.jpg" alt="home as a page of the journal" width="400"></td>
    <td><img src="docs/fork/lis-home-dark.jpg" alt="home on the dark side" width="400"></td>
  </tr>
  <tr>
    <td align="center">home</td>
    <td align="center">the other side of the journal</td>
  </tr>
  <tr>
    <td><img src="docs/fork/lis-photos.jpg" alt="optional photos in the journal" width="400"></td>
    <td><img src="docs/fork/lis-objectives.jpg" alt="objectives in the journal" width="400"></td>
  </tr>
  <tr>
    <td align="center">optional photos</td>
    <td align="center">objectives</td>
  </tr>
  <tr>
    <td><img src="docs/fork/lis-map.jpg" alt="an easter egg: the map of arcadia bay" width="400"></td>
    <td></td>
  </tr>
  <tr>
    <td align="center">an easter egg</td>
    <td></td>
  </tr>
</table>

</details>

> [!TIP]
> `SWIFTIFY_DEMO=1` runs a self-playing tour of the theme with its own settings and the game's soundtrack as the
> library (`SWIFTIFY_DEMO=score` for just the soundtrack). all clips here are from it.

## edits

plays a fan edit of the current song behind the immersive player, muted and synced to the spotify position.

- searches youtube for edits of the song and prefetches the next one in the queue
- matches the video to the song by its beat, so tempo and offset line up
- only visual edits: ones with changed audio, or that loop or reorder the song, get skipped
- a few seconds to the first edit, songs seen before come up right away
- only the current and next video stay on disk, wiped on start
- off means off: no disk access and qt multimedia isn't loaded

needs `yt-dlp`, `ffmpeg` and `curl` on your PATH and qt multimedia in your qt kit.
toggle with 🔥 in the player bar or `ctrl+e`.

## autoplay

when the queue runs out it keeps going with ~25 similar songs from spotify's autoplay / radio.
a song started from search plays on its own, then autoplay takes over.

## install

> [!IMPORTANT]
> like upstream, it needs **spotify premium** and **your own spotify client id**, see upstream's
> [before you start](https://github.com/swiftify-org/swiftify#before-you-start)

### windows

[![download for windows](https://img.shields.io/badge/download-windows_x86__64-0078d4?style=for-the-badge&logo=windows&logoColor=white&labelColor=1d1b20)](https://github.com/nomfpv/swiftify/releases/latest)

grab the `windows-x86_64.zip` from the latest release, unpack it anywhere and run `bin\swiftify.exe`.
it brings its own Qt and runtime. to update, quit swiftify, unpack the new release and delete the old folder.

for [edits](#edits) you still need `yt-dlp` and `ffmpeg` on your PATH. [soloist](https://github.com/swiftify-org/swiftify#spotify-soloist)
is built in, the `soloist` program itself comes from its own project like upstream.

### build it yourself

only tested on windows. you need what upstream's
[building from source](https://github.com/swiftify-org/swiftify#building-from-source) lists, then

```powershell
git clone -b personal https://github.com/nomfpv/swiftify
cd swiftify
.\tools\build-windows.ps1 -QtPath 'C:\Qt\6.10.3\msvc2022_64'
```

it installs to `%LOCALAPPDATA%\Programs\Swiftify` (`-InstallPrefix` for somewhere else). the build script here
also works with visual studio 2026.

## credits

- [swiftify](https://github.com/swiftify-org/swiftify) and its authors, all the actual player
- life is strange and everything from it belongs to square enix / don't nod. fan project, used with permission

GPL-3.0-or-later, same as upstream. see [LICENSE](LICENSE)
