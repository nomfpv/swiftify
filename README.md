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

**[install](#install)** · **[life is strange theme](#life-is-strange-theme)** · **[autoplay](#autoplay)** · **[edits](#edits)**

[![download for windows](https://img.shields.io/badge/download_for-windows-0078d4?style=for-the-badge&logo=windows&logoColor=white&labelColor=1d1b20)](https://github.com/nomfpv/swiftify/releases/latest)

<img src="docs/fork/lis-text.webp" alt="the home page as max's journal, with a text from chloe coming in" width="820">

</div>

> [!NOTE]
> an unofficial fan fork. for the player itself, other platforms and support see
> [swiftify-org/swiftify](https://github.com/swiftify-org/swiftify). this one sits on top of upstream and gets
> rebased onto its releases.

## what's different

| | what it does | where |
|---|---|---|
| **[life is strange theme](#life-is-strange-theme)** | the whole app as max's journal | settings → appearance → colours |
| **[autoplay](#autoplay)** | keeps playing similar songs when the queue runs out | settings → playback → autoplay |
| **[edits](#edits)** | a synced fan edit behind the full-screen player, off until you switch it on | settings → playback → edits |

everything else is upstream swiftify as it is.

## install

you need **windows 10 or 11**, **spotify premium** and **your own spotify client id** (free, a few minutes).

1. download the `windows-x86_64.zip` from the [latest release](https://github.com/nomfpv/swiftify/releases/latest) and unpack it anywhere
2. run `bin\swiftify.exe`. it isn't code signed, so windows may warn first: *more info* → *run anyway*
3. follow the setup in the app. upstream's [before you start](https://github.com/swiftify-org/swiftify#before-you-start) shows where the client id comes from
4. switch the theme on in **settings → appearance → colours → life is strange**

> [!TIP]
> songs show up but won't play? spotify blocks this kind of player on many newer accounts.
> [setting up soloist](https://github.com/swiftify-org/swiftify#spotify-soloist), spotify's own client, usually fixes it;
> `soloist.exe` goes into the `bin` folder next to `swiftify.exe`.

the zip brings its own qt and runtime. to update, quit swiftify, unpack the new release and delete the old folder (keep your `soloist.exe`).

## life is strange theme

handwriting, taped polaroids, lined paper and the blue butterfly, with chalk drawings on the dark side.
switch between light and dark whenever you like.

<table>
  <tr>
    <td width="50%"><img src="docs/fork/lis-home-light.jpg" alt="home as a page of the journal"></td>
    <td width="50%"><img src="docs/fork/lis-home-dark.jpg" alt="home on the dark side"></td>
  </tr>
  <tr>
    <td align="center">home is a page of the journal</td>
    <td align="center">and its other side</td>
  </tr>
  <tr>
    <td><img src="docs/fork/lis-immersive.jpg" alt="the full-screen player over one of max's paintings"></td>
    <td><img src="docs/fork/lis-now-playing.jpg" alt="the full-screen player as the open journal"></td>
  </tr>
  <tr>
    <td align="center">full screen over a painting</td>
    <td align="center">or as the open journal</td>
  </tr>
</table>

### what happens

| | when |
|---|---|
| **episode card** | on start, the weekday picks the episode (friday is the storm) |
| **texts** from chloe, warren, kate & co. | now and then, all kept in the journal |
| **objectives** | a small real task every day: go back in a song, like one, open the full-screen player... it gets crossed off once you did it |
| **rewind** | going back in a song twists the window and spins the spiral |
| **"this action will have consequences"** | changing your library |
| **the storm** | on fridays, for songs that call it, sometimes at random |
| **snow, butterflies, the doe** | ambient, the butterfly rests on the player while paused |
| **optional photos** | 33 easter eggs, set off by song names, searches, typed words, the time... |
| **"to be continued..."** | when the queue runs out or autoplay takes over |

texts, objectives, storm, snow, stickers and easter eggs each have their own switch in the settings.

<details>
<summary><b>more pictures</b> (small spoilers)</summary>
<br>

<img src="docs/fork/lis-fullscreen.webp" alt="the full-screen player turning into the open journal" width="820">

<table>
  <tr>
    <td width="50%"><img src="docs/fork/lis-photos.jpg" alt="optional photos in the journal"></td>
    <td width="50%"><img src="docs/fork/lis-objectives.jpg" alt="objectives in the journal"></td>
  </tr>
  <tr>
    <td align="center">optional photos</td>
    <td align="center">objectives</td>
  </tr>
  <tr>
    <td><img src="docs/fork/lis-lyrics.jpg" alt="lyrics on lined paper beside the page"></td>
    <td><img src="docs/fork/lis-map.jpg" alt="an easter egg: the map of arcadia bay"></td>
  </tr>
  <tr>
    <td align="center">lyrics on lined paper</td>
    <td align="center">an easter egg</td>
  </tr>
</table>

the pictures use made-up lyrics and the theme's own art as covers.

</details>

> [!TIP]
> `SWIFTIFY_DEMO=1` runs a self-playing tour of the theme with its own settings and the game's soundtrack as the
> library (`SWIFTIFY_DEMO=score` for just the soundtrack).

## autoplay

when the queue runs out it keeps going with ~25 similar songs from spotify's autoplay / radio.
a song started from search plays on its own, then autoplay takes over.

## edits

plays a fan edit of the current song behind the full-screen player, muted and synced to the spotify position.
it is off until you switch it on in **settings → playback → edits**, then 🔥 in the player bar or `ctrl+e` shows it.

- searches youtube for edits of the song and prefetches the next one in the queue
- matches the video to the song by its beat, so tempo and offset line up
- only visual edits: ones with changed audio, or that loop or reorder the song, get skipped
- only the current and next video stay on disk, in the app's cache, wiped on start

needs [`yt-dlp`](https://github.com/yt-dlp/yt-dlp) and [`ffmpeg`](https://ffmpeg.org) on your PATH.

> [!IMPORTANT]
> youtube often refuses downloads without a login. so while edits are on, yt-dlp reads the cookies of firefox or
> floorp if you have one of them, and only the youtube and google ones are kept in swiftify's cache folder on your pc.
> they are only used for youtube, and deleted when you switch edits off.

## build it yourself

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
