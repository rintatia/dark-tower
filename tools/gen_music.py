#!/usr/bin/env python3
"""Composes Dark Tower's background music: a cute-but-creepy music-box waltz.

D harmonic minor, 3/4 at 116 bpm: celesta melody, plucked bass, harpsichord
chords, bone-xylophone ticks and a soft ghost choir. Renders a seamless loop
and encodes it to Ogg Vorbis with ffmpeg.
Run from the repo root:  python3 tools/gen_music.py
"""
import os
import subprocess
import wave

import numpy as np

SR = 32000
BPM = 116.0
BEAT = 60.0 / BPM
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "music")


def midi_hz(n):
    return 440.0 * 2 ** ((n - 69) / 12.0)


def env(n, attack, decay):
    t = np.arange(n) / SR
    a = np.minimum(1.0, t / max(attack, 1e-4))
    return a * np.exp(-t / decay)


def celesta(f, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 2 * t) + 0.12 * np.sin(2 * np.pi * f * 4.01 * t)
    return tone * env(n, 0.004, 0.55) * 0.5


def pluck(f, dur, seed):
    """Karplus-Strong plucked string (pizzicato bass)."""
    n = int(dur * SR)
    period = int(SR / f)
    rng = np.random.default_rng(seed)
    buf = rng.uniform(-1, 1, period)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        buf[i % period] = 0.5 * (buf[i % period] + buf[(i + 1) % period]) * 0.994
    return out * 0.6


def harpsi(f, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    saw = 2 * ((f * t) % 1.0) - 1
    sq = np.sign(np.sin(2 * np.pi * f * 2 * t)) * 0.25
    return (saw * 0.5 + sq) * env(n, 0.002, 0.18) * 0.18


def bone_tick(dur, pitch):
    n = int(dur * SR)
    t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * pitch * t) * env(n, 0.001, 0.05)
    noise = np.random.default_rng(int(pitch)).uniform(-1, 1, n) * env(n, 0.0005, 0.012)
    return (tone * 0.5 + noise * 0.25) * 0.35


def choir(f, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    vib = 1.0 + 0.004 * np.sin(2 * np.pi * 5.0 * t)
    tone = sum(np.sin(2 * np.pi * f * d * vib * t) for d in (0.995, 1.0, 1.006)) / 3.0
    tone += 0.3 * np.sin(2 * np.pi * f * 2 * vib * t)
    a = np.minimum(1.0, t / 0.6) * np.minimum(1.0, (dur - t) / 0.6)
    return tone * np.clip(a, 0, 1) * 0.08


# chords: (root midi, chord tones) per bar, 16 bars
D, F, A = 62, 65, 69
PROG = [
    (50, [62, 65, 69]), (46, [58, 62, 65]), (43, [55, 58, 62]), (45, [57, 61, 64]),
    (50, [62, 65, 69]), (46, [58, 62, 65]), (40, [52, 55, 58]), (45, [57, 61, 64]),
    (43, [55, 58, 62]), (50, [62, 65, 69]), (46, [58, 62, 65]), (45, [57, 61, 64]),
    (43, [55, 58, 62]), (50, [62, 65, 69]), (45, [57, 61, 64]), (50, [62, 65, 69]),
]
# melody: (beat offset, midi, beats) - 48 beats
MEL = [
    (0, 74, 1), (1, 77, 1), (2, 76, 1), (3, 74, 2), (5, 70, 1),
    (6, 72, 1), (7, 74, 1), (8, 72, 1), (9, 73, 3),
    (12, 74, 1), (13, 77, 1), (14, 81, 1), (15, 80, 1.5), (16.5, 77, 0.5), (17, 76, 1),
    (18, 74, 1), (19, 73, 1), (20, 76, 1), (21, 74, 3),
    (24, 79, 1), (25, 77, 1), (26, 74, 1), (27, 74, 1), (28, 77, 1), (29, 81, 1),
    (30, 82, 1), (31, 81, 1), (32, 77, 1), (33, 76, 3),
    (36, 74, 0.5), (36.5, 76, 0.5), (37, 77, 1), (38, 79, 1), (39, 81, 2), (41, 73, 1),
    (42, 74, 1), (43, 76, 1), (44, 73, 1), (45, 74, 3),
]


def add(buf, sig, at):
    i = int(at * SR) % len(buf)
    end = i + len(sig)
    if end <= len(buf):
        buf[i:end] += sig
    else:  # wrap the tail to the start for a seamless loop
        k = len(buf) - i
        buf[i:] += sig[:k]
        buf[: len(sig) - k] += sig[k:]


def main():
    os.makedirs(OUT, exist_ok=True)
    prog = PROG * 2  # 32 bars: the melody plays twice
    bars = len(prog)
    total = bars * 3 * BEAT
    n = int(total * SR)
    mix = np.zeros(n)
    for b, (root, tones) in enumerate(prog):
        t0 = b * 3 * BEAT
        add(mix, pluck(midi_hz(root), BEAT * 1.6, b), t0)
        add(mix, pluck(midi_hz(root + 7), BEAT * 1.0, b + 50) * 0.6, t0 + 2 * BEAT)
        for beat in (1, 2):
            ch = sum(harpsi(midi_hz(x), BEAT * 0.9) for x in tones)
            add(mix, ch, t0 + beat * BEAT)
        add(mix, bone_tick(0.12, 1400), t0)
        add(mix, bone_tick(0.1, 2100), t0 + BEAT)
        add(mix, bone_tick(0.1, 2100), t0 + 2 * BEAT)
        if b % 2 == 0:
            add(mix, choir(midi_hz(tones[0] - 12), 6 * BEAT), t0)
    for rep in range(2):
        for off, note, beats in MEL:
            at = (rep * 48 + off) * BEAT
            s = celesta(midi_hz(note), max(beats * BEAT, 0.6) + 0.5)
            add(mix, s, at)
            if rep == 1:  # a creepy octave-down echo the second time
                add(mix, celesta(midi_hz(note - 12), beats * BEAT + 0.4) * 0.35, at + BEAT * 0.5)
    # gentle low-pass and normalise
    k = np.ones(3) / 3.0
    mix = np.convolve(mix, k, mode="same")
    mix /= np.max(np.abs(mix)) + 1e-9
    mix *= 0.7
    pcm = (mix * 32767).astype(np.int16)
    wav_path = os.path.join(OUT, "_bgm.wav")
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    ogg_path = os.path.join(OUT, "bgm_waltz.ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "3", ogg_path], check=True)
    os.remove(wav_path)
    print("music written to", os.path.abspath(ogg_path), "length %.1fs" % total)


if __name__ == "__main__":
    main()
