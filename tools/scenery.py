"""Original scenery, props and effects. Run: python3 tools/scenery.py [name...]"""
import math
import os
import random
import sys

from pixel import Canvas, ramp

OUT = os.path.join(os.path.dirname(__file__), "..", "game", "art", "scenery")
RAMPS = {
    "ink": ramp(*["17111c"] * 5),
    "far": ramp("26364a", "30445a", "3c556b", "4b687c", "5e7e8e"),
    "farleaf": ramp("24404a", "2c5054", "37635f", "467a6c", "5b927b"),
    "mid": ramp("2a2e3a", "454550", "655f62", "857a72", "a89a86"),
    "midleaf": ramp("152f2c", "1f4736", "2f643f", "48854a", "6ea75a"),
    "wall": ramp("2d2024", "523a37", "80594a", "a97f62", "d0a981"),
    "leaf": ramp("0e2420", "17402a", "276135", "458a3d", "82b94c"),
    "bark": ramp("20140f", "3c281b", "5d412a", "80603e", "a5845a"),
    "stone": ramp("2b2a33", "4b4a52", "71706f", "9b988d", "c6c1ae"),
    "marble": ramp("55586b", "82869a", "b0b3bd", "d8d9d8", "fbf9ee"),
    "earth": ramp("1f1512", "3a271e", "57402f", "765a40", "967855"),
    "metal": ramp("24303a", "3d4f58", "5e7479", "8aa09c", "bccbbd"),
    "rust": ramp("341511", "64291a", "954425", "c16b35", "e39a55"),
    "pink": ramp("6a2145", "a33a6b", "d96596", "f394b8", "ffd0de"),
    "red": ramp("4d1216", "8a2222", "c23b2f", "e36a4a", "f9a373"),
    "blue": ramp("16294d", "264a80", "3f77b5", "6ea9da", "b5dcf5"),
    "yellow": ramp("5f3a12", "9a651c", "d29a2e", "f0c752", "fff0a0"),
    "white": ramp("8b8a94", "b4b2b6", "d8d5d2", "f0ede6", "ffffff"),
    "glass": ramp("121a26", "1c2c3b", "2c4757", "4c7280", "8db6b5"),
    "fire": ramp("7a2414", "d6521c", "f7942a", "ffd257", "fffbe0"),
}

TAU_FIFTH = 2 * math.pi / 5


def foliage(c, rng, cx, cy, rx, ry, mat, density=1.0):
    """Leafy mass: dark clumps first, lit clumps last."""
    count = int(rx * ry / 9 * density) + 5
    for i in range(count):
        a, d = rng.uniform(0, 2 * math.pi), math.sqrt(rng.random())
        x, y = cx + math.cos(a) * d * rx, cy + math.sin(a) * d * ry
        depth = i / count
        bias = -1.5 + depth * 1.9 - (y - cy) / ry * 0.6
        r = rng.uniform(2.4, 4.6)
        c.ball(x, y, r, r * 0.75, mat, bias)
        if depth > 0.55 and rng.random() < 0.7:
            c.rect(x - 1, y - r * 0.6, 2, 1, mat, 4 if depth > 0.8 else 3)


def vine(c, rng, x, y, length, mat):
    sway = rng.uniform(0, 6)
    for i in range(int(length)):
        px = x + math.sin(i / 7 + sway) * 1.6
        c.put(px, y + i, mat, 1)
        if i % 3 == 0:
            side = rng.choice((-2, 1))
            c.rect(px + side, y + i, 2, 2, mat, 2)
            c.put(px + side, y + i, mat, 4 if rng.random() < 0.5 else 3)


def building(c, rng, x, w, h, mat, leaf, detail=True):
    top = c.h - h
    skyline, level = [], 0
    for i in range(w):
        if rng.random() < 0.22:
            level = rng.randint(0, 9)
        skyline.append(top + level)
    for i in range(w):
        for y in range(skyline[i], c.h):
            tone = 2
            if i < 3:
                tone = 3
            elif i > w * 0.72:
                tone = 1
            if (y - top) % 5 == 0 and (i + (y // 5) * 3) % 11 < 5:
                tone -= 1
            if y == skyline[i]:
                tone = 4
            if rng.random() < 0.02:
                tone -= 1
            c.put(x + i, y, mat, tone)
    if not detail:
        return
    cols = max(1, (w - 6) // 13)
    gap = (w - cols * 8) / (cols + 1)
    for row in range((h - 16) // 20):
        wy = top + 14 + row * 20
        c.rect(x, wy + 14, w, 1, mat, 3)
        c.rect(x, wy + 15, w, 1, mat, 0)
        for k in range(cols):
            wx = int(x + gap + k * (8 + gap))
            if rng.random() < 0.12:
                continue
            c.rect(wx - 1, wy - 1, 10, 13, mat, 3)
            c.rect(wx, wy, 8, 11, mat, 0)
            c.rect(wx - 1, wy + 11, 10, 1, mat, 4)
            kind = rng.random()
            if kind < 0.35:
                c.rect(wx, wy, 8, rng.randint(3, 7), mat, 1)
            elif kind < 0.55:
                c.rect(wx + 3, wy, 1, 11, mat, 1)
            if rng.random() < 0.3:
                vine(c, rng, wx + rng.randint(0, 7), wy + 10, rng.randint(8, 22), leaf)
    foliage(c, rng, x + w * rng.random(), top + 6, w * 0.32, 7, leaf)
    for _ in range(max(1, w // 16)):
        vine(c, rng, x + rng.randint(1, w - 2), top + 4, rng.randint(20, max(24, h // 2)), leaf)


def palm(c, rng, x, height, leaf="leaf"):
    lean = rng.uniform(-12, 12)
    top_x, top_y = x + lean, c.h - height
    for i in range(12):
        t = i / 12
        c.limb(x + lean * t * t, c.h - height * t, x + lean * (t + 0.08) ** 2, c.h - height * (t + 0.08), 3.4 - t, 3.2 - t, "bark", -0.3 + 0.5 * (i % 2))
    for k in range(9):
        a = math.pi * (0.95 + 1.1 * k / 8)
        px, py = top_x, top_y
        for j in range(15):
            nx = px + math.cos(a) * 2.6
            ny = py + math.sin(a) * 2.1 + j * 0.22
            c.limb(px, py, nx, ny, 1.6, 1.4, leaf, 0.7 - abs(k - 3) * 0.25)
            if j % 2:
                c.limb(nx, ny, nx + math.cos(a), ny + 5 - j * 0.15, 1.0, 0.6, leaf, -0.3)
            px, py = nx, ny


def tree(c, rng, x, height, leaf="leaf"):
    c.limb(x, c.h, x + 3, c.h - height * 0.6, 5.5, 3.6, "bark")
    c.limb(x + 3, c.h - height * 0.5, x - 14, c.h - height * 0.8, 3, 2, "bark")
    c.limb(x + 3, c.h - height * 0.5, x + 18, c.h - height * 0.85, 3, 2, "bark")
    foliage(c, rng, x, c.h - height * 0.85, height * 0.36, height * 0.2, leaf)


def undergrowth(c, rng, height, leaf="leaf", step=22):
    for x in range(8, c.w - 8, step):
        foliage(c, rng, x + rng.randint(-5, 5), c.h - height * 0.35, 19, height * rng.uniform(0.4, 0.75), leaf, 1.3)


def sculpture(c, x, kind):
    base = c.h - 34
    c.rect(x - 16, base, 32, 40, "stone", 2)
    c.rect(x - 16, base, 4, 40, "stone", 3)
    c.rect(x + 9, base, 7, 40, "stone", 1)
    c.rect(x - 19, base - 3, 38, 4, "stone", 4)
    if kind == 0:
        for i in range(40):
            a = math.pi * 2 * i / 40
            b = a + math.pi / 20
            c.limb(x + math.cos(a) * 17, base - 27 + math.sin(a) * 22, x + math.cos(b) * 17, base - 27 + math.sin(b) * 22, 4.2, 4.2, "marble")
    elif kind == 1:
        c.limb(x - 6, base - 4, x - 3, base - 26, 5, 6, "marble")
        c.limb(x + 5, base - 4, x + 1, base - 26, 5, 6, "marble", -0.3)
        c.limb(x - 2, base - 26, x + 2, base - 44, 8, 8, "marble")
        c.limb(x + 6, base - 46, x + 18, base - 64, 4, 3, "marble")
        c.limb(x - 6, base - 45, x - 16, base - 34, 4, 3, "marble", -0.3)
        c.ball(x + 2, base - 57, 6, 7, "marble")
    else:
        for k in range(3):
            c.limb(x - 12 + k * 6, base - 3, x - 2 + k * 9, base - 48 - k * 7, 4.5, 1.8, "marble", 0.2 - k * 0.3)


def layer(name):
    rng = random.Random(name)
    c = Canvas(800, 290)
    if name in ("far", "middle"):
        mat, leaf = ("far", "farleaf") if name == "far" else ("mid", "midleaf")
        low, high = (150, 265) if name == "far" else (95, 190)
        x = 4
        while x < 760:
            w = min(rng.randint(38, 82), 796 - x)
            building(c, rng, x, w, rng.randint(low, high), mat, leaf)
            x += w + rng.randint(2, 30)
        undergrowth(c, rng, 60 if name == "far" else 74, leaf)
        c.save(f"{OUT}/{name}.png", RAMPS)
        return
    if name == "near_city":
        for x, w, h in ((14, 96, 118), (190, 88, 96), (370, 104, 128), (560, 92, 104), (700, 86, 120)):
            building(c, rng, x, w, h, "wall", "leaf")
            mat = rng.choice(("red", "blue", "yellow"))
            y = c.h - 62
            c.rect(x + 6, y, w - 12, 12, mat, 2)
            c.rect(x + 6, y, w - 12, 1, mat, 4)
            c.rect(x + 6, y + 11, w - 12, 1, mat, 0)
            for k in range((w - 26) // 8):
                if rng.random() < 0.8:
                    c.rect(x + 13 + k * 8, y + 3, 5, 6, "white", 3)
                    c.rect(x + 15 + k * 8, y + rng.randint(4, 6), 2, 2, mat, 1)
            c.rect(x + 9, y + 14, w - 18, 48, "glass", 0)
            for k in range(3):
                c.limb(x + 18 + k * 24, c.h - 4, x + 28 + k * 24, y + 18, 0.8, 0.8, "glass", 1)
            vine(c, rng, x + 20, y + 10, 34, "leaf")
            vine(c, rng, x + w - 22, y + 10, 26, "leaf")
        for x in (150, 330, 530):
            tree(c, rng, x, 120)
    elif name == "near_plaza":
        for x, h in ((60, 150), (290, 130), (520, 160), (735, 125)):
            tree(c, rng, x, h, "pink" if x == 520 else "leaf")
        for k, x in enumerate((175, 400, 630)):
            sculpture(c, x, k)
            vine(c, rng, x + 8, c.h - 70, 50, "leaf")
    elif name == "near_domo":
        for x in range(0, 800, 100):
            c.rect(x + 8, 30, 16, 260, "stone", 2)
            c.rect(x + 8, 30, 4, 260, "stone", 3)
            c.rect(x + 19, 30, 5, 260, "stone", 0)
            for k in range(26):
                a, b = math.pi * k / 26, math.pi * (k + 1) / 26
                c.limb(x + 66 - math.cos(a) * 46, 70 - math.sin(a) * 40, x + 66 - math.cos(b) * 46, 70 - math.sin(b) * 40, 3, 3, "metal") if x < 690 else None
            for row in range(4):
                c.rect(x + 28, 200 + row * 22, 76, 8, "red" if row % 2 else "blue", 1)
                c.rect(x + 28, 200 + row * 22, 76, 1, "stone", 3)
            vine(c, rng, x + 14, 40, rng.randint(60, 150), "leaf")
    elif name == "near_port":
        for x in (40, 440):
            for dx in (0, 46):
                c.limb(x + dx, c.h, x + dx, 90, 2.6, 2.6, "rust")
            for k in range(5):
                y = c.h - 10 - k * 40
                c.limb(x, y, x + 46, y - 36, 1.5, 1.5, "rust", -0.2)
                c.limb(x, y - 38, x + 46, y - 38, 1.5, 1.5, "rust", 0.3)
            c.limb(x - 30, 92, x + 130, 62, 3.6, 2.4, "rust", 0.3)
            c.limb(x + 118, 64, x + 118, 150, 0.8, 0.8, "metal")
            c.rect(x + 108, 150, 22, 16, "blue", 2)
            c.rect(x + 108, 150, 22, 2, "blue", 4)
        for x in (190, 600):
            for y in range(64):
                inset = y * 0.35
                c.rect(x + inset, c.h - 64 + y, 178 - inset * 1.5, 1, "red" if y > 34 else "metal", 3 if y < 3 else 2 - (y % 13 == 0))
            c.rect(x + 100, c.h - 104, 50, 40, "white", 2)
            c.rect(x + 100, c.h - 104, 50, 2, "white", 4)
            for k in range(3):
                c.rect(x + 106 + k * 14, c.h - 94, 9, 9, "glass", 1)
            vine(c, rng, x + 40, c.h - 64, 40, "leaf")
    elif name == "near_river":
        for x, h in ((40, 170), (130, 130), (250, 190), (380, 145), (470, 180), (600, 150), (735, 175)):
            palm(c, rng, x, h)
    elif name == "near_park":
        for x, h in ((70, 165), (270, 150), (480, 175), (700, 155)):
            tree(c, rng, x, h, "pink")
        for x in (160, 380, 590):
            for y in range(58):
                half = y * 0.72
                for i in range(int(-half), int(half) + 1):
                    c.put(x + i, c.h - 78 + y, "pink" if abs(i) % 14 < 4 else "white", 3 - (i > half * 0.3) - (i > half * 0.75))
            c.rect(x - 6, c.h - 46, 12, 30, "ink", 0)
        for x in range(4, 796, 11):
            h = 34 + rng.randint(0, 8)
            c.limb(x, c.h, x, c.h - h, 4.2, 3.6, "bark")
            c.limb(x, c.h - h, x, c.h - h - 7, 3.2, 0.6, "bark", 0.4)
    undergrowth(c, rng, 40, "leaf", 26 if name != "near_domo" else 60)
    c.outline()
    c.save(f"{OUT}/{name}.png", RAMPS)


def ground(name, stone, rows):
    """Seamless 128x108 tile. The first 8 rows are grass overhanging the walkable edge."""
    rng = random.Random(name)
    c = Canvas(128, 108)
    for y in range(8, 108):
        for x in range(128):
            c.put(x, y, "earth", 2 - (y > 60) - (rng.random() < 0.15) + (rng.random() < 0.06))
    y, row = 10, 0
    while y < 8 + rows * 12:
        for k in range(8):
            x = k * 16 + (8 if row % 2 else 0)
            broken = rng.random() < 0.08 * row
            if broken:
                continue
            tone = 2 if rng.random() < 0.7 else 1
            for j in range(11):
                for i in range(15):
                    t = tone + (j == 0 or i == 0) - (j >= 9 or i >= 13) - (rng.random() < 0.06)
                    c.put((x + i) % 128, y + j, stone, t)
            for i in range(16):
                c.put((x + i) % 128, y + 11, stone, 0)
            for j in range(12):
                c.put((x + 15) % 128, y + j, stone, 0)
        y += 12
        row += 1
    for _ in range(9):
        x, yy, r = rng.randint(8, 119), rng.randint(y + 6, 102), rng.uniform(2.5, 5.5)
        c.ball(x, yy, r, r * 0.75, "stone", -0.7)
    c.rect(0, 8, 128, 2, stone, 4)
    for x in range(128):
        drop = int(3 + 2.5 * math.sin(x * math.pi / 16) + rng.randint(0, 3))
        for j in range(drop):
            c.put(x, 7 + j, "leaf", 3 - (j > 1) - (j > 3))
        if rng.random() < 0.6:
            blade = rng.randint(1, 6)
            for j in range(blade):
                c.put(x, 7 - j, "leaf", 2 + (j > blade - 3) + (rng.random() < 0.3))
    c.save(f"{OUT}/{name}.png", RAMPS)


def platform(name, mat):
    rng = random.Random(name)
    c = Canvas(100, 36)
    for x in range(100):
        depth = 12 + int(2 * math.sin(x / 5)) + rng.randint(0, 1) - (3 if x < 3 or x > 96 else 0)
        for y in range(depth):
            c.put(x, 6 + y, mat, 4 if y < 2 else 3 if y < 4 else 2 if y < 9 else 1)
        if x % 25 == 24:
            c.rect(x, 10, 1, depth - 4, mat, 0)
    for x in range(4, 98, 9):
        vine(c, rng, x, 15, rng.randint(4, 14), "leaf")
    for x in range(1, 99):
        if rng.random() < 0.7:
            c.rect(x, 7 - rng.randint(0, 4), 1, 5, "leaf", rng.randint(2, 4))
    c.outline()
    c.save(f"{OUT}/{name}.png", RAMPS)


def barriers():
    rng = random.Random("barriers")
    c = Canvas(32, 128)
    foliage(c, rng, 16, 64, 11, 62, "leaf", 2.6)
    for x in (9, 16, 23):
        for y in range(128):
            c.limb(x + 3 * math.sin(y * math.pi / 32 + x), y, x + 3 * math.sin((y + 1) * math.pi / 32 + x), y + 1, 1.8, 1.8, "bark", 0.3) if (y // 16 + x) % 2 else None
    c.save(f"{OUT}/barrier_vines.png", RAMPS)
    c = Canvas(32, 128)
    for x in (8, 16, 24):
        c.limb(x, -4, x, 132, 4.4, 4.4, "bark")
    for y in (16, 80):
        c.rect(3, y, 26, 7, "metal", 2)
        c.rect(3, y, 26, 1, "metal", 4)
        c.rect(3, y + 6, 26, 1, "metal", 0)
        for x in (6, 15, 24):
            c.rect(x, y + 2, 2, 2, "metal", 4)
    c.save(f"{OUT}/barrier_gate.png", RAMPS)


def chapter_props(rng):
    def save(c, name):
        c.outline()
        c.save(f"{OUT}/{name}.png", RAMPS)

    c = Canvas(76, 50)
    for _ in range(95):
        x = rng.uniform(5, 70)
        height = rng.uniform(16, 44) * (1 - abs(x - 38) / 80)
        lean = rng.uniform(-7, 7)
        c.limb(x, 49, x + lean, 49 - height, 1.5, 0.6, rng.choice(("leaf", "leaf", "midleaf")), rng.uniform(-0.9, 0.7))
    save(c, "weeds")

    c = Canvas(72, 46)
    for x in (8, 60):
        c.rect(x, 20, 5, 25, "bark", 2)
    c.rect(4, 16, 64, 6, "bark", 3)
    c.rect(4, 21, 64, 1, "bark", 0)
    c.rect(12, 34, 48, 3, "bark", 1)
    c.rect(44, 8, 12, 8, "metal", 2)
    c.rect(41, 6, 18, 3, "metal", 3)
    c.limb(14, 14, 28, 9, 1.5, 1.5, "wall", 0.4)
    c.ball(29, 9, 3.5, 3, "metal")
    c.rect(16, 27, 14, 7, "red", 2)
    c.rect(36, 28, 10, 6, "blue", 2)
    save(c, "workbench")

    c = Canvas(64, 78)
    c.limb(50, 34, 50, 4, 1.4, 0.8, "metal", 0.4)
    for y in (8, 15, 22):
        c.limb(42 + y * 0.1, y, 58 - y * 0.1, y, 0.9, 0.9, "metal", 0.4)
    c.rect(6, 34, 52, 30, "leaf", 1)
    c.rect(6, 34, 52, 3, "leaf", 3)
    c.ball(20, 49, 8, 8, "metal", -0.4)
    c.ball(20, 49, 4, 4, "ink")
    c.rect(33, 40, 20, 8, "fire", 2)
    c.rect(41, 40, 1, 8, "red", 1)
    for x in (36, 43, 50):
        c.ball(x, 56, 2.6, 2.6, "yellow")
    c.rect(4, 64, 56, 5, "bark", 2)
    for x in (8, 51):
        c.rect(x, 69, 5, 9, "bark", 1)
    save(c, "radio")

    c = Canvas(48, 40)
    c.rect(4, 14, 40, 25, "bark", 2)
    c.rect(4, 14, 40, 3, "bark", 3)
    c.rect(4, 24, 40, 2, "metal", 1)
    c.rect(20, 22, 8, 7, "yellow", 2)
    c.rect(9, 5, 30, 10, "white", 3)
    for a, b in (((12, 8), (20, 12)), ((20, 12), (28, 7)), ((28, 7), (36, 11))):
        c.limb(*a, *b, 0.7, 0.7, "red")
    save(c, "map_chest")

    c = Canvas(44, 10)
    for k in range(4):
        x = 5 + k * 10
        c.limb(x, 7 - k % 2 * 3, x + 4, 7 - k % 2 * 3, 1.5, 1.1, "earth", -0.6)
    c.save(f"{OUT}/footprints.png", RAMPS)

    c = Canvas(20, 16)
    c.limb(5, 11, 14, 9, 3, 3.6, "blue")
    c.ball(14, 6, 3.2, 3.2, "yellow")
    c.rect(4, 12, 11, 2, "red", 2)
    save(c, "toy")

    c = Canvas(12, 12)
    c.ball(6, 6, 4.4, 4, "stone")
    save(c, "stone")

    c = Canvas(14, 16)
    c.ball(7, 10, 5, 4.8, "yellow")
    c.limb(7, 3, 7, 5, 2.4, 1.8, "bark")
    save(c, "coins")

    # Seamless wall for indoor places.
    c = Canvas(128, 126)
    for y in range(126):
        for x in range(128):
            course = (y // 9) % 2 * 8
            joint = y % 9 == 8 or (x + course) % 16 == 15
            c.put(x, y, "stone", 0 if joint else 1 + (rng.random() < 0.12) - (rng.random() < 0.08))
    for x in (18, 77, 110):
        vine(c, rng, x, 0, rng.randint(30, 95), "leaf")
    c.rect(38, 40, 26, 34, "ink", 0)
    c.rect(40, 42, 22, 30, "glass", 1)
    c.rect(50, 42, 2, 30, "bark", 1)
    c.save(f"{OUT}/wall_inside.png", RAMPS)


def props():
    rng = random.Random("props")
    c = Canvas(24 * 8, 28)
    c.limb(12, 10, 12, 20, 6.5, 6.5, "red")
    c.rect(6, 12, 13, 6, "white", 3)
    c.rect(9, 13, 5, 3, "yellow", 2)
    c.rect(7, 6, 11, 2, "metal", 4)
    c.limb(36, 12, 36, 21, 5, 5, "blue", 0.3)
    c.rect(34, 4, 5, 4, "white", 3)
    c.rect(33, 13, 2, 7, "blue", 4)
    c.limb(54, 21, 67, 6, 1.8, 2.8, "metal", 0.8)
    c.limb(52, 24, 55, 20, 2, 2, "bark")
    c.limb(84, 23, 84, 9, 1.6, 1.6, "metal", 0.4)
    for s in (-1, 1):
        c.limb(84, 8, 84 + s * 7, 6, 1.5, 1.5, "metal", 0.6)
        c.limb(84 + s * 7, 6, 84 + s * 8, 13, 1.5, 0.6, "metal", 0.6)
    c.ball(84, 23, 3.5, 3, "rust")
    c.limb(102, 22, 113, 7, 1.7, 1.7, "red", 0.3)
    c.limb(113, 7, 117, 9, 1.7, 1.0, "red", 0.5)
    c.ball(128, 19, 4.5, 4.5, "rust")
    c.ball(128, 19, 1.6, 1.6, "ink")
    c.limb(132, 21, 138, 11, 1.8, 1.8, "metal", 0.4)
    c.rect(134, 17, 6, 6, "metal", 2)
    c.limb(156, 8, 156, 21, 5.5, 5.5, "white")
    for y in range(9, 21, 3):
        c.rect(151, y, 11, 1, "blue", 2)
    c.rect(153, 3, 7, 4, "blue", 3)
    c.rect(173, 9, 15, 13, "leaf", 1)
    for x, y in ((175, 11), (181, 12), (177, 17), (184, 17)):
        c.rect(x, y, 3, 3, "yellow", 3)
    c.limb(176, 9, 176, 4, 1.4, 1.4, "red")
    c.limb(184, 9, 184, 5, 1.6, 1.6, "blue")
    c.outline()
    c.save(f"{OUT}/items.png", RAMPS)

    chapter_props(rng)

    c = Canvas(20, 24)
    c.rect(3, 3, 14, 18, "white", 3)
    c.rect(3, 3, 14, 1, "white", 4)
    c.rect(15, 4, 2, 17, "white", 1)
    for y in (7, 10, 13, 16):
        c.rect(5, y, 9 - y % 4, 1, "ink", 0)
    c.outline()
    c.save(f"{OUT}/note.png", RAMPS)

    c = Canvas(92, 84)
    c.rect(6, 6, 80, 76, "wall", 2)
    c.rect(6, 6, 4, 76, "wall", 3)
    c.rect(78, 6, 8, 76, "wall", 1)
    c.rect(4, 4, 84, 4, "wall", 4)
    c.rect(12, 10, 66, 10, "blue", 1)
    for k, x in enumerate(range(17, 74, 8)):
        c.rect(x, 12, 5, 6, "white", 3)
        c.rect(x + 2, 13 + k % 3, 2, 2, "blue", 1)
    for x in range(8, 84):
        stripe = "red" if (x // 8) % 2 else "white"
        for y in range(10):
            c.put(x, 23 + y, stripe, 3 - y // 4)
        c.put(x, 33 + (x % 8 in (2, 3, 4, 5)), stripe, 1)
    c.rect(12, 37, 38, 34, "glass", 1)
    for i in range(3):
        c.limb(18 + i * 11, 68, 28 + i * 9, 40, 0.8, 0.8, "glass", 1)
    c.limb(24, 50, 24, 60, 4, 3, "pink")
    c.ball(24, 43, 3, 3.5, "white")
    c.limb(39, 50, 39, 60, 4, 3, "yellow")
    c.ball(39, 43, 3, 3.5, "white")
    c.rect(11, 71, 40, 11, "wall", 1)
    c.rect(56, 37, 21, 45, "ink", 0)
    c.rect(58, 39, 17, 43, "fire", 0)
    c.rect(62, 46, 9, 36, "fire", 1)
    foliage(c, rng, 16, 6, 13, 5, "leaf")
    foliage(c, rng, 76, 5, 10, 5, "leaf")
    vine(c, rng, 9, 8, 40, "leaf")
    vine(c, rng, 82, 8, 56, "leaf")
    c.outline()
    c.save(f"{OUT}/shelter.png", RAMPS)

    c = Canvas(52, 80)
    c.rect(5, 6, 42, 73, "stone", 2)
    c.rect(5, 6, 4, 73, "stone", 3)
    c.rect(42, 6, 5, 73, "stone", 1)
    c.rect(2, 4, 48, 5, "stone", 4)
    c.rect(11, 15, 30, 64, "ink", 0)
    for y in range(18, 78, 10):
        c.rect(11, y, 30, 1, "stone", 0)
    c.rect(11, 15, 5, 64, "bark", 1)
    c.rect(36, 15, 5, 64, "bark", 1)
    foliage(c, rng, 26, 6, 21, 4, "leaf")
    vine(c, rng, 7, 8, 50, "leaf")
    vine(c, rng, 45, 8, 36, "leaf")
    c.outline()
    c.save(f"{OUT}/door.png", RAMPS)

    c = Canvas(48 * 6, 48)
    for i in range(6):
        t = i / 5
        for k in range(9):
            a = k * 0.7 + 0.3
            d = 3 + t * 15
            r = max(0.6, (6.5 - abs(t - 0.35) * 8) * (0.7 + rng.random() * 0.5))
            c.ball(i * 48 + 24 + math.cos(a) * d, 24 + math.sin(a) * d * 0.8, r, r, "stone" if t > 0.65 else "fire", 0.9 - t * 1.4)
        if i < 3:
            c.ball(i * 48 + 24, 24, 9 - i * 2.5, 9 - i * 2.5, "fire", 2)
    c.save(f"{OUT}/burst.png", RAMPS)


def interior():
    """The clothing shop from inside, plus its separate front door."""
    rng = random.Random("interior")
    c = Canvas(640, 360)
    for y in range(290):
        for x in range(640):
            course = (y // 9) % 2 * 9
            joint = y % 9 == 8 or (x + course) % 18 == 17
            c.put(x, y, "wall", 0 if joint else 1 + ((x + course) % 18 < 2 or y % 9 == 0) - (rng.random() < 0.05))
    c.rect(0, 60, 640, 5, "bark", 3)
    c.rect(0, 65, 640, 2, "bark", 0)
    for y in range(280, 360):
        for x in range(640):
            c.put(x, y, "bark", 3 - (y > 296) - (y > 330) - ((x + (y - 280) * (x - 320) // 260) % 34 == 0) * 2 - (rng.random() < 0.04))
    c.rect(0, 278, 640, 3, "bark", 0)
    # Front window, with the ruined street behind it.
    c.rect(330, 92, 148, 128, "bark", 1)
    c.rect(336, 98, 136, 116, "far", 4)
    for x, w, h in ((340, 34, 74), (380, 28, 52), (414, 40, 88)):
        c.rect(x, 214 - h, w, h, "far", 2)
        for j in range(h // 14):
            for i in range(w // 10):
                c.rect(x + 3 + i * 10, 218 - h + j * 14, 5, 8, "far", 0)
    for x in range(340, 472, 12):
        foliage(c, rng, x, 208, 10, 9, "farleaf")
    c.rect(403, 92, 4, 128, "bark", 2)
    c.rect(330, 154, 148, 3, "bark", 2)
    for a, b in (((336, 98), (376, 150)), ((407, 160), (450, 212)), ((440, 98), (420, 140))):
        c.limb(*a, *b, 0.8, 0.8, "glass", 1.5)
    # Racks of clothes.
    for x0, x1, y0 in ((26, 176, 116), (196, 312, 104)):
        c.limb(x0, y0, x1, y0, 1.6, 1.6, "metal", 0.8)
        for x in (x0, x1):
            c.limb(x, y0, x, 282, 1.8, 1.8, "metal")
            c.limb(x - 8, 282, x + 8, 282, 1.6, 1.6, "metal")
        x = x0 + 10
        while x < x1 - 10:
            mat = rng.choice(("red", "blue", "yellow", "pink", "white", "leaf"))
            w, h = rng.randint(10, 14), rng.randint(44, 76)
            c.limb(x, y0 + 2, x, y0 + 7, 0.8, 0.8, "metal")
            for j in range(h):
                half = w / 2 + (1.5 if j < 8 else 0) + j * 0.03 - (4 - j if j < 4 else 0)
                for i in range(int(-half), int(half) + 1):
                    fold = (i + j // 9) % 5
                    c.put(x + i, y0 + 8 + j, mat, 2 + (i < -half * 0.4) - (fold == 0) - (i > half * 0.5))
            x += w + rng.randint(2, 6)
    c.rect(214, 74, 86, 20, "blue", 1)
    c.rect(214, 74, 86, 2, "blue", 3)
    for k in range(8):
        c.rect(220 + k * 10, 79, 7, 10, "white", 3)
        c.rect(222 + k * 10, 81 + k % 4, 3, 3, "blue", 1)
    # Bed made from cushions and coats.
    for k, mat in enumerate(("blue", "red", "yellow", "blue", "pink")):
        c.limb(58 + k * 30, 296 - k % 2, 84 + k * 30, 296 - k % 2, 9, 9, mat, -0.5)
    c.limb(50, 288, 66, 286, 8, 7, "white", -0.2)
    # Empty doorway, showing daylight.
    c.rect(520, 120, 84, 162, "bark", 1)
    c.rect(528, 128, 68, 154, "far", 4)
    c.rect(528, 206, 68, 76, "farleaf", 2)
    foliage(c, rng, 562, 232, 34, 26, "farleaf", 1.6)
    c.rect(528, 266, 68, 16, "stone", 2)
    for x in (12, 318, 500, 622):
        vine(c, rng, x, 0, rng.randint(60, 170), "leaf")
    foliage(c, rng, 40, 4, 46, 9, "leaf")
    foliage(c, rng, 560, 3, 60, 9, "leaf")
    c.save(f"{OUT}/interior.png", RAMPS)

    c = Canvas(72, 158)
    c.rect(2, 2, 68, 154, "red", 1)
    c.rect(2, 2, 68, 3, "red", 3)
    c.rect(2, 2, 3, 154, "red", 3)
    c.rect(10, 12, 52, 62, "glass", 1)
    c.limb(20, 66, 48, 18, 1, 1, "glass", 1.5)
    for y in (84, 118):
        c.rect(10, y, 52, 26, "red", 0)
        c.rect(12, y + 2, 50, 24, "red", 2)
    c.ball(8, 82, 3, 3, "yellow")
    c.outline()
    c.save(f"{OUT}/shop_door.png", RAMPS)

    c = Canvas(16, 16)
    for k in range(5):
        a = TAU_FIFTH * k - 1.57
        c.ball(8 + math.cos(a) * 3.6, 8 + math.sin(a) * 3.6, 2.8, 2.8, "pink", 0.4)
    c.ball(8, 8, 1.8, 1.8, "yellow", 0.5)
    c.outline()
    c.save(f"{OUT}/flower.png", RAMPS)


JOBS = {n: (lambda n=n: layer(n)) for n in ("far", "middle", "near_city", "near_plaza", "near_domo", "near_port", "near_river", "near_park")}
JOBS.update({
    "interior": interior,
    "tiles": lambda: (ground("ground_street", "wall", 3), ground("ground_stone", "stone", 5), ground("ground_wild", "earth", 1),
                      platform("platform_street", "wall"), platform("platform_marble", "marble")),
    "props": lambda: (barriers(), props()),
})

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for job in sys.argv[1:] or JOBS:
        JOBS[job]()
