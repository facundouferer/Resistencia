"""Original music and sound effects, synthesised from scratch. Run: python3 tools/audio.py [name...]"""
import array
import math
import os
import random
import sys
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "audio")
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
TAU = 2 * math.pi


def hz(note):
    semitone = STEPS[note[0]] + (1 if "#" in note else -1 if "b" in note else 0)
    return 440.0 * 2 ** ((semitone + 12 * (int(note[-1]) + 1) - 69) / 12)


class Track:
    """Mono buffer. Notes wrap around the end, so music loops without a seam."""

    def __init__(self, seconds):
        self.n = int(seconds * RATE)
        self.b = [0.0] * self.n

    def add(self, start, samples, gain=1.0):
        i, n, b = int(start * RATE), self.n, self.b
        for k, value in enumerate(samples):
            b[(i + k) % n] += value * gain

    def echo(self, delay, amount):
        d, b, n = int(delay * RATE), self.b, self.n
        dry = b[:]
        for i in range(n):
            b[i] += dry[i - d] * amount + dry[i - 2 * d] * amount * amount

    def save(self, name, peak=0.8):
        top = max(1e-6, max(abs(v) for v in self.b))
        data = array.array("h", (int(math.tanh(v / top * 1.25) / math.tanh(1.25) * peak * 32767) for v in self.b))
        with wave.open(f"{OUT}/{name}.wav", "wb") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes(data.tobytes())


def envelope(i, n, attack, release):
    a, r = int(attack * RATE) + 1, int(release * RATE) + 1
    return min(1.0, i / a, max(0.0, (n - i) / r))


def accordion(f, seconds):
    """Two slightly detuned reeds with a gentle tremolo."""
    n = int(seconds * RATE)
    w1, w2 = TAU * f / RATE, TAU * f * 1.006 / RATE
    out = []
    for i in range(n):
        a, b = i * w1, i * w2
        v = math.sin(a) + 0.5 * math.sin(2 * a) + 0.33 * math.sin(3 * b) + 0.6 * math.sin(b) + 0.16 * math.sin(5 * a)
        out.append(v * 0.4 * envelope(i, n, 0.018, 0.05))
    return out


def brass(f, seconds):
    n, w = int(seconds * RATE), TAU * f / RATE
    out = []
    for i in range(n):
        bright = 1.1 + 2.2 * math.exp(-i / (0.09 * RATE))
        vibrato = 0.12 * math.sin(i * TAU * 5.5 / RATE) if i > 0.15 * RATE else 0.0
        out.append(math.sin(i * w + vibrato + bright * math.sin(i * w)) * 0.8 * envelope(i, n, 0.01, 0.04))
    return out


def pluck(f, seconds):
    n, w = int(seconds * RATE), TAU * f / RATE
    return [math.sin(i * w + 1.6 * math.exp(-i / (0.05 * RATE)) * math.sin(3 * i * w)) * math.exp(-i / (0.22 * RATE)) * envelope(i, n, 0.002, 0.03) for i in range(n)]


def bass(f, seconds):
    n, w = int(seconds * RATE), TAU * f / RATE
    return [math.sin(i * w + 1.5 * math.exp(-i / (0.12 * RATE)) * math.sin(i * w)) * math.exp(-i / (0.6 * RATE)) * envelope(i, n, 0.004, 0.03) for i in range(n)]


def pad(f, seconds):
    n, w = int(seconds * RATE), TAU * f / RATE
    return [(math.sin(i * w) + math.sin(i * w * 1.004) + 0.3 * math.sin(2 * i * w)) * 0.35 * envelope(i, n, seconds * 0.3, seconds * 0.35) for i in range(n)]


def sweep(f1, f2, seconds, shape="sine", curve=1.0):
    n, phase, out = int(seconds * RATE), 0.0, []
    for i in range(n):
        phase += (f1 + (f2 - f1) * (i / n) ** curve) / RATE
        v = math.sin(TAU * phase) if shape == "sine" else (1.0 if phase % 1 < 0.5 else -1.0) * 0.6
        out.append(v * envelope(i, n, 0.003, seconds * 0.6))
    return out


def noise(seconds, low, high=0.0, decay=None, rng=random.Random(4)):
    """Noise through a low-pass (`low`, 0..1) and an optional high-pass."""
    n, a, b, out = int(seconds * RATE), 0.0, 0.0, []
    decay = decay or seconds / 4
    for i in range(n):
        a += (rng.uniform(-1, 1) - a) * low
        b += (a - b) * high
        out.append((a - b) * math.exp(-i / (decay * RATE)) * envelope(i, n, 0.002, 0.01))
    return out


KICK = sweep(150, 42, 0.16, curve=0.4)
SNARE = [a + b for a, b in zip(noise(0.16, 0.8, 0.15, 0.045), sweep(210, 160, 0.16))]
HAT = noise(0.05, 1.0, 0.7, 0.012)
TOM = sweep(170, 80, 0.22, curve=0.5)
CLAVE = [v * math.exp(-i / (0.02 * RATE)) for i, v in enumerate(sweep(1800, 1750, 0.07))]


def melody(t, voice, text, beat, start=0.0, gain=1.0, gate=0.92, cache={}):
    """Notes are written as NAME:beats, with - for a rest."""
    at = start
    for token in text.split():
        note, _, length = token.partition(":")
        beats = float(length or 1)
        if note != "-":
            key = (voice, note, beats, beat, gate)
            if key not in cache:
                cache[key] = voice(hz(note), beats * beat * gate)
            t.add(at * beat, cache[key], gain)
        at += beats
    return at


def drums(t, beat, bars, per_bar, **patterns):
    sounds = {"kick": (KICK, 1.0), "snare": (SNARE, 0.75), "hat": (HAT, 0.5), "tom": (TOM, 0.8), "clave": (CLAVE, 0.4)}
    for name, pattern in patterns.items():
        sound, gain = sounds[name]
        step = per_bar / len(pattern)
        for bar in range(bars):
            for i, mark in enumerate(pattern):
                if mark != ".":
                    t.add((bar * per_bar + i * step) * beat, sound, gain * (1.0 if mark == "x" else 0.45))


CHORDS = {"Am": "A2 C4 E4 A4", "E7": "E2 B3 D4 G#4", "Dm": "D3 D4 F4 A4", "G": "G2 B3 D4 G4", "C": "C3 C4 E4 G4", "F": "F2 C4 F4 A4", "Em": "E2 B3 E4 G4", "D": "D3 D4 F#4 A4", "B7": "B2 B3 D#4 A4", "A7": "A2 C#4 G4 A4"}


def chamame(t, beat, chords, comp, lead, tune, drum=True):
    """Six eighths per bar: the bass counts three while the melody counts two."""
    for bar, name in enumerate(chords):
        root, *rest = CHORDS[name].split()
        at = bar * 6
        fifth = rest[1][:-1] + "3" if name != "E7" else "B2"
        for i, note in enumerate((root, fifth, root)):
            melody(t, bass, f"{note}:1.7", beat, at + i * 2, 0.75)
        for offset in (1, 3, 5):
            for note in rest:
                melody(t, comp, f"{note}:0.8", beat, at + offset, 0.13)
    melody(t, lead, tune, beat, 0, 0.55)
    if drum:
        drums(t, beat, len(chords), 6, kick="x..x..", snare="..o..x", hat="xoxoxo", clave="x.x..x")


CITY = """E5:2 A5:1 A5:2 G#5:1 A5:2 B5:1 C6:3 B5:2 A5:1 G#5:2 F5:1 E5:6
E5:2 G#5:1 B5:2 D6:1 C6:2 B5:1 A5:3 C6:1 B5:1 A5:1 G#5:1 A5:1 B5:1 A5:6
C6:2 C6:1 C6:2 D6:1 E6:2 D6:1 C6:3 B5:2 B5:1 B5:2 C6:1 D6:2 C6:1 B5:3
A5:2 F5:1 D5:2 F5:1 E5:2 A5:1 C6:3 B5:1 A5:1 G#5:1 F5:1 E5:1 D5:1 A5:5 -:1"""
CITY_CHORDS = "Am Am E7 E7 E7 Am E7 Am C C G G Dm Am E7 Am".split()


def music(name):
    if name in ("title", "city"):
        beat = 0.2 if name == "title" else 0.148
        t = Track(beat * 6 * 16 * (1 if name == "title" else 2))
        if name == "title":
            chamame(t, beat, CITY_CHORDS, pluck, accordion, CITY, drum=False)
        else:
            chamame(t, beat, CITY_CHORDS * 2, pluck, brass, CITY)
            melody(t, accordion, CITY, beat, 96, 0.55)
            melody(t, pluck, " ".join(f"{n}:3" for n in "A5 C6 A5 E5 B5 G#5 E5 B5 D6 B5 C6 A5 G#5 B5 A5 E5".split() * 2), beat, 96, 0.3)
        t.echo(beat * 3, 0.22)
    elif name == "jungle":
        beat = 0.26
        t = Track(beat * 8 * 16)
        for bar, chord in enumerate("Am Am F F Dm Dm E7 E7 Am Am C G Dm Am E7 Am".split()):
            root, *rest = CHORDS[chord].split()
            melody(t, bass, f"{root}:3 {root}:1 {root}:4", beat, bar * 8, 0.7)
            arp = [rest[i] for i in (0, 1, 2, 1, 0, 2, 1, 2)]
            melody(t, pluck, " ".join(arp), beat, bar * 8, 0.32)
            for note in rest:
                melody(t, pad, f"{note}:8", beat, bar * 8, 0.16, 1.0)
        melody(t, accordion, "-:16 A5:3 C6:1 B5:4 A5:6 -:2 F5:3 A5:1 G#5:4 E5:6 -:2 -:16 E5:3 G5:1 A5:4 B5:4 G5:4 F5:3 A5:1 C6:4 B5:2 G#5:2 A5:4", beat, 0, 0.24)
        drums(t, beat, 16, 8, kick="x.....x.", tom="...o...o", clave="x..x..x.", hat=".o.o.o.o")
        t.echo(beat * 3, 0.35)
    elif name == "camp":
        beat = 0.25
        t = Track(beat * 8 * 12)
        for bar, chord in enumerate("Em Em C B7 Em Em Am B7 C G B7 Em".split()):
            root = CHORDS[chord].split()[0]
            melody(t, bass, f"{root}:1 -:1 {root}:1 {root}:1 {root}:1 -:1 {root}:2", beat, bar * 8, 0.8)
            for note in CHORDS[chord].split()[1:]:
                melody(t, pad, f"{note}:8", beat, bar * 8, 0.18, 1.0)
        melody(t, brass, "E4:3 G4:1 B4:4 A4:2 G4:2 F#4:4 E4:3 G4:1 C5:4 B4:8 E5:3 D5:1 B4:4 G4:2 A4:2 B4:4 C5:3 A4:1 E4:4 D#4:8 G4:2 C5:2 E5:4 D5:2 B4:2 G4:4 F#4:2 A4:2 B4:2 D#5:2 E5:8", beat, 0, 0.42)
        drums(t, beat, 12, 8, kick="x...x...", snare="..x...xx", tom="x..x..x.")
        t.echo(beat * 2, 0.2)
    elif name == "boss":
        beat = 0.094
        t = Track(beat * 16 * 16)
        chords = "Em Em C D Em Em C B7 Am Am Em Em C D B7 B7".split()
        for bar, chord in enumerate(chords):
            root, *rest = CHORDS[chord].split()
            low = root[:-1] + "2"
            melody(t, bass, " ".join([f"{low}:1"] * 16), beat, bar * 16, 0.8, 0.8)
            for offset in (0, 3, 6, 10, 12):
                for note in rest:
                    melody(t, brass, f"{note}:1.6", beat, bar * 16 + offset, 0.13)
        riff = "E5:2 G5:2 B5:3 A5:1 G5:2 A5:2 B5:4 E6:4 D6:2 B5:2 G5:4 A5:2 B5:2"
        tune = f"{riff} C6:4 B5:2 A5:2 G5:4 E5:4 F#5:4 A5:4 D6:4 F#5:4 {riff} C6:3 B5:3 A5:2 G5:4 E5:4 D#5:4 F#5:4 A5:4 B5:4 "
        tune += "C6:6 B5:2 A5:4 E5:4 A5:2 B5:2 C6:4 E6:8 B5:6 A5:2 G5:4 E5:4 G5:2 A5:2 B5:4 E5:8 C6:4 G5:4 E6:4 C6:4 D6:4 A5:4 F#6:4 D6:4 D#6:3 B5:3 F#5:2 A5:4 B5:4 B5:1 A5:1 F#5:1 D#5:1 F#5:1 A5:1 B5:1 D#6:1 B5:8"
        melody(t, brass, tune, beat, 0, 0.42)
        drums(t, beat, 16, 16, kick="x..x..x.x..x..x.", snare="....x.......x..o", hat="x.x.x.x.x.x.x.x.")
        t.echo(beat * 3, 0.18)
    elif name in ("story", "ending"):
        beat = 0.42 if name == "story" else 0.24
        if name == "story":
            chords = "Am F Dm E7 Am C E7 Am".split()
            tune = "E5:4 C5:2 F5:4 A5:2 D5:4 F5:2 E5:6 A5:3 B5:1 C6:2 G5:4 E5:2 G#5:3 F5:1 E5:2 A4:6"
        else:
            chords = "C C G G G G C C F F C C G G C C".split()
            tune = "G5:2 E5:1 G5:3 C6:2 B5:1 A5:3 G5:2 D5:1 G5:3 B5:6 F5:2 D5:1 F5:3 A5:2 G5:1 F5:3 E5:2 G5:1 C6:3 E6:6 A5:2 C6:1 F6:3 E6:2 D6:1 C6:3 G5:2 C6:1 E6:3 D6:2 C6:1 G5:3 B5:2 A5:1 G5:3 D6:2 B5:1 G5:3 C6:6 C6:5 -:1"
        t = Track(beat * 6 * len(chords))
        if name == "ending":
            chamame(t, beat, chords, pluck, accordion, tune, drum=False)
        else:
            for bar, chord in enumerate(chords):
                root, *rest = CHORDS[chord].split()
                melody(t, bass, f"{root}:6", beat, bar * 6, 0.5)
                for note in rest:
                    melody(t, pad, f"{note}:6", beat, bar * 6, 0.25, 1.0)
            melody(t, accordion, tune, beat, 0, 0.35)
        t.echo(beat, 0.3)
    else:
        rng = random.Random(9)
        t = Track(24)
        for k in range(150):
            f = rng.choice((3900, 4200, 4600))
            for j in range(rng.randint(2, 5)):
                t.add(k * 0.16 + j * 0.035, sweep(f, f + 60, 0.025), 0.10 * rng.random())
        for k in range(9):
            at, f = k * 2.6 + rng.random(), rng.uniform(1300, 2300)
            for j in range(rng.randint(2, 4)):
                t.add(at + j * 0.17, sweep(f, f * rng.uniform(1.2, 1.5), 0.12, curve=0.5), 0.16)
        wind, state = [0.0] * t.n, 0.0
        for i in range(t.n):
            state += (rng.uniform(-1, 1) - state) * 0.03
            wind[i] = state * (0.6 + 0.3 * math.sin(TAU * i / t.n * 3))
        t.add(0, wind, 0.5)
    t.save(name, 0.7)


def effect(name, seconds, *layers, peak=0.8):
    t = Track(seconds)
    for start, samples, gain in layers:
        t.add(start, samples[: max(0, t.n - int(start * RATE))], gain)
    t.save(name, peak)


def chime(notes, step, voice=pluck, length=0.3):
    return [(i * step, voice(hz(n), length), 0.7) for i, n in enumerate(notes.split())]


def effects():
    effect("jump", 0.2, (0, sweep(260, 620, 0.18, "square"), 0.5), peak=0.45)
    effect("land", 0.14, (0, sweep(130, 60, 0.12), 1), (0, noise(0.1, 0.3), 0.6), peak=0.5)
    effect("step", 0.07, (0, noise(0.06, 0.25, 0.02, 0.015), 1), peak=0.2)
    effect("punch", 0.16, (0, noise(0.15, 0.35, 0.1, 0.05), 1), peak=0.45)
    effect("slash", 0.24, (0, noise(0.2, 0.95, 0.5, 0.05), 1), (0.01, sweep(2600, 1100, 0.18), 0.25), peak=0.5)
    effect("hit", 0.24, (0, KICK, 1), (0, noise(0.2, 0.6, 0.05, 0.04), 1.2), peak=0.8)
    effect("hurt", 0.34, (0, sweep(420, 130, 0.3, "square"), 0.7), (0, noise(0.12, 0.5), 0.6), peak=0.65)
    effect("defeat", 0.75, (0, noise(0.7, 0.22, 0.0, 0.16), 1.6), (0, sweep(170, 32, 0.5, curve=0.4), 1.1), peak=0.9)
    effect("boss_fall", 1.8, *[(k * 0.24, noise(0.8, 0.2, 0.0, 0.2), 1.3) for k in range(5)], (0, sweep(220, 28, 1.6, curve=0.4), 1), peak=0.95)
    effect("break", 0.6, *[(k * 0.07, noise(0.22, 0.7 - k * 0.09, 0.1, 0.05), 1) for k in range(6)], (0, KICK, 0.8), peak=0.75)
    effect("pickup", 0.42, *chime("E5 A5 C#6 E6", 0.055, length=0.25), peak=0.55)
    effect("tool", 1.1, *chime("A4 C#5 E5 A5 C#6 E6", 0.1, brass, 0.32), peak=0.6)
    effect("eat", 0.4, *[(k * 0.12, noise(0.08, 0.5, 0.1, 0.02), 1) for k in range(3)], peak=0.45)
    effect("drink", 0.5, *[(k * 0.13, sweep(260 + k * 40, 520 + k * 40, 0.09), 1) for k in range(3)], peak=0.45)
    effect("freed", 1.0, *chime("C5 E5 G5 C6 G5 C6", 0.09, accordion, 0.28), peak=0.6)
    effect("rope", 0.16, (0, noise(0.12, 0.4, 0.15, 0.03), 1), (0, sweep(180, 110, 0.1, "square"), 0.4), peak=0.5)
    effect("note", 0.22, (0, noise(0.2, 0.9, 0.55, 0.05), 1), peak=0.3)
    effect("door", 0.5, (0, sweep(90, 60, 0.3, "square"), 0.5), (0.26, KICK, 1), peak=0.55)
    effect("sleep", 1.5, *chime("E5 C5 A4 E4", 0.26, pluck, 0.7), peak=0.45)
    effect("windup", 0.55, (0, sweep(140, 520, 0.5, "square", 2), 0.7), peak=0.5)
    effect("charge", 0.6, (0, noise(0.55, 0.3, 0.02, 0.2), 1.2), (0, sweep(110, 70, 0.5, "square"), 0.6), peak=0.7)
    effect("mission", 1.0, *chime("A4 E5 A5 C#6", 0.12, accordion, 0.34), peak=0.5)
    effect("block", 0.3, (0, [v * math.exp(-i / (0.05 * RATE)) for i, v in enumerate(sweep(1240, 1180, 0.28))], 0.8), (0, noise(0.06, 0.9, 0.3, 0.015), 0.8), peak=0.55)
    effect("alarm", 1.2, *[(k * 0.3, sweep(620, 940, 0.26, "square"), 0.6) for k in range(4)], peak=0.5)
    effect("ui", 0.09, (0, pluck(hz("A5"), 0.08), 1), peak=0.35)


SONGS = ("title", "city", "jungle", "camp", "boss", "story", "ending", "ambience")

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for job in sys.argv[1:] or SONGS + ("effects",):
        effects() if job == "effects" else music(job)
