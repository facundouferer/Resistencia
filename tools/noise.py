"""Draws the stains of the 3D walls and pavements, so that the graphics card reads them
instead of calculating them for every pixel. Run from the root: python3 tools/noise.py

Red and green hold four layers of noise added together; blue and alpha a single layer.
Each value uses two channels, high and low, because 256 steps would show as terraces.
"""
import random
import struct
import zlib

OUT = "game/3d/visuals/noise.png"
SIZE = 1024
# Cells of the biggest layer before the picture repeats.
CELLS = 32
# How much smaller each layer is, and how much it weighs.
LAYERS = ((1, 0.5), (2, 0.27), (4, 0.15), (9, 0.08))


def layer(cells, dice):
    """Smooth noise that repeats, as rows of numbers from 0 to 1."""
    grid = [[dice.random() for _ in range(cells)] for _ in range(cells)]
    places = []
    for i in range(SIZE):
        at = i * cells / SIZE
        part = at % 1.0
        places.append((int(at), (int(at) + 1) % cells, part * part * (3.0 - 2.0 * part)))
    rows = []
    for up, down, y in places:
        line = [a + (b - a) * y for a, b in zip(grid[up], grid[down])]
        rows.append([line[left] + (line[right] - line[left]) * x for left, right, x in places])
    return rows


def chunk(name, data):
    body = name + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))


def main():
    dice = random.Random(7)
    layers = [(layer(CELLS * times, dice), weight) for times, weight in LAYERS]
    single = layer(CELLS, dice)
    raw = bytearray()
    for y in range(SIZE):
        raw.append(0)
        for x in range(SIZE):
            for value in (sum(rows[y][x] * weight for rows, weight in layers), single[y][x]):
                raw += struct.pack(">H", min(int(value * 65535), 65535))
    with open(OUT, "wb") as file:
        file.write(b"\x89PNG\r\n\x1a\n")
        file.write(chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)))
        file.write(chunk(b"IDAT", zlib.compress(bytes(raw), 9)))
        file.write(chunk(b"IEND", b""))


if __name__ == "__main__":
    main()
