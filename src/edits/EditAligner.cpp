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

#include "edits/EditAligner.h"

#include <algorithm>
#include <cmath>
#include <complex>
#include <numbers>
#include <vector>

namespace swiftify::edits {

namespace {

using Complex = std::complex<double>;

constexpr int kFrame = 1024;
constexpr int kHop = 256;
constexpr double kFramesPerSecond = double(kSampleRate) / kHop;
// an edit longer than this is matched by its start: plenty to be sure of,
// and it keeps a full length slowed edit from outgrowing the song
constexpr double kLongestMatchSeconds = 90;

// in place, radix 2; the size a power of two
void fft(std::vector<Complex> &data, bool inverse)
{
    const size_t size = data.size();
    for (size_t i = 1, j = 0; i < size; ++i) {
        size_t bit = size >> 1;
        for (; j & bit; bit >>= 1) {
            j ^= bit;
        }
        j ^= bit;
        if (i < j) {
            std::swap(data[i], data[j]);
        }
    }
    for (size_t length = 2; length <= size; length <<= 1) {
        const double angle = 2 * std::numbers::pi / double(length) * (inverse ? 1 : -1);
        const Complex step(std::cos(angle), std::sin(angle));
        for (size_t start = 0; start < size; start += length) {
            Complex turn(1);
            for (size_t k = 0; k < length / 2; ++k) {
                const Complex even = data[start + k];
                const Complex odd = data[start + k + length / 2] * turn;
                data[start + k] = even + odd;
                data[start + k + length / 2] = even - odd;
                turn *= step;
            }
        }
    }
    if (inverse) {
        for (Complex &value : data) {
            value /= double(size);
        }
    }
}

size_t powerOfTwoAtLeast(size_t size)
{
    size_t result = 1;
    while (result < size) {
        result <<= 1;
    }
    return result;
}

struct Match {
    double correlation = -1;
    qsizetype frame = 0;
};

// the best place for the edit played at `speed`, against the song's spectrum
Match matchAt(double speed, const QList<float> &song, const std::vector<Complex> &songSpectrum,
              const std::vector<double> &sums, const std::vector<double> &squares, const QList<float> &edit,
              qsizetype probe = -1, double *probed = nullptr)
{
    const qsizetype length = qsizetype(double(edit.size()) * speed);
    if (length < 32 || length > song.size()) {
        return {};
    }
    // the edit stretched onto the song's clock
    std::vector<double> stretched(static_cast<size_t>(length));
    for (qsizetype k = 0; k < length; ++k) {
        const double at = double(k) / speed;
        const qsizetype below = std::min(qsizetype(at), edit.size() - 1);
        const qsizetype above = std::min(below + 1, edit.size() - 1);
        const double part = at - double(below);
        stretched[size_t(k)] = edit.at(below) * (1 - part) + edit.at(above) * part;
    }
    double mean = 0;
    for (double value : stretched) {
        mean += value;
    }
    mean /= double(length);
    double variance = 0;
    for (double value : stretched) {
        variance += (value - mean) * (value - mean);
    }
    const double deviation = std::sqrt(variance / double(length)) + 1e-9;

    std::vector<Complex> spectrum(songSpectrum.size());
    for (qsizetype k = 0; k < length; ++k) {
        spectrum[size_t(k)] = (stretched[size_t(k)] - mean) / deviation;
    }
    fft(spectrum, false);
    for (size_t k = 0; k < spectrum.size(); ++k) {
        spectrum[k] = songSpectrum[k] * std::conj(spectrum[k]);
    }
    fft(spectrum, true);

    Match best;
    for (qsizetype start = 0; start + length <= song.size(); ++start) {
        const double windowMean = (sums[size_t(start + length)] - sums[size_t(start)]) / double(length);
        const double windowVariance = (squares[size_t(start + length)] - squares[size_t(start)]) / double(length)
                                      - windowMean * windowMean;
        const double correlation = spectrum[size_t(start)].real()
                                   / (double(length) * std::sqrt(std::max(windowVariance, 1e-9)));
        if (correlation > best.correlation) {
            best = {correlation, start};
        }
        if (start == probe && probed) {
            *probed = correlation;
        }
    }
    return best;
}

} // namespace

QList<float> onsetCurve(const QByteArray &pcm16)
{
    const auto *samples = reinterpret_cast<const qint16 *>(pcm16.constData());
    const qsizetype count = pcm16.size() / qsizetype(sizeof(qint16));
    const qsizetype frames = count >= kFrame ? (count - kFrame) / kHop : 0;
    if (frames < 2) {
        return {};
    }
    std::vector<double> window(kFrame);
    for (int i = 0; i < kFrame; ++i) {
        window[size_t(i)] = 0.5 - 0.5 * std::cos(2 * std::numbers::pi * i / (kFrame - 1));
    }
    constexpr int kBins = kFrame / 2 + 1;
    std::vector<double> previous(kBins);
    std::vector<double> current(kBins);
    std::vector<Complex> buffer(kFrame);
    std::vector<double> flux;
    flux.reserve(size_t(frames));
    for (qsizetype frame = 0; frame < frames; ++frame) {
        const qint16 *at = samples + frame * kHop;
        for (int i = 0; i < kFrame; ++i) {
            buffer[size_t(i)] = Complex(at[i] / 32768.0 * window[size_t(i)], 0);
        }
        fft(buffer, false);
        double rise = 0;
        for (int bin = 0; bin < kBins; ++bin) {
            current[size_t(bin)] = std::log1p(100 * std::abs(buffer[size_t(bin)]));
            rise += std::max(0.0, current[size_t(bin)] - previous[size_t(bin)]);
        }
        if (frame > 0) {
            flux.push_back(rise);
        }
        std::swap(previous, current);
    }
    // less the slow swell around each frame, so only the strikes are left
    constexpr int kSpan = 16;
    QList<float> curve(qsizetype(flux.size()));
    for (qsizetype i = 0; i < curve.size(); ++i) {
        double local = 0;
        for (qsizetype k = i - kSpan / 2; k < i + kSpan / 2; ++k) {
            if (k >= 0 && k < qsizetype(flux.size())) {
                local += flux[size_t(k)];
            }
        }
        curve[i] = float(std::max(0.0, flux[size_t(i)] - local / kSpan));
    }
    return curve;
}

Alignment align(const QList<float> &song, const QList<float> &fullEdit)
{
    const QList<float> edit = fullEdit.first(std::min(fullEdit.size(), qsizetype(kLongestMatchSeconds * kFramesPerSecond)));
    if (song.size() < 64 || edit.size() < 64) {
        return {};
    }
    constexpr double kSlowest = 0.70;
    constexpr double kFastest = 1.45;
    std::vector<Complex> songSpectrum(powerOfTwoAtLeast(size_t(song.size() + double(edit.size()) * kFastest + 1)));
    std::vector<double> sums(size_t(song.size() + 1));
    std::vector<double> squares(size_t(song.size() + 1));
    for (qsizetype i = 0; i < song.size(); ++i) {
        songSpectrum[size_t(i)] = song.at(i);
        sums[size_t(i + 1)] = sums[size_t(i)] + song.at(i);
        squares[size_t(i + 1)] = squares[size_t(i)] + double(song.at(i)) * song.at(i);
    }
    fft(songSpectrum, false);

    Alignment best;
    best.correlation = -1;
    const auto consider = [&](double speed) {
        const Match match = matchAt(speed, song, songSpectrum, sums, squares, edit);
        if (match.correlation > best.correlation) {
            best = {match.correlation, speed, double(match.frame) / kFramesPerSecond};
        }
    };
    for (int step = 0; kSlowest + step * 0.02 <= kFastest + 1e-9; ++step) {
        consider(kSlowest + step * 0.02);
    }
    // and finer, either side of the best
    const double coarse = best.speed;
    for (int step = -4; step <= 4; ++step) {
        if (step != 0) {
            consider(coarse + step * 0.005);
        }
    }
    best.correlation = std::max(best.correlation, 0.0);

    // each half on its own, at that speed: an edit that loops or reorders
    // the song puts its second half somewhere the first does not lead to
    const qsizetype half = edit.size() / 2;
    if (half >= qsizetype(6 * kFramesPerSecond)) {
        // a repeated chorus or beat can fit a half as well somewhere else,
        // so a half passes if where it should be fits it nearly as well
        const double expected = best.offsetSeconds + double(half) / kFramesPerSecond * best.speed;
        const qsizetype firstFrame = qsizetype(std::lround(best.offsetSeconds * kFramesPerSecond));
        const qsizetype secondFrame = qsizetype(std::lround(expected * kFramesPerSecond));
        double firstThere = -1;
        double secondThere = -1;
        const Match first = matchAt(best.speed, song, songSpectrum, sums, squares, edit.first(half), firstFrame, &firstThere);
        const Match second = matchAt(best.speed, song, songSpectrum, sums, squares, edit.sliced(half), secondFrame, &secondThere);
        const auto fits = [](const Match &found, double there) {
            return there >= 0.8 * found.correlation;
        };
        best.linear = fits(first, firstThere) && fits(second, secondThere);
    } else {
        best.linear = true;
    }
    return best;
}

} // namespace swiftify::edits
