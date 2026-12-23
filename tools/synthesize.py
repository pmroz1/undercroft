"""Rebuild original mono sound effects and seamless ambience with Python 3."""
import math
import random
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "sound"
RATE = 22050
TAU = math.tau
rng = random.Random(173)
OUT.mkdir(parents=True, exist_ok=True)


def save(name, samples):
    gain = 28900 / max(abs(v) for v in samples)
    with wave.open(str(OUT / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        stream.writeframes(b"".join(struct.pack("<h", int(v * gain)) for v in samples))


def tone(buf, start, duration, freq, gain, decay, attack=0.005, bend=0):
    for i in range(int(duration * RATE)):
        t = i / RATE
        vol = min(t / attack, 1, (duration - t) / 0.06) * math.exp(-decay * t)
        phase = TAU * (freq * t + bend * (1 - math.exp(-20 * t)) / 20)
        buf[(int(start * RATE) + i) % len(buf)] += math.sin(phase) * vol * gain


def noise(buf, time, duration, power, cutoff, rise):
    low = 0
    for i in range(int(duration * RATE)):
        t = i / RATE
        low += (rng.uniform(-1, 1) - low) * cutoff
        vol = min(1.0, t / rise) * (1 - t / duration) ** 2
        buf[(int(time * RATE) + i) % len(buf)] += low * power * vol


def effect(name, length, notes, grit, lowpass, rise):
    buf = [0.0] * int(length * RATE)
    noise(buf, 0, min(length, 0.52), grit, lowpass, rise)
    for start, freq, gain, decay, bend in notes:
        tone(buf, start, length - start, freq, gain, decay, 0.004, bend)
    save(name, buf)


effect("step", 0.24, [(0, 87, .31, 32, 52)], 1, .27, .01)
effect("swing", .4, [(0, 138, .024, 6, 426)], 1.2, .095, .14)
effect("hit", .39, [(0, 85, .5, 15, 126), (.016, 284, .15, 21, 21)], 1, .46, .009)
effect("hurt", .59, [(0, 64, .54, 6, 77), (.018, 48, .3, 5, 44)], 1.4, .18, .007)
effect("block", .69, [(0, f, .3, d, 0) for f,d in [(562, 8), (947, 9), (1284, 17), (160, 16)]], 1, .8, .006)
effect("parry", 1.36, [(0, f, .25, d, 0) for f,d in [(786, 4), (1183, 5), (2340, 8), (478, 5), (92, 14)]], .9, .92, .005)
effect("tell", .53, [(0, 133, .14, 5, -74), (0, 311, .096, 8, -102)], .98, .21, .22)
effect("loot", 1.54, [(i*.105, f, .2, 4.7, 0) for i,f in enumerate((440, 659, 880, 1108))], .18, .28, .01)
effect("bell", 4, [(0, f, .24, d, 0) for f,d in [(146, 1.1), (292, 1.3), (437, 1.7), (586, 2), (711, 2.8), (840, 4)]], .46, .2, .006)
for town in (True, False):
    buf = [0.0] * (24 * RATE)
    for i in range(12):
        noise(buf, 2 * i, 7, .52, .022, 2.1)
        freq = [73.42, 110, 146.83, 164.81, 130.81, 110][i % 6] if town else [55, 82.4, 56.3, 110][i % 4]
        tone(buf, 2 * i, 8, freq, .125, .24, 2.7)
    if town:
        for i, note in enumerate((0, 7, 12, 14, 15, 14, 10, 7, 3, 7, 12, 19, 17, 15, 14, 7)):
            pitch = 146.83 * 2 ** (note / 12)
            tone(buf, i*1.5, 4, pitch, .21, 1.4, .026)
            tone(buf, i*1.5, 3, pitch*2.003, .075, 2.9)
            tone(buf, i*1.5+.43, 3, pitch*1.497, .041, 1.2)
    else:
        for i in range(13):
            tone(buf, rng.uniform(0, 24), 1.55, rng.uniform(493, 682), .018, 3.8, .014, -248)
    save("town" if town else "depth", buf)
