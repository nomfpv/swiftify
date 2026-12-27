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

#include "edits/EditFinder.h"

#include "app/Paths.h"
#include "app/Settings.h"
#include "edits/EditAligner.h"
#include "playback/PlaybackController.h"
#include "library/SongListModel.h"

#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QFutureWatcher>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLoggingCategory>
#include <QProcess>
#include <QQmlEngine>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUrlQuery>
#include <QtConcurrent>

#include <QThreadPool>
#include <QTimer>

#include <algorithm>
#include <cmath>
#include <memory>
#include <optional>

#ifdef Q_OS_WIN
#include <qt_windows.h>
#endif

Q_LOGGING_CATEGORY(lcEdits, "swiftify.edits")

namespace swiftify {

namespace {

EditFinder *s_instance = nullptr;

// how many are tried at once, and in all, going down the list until this
// many are worth showing
constexpr int kTriedAtOnce = 4;
constexpr int kMostTried = 12;
constexpr qsizetype kEnough = 3;
// 720p: behind the player it looks the same, and it is a third of the
// download and the decoding. the picture and the sound come apart: the
// picture is all that is shown, the sound only matched by
const QString kVideoFormat = QStringLiteral("bv*[height<=720][vcodec^=avc1]+ba[ext=m4a]/bv*[height<=720]+ba/b[height<=720]/b");
const QString kPictureFormat = QStringLiteral("bv*[height<=720][vcodec^=avc1]/bv*[height<=720]/b[height<=720]/b");
// what was found for a song is remembered this long, then looked for
// again; a song with none, only a day
constexpr qint64 kMemoryMs = 7LL * 24 * 60 * 60 * 1000;
constexpr qint64 kNothingMemoryMs = 24LL * 60 * 60 * 1000;
// what the memory file holds changes with how edits are judged
constexpr int kMemoryVersion = 2;
// and for this many songs, the latest
constexpr int kMemorySongs = 500;
// a match weaker than this is another song, or cut about past following
constexpr double kLeastCorrelation = 0.45;
// a slowed or sped up edit whose speed bears its title out is trusted on
// less: reverb blurs the strikes the match goes by
constexpr double kLeastAgreeingCorrelation = 0.25;
// fewer cuts than this and it is a picture with the song under it, an
// audio edit, not one to watch
constexpr int kLeastCuts = 3;

const QStringList kNotEdits = {
    QStringLiteral("official"), QStringLiteral("lyric"), QStringLiteral("karaoke"), QStringLiteral("cover"),
    QStringLiteral("reaction"), QStringLiteral("react "), QStringLiteral("tutorial"), QStringLiteral("instrumental"),
    QStringLiteral("hour"), QStringLiteral("full album"), QStringLiteral("interview"), QStringLiteral("8d"),
    QStringLiteral("piano"), QStringLiteral("guitar"), QStringLiteral("drum"), QStringLiteral("audio"),
    QStringLiteral("visualizer"),
};
const QStringList kEditWords = {
    QStringLiteral("edit"), QStringLiteral("amv"),
};
// what an upload of the song sped up or slowed under a still is mostly
// called: tried last, as the picture check would turn it away anyway
const QStringList kSoundWords = {
    QStringLiteral("slowed"), QStringLiteral("reverb"), QStringLiteral("sped up"), QStringLiteral("speed up"),
    QStringLiteral("nightcore"), QStringLiteral("tiktok version"), QStringLiteral("(edited)"), QStringLiteral("/edited"),
};

// the heavy work, two threads at most and at low priority, so the player
// and its animations never wait on it
QThreadPool &workers()
{
    static QThreadPool *pool = [] {
        auto *created = new QThreadPool;
        created->setMaxThreadCount(2);
        created->setThreadPriority(QThread::LowPriority);
        return created;
    }();
    return *pool;
}

// a video gone, without the main thread waiting on its disk
void removeInBackground(const QString &path)
{
    (void)QtConcurrent::run(&workers(), [path] { QFile::remove(path); });
}

// yt-dlp and ffmpeg too run below everything else
void runBelowNormal(QProcess *process)
{
#ifdef Q_OS_WIN
    process->setCreateProcessArgumentsModifier([](QProcess::CreateProcessArguments *arguments) {
        arguments->flags |= BELOW_NORMAL_PRIORITY_CLASS;
    });
#else
    Q_UNUSED(process)
#endif
}

struct Candidate {
    QString id;
    QString url;
    QString title;
    QString channel;
    qint64 views = 0;
    double seconds = 0;
    double score = 0;
};

struct Found {
    Candidate candidate;
    QString path;
    edits::Alignment alignment;
    double rank = 0;
};

// only folders this made, named for a song's hash, are ever deleted, so a
// folder setting pointed at a whole drive loses nothing else
bool isOwnFolder(const QFileInfo &entry)
{
    static const QRegularExpression kKey(QStringLiteral("^[0-9a-f]{12}(-[0-9a-f]+)?$"));
    return entry.isDir() && kKey.match(entry.fileName()).hasMatch();
}

void removeOwnFolders(const QString &root, const std::function<bool(const QString &)> &keep = {})
{
    for (const QFileInfo &entry : QDir(root).entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        if (isOwnFolder(entry) && !(keep && keep(entry.fileName()))) {
            QDir(entry.absoluteFilePath()).removeRecursively();
        }
    }
}

QString firstArtist(const Song &song)
{
    return song.artists.section(QLatin1Char(','), 0, 0).trimmed();
}

QList<Candidate> candidatesIn(const QByteArray &json)
{
    QList<Candidate> result;
    const QJsonArray entries = QJsonDocument::fromJson(json).object().value(QStringLiteral("entries")).toArray();
    for (const QJsonValue &value : entries) {
        const QJsonObject entry = value.toObject();
        Candidate candidate;
        candidate.id = entry.value(QStringLiteral("id")).toString();
        candidate.url = entry.value(QStringLiteral("url")).toString();
        candidate.title = entry.value(QStringLiteral("title")).toString();
        candidate.channel = entry.value(QStringLiteral("channel")).toString();
        candidate.views = qint64(entry.value(QStringLiteral("view_count")).toDouble());
        candidate.seconds = entry.value(QStringLiteral("duration")).toDouble();
        if (!candidate.id.isEmpty() && !candidate.url.isEmpty()) {
            result.append(candidate);
        }
    }
    return result;
}

// fan edits only, the likeliest first: popular, and called an edit. whether
// the picture moves, and the match against the song, decide the rest, so
// nothing here favours a genre
QList<Candidate> rankedEdits(QList<Candidate> candidates, const Song &song)
{
    QStringList artists;
    for (const QString &artist : song.artists.split(QLatin1Char(','))) {
        artists.append(artist.trimmed().toLower());
    }
    QList<Candidate> kept;
    for (Candidate &candidate : candidates) {
        const QString title = candidate.title.toLower();
        const QString channel = candidate.channel.toLower();
        if (candidate.seconds < 6 || candidate.seconds > 150) {
            continue;
        }
        if (channel.endsWith(QLatin1StringView(" - topic")) || channel.contains(QLatin1StringView("vevo"))
            || artists.contains(channel)) {
            continue;
        }
        if (std::any_of(kNotEdits.begin(), kNotEdits.end(), [&](const QString &word) { return title.contains(word); })) {
            continue;
        }
        candidate.score = std::log10(double(candidate.views) + 10);
        if (std::any_of(kEditWords.begin(), kEditWords.end(), [&](const QString &word) { return title.contains(word); })) {
            candidate.score += 1;
        }
        if (std::any_of(kSoundWords.begin(), kSoundWords.end(), [&](const QString &word) { return title.contains(word); })) {
            candidate.score -= 3;
        }
        kept.append(candidate);
    }
    std::stable_sort(kept.begin(), kept.end(), [](const Candidate &a, const Candidate &b) { return a.score > b.score; });
    return kept;
}

// the song as it was released: its length to the second, from the artist's
// topic channel if there is one
std::optional<Candidate> referenceIn(const QList<Candidate> &candidates, const Song &song)
{
    const double seconds = song.durationMs / 1000.0;
    std::optional<Candidate> best;
    double bestCost = 1e9;
    for (const Candidate &candidate : candidates) {
        const double off = std::abs(candidate.seconds - seconds);
        if (off > 6) {
            continue;
        }
        const double cost = off - (candidate.channel.endsWith(QLatin1StringView(" - Topic")) ? 5 : 0);
        if (cost < bestCost) {
            bestCost = cost;
            best = candidate;
        }
    }
    return best;
}

} // namespace

// one song's search, downloads and matching. it goes when it is deleted:
// its processes and downloads are stopped with it
class EditJob : public QObject {
public:
    // the videos go in `folder`, on the big slow disk; everything else,
    // the sound to match by and the pieces of a download, in `work`
    EditJob(EditFinder *finder, const Song &song, const QString &folder, const QString &work)
        : QObject(finder)
        , m_finder(finder)
        , m_song(song)
        , m_folder(folder)
        , m_work(work)
    {
    }

    ~EditJob() override
    {
        // killed, not waited for: waiting would hold up the whole app
        for (QProcess *process : findChildren<QProcess *>()) {
            process->disconnect();
            process->kill();
        }
    }

    std::function<void()> onChanged;

    bool started() const { return m_started; }
    QString folder() const { return m_folder; }
    QString work() const { return m_work; }
    bool busy() const { return m_started && !m_done; }
    const QList<Found> &found() const { return m_found; }
    QString message() const { return m_message; }

    void start()
    {
        if (m_started) {
            return;
        }
        m_started = true;
        QDir().mkpath(m_work);
        m_message = QStringLiteral("Looking for edits…");
        changed();
        // found before: only the videos are fetched again, already matched
        if (const std::optional<QJsonArray> known = m_finder->remembered(key())) {
            m_fromMemory = true;
            m_searched = true;
            m_referenceSearched = true;
            for (const QJsonValue &value : *known) {
                const QJsonObject entry = value.toObject();
                Candidate candidate;
                candidate.id = entry.value(QStringLiteral("id")).toString();
                candidate.url = entry.value(QStringLiteral("url")).toString();
                candidate.title = entry.value(QStringLiteral("title")).toString();
                candidate.channel = entry.value(QStringLiteral("channel")).toString();
                candidate.views = qint64(entry.value(QStringLiteral("views")).toDouble());
                candidate.seconds = entry.value(QStringLiteral("seconds")).toDouble();
                candidate.score = entry.value(QStringLiteral("score")).toDouble();
                const edits::Alignment alignment {entry.value(QStringLiteral("correlation")).toDouble(),
                                                  entry.value(QStringLiteral("speed")).toDouble(1),
                                                  entry.value(QStringLiteral("offset")).toDouble(), true};
                const QString video = m_folder + QLatin1Char('/') + candidate.id + QStringLiteral(".mp4");
                resolve(candidate.url, kPictureFormat, [this, candidate, alignment, video](const QStringList &urls) {
                    if (urls.isEmpty()) {
                        return;
                    }
                    fetch(urls.first(), video, [this, candidate, alignment, video](bool ok) {
                        if (ok) {
                            add({candidate, video, alignment, candidate.score + 4 * alignment.correlation});
                        }
                    });
                });
            }
            settle();
            return;
        }
        const QString query = firstArtist(m_song) + QLatin1Char(' ') + m_song.name;
        // the searches need no cookies, and are quicker without
        run({QStringLiteral("--flat-playlist"), QStringLiteral("-J"), QStringLiteral("ytsearch6:") + query},
            [this](bool ok, const QByteArray &out) { referenceSearched(ok, out); });
        run({QStringLiteral("--flat-playlist"), QStringLiteral("-J"), QStringLiteral("ytsearch25:") + query + QStringLiteral(" edit")},
            [this](bool ok, const QByteArray &out) { editsSearched(ok, out); });
    }

private:
    void changed()
    {
        if (onChanged) {
            onChanged();
        }
    }

    void run(const QStringList &arguments, const std::function<void(bool, const QByteArray &)> &done)
    {
        ++m_pending;
        auto *process = new QProcess(this);
        process->setProgram(m_finder->ytDlp());
        process->setArguments(QStringList {QStringLiteral("--no-warnings"), QStringLiteral("--no-progress")} + arguments);
        process->setWorkingDirectory(m_work);
        runBelowNormal(process);
        connect(process, &QProcess::finished, this, [this, process, done](int code, QProcess::ExitStatus status) {
            const QByteArray out = process->readAllStandardOutput();
            const QByteArray err = process->readAllStandardError();
            process->deleteLater();
            const bool ok = status == QProcess::NormalExit && code == 0;
            if (!ok) {
                qCWarning(lcEdits).noquote() << "yt-dlp failed:" << QString::fromUtf8(err).trimmed().left(400);
                if (err.contains("confirm you")) {
                    m_finder->cookiesRejected();
                }
            }
            done(ok, out);
            --m_pending;
            settle();
        });
        connect(process, &QProcess::errorOccurred, this, [process](QProcess::ProcessError error) {
            if (error == QProcess::FailedToStart) {
                qCWarning(lcEdits) << "yt-dlp would not start";
                emit process->finished(-1, QProcess::CrashExit);
            }
        });
        process->start();
    }

    // where a video's streams are, and nothing more: yt-dlp would download
    // them too, but waits seconds first that youtube does not ask for. it
    // takes the browser's youtube cookies, from its own copy: it writes
    // them back. the one client that answers signed in is asked first
    void resolve(const QString &url, const QString &format, const std::function<void(const QStringList &)> &done,
                 bool anyClient = false)
    {
        ++m_pending;
        m_finder->withCookies(this, [=, this](const QString &cookies) {
            QStringList arguments {QStringLiteral("-f"), format, QStringLiteral("-g")};
            if (!anyClient) {
                arguments << QStringLiteral("--extractor-args") << QStringLiteral("youtube:player_client=tv_samsung");
            }
            const QString copy = m_work + QStringLiteral("/%1.cookies").arg(++m_copies);
            if (!cookies.isEmpty()) {
                QFile::copy(cookies, copy);
                arguments << QStringLiteral("--cookies") << copy;
            }
            run(arguments + QStringList {url}, [=, this](bool ok, const QByteArray &out) {
                QFile::remove(copy);
                const QStringList urls = ok ? QString::fromUtf8(out).split(QLatin1Char('\n'), Qt::SkipEmptyParts) : QStringList {};
                qCDebug(lcEdits).noquote() << "resolved" << url << "to" << urls.size() << "streams";
                if (urls.isEmpty() && !anyClient) {
                    resolve(url, format, done, true);
                } else {
                    done(urls);
                }
                --m_pending;
                settle();
            });
        });
    }

    // straight from youtube, asked for as a range: the whole stream in a
    // fraction of a second, where a plain request is held back. by curl,
    // which like yt-dlp goes over ipv6 when it can: the address is part of
    // the stream's link, and qt's own requests can leave by ipv4 and be
    // turned away
    // a video with an advert opens its streams only a few seconds after
    // they are handed out, and refuses them until then: asked again each
    // second, it arrives the moment it may
    void fetch(const QString &url, const QString &path, const std::function<void(bool)> &done, int attempt = 0)
    {
        ++m_pending;
        // youtube slows any one request past a few megabytes, so a big
        // stream comes as pieces asked for all at once, then joined
        constexpr qint64 kPiece = 4 * 1024 * 1024;
        const qint64 length = QUrlQuery(QUrl(url)).queryItemValue(QStringLiteral("clen")).toLongLong();
        QStringList arguments {QStringLiteral("-s"), QStringLiteral("-f"), QStringLiteral("-L"), QStringLiteral("--create-dirs"),
                               QStringLiteral("--parallel"), QStringLiteral("--parallel-max"), QStringLiteral("8")};
        QStringList pieces;
        if (length <= 0) {
            arguments << QStringLiteral("-r") << QStringLiteral("0-") << QStringLiteral("-o") << path << url;
        } else {
            for (qint64 from = 0; from < length; from += kPiece) {
                const QString piece = m_work + QLatin1Char('/') + QFileInfo(path).fileName() + QStringLiteral(".part%1").arg(pieces.size());
                pieces.append(piece);
                arguments << QStringLiteral("-o") << piece
                          << url + QStringLiteral("&range=%1-%2").arg(from).arg(std::min(from + kPiece, length) - 1);
            }
        }
        auto *process = new QProcess(this);
        process->setProgram(m_finder->curl());
        process->setArguments(arguments);
        connect(process, &QProcess::finished, this, [=, this](int code, QProcess::ExitStatus status) {
            process->deleteLater();
            const bool fetched = status == QProcess::NormalExit && code == 0;
            // the pieces joined into place away from the main thread: the
            // place may be a disk that has to spin up first
            auto *watcher = new QFutureWatcher<bool>(this);
            connect(watcher, &QFutureWatcher<bool>::finished, this, [=, this] {
                watcher->deleteLater();
                fetchDone(url, path, done, attempt, code, fetched && watcher->result());
            });
            watcher->setFuture(QtConcurrent::run(&workers(), [=] {
                bool joined = true;
                if (!pieces.isEmpty()) {
                    QDir().mkpath(QFileInfo(path).absolutePath());
                    QFile whole(path);
                    joined = fetched && whole.open(QIODevice::WriteOnly);
                    for (const QString &piece : pieces) {
                        QFile part(piece);
                        joined = joined && part.open(QIODevice::ReadOnly) && whole.write(part.readAll()) > 0;
                        part.close();
                        QFile::remove(piece);
                    }
                    joined = joined && whole.size() == length;
                }
                return joined && QFileInfo(path).size() > 0;
            }));
        });
        connect(process, &QProcess::errorOccurred, this, [process](QProcess::ProcessError error) {
            if (error == QProcess::FailedToStart) {
                emit process->finished(-1, QProcess::CrashExit);
            }
        });
        process->start();
    }

    void fetchDone(const QString &url, const QString &path, const std::function<void(bool)> &done, int attempt,
                   int code, bool ok)
    {
        constexpr int kRefused = 22;
        if (!ok && code == kRefused && attempt < 8) {
            // still pending until the next try has begun
            QTimer::singleShot(1000, this, [=, this] {
                fetch(url, path, done, attempt + 1);
                --m_pending;
            });
            return;
        }
        if (!ok) {
            qCWarning(lcEdits).noquote() << "download failed: curl" << code << QFileInfo(path).fileName()
                                         << QUrlQuery(QUrl(url)).queryItemValue(QStringLiteral("mime"), QUrl::FullyDecoded);
        } else {
            qCDebug(lcEdits).noquote() << "fetched" << QFileInfo(path).fileName() << "after" << attempt << "refusals";
        }
        done(ok);
        --m_pending;
        settle();
    }

    // the audio, decoded and reduced to its strikes, off the main thread
    void analyse(const QString &path, const std::function<void(const QList<float> &)> &done)
    {
        ++m_pending;
        auto *process = new QProcess(this);
        process->setProgram(m_finder->ffmpeg());
        process->setArguments({QStringLiteral("-v"), QStringLiteral("error"), QStringLiteral("-i"), path,
                               QStringLiteral("-vn"), QStringLiteral("-ac"), QStringLiteral("1"),
                               QStringLiteral("-ar"), QString::number(edits::kSampleRate),
                               QStringLiteral("-f"), QStringLiteral("s16le"), QStringLiteral("pipe:1")});
        runBelowNormal(process);
        connect(process, &QProcess::finished, this, [this, process, done](int, QProcess::ExitStatus) {
            const QByteArray pcm = process->readAllStandardOutput();
            process->deleteLater();
            qCDebug(lcEdits).noquote() << "decoded" << pcm.size() / 2 / edits::kSampleRate << "s of sound";
            auto *watcher = new QFutureWatcher<QList<float>>(this);
            connect(watcher, &QFutureWatcher<QList<float>>::finished, this, [this, watcher, done] {
                watcher->deleteLater();
                done(watcher->result());
                --m_pending;
                settle();
            });
            watcher->setFuture(QtConcurrent::run(&workers(), edits::onsetCurve, pcm));
        });
        connect(process, &QProcess::errorOccurred, this, [process](QProcess::ProcessError error) {
            if (error == QProcess::FailedToStart) {
                emit process->finished(-1, QProcess::CrashExit);
            }
        });
        process->start();
    }

    // the cuts in the picture, seen small: a still under the song has none
    void countCuts(const QString &path, const std::function<void(int)> &done)
    {
        ++m_pending;
        auto *process = new QProcess(this);
        process->setProgram(m_finder->ffmpeg());
        process->setArguments({QStringLiteral("-v"), QStringLiteral("error"), QStringLiteral("-hwaccel"), QStringLiteral("auto"),
                               QStringLiteral("-t"), QStringLiteral("40"), QStringLiteral("-i"), path, QStringLiteral("-an"),
                               QStringLiteral("-threads"), QStringLiteral("2"),
                               QStringLiteral("-vf"), QStringLiteral("scale=96:-2,select='gt(scene,0.25)',metadata=print:file=-"),
                               QStringLiteral("-f"), QStringLiteral("null"), QStringLiteral("-")});
        runBelowNormal(process);
        connect(process, &QProcess::finished, this, [this, process, done](int, QProcess::ExitStatus) {
            const int cuts = int(process->readAllStandardOutput().count("scene_score"));
            process->deleteLater();
            qCDebug(lcEdits).noquote() << "counted" << cuts << "cuts";
            done(cuts);
            --m_pending;
            settle();
        });
        connect(process, &QProcess::errorOccurred, this, [process](QProcess::ProcessError error) {
            if (error == QProcess::FailedToStart) {
                emit process->finished(-1, QProcess::CrashExit);
            }
        });
        process->start();
    }

    void referenceSearched(bool ok, const QByteArray &out)
    {
        m_referenceSearched = true;
        const std::optional<Candidate> reference = ok ? referenceIn(candidatesIn(out), m_song) : std::nullopt;
        if (!reference) {
            qCInfo(lcEdits).noquote() << "no release of" << m_song.name << "to match edits against";
            referenceFailed();
            return;
        }
        const QString path = m_work + QStringLiteral("/reference.m4a");
        resolve(reference->url, QStringLiteral("ba[ext=m4a]/ba"), [this, path](const QStringList &urls) {
            if (urls.isEmpty()) {
                referenceFailed();
                return;
            }
            fetch(urls.first(), path, [this, path](bool fetched) {
                if (!fetched) {
                    referenceFailed();
                    return;
                }
                analyse(path, [this, path](const QList<float> &curve) {
                    QFile::remove(path);
                    if (curve.isEmpty()) {
                        referenceFailed();
                        return;
                    }
                    m_reference = curve;
                    qCDebug(lcEdits).noquote() << "the release is ready to match against";
                    for (const auto &[found, edit] : std::exchange(m_waiting, {})) {
                        match(found, edit);
                    }
                });
            });
        });
    }

    void referenceFailed()
    {
        m_referenceFailed = true;
        for (const auto &[found, edit] : std::exchange(m_waiting, {})) {
            removeInBackground(found.path);
            candidateDone();
        }
    }

    void editsSearched(bool ok, const QByteArray &out)
    {
        m_ranked = ok ? rankedEdits(candidatesIn(out), m_song) : QList<Candidate> {};
        qCInfo(lcEdits).noquote() << m_ranked.size() << "edits of" << m_song.name << "found";
        m_searched = true;
        tryMore();
    }

    // down the list, a few at once, until there are enough worth showing
    void tryMore()
    {
        while (!m_referenceFailed && m_trying < kTriedAtOnce && m_next < std::min<qsizetype>(m_ranked.size(), kMostTried)
               && m_found.size() < kEnough) {
            ++m_trying;
            tryCandidate(m_ranked.at(m_next++));
        }
    }

    void candidateDone()
    {
        --m_trying;
        tryMore();
    }

    void tryCandidate(const Candidate &candidate)
    {
        resolve(candidate.url, kVideoFormat, [this, candidate](const QStringList &urls) {
            if (urls.isEmpty()) {
                candidateDone();
                return;
            }
            // the picture alone to show, and the sound to match it by
            const QString video = m_folder + QLatin1Char('/') + candidate.id + QStringLiteral(".mp4");
            const QString sound = urls.size() > 1 ? m_work + QLatin1Char('/') + candidate.id + QStringLiteral(".m4a") : video;
            struct Looked {
                int fetches = 0;
                bool fetchedAll = true;
                std::optional<int> cuts;
                std::optional<QList<float>> curve;
            };
            auto looked = std::make_shared<Looked>();
            const auto judged = [this, candidate, video, sound, looked] {
                if (!looked->cuts || !looked->curve) {
                    return;
                }
                if (sound != video) {
                    QFile::remove(sound);
                }
                Found found {candidate, video, {}, 0};
                if (*looked->cuts < kLeastCuts) {
                    qCInfo(lcEdits).noquote() << candidate.title << "is an audio edit:" << *looked->cuts << "cuts";
                    removeInBackground(video);
                    candidateDone();
                } else if (m_referenceFailed) {
                    removeInBackground(video);
                    candidateDone();
                } else if (m_reference.isEmpty()) {
                    m_waiting.append({found, *looked->curve});
                } else {
                    match(found, *looked->curve);
                }
            };
            const auto fetched = [this, video, sound, looked, judged](bool ok) {
                looked->fetchedAll = looked->fetchedAll && ok;
                if (--looked->fetches > 0) {
                    return;
                }
                if (!looked->fetchedAll) {
                    removeInBackground(video);
                    QFile::remove(sound);
                    candidateDone();
                    return;
                }
                countCuts(video, [looked, judged](int cuts) {
                    looked->cuts = cuts;
                    judged();
                });
                analyse(sound, [looked, judged](const QList<float> &curve) {
                    looked->curve = curve;
                    judged();
                });
            };
            looked->fetches = sound != video ? 2 : 1;
            fetch(urls.at(0), video, fetched);
            if (sound != video) {
                fetch(urls.at(1), sound, fetched);
            }
        });
    }

    void match(Found found, const QList<float> &edit)
    {
        ++m_pending;
        auto *watcher = new QFutureWatcher<edits::Alignment>(this);
        connect(watcher, &QFutureWatcher<edits::Alignment>::finished, this, [this, watcher, found]() mutable {
            watcher->deleteLater();
            found.alignment = watcher->result();
            qCInfo(lcEdits).noquote() << found.candidate.title << "matches" << found.alignment.correlation
                                      << "at" << found.alignment.speed << "x from" << found.alignment.offsetSeconds << "s";
            const QString title = found.candidate.title.toLower();
            const bool slowed = title.contains(QLatin1StringView("slowed"));
            const bool fast = title.contains(QLatin1StringView("sped up")) || title.contains(QLatin1StringView("speed up"))
                              || title.contains(QLatin1StringView("nightcore"));
            const bool agrees = (slowed && found.alignment.speed < 0.97) || (fast && found.alignment.speed > 1.03);
            if (!found.alignment.linear) {
                qCInfo(lcEdits).noquote() << found.candidate.title << "cuts the song about; it cannot be held to it";
                removeInBackground(found.path);
            } else if (found.alignment.correlation >= (agrees ? kLeastAgreeingCorrelation : kLeastCorrelation)) {
                found.rank = found.candidate.score + 4 * found.alignment.correlation;
                add(found);
            } else {
                removeInBackground(found.path);
            }
            --m_pending;
            candidateDone();
            settle();
        });
        watcher->setFuture(QtConcurrent::run(&workers(), edits::align, m_reference, edit));
    }

    QString key() const { return QFileInfo(m_folder).fileName().left(12); }

    void add(const Found &found)
    {
        const auto at = std::find_if(m_found.begin(), m_found.end(),
                                     [&](const Found &other) { return other.rank < found.rank; });
        m_found.insert(at, found);
    }

    void settle()
    {
        const bool wasDone = m_done;
        m_done = m_searched && m_referenceSearched && m_pending == 0 && m_trying == 0;
        // only a search that ran its course is remembered
        if (m_done && !wasDone && !m_fromMemory && !m_referenceFailed) {
            QJsonArray found;
            for (const Found &each : std::as_const(m_found)) {
                found.append(QJsonObject {
                    {QStringLiteral("id"), each.candidate.id},
                    {QStringLiteral("url"), each.candidate.url},
                    {QStringLiteral("title"), each.candidate.title},
                    {QStringLiteral("channel"), each.candidate.channel},
                    {QStringLiteral("views"), double(each.candidate.views)},
                    {QStringLiteral("seconds"), each.candidate.seconds},
                    {QStringLiteral("score"), each.candidate.score},
                    {QStringLiteral("correlation"), each.alignment.correlation},
                    {QStringLiteral("speed"), each.alignment.speed},
                    {QStringLiteral("offset"), each.alignment.offsetSeconds},
                });
            }
            m_finder->remember(key(), found);
        }
        if (m_found.isEmpty()) {
            m_message = m_done ? QStringLiteral("No edits found") : QStringLiteral("Looking for edits…");
        } else {
            m_message = m_found.size() == 1 ? QStringLiteral("1 edit") : QStringLiteral("%1 edits").arg(m_found.size());
        }
        changed();
    }

    EditFinder *m_finder;
    Song m_song;
    QString m_folder;
    QString m_work;
    bool m_started = false;
    bool m_fromMemory = false;
    bool m_searched = false;
    bool m_referenceSearched = false;
    bool m_done = false;
    bool m_referenceFailed = false;
    int m_pending = 0;
    int m_trying = 0;
    int m_copies = 0;
    qsizetype m_next = 0;
    QList<Candidate> m_ranked;
    QList<float> m_reference;
    QList<std::pair<Found, QList<float>>> m_waiting;
    QList<Found> m_found;
    QString m_message;
};

EditFinder::EditFinder(PlaybackController *player, Settings *settings, QObject *parent)
    : QObject(parent)
    , m_player(player)
    , m_settings(settings)
{
    if (!s_instance) {
        s_instance = this;
    }
    m_ytDlp = QStandardPaths::findExecutable(QStringLiteral("yt-dlp"));
    m_ffmpeg = QStandardPaths::findExecutable(QStringLiteral("ffmpeg"));
    m_root = QDir::cleanPath(settings->songEditsDirectory());
    // all but the videos stays with the app, on its own (fast) disk
    m_home = paths::cacheDirectory() + QStringLiteral("/edits");
    m_cookies = m_home + QStringLiteral("/cookies.txt");
    // windows' own, which every windows since 10 has
    m_curl = QFileInfo::exists(QStringLiteral("C:/Windows/System32/curl.exe")) ? QStringLiteral("C:/Windows/System32/curl.exe")
                                                                              : QStandardPaths::findExecutable(QStringLiteral("curl"));
    connect(player, &PlaybackController::currentSongChanged, this, &EditFinder::followPlayer);
    connect(player, &PlaybackController::queueChanged, this, &EditFinder::followPlayer);
    connect(settings, &Settings::songEditsEnabledChanged, this, [this] {
        if (!m_settings->songEditsEnabled()) {
            // the borrowed login goes with them
            QFile::remove(m_cookies);
            m_cookiesReady = false;
        } else if (m_prepared) {
            exportCookies();
        }
        emit availableChanged();
        followPlayer();
    });
    if (m_ytDlp.isEmpty() || m_ffmpeg.isEmpty()) {
        qCWarning(lcEdits) << "edits need yt-dlp and ffmpeg on the PATH";
    }
    followPlayer();
}

// the folder may be on a disk that has spun down, so it is first touched
// only once edits are on, and away from the main thread: what an earlier
// run left goes, and what was found before is read back
void EditFinder::prepare()
{
    if (m_prepared || m_preparing) {
        return;
    }
    m_preparing = true;
    struct Prepared {
        QJsonObject memory;
        bool freshCookies = false;
    };
    auto *watcher = new QFutureWatcher<Prepared>(this);
    connect(watcher, &QFutureWatcher<Prepared>::finished, this, [this, watcher] {
        watcher->deleteLater();
        const Prepared prepared = watcher->result();
        m_memory = prepared.memory;
        // last run's cookies serve at once while they are read afresh
        m_cookiesReady = m_cookiesReady || prepared.freshCookies;
        m_preparing = false;
        m_prepared = true;
        exportCookies();
        followPlayer();
    });
    watcher->setFuture(QtConcurrent::run(&workers(), [root = m_root, home = m_home, cookies = m_cookies] {
        Prepared prepared;
        removeOwnFolders(root);
        removeOwnFolders(home);
        // where earlier builds kept these, beside the videos
        for (const QString &old : {QStringLiteral("/cookies.txt"), QStringLiteral("/cookies.txt.new"), QStringLiteral("/index.json")}) {
            QFile::remove(root + old);
        }
        QFile index(home + QStringLiteral("/index.json"));
        if (index.open(QIODevice::ReadOnly)) {
            const QJsonObject stored = QJsonDocument::fromJson(index.readAll()).object();
            if (stored.value(QStringLiteral("version")).toInt() == kMemoryVersion) {
                prepared.memory = stored.value(QStringLiteral("songs")).toObject();
            }
        }
        const QFileInfo cookieFile(cookies);
        prepared.freshCookies = cookieFile.exists()
                                && cookieFile.lastModified().secsTo(QDateTime::currentDateTime()) < 24 * 60 * 60;
        return prepared;
    }));
}

// deleted in the background: the main thread never waits on the disk
void EditFinder::discard(const QString &folder)
{
    (void)QtConcurrent::run(&workers(), [folder] { QDir(folder).removeRecursively(); });
}

EditFinder::~EditFinder()
{
    qDeleteAll(m_jobs);
    m_jobs.clear();
    if (m_prepared) {
        removeOwnFolders(m_root);
        removeOwnFolders(m_home);
    }
    if (s_instance == this) {
        s_instance = nullptr;
    }
}

EditFinder *EditFinder::create(QQmlEngine *, QJSEngine *)
{
    QJSEngine::setObjectOwnership(s_instance, QJSEngine::CppOwnership);
    return s_instance;
}

bool EditFinder::isAvailable() const
{
    return m_settings->songEditsEnabled() && !m_ytDlp.isEmpty() && !m_ffmpeg.isEmpty() && !m_curl.isEmpty();
}

QVariantList EditFinder::edits() const
{
    QVariantList result;
    const EditJob *job = m_jobs.value(m_currentKey);
    if (!job) {
        return result;
    }
    for (const Found &found : job->found()) {
        result.append(QVariantMap {
            {QStringLiteral("url"), QUrl::fromLocalFile(found.path)},
            {QStringLiteral("title"), found.candidate.title},
            {QStringLiteral("channel"), found.candidate.channel},
            {QStringLiteral("views"), double(found.candidate.views)},
            {QStringLiteral("speed"), found.alignment.speed},
            {QStringLiteral("offsetMs"), found.alignment.offsetSeconds * 1000},
            {QStringLiteral("correlation"), found.alignment.correlation},
            {QStringLiteral("durationMs"), found.candidate.seconds * 1000},
            {QStringLiteral("webUrl"), found.candidate.url},
        });
    }
    return result;
}

bool EditFinder::isSearching() const
{
    const EditJob *job = m_jobs.value(m_currentKey);
    return job && job->busy();
}

QString EditFinder::status() const
{
    if (!isAvailable()) {
        return m_settings->songEditsEnabled() ? QStringLiteral("Edits need yt-dlp and ffmpeg") : QString();
    }
    const EditJob *job = m_jobs.value(m_currentKey);
    return job ? job->message() : QString();
}

QString EditFinder::keyOf(const Song &song)
{
    return QString::fromLatin1(QCryptographicHash::hash(song.uri.toUtf8(), QCryptographicHash::Sha1).toHex().left(12));
}

EditJob *EditFinder::jobFor(const Song &song, bool start)
{
    const QString key = keyOf(song);
    EditJob *job = m_jobs.value(key);
    if (!job) {
        const QString name = QStringLiteral("/%1-%2").arg(key).arg(++m_folders, 0, 16);
        job = new EditJob(this, song, m_root + name, m_home + name);
        job->onChanged = [this, key] {
            if (key == m_currentKey) {
                emit editsChanged();
            }
            startNextWhenIdle();
        };
        m_jobs.insert(key, job);
    }
    if (start) {
        job->start();
    }
    return job;
}

void EditFinder::followPlayer()
{
    if (!isAvailable()) {
        // off: nothing runs, and nothing is touched
        if (!m_jobs.isEmpty() || !m_currentKey.isEmpty()) {
            for (EditJob *job : std::as_const(m_jobs)) {
                discard(job->folder());
                discard(job->work());
            }
            qDeleteAll(m_jobs);
            m_jobs.clear();
            m_currentKey.clear();
            m_nextKey.clear();
            emit editsChanged();
        }
        return;
    }
    if (!m_prepared) {
        prepare();
        return;
    }
    const Song current = m_player->currentSong();
    const QString currentKey = current.isValid() ? keyOf(current) : QString();
    const Song next = m_player->upNext()->count() > 0 ? m_player->upNext()->at(0) : Song {};
    const QString nextKey = next.isValid() ? keyOf(next) : QString();
    if (currentKey == m_currentKey && nextKey == m_nextKey) {
        return;
    }
    m_currentKey = currentKey;
    m_nextKey = nextKey;
    m_next = next;
    if (current.isValid()) {
        jobFor(current, true);
    }
    sweep();
    startNextWhenIdle();
    emit editsChanged();
}

// the next song waits for this one, so this one has the line to itself
void EditFinder::startNextWhenIdle()
{
    if (m_nextKey.isEmpty() || (isSearching() && count() == 0)) {
        return;
    }
    EditJob *job = jobFor(m_next, false);
    if (!job->started()) {
        job->start();
    }
}

// only the songs playing and next are kept
void EditFinder::sweep()
{
    for (auto it = m_jobs.begin(); it != m_jobs.end();) {
        if (it.key() != m_currentKey && it.key() != m_nextKey) {
            discard(it.value()->folder());
            discard(it.value()->work());
            delete it.value();
            it = m_jobs.erase(it);
        } else {
            ++it;
        }
    }
}

void EditFinder::refresh()
{
    if (m_currentKey.isEmpty()) {
        return;
    }
    if (EditJob *job = m_jobs.take(m_currentKey)) {
        discard(job->folder());
        discard(job->work());
        delete job;
    }
    m_currentKey.clear();
    followPlayer();
}

// firefox's own, or floorp's, whose cookies yt-dlp reads as firefox's;
// the songEditsCookies setting names any other (yt-dlp's
// --cookies-from-browser, e.g. "brave")
QString EditFinder::cookieSource() const
{
    const QString chosen = m_settings->songEditsCookies().trimmed();
    if (!chosen.isEmpty()) {
        return chosen;
    }
    const QString appData = QDir::fromNativeSeparators(qEnvironmentVariable("APPDATA"));
    for (const QString &profiles : {QStringLiteral("/Floorp/Profiles"), QStringLiteral("/Mozilla/Firefox/Profiles")}) {
        const QFileInfoList found = QDir(appData + profiles).entryInfoList({QStringLiteral("*.default-release")}, QDir::Dirs);
        for (const QFileInfo &profile : found) {
            if (QFileInfo::exists(profile.absoluteFilePath() + QStringLiteral("/cookies.sqlite"))) {
                return QStringLiteral("firefox:") + profile.absoluteFilePath();
            }
        }
    }
    return {};
}

void EditFinder::exportCookies()
{
    if (m_exportingCookies) {
        return;
    }
    const QString source = cookieSource();
    if (source.isEmpty()) {
        qCInfo(lcEdits) << "no browser to borrow youtube's cookies from; downloads may be refused";
        m_cookiesReady = true;
        return;
    }
    m_exportingCookies = true;
    QDir().mkpath(m_home);
    auto *process = new QProcess(this);
    runBelowNormal(process);
    process->setProgram(m_ytDlp);
    // read into a file of its own, and put in place whole, so a download
    // starting meanwhile never copies half of it
    const QString fresh = m_cookies + QStringLiteral(".new");
    process->setArguments({QStringLiteral("--no-warnings"), QStringLiteral("--cookies-from-browser"), source,
                           QStringLiteral("--cookies"), fresh, QStringLiteral("--flat-playlist"),
                           QStringLiteral("--skip-download"), QStringLiteral("ytsearch1:swiftify")});
    connect(process, &QProcess::finished, this, [this, process, fresh] {
        process->deleteLater();
        m_exportingCookies = false;
        m_cookiesReady = true;
        m_cookiesExportedAt = QDateTime::currentMSecsSinceEpoch();
        // only youtube's and google's are kept: yt-dlp reads them a second
        // sooner, and nothing else of the browser's sits on the disk
        QFile all(fresh);
        if (m_settings->songEditsEnabled() && all.open(QIODevice::ReadOnly)) {
            QByteArray kept;
            for (const QByteArray &line : all.readAll().split('\n')) {
                if (line.startsWith('#') || line.contains("youtube.com") || line.contains("google.com")) {
                    kept += line + '\n';
                }
            }
            all.close();
            QSaveFile cookies(m_cookies);
            if (cookies.open(QIODevice::WriteOnly)) {
                cookies.write(kept);
                cookies.commit();
            }
        }
        QFile::remove(fresh);
        if (!QFileInfo::exists(m_cookies)) {
            qCWarning(lcEdits).noquote() << "the browser's cookies could not be read:"
                                         << QString::fromUtf8(process->readAllStandardError()).trimmed().left(300);
        }
        const auto waiting = std::exchange(m_waitingForCookies, {});
        for (const auto &[context, ready] : waiting) {
            if (context) {
                ready(QFileInfo::exists(m_cookies) ? m_cookies : QString());
            }
        }
    });
    process->start();
}

void EditFinder::withCookies(QObject *context, const std::function<void(const QString &)> &ready)
{
    if (m_cookiesReady) {
        ready(QFileInfo::exists(m_cookies) ? m_cookies : QString());
        return;
    }
    m_waitingForCookies.append({context, ready});
    if (!m_exportingCookies) {
        exportCookies();
    }
}

std::optional<QJsonArray> EditFinder::remembered(const QString &key) const
{
    const QJsonObject entry = m_memory.value(key).toObject();
    const QJsonArray edits = entry.value(QStringLiteral("edits")).toArray();
    const qint64 age = QDateTime::currentMSecsSinceEpoch() - qint64(entry.value(QStringLiteral("at")).toDouble());
    if (entry.isEmpty() || age > (edits.isEmpty() ? kNothingMemoryMs : kMemoryMs)) {
        return std::nullopt;
    }
    return edits;
}

void EditFinder::remember(const QString &key, const QJsonArray &edits)
{
    m_memory.insert(key, QJsonObject {{QStringLiteral("at"), double(QDateTime::currentMSecsSinceEpoch())},
                                      {QStringLiteral("edits"), edits}});
    // the oldest go first
    while (m_memory.size() > kMemorySongs) {
        auto oldest = m_memory.begin();
        for (auto it = m_memory.begin(); it != m_memory.end(); ++it) {
            if (it.value().toObject().value(QStringLiteral("at")).toDouble()
                < oldest.value().toObject().value(QStringLiteral("at")).toDouble()) {
                oldest = it;
            }
        }
        m_memory.erase(oldest);
    }
    const QByteArray json = QJsonDocument(QJsonObject {{QStringLiteral("version"), kMemoryVersion},
                                                       {QStringLiteral("songs"), m_memory}})
                                .toJson(QJsonDocument::Compact);
    (void)QtConcurrent::run(&workers(), [home = m_home, json] {
        QDir().mkpath(home);
        QSaveFile index(home + QStringLiteral("/index.json"));
        if (index.open(QIODevice::WriteOnly)) {
            index.write(json);
            index.commit();
        }
    });
}

void EditFinder::cookiesRejected()
{
    // at most once a minute
    if (m_exportingCookies || QDateTime::currentMSecsSinceEpoch() - m_cookiesExportedAt < 60'000) {
        return;
    }
    exportCookies();
}

} // namespace swiftify
