"""Every sound in the game, made from nothing. Run it with: python tools/sounds.py [names...]"""
import os
import sys
import wave
import zlib

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

R = 44100
OUT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "sounds"))
TAU = 2 * np.pi
rng = np.random.default_rng(1)


def t(seconds):
    return np.arange(int(seconds * R)) / R


def noise(seconds):
    return rng.uniform(-1, 1, int(seconds * R))


def band(x, low, high):
    if low and high:
        return sosfilt(butter(2, [low, min(high, R * 0.45)], "band", fs=R, output="sos"), x)
    return sosfilt(butter(2, low or high, "high" if low else "low", fs=R, output="sos"), x)


def fade(x, tau, attack=0.0008):
    time = np.arange(len(x)) / R
    return x * np.exp(-time / tau) * np.minimum(1, time / attack)


def sweep(seconds, start, end, tau=0.05):
    """A sine that falls (or climbs) from one pitch to the other."""
    time = t(seconds)
    return np.sin(TAU * np.cumsum(end + (start - end) * np.exp(-time / tau)) / R)


def mix(*parts):
    """Each part is a wave, or (when, wave) or (when, wave, loudness)."""
    parts = [p if isinstance(p, tuple) else (0, p) for p in parts]
    whole = np.zeros(max(int(p[0] * R) + len(p[1]) for p in parts))
    for p in parts:
        at = int(p[0] * R)
        whole[at:at + len(p[1])] += p[1] * (p[2] if len(p) > 2 else 1)
    return whole


def drive(x, much):
    return np.tanh(x * much) / np.tanh(much)


def room(x, seconds, much, dark=3500):
    """The echo of a big tiled hall: a few early bounces, then a tail that gets darker."""
    ir = band(noise(seconds), 120, dark) * np.exp(-t(seconds) / (seconds / 5))
    for when, loud in ((0.011, 5), (0.023, 4), (0.037, 3.4), (0.058, 2.6), (0.083, 2)):
        ir[int((when + rng.uniform(-0.003, 0.003)) * R)] += loud * rng.choice([-1, 1])
    ir /= np.sqrt(np.sum(ir ** 2))
    wet = fftconvolve(x, ir)
    dry = np.concatenate([x, np.zeros(len(wet) - len(x))])
    return dry + wet * much


def clank(pitches, tau, grit=0.5, size=1.0):
    """Two pieces of metal."""
    seconds = tau * 7
    time = t(seconds)
    tone = sum(np.sin(TAU * p * rng.uniform(0.98, 1.02) * time + rng.uniform(0, 6)) * np.exp(-time / (tau * rng.uniform(0.5, 1.2))) for p in pitches) / len(pitches)
    return (tone + grit * 1.6 * fade(band(noise(seconds), 1200, 9000), tau * 0.3) + 0.6 * size * fade(band(noise(seconds), 150, 700), tau * 0.6)) * np.minimum(1, time / 0.0005)


def voice(seconds, pitch, vowels, rough=0.3, size=1.0):
    """A throat: a buzz through three resonances that move from one vowel to the next."""
    shapes = {"a": (730, 1090, 2440), "o": (460, 800, 2400), "u": (300, 750, 2240), "e": (530, 1840, 2480), "i": (300, 2250, 3000), "x": (600, 1300, 2500)}
    time = t(seconds)
    line = np.interp(time / seconds, np.linspace(0, 1, len(pitch)), pitch)
    line = line * (1 + 0.03 * np.sin(TAU * 27 * time) + rough * 0.25 * band(noise(seconds), None, 60) * 12)
    phase = np.cumsum(line) / R % 1
    buzz = (1 - 2 * phase) + rough * noise(seconds) * 0.7
    out = np.zeros_like(buzz)
    pieces = 24
    edge = np.linspace(0, len(buzz), pieces + 1).astype(int)
    for f in range(3):
        state = np.zeros(2)
        for i in range(pieces):
            where = i / pieces * (len(vowels) - 1)
            k = min(int(where), len(vowels) - 2) if len(vowels) > 1 else 0
            a, b = shapes[vowels[k]][f], shapes[vowels[min(k + 1, len(vowels) - 1)]][f]
            centre = (a + (b - a) * (where - k)) * size
            q = np.exp(-np.pi * (80 + 50 * f) / R)
            angle = TAU * centre / R
            chunk = buzz[edge[i]:edge[i + 1]]
            made, state = lfilter([1 - q], [1, -2 * q * np.cos(angle), q * q], chunk, zi=state)
            out[edge[i]:edge[i + 1]] += made * (1, 0.7, 0.35)[f]
    shape = np.minimum(1, time / 0.012) * np.minimum(1, (seconds - time) / (seconds * 0.35))
    return drive(out / np.max(np.abs(out)) * shape, 2)


def crush(x, step=4, bits=6):
    """Low quality on purpose, like an old speaker."""
    held = np.repeat(x[::step], step)[:len(x)]
    return np.round(held * 2 ** bits) / 2 ** bits


def bell(pitch, seconds, tau, ratio=2.76, bite=3.0):
    time = t(seconds)
    return np.sin(TAU * pitch * time + bite * np.exp(-time / (tau * 0.5)) * np.sin(TAU * pitch * ratio * time)) * np.exp(-time / tau) * np.minimum(1, time / 0.002)


def bubble(pitch):
    time = t(0.12)
    return np.sin(TAU * np.cumsum(pitch * (1 + 5 * time)) / R) * np.sin(np.pi * time / 0.12) ** 2


def blub(pitch, seconds=0.2):
    """A big slow bubble. Small quick ones sound like birds when they are alone."""
    time = t(seconds)
    return np.sin(TAU * np.cumsum(pitch * (1 + 0.35 * time / seconds)) / R) * np.sin(np.pi * time / seconds) ** 2


def blubs(count, seconds=1.0, low=90, high=260):
    return mix(*[(rng.uniform(0, 1) * seconds, blub(rng.uniform(low, high), rng.uniform(0.10, 0.24)) * rng.uniform(0.4, 1)) for _ in range(count)])


def groan(seconds, pitch):
    """Metal and glass that bend under the weight of the sea."""
    time = t(seconds)
    line = pitch * (1 + 0.10 * np.sin(TAU * 0.7 * time + rng.uniform(0, 6)) + 0.04 * band(noise(seconds), None, 9) * 40)
    grip = 0.5 + 0.5 * np.clip(band(noise(seconds), None, 14) * 60, -1, 1)
    x = drive(np.sin(TAU * np.cumsum(line) / R) + 0.5 * np.sin(TAU * np.cumsum(line * 2.76) / R), 3) * grip
    return room(band(x, 40, 520) * np.sin(np.pi * time / seconds) ** 0.7, 2.2, 1.3, 700)


# ---- guns

def shot(crack, crack_band, body, thump, thump_tau, metal, tail, wet, push):
    x = mix(
        fade(band(noise(0.004), 3000, None), 0.001, 0.0001) * 2.2,
        fade(band(noise(crack * 8), *crack_band), crack, 0.0003) * 2.0,
        fade(band(noise(body * 7), 140, 1300), body, 0.001) * 2.4,
        fade(sweep(thump_tau * 7, thump[0], thump[1], 0.03), thump_tau, 0.001) * 1.5,
        # The pressure wave slaps back a moment later.
        (0.014, fade(band(noise(crack * 6), 500, 4500), crack * 0.7) * 0.9))
    x = drive(x, push)
    for when, pitches, loud in metal:
        x = mix(x, (when, clank(pitches, 0.022) * loud))
    return room(x, tail, wet)


def guns():
    for i in range(1, 5):
        v = rng.uniform(0.94, 1.06)
        save("shot_glock_%d" % i, shot(0.022, (1100, 9500), 0.038 * v, (260 * v, 85), 0.040, [(0.040, (2400, 3900, 6100), 0.30), (0.075, (1900, 3300, 5200), 0.24)], 0.6, 0.55, 2.6))
        save("shot_deagle_%d" % i, shot(0.050, (600, 7500), 0.105 * v, (190 * v, 44), 0.130, [(0.075, (1500, 2600, 4300), 0.28), (0.13, (1250, 2300, 3700), 0.26)], 1.3, 0.80, 4.0))
        save("shot_shotgun_%d" % i, shot(0.060, (380, 6500), 0.150 * v, (150 * v, 36), 0.170, [], 1.4, 0.85, 5.0))
        save("shot_ak47_%d" % i, shot(0.034, (850, 8500), 0.062 * v, (220 * v, 58), 0.065, [(0.030, (1300, 2150, 3480), 0.42), (0.062, (980, 1760, 2900), 0.30)], 0.75, 0.60, 3.6))
    save("pump", mix(clank((900, 1600, 2700), 0.030, 1.0), (0.03, fade(band(noise(0.16), 700, 3500), 0.07, 0.02) * 0.5), (0.215, clank((1150, 1950, 3300), 0.034, 1.0, 1.4) * 1.3)))
    save("mag_out", mix(clank((2300, 3600), 0.012, 0.8), (0.035, fade(band(noise(0.18), 900, 5000), 0.05, 0.02) * 0.5), (0.10, clank((700, 1300), 0.02, 0.3) * 0.4)))
    save("mag_in", mix(fade(band(noise(0.08), 900, 4000), 0.03, 0.01) * 0.4, (0.055, clank((820, 1500, 2600), 0.026, 1.0, 1.6) * 1.2)))
    save("rack", mix(clank((1250, 2300, 3900), 0.024, 1.0), (0.02, fade(band(noise(0.1), 1500, 7000), 0.03, 0.01) * 0.4), (0.12, clank((1500, 2650, 4600), 0.030, 1.0, 1.2) * 1.4)))
    for i in range(1, 4):
        save("shell_in_%d" % i, mix(clank((1050, 1900), 0.014, 0.8), (0.05, clank((760, 1450, 2350), 0.020, 0.7, 1.4))))
        save("casing_%d" % i, mix(clank((4300, 6900, 8800), 0.05, 0.1, 0), (rng.uniform(0.07, 0.12), clank((4700, 7300, 9100), 0.04, 0.1, 0) * 0.6), (rng.uniform(0.17, 0.24), clank((4500, 7600), 0.03, 0.1, 0) * 0.35)))
    save("dry", clank((2600, 4200), 0.008, 0.9))
    save("draw", mix(fade(band(noise(0.16), 500, 3000), 0.05, 0.03) * 0.6, (0.08, clank((1400, 2500), 0.018, 0.8))))


# ---- fights

def fights():
    for i in range(1, 4):
        v = rng.uniform(0.9, 1.1)
        save("hit_%d" % i, drive(mix(fade(sweep(0.12, 320 * v, 80, 0.015), 0.03), fade(band(noise(0.12), 500, 2800), 0.016) * 1.6, (0.012, fade(band(noise(0.1), 250, 900), 0.03) * 1.4)), 2))
        save("step_%d" % i, mix(fade(sweep(0.1, 150 * v, 70, 0.02), 0.025) * 0.8, fade(band(noise(0.1), 300, 1800), 0.018), (0.035, fade(band(noise(0.08), 1500, 5000), 0.012) * 0.35)))
        save("splash_%d" % i, mix(fade(band(noise(0.35), 400, 3200), 0.08, 0.012), *[(rng.uniform(0.02, 0.25), bubble(rng.uniform(220, 560)) * 0.5) for _ in range(6)]))
        save("hurt_%d" % i, mix(drive(fade(sweep(0.25, 170, 48, 0.03), 0.07) + fade(band(noise(0.25), 200, 1500), 0.035) * 1.5, 3), (0.02, voice(0.26, [190 * v, 235 * v, 150 * v], "ax", 0.5) * 0.55)))
    for i in range(1, 6):
        v = rng.uniform(0.62, 1.25)
        shapes = ["aou", "eao", "ioa", "axu", "oea"][i - 1]
        cry = crush(voice(rng.uniform(0.42, 0.7), [250 * v, 330 * v, 210 * v, 95 * v], shapes, 0.55, rng.uniform(0.85, 1.2)), 5, 5)
        save("fall_%d" % i, room(mix(cry, (0.30, fade(sweep(0.3, 120, 45, 0.03), 0.07) * 0.8), (0.31, fade(band(noise(0.3), 150, 1100), 0.05) * 0.8), (0.12, sum_bubbles(5) * 0.4)), 0.5, 0.25))
        save("shout_%d" % i, room(crush(voice(rng.uniform(0.2, 0.42), [190 * v, 290 * v, 240 * v], ["xo", "ea", "oi", "aa", "ue"][i - 1], 0.4, rng.uniform(0.9, 1.15)), 6, 5), 0.5, 0.3))
    save("head", drive(mix(fade(sweep(0.2, 900, 120, 0.012), 0.04) * 1.2, fade(band(noise(0.18), 1500, 7000), 0.02) * 1.4, (0.02, fade(band(noise(0.25), 300, 1600), 0.05) * np.abs(np.sin(TAU * 38 * t(0.25))) * 1.5), (0.0, bell(1900, 0.3, 0.07) * 0.6)), 2))
    save("kill", drive(mix(fade(sweep(0.35, 210, 42, 0.03), 0.09) * 1.3, (0.01, fade(band(noise(0.3), 350, 2200), 0.05) * np.abs(np.sin(TAU * 31 * t(0.3))) * 1.6), (0.03, bell(620, 0.3, 0.06) * 0.35)), 2.4))
    save("slash", mix(np.sin(np.pi * t(0.22) / 0.22) ** 2 * band(noise(0.22), 1400, 6500), drive(np.sin(TAU * 175 * t(0.22)) * (1 + np.sin(TAU * 61 * t(0.22))), 4) * np.exp(-t(0.22) / 0.09) * 0.5))
    time = t(0.24)
    save("bolt", drive(np.sin(TAU * np.cumsum(260 + 1500 * np.exp(-time / 0.045)) / R + 3 * np.sin(TAU * 330 * time)) * np.exp(-time / 0.06) + fade(band(noise(0.24), 2000, 8000), 0.02), 2))
    big = drive(mix(fade(band(noise(1.4), 40, 900), 0.28) * 3, fade(sweep(1.4, 130, 26, 0.09), 0.35) * 1.8, fade(band(noise(0.3), 800, 8000), 0.05) * 1.6), 5)
    save("boom", room(mix(big, *[(rng.uniform(0.1, 0.9), clank((rng.uniform(700, 2400),), 0.03) * 0.18) for _ in range(9)]), 1.6, 0.6, 1800))
    save("zap", crackle(0.35, 90) + 0.4 * drive(np.sin(TAU * 118 * t(0.35)), 6) * np.exp(-t(0.35) / 0.1))
    save("static", crackle(0.8, 60) * 0.8 + crush(band(noise(0.8), 500, 6000), 9, 3) * np.exp(-t(0.8) / 0.3) * (np.sin(TAU * 13 * t(0.8)) > -0.3) * 0.7)
    save("dash", mix(np.sin(np.pi * np.minimum(1, t(0.36) / 0.36)) ** 1.5 * band(noise(0.36), 350, 2600), (0.02, fade(sweep(0.3, 95, 55, 0.06), 0.09) * 0.7)))
    save("jump", mix(fade(band(noise(0.12), 400, 2200), 0.03, 0.006), voice(0.13, [170, 215], "x", 0.6) * 0.3))
    save("land", mix(fade(sweep(0.25, 130, 44, 0.03), 0.06) * 1.4, fade(band(noise(0.2), 200, 1700), 0.035)))
    save("beat", mix(fade(sweep(0.25, 78, 40, 0.03), 0.06, 0.006), (0.17, fade(sweep(0.25, 66, 36, 0.03), 0.055, 0.006) * 0.75)))


def sum_bubbles(count):
    return mix(*[(rng.uniform(0, 0.4), bubble(rng.uniform(160, 520))) for _ in range(count)])


def crackle(seconds, rate):
    x = np.zeros(int(seconds * R))
    for _ in range(int(seconds * rate)):
        at = int(rng.uniform(0, 1) ** 1.6 * (len(x) - 900))
        x[at:at + 800] += fade(band(noise(800 / R), 1800, 12000), 0.002, 0.0002)[:800] * rng.uniform(0.3, 1)
    return x + np.exp(-t(seconds) / (seconds / 3)) * drive(np.sin(TAU * 1700 * t(seconds) + 9 * np.sin(TAU * 97 * t(seconds))), 3) * 0.35


# ---- machines, menus and news

def notes(pitches, gap, tau, ratio=2.0, bite=2.0):
    return mix(*[(i * gap, bell(p, tau * 6, tau, ratio, bite) * 0.7) for i, p in enumerate(pitches)])


def servo_motor(seconds):
    time = t(seconds) / seconds
    line = 150 + 210 * np.minimum(1, np.minimum(time / 0.15, (1 - time) / 0.2))
    whine = np.sin(TAU * np.cumsum(line * 3.02) / R) * 0.3
    return band(drive(np.sin(TAU * np.cumsum(line) / R), 6) + whine, 180, 3800) * np.minimum(1, np.minimum(time / 0.05, (1 - time) / 0.08))


def machines():
    save("pickup", mix(bell(740, 0.25, 0.05, 1.5, 1), (0.06, bell(1110, 0.4, 0.09, 1.5, 1)), (0.02, bubble(900) * 0.4)))
    save("chip", room(notes([523, 659, 784, 1175], 0.055, 0.16, 3.0, 2.2), 0.7, 0.35))
    save("level", room(mix(notes([330, 415, 494, 659, 988], 0.075, 0.28, 2.0, 2.6), (0, fade(sweep(0.6, 60, 120, 0.2), 0.3, 0.05) * 0.6)), 1.0, 0.4))
    save("deal", room(drive(mix(*[bell(p, 1.2, 0.35, 1.41, 5) for p in (98, 139, 147)]), 3), 1.0, 0.4))
    time = t(0.9)
    horn = drive(np.sin(TAU * np.cumsum(np.where(time % 0.45 < 0.225, 466, 370)) / R) + 0.5 * np.sin(TAU * np.cumsum(np.where(time % 0.45 < 0.225, 932, 740)) / R), 5)
    save("alarm", room(band(horn, 300, 3000) * np.minimum(1, (0.9 - time) / 0.05), 1.1, 0.45))
    time = t(1.4)
    save("siren", room(band(drive(np.sin(TAU * np.cumsum(620 + 330 * np.sin(TAU * 1.6 * time)) / R), 4), 400, 2600) * np.minimum(1, (1.4 - time) / 0.3) * np.minimum(1, time / 0.02), 1.2, 0.5))
    save("boss", room(mix(voice(1.7, [70, 58, 82, 46], "oaou", 0.7, 0.72), voice(1.7, [71.5, 59, 80, 45], "uoau", 0.7, 0.66) * 0.8, fade(sweep(1.7, 60, 28, 0.4), 0.7) * 1.2), 2.2, 0.6, 1600))
    time = t(0.75)
    save("charge", drive(np.sin(TAU * np.cumsum(70 + 520 * (time / 0.75) ** 2) / R) + 0.5 * np.sin(TAU * np.cumsum(141 + 1050 * (time / 0.75) ** 2) / R), 4) * (0.35 + 0.65 * time / 0.75) * np.minimum(1, (0.75 - time) / 0.03) * np.minimum(1, time / 0.01))
    save("hack", crush(mix(*[(i * 0.035, np.sign(np.sin(TAU * p * t(0.032))) * 0.5) for i, p in enumerate([880, 1320, 990, 1760, 1175, 2350, 2637])]), 3, 4))
    save("power", room(drive(mix(*[fade(sweep(0.9, p * 0.5, p, 0.12), 0.3, 0.01) for p in (220, 277, 330, 440)]), 3), 0.9, 0.4))
    servo = band(drive(np.sin(TAU * np.cumsum(190 + 160 * np.sin(np.pi * t(0.3) / 0.3)) / R), 6), 200, 3500) * np.sin(np.pi * t(0.3) / 0.3) ** 0.5 * 0.5
    save("place", mix(clank((520, 980, 1700), 0.04, 0.8, 1.6), (0.05, servo), (0.33, clank((900, 1650, 2700), 0.03, 0.8) * 0.8)))
    save("tick", clank((2100, 3500), 0.007, 0.7))
    save("ui", mix(clank((1500, 2700), 0.007, 0.6), (0.01, bubble(700) * 0.5)))
    save("win", room(mix(notes([262, 330, 392, 523, 659, 784], 0.11, 0.5, 2.0, 2.2), (0.66, mix(*[bell(p, 2, 0.6, 2.0, 1.5) for p in (262, 392, 523, 659)]) * 0.5)), 1.5, 0.45))
    save("lose", room(mix(notes([311, 294, 233, 175], 0.24, 0.5, 1.41, 3.0), (0.9, voice(0.9, [120, 70, 45], "ou", 0.5, 0.8) * 0.5)), 1.5, 0.5))
    time = t(2.6)
    motor = band(drive(np.sin(TAU * np.cumsum(58 + 24 * np.minimum(1, time * 1.4)) / R), 5), 60, 900) + 0.4 * band(noise(2.6), 200, 900) * (1 + 0.4 * np.sin(TAU * 21 * time))
    save("lift", mix(clank((420, 760, 1500), 0.06, 0.7, 2), (0.08, motor * np.minimum(1, time / 0.3) * np.minimum(1, (2.6 - time) / 0.4) * 0.6), (2.6, clank((380, 700, 1350), 0.07, 0.7, 2) * 0.8), (2.72, bell(880, 0.7, 0.2, 2, 1) * 0.4)))
    save("chair", mix(clank((600, 1100), 0.03, 0.8, 1.6), (0.05, servo_motor(1.3) * 0.6), (1.35, clank((800, 1500), 0.03, 0.8))))
    save("arm", mix(servo_motor(0.5) * 0.5, (0.35, band(drive(np.sin(TAU * np.cumsum(620 + 40 * np.sin(TAU * 17 * t(0.7))) / R), 6), 500, 5000) * np.minimum(1, (0.7 - t(0.7)) / 0.1) * np.minimum(1, t(0.7) / 0.03) * 0.5), (0.4, crackle(0.6, 80) * 0.7)))
    save("board", mix(*[(i * 0.05 + rng.uniform(0, 0.02), clank((rng.uniform(1500, 2400), 3300), 0.008, 0.8) * rng.uniform(0.5, 1)) for i in range(6)], (0.3, bell(660, 0.4, 0.1, 2, 1.4) * 0.6)))
    for i in range(1, 4):
        save("bubble_%d" % i, sum_bubbles(7) * 0.7)
    time = t(4.5)
    song = np.sin(TAU * np.cumsum(np.interp(time, [0, 1, 2.2, 3.4, 4.5], [92, 150, 118, 230, 105])) / R)
    save("whale", room(band(song + 0.4 * np.sign(song) * 0.4, 60, 900) * np.minimum(1, time / 0.12) * np.minimum(1, (4.5 - time) / 2.5), 3.0, 1.2, 900))


# ---- what goes on all the time

def loop(whole, seconds):
    """Folds what runs past the end back into the start, so that it repeats without a seam."""
    n = int(seconds * R)
    out = np.array(whole[:n])
    rest = whole[n:]
    while len(rest):
        out[:len(rest[:n])] += rest[:n]
        rest = rest[n:]
    return out


def steady(seconds, make):
    """Noise that repeats: the end is blended into the start."""
    over = int(0.8 * R)
    x = make(seconds + 0.8)
    n = int(seconds * R)
    ramp = np.sqrt(np.linspace(0, 1, over))
    out = x[:n].copy()
    out[:over] = x[:over] * ramp + x[n:n + over] * ramp[::-1]
    return out


def whole_waves(pitch, seconds):
    return np.sin(TAU * round(pitch * seconds) / seconds * t(seconds))


def places():
    def swell(seconds, every, low=0.25):
        """A line that rises and falls like small waves, and repeats."""
        n = int(seconds / every)
        dots = rng.uniform(low, 1, n)
        return lambda count: np.interp(np.arange(count) / R / every % n, np.arange(n + 1), np.append(dots, dots[0]))

    def lapping(seconds, every, low, high):
        rise = swell(seconds, every, 0.05)
        return steady(seconds, lambda n: band(noise(n), low, high)) * rise(int(seconds * R)) ** 2

    def far_blubs(seconds, many, loud):
        return [(rng.uniform(0, seconds - 1), room(blubs(rng.integers(3, 8), 0.9, 80, 230), 1.4, 0.8, 800) * rng.uniform(0.5, 1) * loud) for _ in range(many)]

    # The market: people behind walls, and the sea against the glass.
    s = 16.0
    murmur = steady(s, lambda n: band(noise(n), 180, 620)) * swell(s, 0.25, 0.5)(int(s * R))
    air = steady(s, lambda n: band(noise(n), 40, 260))
    neon = drive(whole_waves(100, s) + 0.5 * whole_waves(200, s), 3) * 0.035
    sea = steady(s, lambda n: band(noise(n), 25, 120)) * swell(s, 2.0, 0.5)(int(s * R))
    bends = [(when, groan(rng.uniform(1.6, 2.6), rng.uniform(52, 84)) * 0.13) for when in (2.5, 11.0)]
    save("market", loop(mix(murmur * 0.22, air * 0.9, neon, sea * 2.2, lapping(s, 0.8, 160, 620) * 0.75, *bends, *far_blubs(s, 7, 0.20)), s), 0.5)
    # At the edge of a pool.
    s = 9.0
    save("pool", loop(mix(lapping(s, 0.45, 180, 760) * 1.3, lapping(s, 0.75, 120, 420) * 1.5, *far_blubs(s, 9, 0.26)), s), 0.55)
    # Under water, inside your helmet: the deep, and your own breath.
    s = 8.4
    deep = steady(s, lambda n: band(noise(n), 25, 150)) * 2.0
    breaths = []
    for i in range(2):
        long = 1.3
        pull = band(noise(long), 260, 900) * np.sin(np.pi * t(long) / long) ** 1.2
        breaths += [(i * s / 2, pull * 0.42), (i * s / 2 + 1.75, blubs(26, 1.5, 85, 300) * 0.30), (i * s / 2 + 1.7, band(noise(1.7), 90, 380) * np.sin(np.pi * t(1.7) / 1.7) * 0.5)]
    save("under", loop(mix(deep, whole_waves(48, s) * 0.12, *breaths), s), 0.55)
    # Home: the same sea, but calm.
    s = 14.0
    deep = steady(s, lambda n: band(noise(n), 30, 170)) * 2.2 * (0.8 + 0.2 * whole_waves(1 / 7, s))
    save("house", loop(mix(deep, whole_waves(55, s) * 0.12, whole_waves(82.5, s) * 0.06, lapping(s, 0.7, 150, 520) * 0.7, (4.0, groan(2.0, 58) * 0.12), *far_blubs(s, 5, 0.20)), s), 0.5)
    for i in range(1, 4):
        save("creak_%d" % i, mix(groan(rng.uniform(1.2, 2.0), rng.uniform(56, 98)), (0.0, clank((180, 310), 0.05, 0.3) * 0.25)))
        v = rng.uniform(0.9, 1.1)
        save("swim_%d" % i, mix(fade(band(noise(0.5), 160, 900 * v), 0.13, 0.03) * 1.3, (0.05, blubs(8, 0.35, 120, 360) * 0.5)))
    down = band(noise(0.30), 300, 2600) * np.minimum(1, t(0.30) / 0.02) * np.minimum(1, (0.30 - t(0.30)) / 0.05)
    save("helmet_shut", mix((0.0, clank((420, 900), 0.02, 0.6) * 0.4), down * 0.45, (0.26, clank((240, 520, 1100), 0.045, 0.7, 2.2)), (0.36, fade(band(noise(0.5), 1200, 6000), 0.12, 0.01) * 0.5), (0.6, blubs(6, 0.4) * 0.4)))
    save("helmet_open", mix(fade(band(noise(0.45), 900, 6000), 0.10, 0.004) * 0.8, (0.05, clank((300, 640, 1250), 0.035, 0.7, 1.8) * 0.9), (0.12, down * 0.35), (0.3, fade(band(noise(0.5), 300, 2200), 0.12, 0.02) * 0.5)))
    s = 8.0
    pulse = whole_waves(41, s) * (0.5 + 0.5 * whole_waves(2, s)) + 0.5 * whole_waves(61.5, s) * (0.5 + 0.5 * whole_waves(1, s)) + 0.25 * whole_waves(436, s) * (0.5 + 0.5 * whole_waves(0.5, s)) * 0.4 + 0.25 * whole_waves(463, s) * (0.5 - 0.5 * whole_waves(0.5, s)) * 0.4
    save("tension", drive(pulse, 1.6), 0.5)
    s = 6.0
    screw = steady(s, lambda n: band(noise(n), 60, 500)) * (0.6 + 0.4 * whole_waves(9, s)) * 1.6
    save("engine", mix(screw, drive(whole_waves(47, s), 3) * 0.35, whole_waves(94, s) * 0.15), 0.6)


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def acid(note, seconds, open_, loud=1.0):
    """A sour bass note: a saw whose filter closes as it rings."""
    time = t(seconds)
    x = 1 - 2 * (np.cumsum(np.full(len(time), hz(note))) / R % 1) + 0.6 * np.sign(np.sin(TAU * hz(note) * 1.005 * time))
    out = np.zeros_like(x)
    state = np.zeros(2)
    edge = np.linspace(0, len(x), 13).astype(int)
    for i in range(12):
        cut = 180 + open_ * np.exp(-i / 3.2)
        q = np.exp(-np.pi * cut * 0.16 / R)
        a = [1, -2 * q * np.cos(TAU * cut / R), q * q]
        made, state = lfilter([sum(a)], a, x[edge[i]:edge[i + 1]], zi=state)
        out[edge[i]:edge[i + 1]] = made
    return drive(out * 0.4, 2.2) * np.minimum(1, time / 0.003) * np.minimum(1, (seconds - time) / 0.012) * loud


def music():
    beat = 60 / 156
    kick = drive(fade(sweep(0.32, 260, 46, 0.022), 0.10, 0.0005) * 1.4, 4)
    snare = drive(mix(fade(band(noise(0.26), 900, 9000), 0.06), fade(sweep(0.2, 330, 175, 0.02), 0.05) * 0.9), 2.4)
    ghost = fade(band(noise(0.08), 1500, 7000), 0.018)
    hat = fade(band(noise(0.06), 7000, None), 0.012)
    ride = fade(band(noise(0.25), 5000, None), 0.06) * 0.7
    riff = [28, 28, 40, 28, 29, 28, 35, 28, 28, 40, 28, 33, 29, 41, 28, 26]
    parts = []
    for bar in range(16):
        start = bar * 4 * beat
        quiet = 12 <= bar < 14
        for step in range(16):
            when = start + step * beat / 4
            if step in ((0, 6, 10) if bar % 2 == 0 else (0, 3, 10, 11)) and not quiet:
                parts.append((when, kick, 0.95))
            if step in (4, 12) and not quiet or (bar == 15 and step >= 8):
                parts.append((when, snare, 0.62 if bar != 15 else 0.3 + step * 0.03))
            if step in (7, 9, 15) and not quiet:
                parts.append((when, ghost, 0.22))
            parts.append((when, ride if step % 4 == 2 else hat, 0.20 if step % 2 == 0 else 0.11))
            note = riff[(step + bar * (3 if bar % 4 == 3 else 0)) % 16] + (1 if bar % 8 in (6, 7) else 0)
            if step % 16 not in (5, 13):
                parts.append((when, acid(note + (12 if quiet and step % 3 == 0 else 0), beat / 4 * 0.95, 500 + 2300 * (0.5 - 0.5 * np.cos(TAU * (bar * 16 + step) / 128)), 0.42)))
        if bar >= 4 and not quiet:
            for step, chord in ((3, (52, 55, 59, 65)), (6, (52, 55, 59, 65)), (11, (53, 57, 60, 64))):
                stab = mix(*[drive(np.sin(TAU * hz(n) * t(0.2)) + 0.6 * np.sin(TAU * hz(n) * 2.01 * t(0.2)), 2) for n in chord]) * np.exp(-t(0.2) / 0.055)
                parts.append((start + step * beat / 4, crush(stab, 4, 5), 0.075))
        if 8 <= bar < 12 or bar >= 14:
            for i, n in enumerate([76, 77, 71, 69, 76, 72, 71, 65] if bar % 2 else [64, 65, 71, 76, 77, 76, 71, 69]):
                parts.append((start + i * beat / 2, crush(bell(hz(n), 0.4, 0.13, 1.99, 2.8), 5, 5), 0.15))
        if bar % 4 == 3:
            parts.append((start + 3 * beat, crush(voice(0.3, [130, 175, 110], ["ao", "eu", "xo", "ia"][bar // 4], 0.4, 0.9), 6, 4), 0.30))
    s = 64 * beat
    save("music_fight", loop(drive(mix((0, np.zeros(int(s * R))), *parts), 1.25), s), 0.8, 32000)

    beat = 60 / 78
    parts = []
    chords = [(45, (60, 64, 67, 71)), (41, (60, 64, 69, 76)), (38, (57, 60, 65, 72)), (40, (56, 62, 65, 71))]
    for bar in range(8):
        start = bar * 4 * beat
        low, chord = chords[bar % 4]
        parts.append((start, fade(np.sin(TAU * hz(low) * t(3.6)) + 0.2 * np.sin(TAU * hz(low) * 2 * t(3.6)), 1.3, 0.02), 0.34))
        for step in (0, 1.5, 2.75) if bar % 2 == 0 else (0, 1, 2.5):
            for k, n in enumerate(chord):
                time = t(2.4)
                wobble = 1 + 0.004 * np.sin(TAU * 0.7 * time + bar + k)
                key = np.sin(TAU * np.cumsum(hz(n) * wobble) / R + 1.1 * np.exp(-time / 0.25) * np.sin(TAU * hz(n) * 14 * time) * 0.35) * np.exp(-time / 0.7) * np.minimum(1, time / 0.004)
                parts.append((start + step * beat + k * 0.018, key, 0.085))
        for step in (0, 2.5):
            parts.append((start + step * beat, fade(sweep(0.3, 120, 46, 0.03), 0.10, 0.003), 0.42))
        for step in (1, 3):
            parts.append((start + step * beat, fade(band(noise(0.2), 700, 3500), 0.05, 0.003), 0.13))
        for i, n in enumerate([(83, 79, 76), (81, 76, 72), (77, 81, 84), (80, 77, 74)][bar % 4]):
            if bar >= 4 or i == 0:
                parts.append((start + (1.5 + i * 0.75) * beat, room(bell(hz(n), 1.2, 0.35, 3.0, 0.7), 1.6, 0.8), 0.07))
    s = 32 * beat
    hiss = steady(s, lambda n: band(noise(n), 2500, 7000)) * 0.012
    save("music_house", band(loop(mix(hiss, *parts), s), None, 5200), 0.7, 32000)


# ---- what you open, hold and switch on

def shine(count, low, high, seconds, tau=0.10):
    """A handful of tiny bells that climb."""
    return mix(*[(seconds * i / count + rng.uniform(0, 0.02), bell(low * (high / low) ** (i / (count - 1)) * rng.uniform(0.99, 1.01), tau * 6, tau, 3.0, 1.2), 0.5 + 0.5 * i / count) for i in range(count)])


def whoosh(seconds, low, high, top=0.4):
    """Air that moves past: loudest at one moment."""
    time = t(seconds) / seconds
    shape = np.where(time < top, (time / top) ** 2, ((1 - time) / (1 - top)) ** 1.6)
    return band(noise(seconds), low, high) * shape


def hiss(seconds, tau, low=2500, high=9000):
    return fade(band(noise(seconds), low, high), tau, 0.004)


def thud(pitch, tau=0.07):
    return fade(sweep(tau * 6, pitch * 2.2, pitch, 0.02), tau, 0.001)


def chord(pitches, seconds, tau, bite=1.4):
    return mix(*[bell(p, seconds, tau, 2.0, bite) for p in pitches]) / len(pitches)


def beeps(pitches, gap, long=0.05, hard=3):
    parts = []
    for i, p in enumerate(pitches):
        time = t(long)
        parts.append((i * gap, drive(np.sin(TAU * p * time), hard) * np.minimum(1, time / 0.002) * np.minimum(1, (long - time) / 0.006) * 0.6))
    return mix(*parts)


def hum(seconds, pitch, end):
    time = t(seconds)
    line = pitch * (end / pitch) ** (time / seconds)
    return drive(np.sin(TAU * np.cumsum(line) / R) + 0.4 * np.sin(TAU * np.cumsum(line * 2.01) / R), 3) * np.sin(np.pi * np.minimum(1, time / seconds)) ** 0.6


def things():
    # A latch, air that gets out, the lid that hits its hinge, and then gold.
    save("done_chest", room(mix(
        (0, clank((1700, 2900, 4400), 0.014, 0.9), 0.8),
        (0.05, whoosh(0.30, 500, 5200, 0.35), 0.9),
        (0.07, thud(92, 0.09), 1.1),
        (0.17, clank((420, 760, 1320), 0.045, 0.7, 1.6), 0.8),
        (0.10, shine(9, 1046, 4186, 0.42), 0.55),
        (0.16, chord((523, 659, 784, 1046), 1.0, 0.28), 1.5)), 0.9, 0.35, 6000))
    # Two heavy catches, a piston, and a low chord with an edge.
    save("done_crate", room(mix(
        (0, clank((900, 1500, 2600), 0.022, 1.0, 1.6)),
        (0.09, clank((820, 1400, 2400), 0.022, 1.0, 1.6)),
        (0.13, hiss(0.5, 0.13), 0.7),
        (0.15, thud(58, 0.14), 1.6),
        (0.30, clank((260, 480, 930, 1700), 0.07, 0.8, 2.2), 1.1),
        (0.32, drive(chord((147, 220, 294, 440), 1.0, 0.30, 3.0), 3), 0.55)), 1.0, 0.4, 4500))
    save("leap", mix(whoosh(0.30, 700, 6000, 0.25), (0.0, fade(sweep(0.25, 380, 1250, 0.09), 0.08, 0.004) * 0.6), (0.03, shine(4, 1568, 3136, 0.14, 0.05) * 0.4)))
    save("settle_chip", mix(bell(1568, 0.6, 0.15, 2.76, 1.6), (0.07, bell(2093, 0.5, 0.12, 2.76, 1.2) * 0.7), (0.0, thud(170, 0.03) * 0.7)))
    save("settle_gun", mix(clank((640, 1180, 2100), 0.035, 0.9, 1.8), (0.10, clank((760, 1400, 2500), 0.022, 0.7) * 0.5)))
    save("settle_health", mix(blub(420, 0.16), (0.08, blub(560, 0.14) * 0.7)))
    for i in range(1, 4):
        p = [2350, 2640, 2093][i - 1]
        save("coin_%d" % i, mix(bell(p, 0.35, 0.075, 1.5, 0.9), (0.028, bell(p * 1.5, 0.35, 0.09, 1.5, 0.7) * 0.8), (0, clank((p * 1.9, p * 2.6), 0.008, 0.5, 0) * 0.4)))
    save("done_gun", mix(fade(band(noise(0.14), 500, 3000), 0.04, 0.02) * 0.6, (0.05, clank((900, 1700, 3000), 0.026, 1.0, 1.6)), (0.16, clank((1300, 2400, 4100), 0.022, 0.9) * 0.9)))
    save("done_lift", mix(clank((1300, 2300), 0.012, 0.8, 1.4), (0.05, bell(988, 0.4, 0.10, 2, 1) * 0.6)))

    # The bar: one short step up, and one that falls back.
    save("notch", mix(clank((2600, 4100), 0.006, 0.5, 0.4) * 0.6, bell(880, 0.14, 0.030, 2.0, 1.4)))
    save("notch_back", mix(fade(sweep(0.12, 700, 330, 0.03), 0.03, 0.002), hiss(0.06, 0.012, 1500, 5000) * 0.3))

    # What you hear while you work, and when it is done.
    ok = lambda *p: mix(*[(i * 0.075, bell(q, 0.7, 0.17, 2.0, 1.6)) for i, q in enumerate(p)])
    save("work_valve", mix(drive(np.sin(TAU * np.cumsum(330 + 60 * np.sin(TAU * 9 * t(0.24))) / R + 2 * np.sin(TAU * 71 * t(0.24))), 3) * np.sin(np.pi * t(0.24) / 0.24) * 0.35, (0.06, clank((520, 980, 1750), 0.025, 0.8, 1.5) * 0.7)))
    save("done_valve", room(mix(clank((240, 430, 800), 0.09, 0.8, 2.4), (0.04, hiss(0.9, 0.30, 700, 5000) * 0.6), (0.12, ok(392, 523) * 0.6)), 0.8, 0.35))
    for i in range(1, 4):
        save("work_terminal_%d" % i, mix(*[(k * 0.045 + rng.uniform(0, 0.012), clank((rng.uniform(1900, 2700), 3600), 0.006, 0.9) * rng.uniform(0.5, 1)) for k in range(4)], (0.02, crush(beeps([rng.choice([1320, 1480, 1760, 1980]) for _ in range(3)], 0.05, 0.03), 4, 4) * 0.5)))
    save("done_terminal", room(mix(crush(beeps([1047, 1319, 1568, 2093, 2637, 3136], 0.045, 0.045), 3, 5) * 0.6, (0.27, ok(784, 1175) * 0.8)), 0.5, 0.3))
    save("work_seal", mix(hum(0.34, 110, 165) * 0.6, (0.05, crackle(0.25, 70) * 0.5)))
    save("done_seal", room(mix(*[(rng.uniform(0, 0.16), bell(rng.uniform(1400, 4200), 0.7, 0.10, 2.76, 2.0) * rng.uniform(0.3, 0.8)) for _ in range(14)], hiss(0.4, 0.07, 3000, 12000) * 1.2, (0, thud(64, 0.16) * 1.8), (0.03, hum(0.7, 220, 55) * 0.5)), 1.1, 0.45))
    save("work_vault", mix(*[(k * 0.05, clank((1500 + 90 * k, 2700), 0.007, 0.8, 0.8) * 0.8) for k in range(4)], (0.0, servo_motor(0.26) * 0.35)))
    save("done_vault", room(mix(clank((300, 560, 1050), 0.06, 0.9, 2.2), (0.14, clank((260, 500, 900), 0.06, 0.9, 2.2)), (0.28, groan(0.9, 70) * 0.35), (0.34, thud(46, 0.2) * 1.8), (0.45, shine(7, 784, 3136, 0.35) * 0.5)), 1.3, 0.5, 3500))
    save("work_bomb", mix(beeps([1980], 0.1, 0.045) * 0.7, (0.09, clank((2900, 4600), 0.010, 0.9) * 0.8)))
    save("done_bomb", mix(clank((3100, 5000), 0.012, 1.0), (0.06, fade(sweep(0.9, 1900, 160, 0.22), 0.30, 0.004) * 0.5), (0.36, ok(523, 659, 988) * 0.8)))
    save("work_prisoner", mix(*[(k * 0.07, band(noise(0.06), 1800, 7000) * np.sin(np.pi * t(0.06) / 0.06) * 0.7) for k in range(4)], (0.05, clank((760, 1380, 2300), 0.02, 0.6) * 0.5)))
    save("done_prisoner", room(mix(clank((520, 940, 1700, 2900), 0.06, 0.9, 1.8), (0.11, clank((430, 820, 1500), 0.05, 0.9, 1.8) * 0.8), (0.26, groan(0.5, 120) * 0.3), (0.30, ok(440, 554, 659) * 0.7)), 0.8, 0.35))
    save("work_relay", mix(crackle(0.22, 120) * 0.9, (0.02, clank((1250, 2300), 0.014, 0.9) * 0.6), (0.0, hum(0.22, 118, 112) * 0.3)))
    save("done_relay", room(mix(clank((480, 880, 1600), 0.05, 1.0, 2.0), (0.03, crackle(0.45, 160) * 0.8), (0.07, fade(sweep(1.3, 880, 45, 0.35), 0.5, 0.004) * 0.8), (0.75, thud(50, 0.12) * 1.2)), 0.9, 0.4))
    save("work_idol", room(voice(0.42, [92, 110, 86], "uo", 0.7, 0.8) * 0.8, 0.8, 0.6, 2200))
    save("work_bench", mix(crackle(0.30, 220) * 1.0, (0, band(noise(0.30), 3500, 9000) * np.sin(np.pi * t(0.30) / 0.30) * 0.5), hum(0.30, 100, 100) * 0.25))
    save("done_bench", room(mix(clank((520, 1040, 1900), 0.09, 0.8, 2.0), (0.16, clank((610, 1220, 2200), 0.09, 0.8, 1.6)), (0.20, hiss(0.7, 0.2) * 0.5), (0.22, drive(chord((196, 294, 392, 587), 1.0, 0.32, 2.4), 2) * 0.8)), 0.9, 0.35))
    save("work_creature", mix(*[(k * 0.07, blub(rng.uniform(240, 620), 0.12)) for k in range(4)], (0.04, voice(0.14, [620, 840], "ui", 0.3, 1.5) * 0.25)))
    save("done_creature", mix(whoosh(0.22, 500, 4000, 0.4) * 0.8, (0.14, voice(0.22, [560, 900, 760], "uie", 0.25, 1.6) * 0.45), (0.24, ok(587, 740, 880, 1175) * 0.8)))
    save("work_camera", crush(mix(beeps([1568, 1175, 1976, 1319], 0.045, 0.032) * 0.8, crackle(0.2, 40) * 0.3), 4, 4))
    save("done_camera", mix(crush(beeps([659, 988, 1319, 1976], 0.06, 0.055), 3, 5) * 0.6, (0.20, servo_motor(0.4) * 0.4), (0.26, ok(988, 1319) * 0.7)))
    save("work_reactor", mix(clank((420, 800, 1450), 0.03, 0.9, 1.8) * 0.8, (0.08, hum(0.26, 90, 150) * 0.5)))
    save("done_reactor", room(mix(clank((330, 610, 1150), 0.05, 1.0, 2.2), (0.16, beeps([880, 880, 1760], 0.11, 0.06) * 0.7), (0.45, hum(0.9, 60, 210) * 0.8)), 0.8, 0.35))
    save("work_dock", mix(servo_motor(0.30) * 0.5, (0.02, clank((480, 900), 0.025, 0.7, 1.6) * 0.6)))
    save("done_dock", room(mix(clank((220, 410, 780), 0.09, 0.9, 2.6), (0.08, hiss(0.9, 0.25, 900, 6000) * 0.7), (0.25, sum_bubbles(6) * 0.4)), 0.8, 0.35))
    save("work_revive", mix(thud(62, 0.06), (0.13, thud(54, 0.05) * 0.8), (0.05, bell(660, 0.2, 0.05, 2, 1) * 0.35)))
    save("done_revive", mix(hum(0.35, 120, 480) * 0.5, (0.24, thud(70, 0.08) * 1.2), (0.26, ok(523, 784, 1046) * 0.8)))

    # The alarm. First the switch and the first cry, then the horns that go on.
    def horn(seconds, low, high):
        time = t(seconds)
        line = low + (high - low) * np.minimum(1, time / (seconds * 0.55))
        phase = np.cumsum(line) / R
        saw = sum(np.sin(TAU * phase * k) / k for k in range(1, 9))
        two = sum(np.sin(TAU * phase * 1.498 * k) / k for k in range(1, 7))
        return band(drive(saw + 0.6 * two, 2.5), 260, 3600) * np.minimum(1, time / 0.02) * np.minimum(1, (seconds - time) / 0.09)
    save("alarm_start", room(mix(clank((900, 1700), 0.03, 1.0, 1.6), (0.06, horn(0.62, 330, 660)), (0.74, horn(0.62, 330, 660))), 1.3, 0.5, 3200))
    s = 2.0
    save("alarm_loop", loop(mix(np.zeros(int(s * R)), (0.02, horn(0.72, 311, 587)), (1.02, horn(0.72, 311, 587))) , s), 0.6)
    save("alarm_stop", mix(clank((700, 1300), 0.03, 0.9, 1.6), (0.02, fade(sweep(0.9, 620, 90, 0.2), 0.28, 0.004) * 0.8)))
    save("spot", drive(np.sin(TAU * 1480 * t(0.075)) * np.minimum(1, t(0.075) / 0.002) * np.minimum(1, (0.075 - t(0.075)) / 0.02), 2.5))
    save("smash", mix(*[(rng.uniform(0, 0.14), bell(rng.uniform(2200, 6200), 0.3, 0.05, 2.76, 2.5) * rng.uniform(0.3, 0.9)) for _ in range(12)], hiss(0.25, 0.04, 2500, 12000) * 1.4, (0.04, crackle(0.5, 90) * 0.6), (0, clank((700, 1300), 0.03, 1.0, 1.4) * 0.7)))


# ---- black chips, and what lives deeper

def splashy(seconds):
    return fade(band(noise(seconds), 500, 6000), seconds / 4, 0.01) + blubs(4, seconds)[:int(seconds * R)] * 0.5


def deep():
    # Two coins that fly in, and hit each other. Under it a choir that nobody should hear.
    save("black_fly", mix(whoosh(0.45, 400, 7000, 0.93), whoosh(0.45, 200, 1500, 0.93) * 0.7, fade(sweep(0.45, 180, 900, 0.3), 0.6, 0.2) * 0.25))
    save("black_crash", room(mix(
        clank((720, 1310, 2290, 3480), 0.10, 1.0, 2.4) * 1.2,
        (0.0, thud(41, 0.26) * 2.6),
        (0.01, hiss(0.7, 0.14, 1800, 12000) * 0.9),
        *[(0.03 + rng.uniform(0, 0.25), bell(rng.uniform(1800, 5200), 0.6, 0.09, 2.76, 2.2) * rng.uniform(0.2, 0.5)) for _ in range(10)]), 1.8, 0.6, 4200))
    choir = sum(voice(2.4, [p, p * 1.01, p * 0.995, p], "uoa", 0.12, 0.95) * loud for p, loud in ((73.4, 1), (110, 0.8), (146.8, 0.7), (174.6, 0.6), (220, 0.35)))
    save("black", room(mix((0, choir * 0.35), (0.40, drive(chord((73.4, 146.8, 220, 349.2, 440), 2.2, 0.7, 3.5), 3) * 0.7), (0.40, thud(36, 0.3) * 1.6)), 2.2, 0.7, 2600))
    for i in range(1, 3):
        save("power_line_%d" % i, mix(crackle(0.42, 210), drive(np.sin(TAU * 100 * t(0.42) + 5 * np.sin(TAU * 50 * t(0.42))), 7) * np.exp(-t(0.42) / 0.16) * 0.7, (0.02, fade(sweep(0.3, 2400, 300, 0.05), 0.07) * 0.4)))
        save("tesla_%d" % i, mix(hum(0.22, 90, 420) * 0.45, (0.10, crackle(0.35, 260) * 1.2), (0.10, clank((1900, 3300), 0.02, 1.0) * 0.4), (0.11, thud(70, 0.05))))
        v = (1, 1.12)[i - 1]
        save("hive_%d" % i, mix(drive(np.sin(TAU * np.cumsum(230 * v + 900 * np.exp(-t(0.13) / 0.02)) / R) * (1 + np.sin(TAU * 170 * t(0.13))), 4) * np.exp(-t(0.13) / 0.035), fade(band(noise(0.1), 2500, 9000), 0.012) * 0.8))
    save("smart", mix(bell(2490, 0.5, 0.10, 1.5, 1.8), (0.0, fade(sweep(0.28, 900, 3300, 0.07), 0.09, 0.002) * 0.7), (0.05, bell(3730, 0.4, 0.08, 1.5, 1.2) * 0.6)))
    save("plague", room(mix(fade(band(noise(0.4), 200, 1600), 0.07, 0.003) * 1.8, *[(rng.uniform(0, 0.28), blub(rng.uniform(120, 420), rng.uniform(0.08, 0.16)) * rng.uniform(0.5, 1)) for _ in range(9)], (0.03, voice(0.5, [140, 90, 60], "xou", 0.9, 0.7) * 0.6), (0, thud(60, 0.09) * 1.4)), 0.7, 0.35, 2600))
    save("overclock", room(mix(fade(sweep(1.1, 880, 55, 0.28), 0.6, 0.003), (0.0, thud(48, 0.25) * 1.8), (0.10, drive(sweep(0.9, 440, 27, 0.3), 4) * np.exp(-t(0.9) / 0.4) * 0.4), (0.0, hiss(0.5, 0.1, 3000, 11000) * 0.6)), 1.1, 0.5))
    save("overclock_end", mix(whoosh(0.5, 300, 5000, 0.8), (0.0, fade(sweep(0.5, 70, 620, 0.2), 0.5, 0.05) * 0.6), (0.42, thud(80, 0.05))))
    # The black market: a shutter that rattles, a voice from under a hat, and coins.
    rattle = mix(*[(0.045 * i, clank((620 + 45 * (i % 4), 1180, 2300 + 60 * i), 0.014, 1.0) * rng.uniform(0.5, 0.9)) for i in range(15)])
    save("market_open", room(mix(rattle, (0.0, band(noise(0.7), 300, 1800) * np.minimum(1, t(0.7) / 0.05) * np.minimum(1, (0.7 - t(0.7)) / 0.1) * 0.35), (0.70, clank((380, 720, 1400), 0.05, 0.9, 1.8)), (0.95, bell(1568, 0.9, 0.22, 2.0, 1.5) * 0.6), (1.10, bell(2093, 0.9, 0.22, 2.0, 1.5) * 0.5)), 1.0, 0.35))
    save("market_shut", room(mix(rattle[::-1], (0.62, clank((260, 520, 1100), 0.07, 1.0, 2.2) * 1.4), (0.62, thud(58, 0.08))), 0.8, 0.35))
    save("done_market", room(mix(voice(0.75, [92, 118, 84, 96], "uoae", 0.75, 0.72), (0.05, sum_bubbles(5) * 0.35), (0.5, bell(1318, 0.5, 0.12, 2.0, 1.4) * 0.35)), 0.6, 0.3))
    save("buy", mix(clank((900, 1700), 0.02, 0.8) * 0.6, *[(0.05 + 0.055 * i, bell(p, 0.35, 0.07, 1.5, 2.0) * 0.6) for i, p in enumerate((1760, 2217, 1976, 2637))], (0.30, clank((520, 1040, 2080), 0.04, 0.9, 1.6)), (0.32, bell(2637, 0.6, 0.16, 2.0, 1.2) * 0.5)))
    save("chart", mix(hiss(0.16, 0.05, 1500, 7000) * 0.7, (0.03, band(noise(0.12), 700, 3000) * np.exp(-t(0.12) / 0.03) * 0.7), (0.10, bubble(820) * 0.4)))
    for i in range(1, 5):
        v = 1 + (i - 2.5) * 0.02
        save("shot_harpoon_%d" % i, room(mix(shot(0.012, (900, 6000), 0.045, (170 * v, 50), 0.075, [(0.03, (1700 * v, 3100, 5200), 0.5)], 0.7, 0.4, 2.6) * 0.8, (0.0, drive(np.sin(TAU * np.cumsum(620 * v * np.exp(-t(0.35) / 0.12) + 90) / R), 2) * np.exp(-t(0.35) / 0.09) * 0.7), (0.02, fade(band(noise(0.3), 2500, 11000), 0.05, 0.2) * 0.5)), 0.8, 0.3))
        save("shot_launcher_%d" % i, room(mix(np.sin(TAU * np.cumsum(230 * v * np.exp(-t(0.28) / 0.06) + 62) / R) * np.exp(-t(0.28) / 0.07) * 1.9, (0.0, fade(band(noise(0.18), 200, 2200), 0.002, 0.10) * 1.2), (0.03, clank((620 * v, 1400, 2300), 0.04, 0.8) * 0.4)), 0.9, 0.45))
    for i in range(1, 3):
        save("stick_%d" % i, mix(thud(120 + 20 * i, 0.05), clank((760 + 90 * i, 1900, 3300), 0.10, 1.0, 1.5) * 0.8))
        save("clink_%d" % i, clank((1500 + 240 * i, 2900, 4700), 0.05, 0.9, 1.3))
    save("reel", mix(*[(0.028 * k, clank((1800 + 40 * k, 3600), 0.008, 0.7) * 0.5) for k in range(16)], (0.0, fade(band(noise(0.5), 1200, 6000), 0.1, 0.25) * 0.4)))
    # The core of a heist: it hums and rings like glass.
    save("work_cradle", mix(clank((520, 990, 1700), 0.03, 0.8, 1.6) * 0.7, (0.03, hum(0.24, 160, 320) * 0.5)))
    save("done_cradle", room(mix(clank((300, 560, 1050), 0.06, 0.9, 2.2), (0.10, fade(sweep(0.7, 110, 620), 0.05, 0.3) * 0.5), (0.45, bell(784, 0.8, 0.3, 2.76, 1.6))), 0.9, 0.4))
    save("done_core", mix(bell(784, 0.5, 0.16, 2.76, 1.6), (0.02, hum(0.4, 140, 420) * 0.4)))
    save("settle_core", mix(thud(80, 0.07), (0.02, bell(587, 0.7, 0.2, 2.76, 1.4) * 0.8)))
    save("work_hatch", mix(clank((380, 720, 1300), 0.035, 0.9, 1.8) * 0.8, (0.06, hiss(0.2, 0.10, 800, 5000) * 0.4)))
    save("done_hatch", room(mix(clank((260, 480, 900), 0.08, 0.9, 2.2), (0.12, hiss(0.7, 0.2, 700, 5000) * 0.5), (0.25, bell(1175, 0.8, 0.3, 2.76, 1.6))), 0.9, 0.4))
    # The second half of a boss: it breaks open, a wall of water, a great lamp that turns, iron from the roof, and blades.
    save("change", room(mix(voice(1.5, [95, 190, 150, 60], "aoxa", 0.95, 1.7) * 1.1, (0.0, thud(40, 0.3) * 1.8), (0.0, fade(band(noise(1.4), 200, 5000), 0.02, 1.2) * 0.6), (0.18, clank((210, 480, 830), 0.12, 1.0) * 0.8), (0.0, drive(sweep(1.4, 60, 240, 1.2), 4) * np.minimum(1, t(1.4) / 0.4) * np.minimum(1, (1.4 - t(1.4)) / 0.3) * 0.35)), 1.6, 0.4, 3200))
    save("tide", mix(fade(band(noise(1.5), 120, 2600), 0.25, 1.0) * 1.1, (0.0, blubs(16, 1.3, 70, 300) * 0.8), (0.05, fade(band(noise(1.2), 2500, 9000), 0.35, 0.7) * 0.4), (0.0, thud(52, 0.2) * 1.2)))
    save("sweep", mix(np.sin(TAU * np.cumsum(120 + 60 * np.minimum(1, t(4.2) / 0.5)) / R) * (0.6 + 0.4 * np.sin(TAU * 8 * t(4.2))) * np.minimum(1, t(4.2) / 0.3) * np.minimum(1, (4.2 - t(4.2)) / 0.5) * 0.6, (0.0, fade(band(noise(4.2), 1500, 7000), 0.4, 0.6) * 0.12), (0.0, clank((900, 1900), 0.06, 0.9) * 0.6)))
    for i in range(1, 3):
        save("anchor_%d" % i, room(mix(thud(38 + 5 * i, 0.22) * 1.8, clank((160 + 20 * i, 390, 710, 1330), 0.35, 1.0, 1.4) * 0.9, (0.04, fade(band(noise(0.6), 100, 3000), 0.005, 0.5) * 0.7), (0.15, clank((900, 1700), 0.05, 0.8) * 0.35)), 1.0, 0.35))
    save("feather", mix(*[(0.05 * i, clank((1900 + 160 * i, 3300 + 210 * i), 0.09, 0.9, 1.3) * 0.5) for i in range(9)]))
    for i in range(1, 4):
        save("whip_%d" % i, mix(fade(band(noise(0.22), 1800 + 300 * i, 9000), 0.03, 0.16) * 0.9, (0.0, clank((2600 + 200 * i, 4300), 0.03, 0.7) * 0.4)))
    # A torch that spits, a plate that comes off, a mine that counts, and what lives in the canals.
    for i in range(1, 4):
        save("weld_%d" % i, mix(crackle(0.22, 330) * 0.9, drive(np.sin(TAU * (118 + 6 * i) * t(0.22)), 6) * np.minimum(1, (0.22 - t(0.22)) / 0.08) * 0.30, band(noise(0.22), 3500, 12000) * np.minimum(1, (0.22 - t(0.22)) / 0.1) * 0.35))
    save("plate", room(mix(clank((840, 1530, 2710), 0.07, 1.0, 1.7), (0.03, clank((1210, 2320), 0.05, 0.9) * 0.6), (0.11, clank((690, 1480), 0.05, 0.9) * 0.45), (0, thud(90, 0.05))), 0.4, 0.25))
    save("mine", mix(drive(np.sin(TAU * 1480 * t(0.07)), 2) * np.exp(-t(0.07) / 0.03), (0.0, clank((2600, 4100), 0.01, 0.7) * 0.5), (0.0, bubble(700) * 0.3)))
    save("eel", room(mix(voice(0.95, [70, 58, 96, 48], "oxau", 0.95, 1.5), (0.0, blubs(9, 0.9, 80, 240) * 0.7), (0.05, fade(band(noise(0.7), 300, 1500), 0.3, 0.15) * 0.7)), 1.0, 0.45, 1800))
    for i in range(1, 3):
        save("eel_bite_%d" % i, mix(clank((430 + 60 * i, 900, 1700), 0.018, 1.0) * 1.1, (0.0, thud(74, 0.06) * 1.2), (0.02, splashy(0.30) * 0.8), (0.0, voice(0.2, [110, 70], "xo", 0.95, 1.3) * 0.5)))
    # Someone with a name: a horn from far away, a heartbeat, and a blade.
    horn = sum(drive(sweep(1.9, p * 0.97, p, 0.12), 2.6) * loud for p, loud in ((65.4, 1), (98, 0.7), (92.5, 0.55), (130.8, 0.35))) * np.minimum(1, t(1.9) / 0.10) * np.minimum(1, (1.9 - t(1.9)) / 0.9)
    save("hunter", room(mix(horn * 0.5, (0.0, thud(44, 0.2) * 1.6), (0.55, thud(44, 0.2) * 1.3), (1.05, bell(3100, 0.9, 0.25, 1.48, 2.2) * 0.35), (1.05, hiss(0.5, 0.12, 4000, 13000) * 0.4)), 2.0, 0.6, 2600))
    save("echo", mix(clank((1700, 3100), 0.02, 0.8) * 0.6, (0.02, bell(1244, 0.35, 0.07, 1.41, 3) * 0.7), (0.10, bell(1244, 0.3, 0.05, 1.41, 3) * 0.35)))
    # The bowl with your health: a sharp crack in thick glass, and a first gush of water.
    for i in range(1, 4):
        save("bowl_crack_%d" % i, mix(crackle(0.10, 260) * 1.2, (0.0, clank((2100 + 240 * i, 3900 + 310 * i, 6100), 0.018, 0.9, 1.5)), (0.03, bell(2600 + 350 * i, 0.28, 0.05, 2.76, 2.2) * 0.45), (0.05, splashy(0.32) * 0.45), (0.10, blubs(4, 0.3, 160, 420) * 0.3)))


def save(name, x, peak=0.93, rate=R):
    """Loops keep their edges. Everything else gets a short fade so that it never clicks."""
    if WANTED and not any(name.startswith(w) for w in WANTED):
        return
    x = np.asarray(x, float)
    x = x - np.mean(x)
    if peak == 0.93:
        big = np.nonzero(np.abs(x) > np.max(np.abs(x)) * 0.002)[0]
        x = x[max(0, big[0] - 20):big[-1] + 1]
        n = min(len(x) // 4, int(0.03 * R))
        x[-n:] *= np.linspace(1, 0, n)
    if rate != R:
        spots = np.arange(int(len(x) * rate / R)) * R / rate
        x = np.interp(spots, np.arange(len(x)), x)
    x = x / np.max(np.abs(x)) * peak
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(rate)
        f.writeframes((x * 32000).astype("<i2").tobytes())
    print("%-18s %5.2f s" % (name, len(x) / rate))


GROUPS = {"guns": guns, "fights": fights, "machines": machines, "places": places, "music": music, "things": things, "deep": deep}
words = sys.argv[1:]
WANTED = [w for w in words if w not in GROUPS]
for name, make in GROUPS.items():
    if WANTED or not words or name in words:
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        make()
