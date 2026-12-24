"""Tiny pixel-art rasteriser: shaded volumes, dark outlines, PNG output. No dependencies."""
import math
import struct
import zlib

LIGHT = (-0.45, -0.75, 0.55)


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def ramp(*colors):
    """Five tones, from deepest shadow to highlight."""
    return [rgb(c) for c in colors]


class Canvas:
    """Each pixel holds (material, tone) so layers can be split after compositing."""

    def __init__(self, width, height):
        self.w, self.h = width, height
        self.px = [None] * (width * height)

    def put(self, x, y, material, tone=2):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y * self.w + x] = (material, max(0, min(4, int(tone))))

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y * self.w + x]
        return None

    def rect(self, x, y, w, h, material, tone=2):
        for j in range(int(y), int(y + h)):
            for i in range(int(x), int(x + w)):
                self.put(i, j, material, tone)

    def _shade(self, nx, ny, x, y, bias):
        d = min(1.0, math.hypot(nx, ny))
        nz = math.sqrt(1.0 - d * d)
        light = nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]
        dither = 0.12 if (x + y) % 2 else -0.12
        tone = round(1.7 + light * 2.4 + dither + bias)
        if d > 0.78 and light < 0.1:
            tone = 0
        return tone

    def limb(self, x1, y1, x2, y2, r1, r2, material, bias=0.0):
        """Tapered capsule shaded as a round volume."""
        dx, dy = x2 - x1, y2 - y1
        length = dx * dx + dy * dy or 1e-6
        r = max(r1, r2) + 1
        for y in range(int(min(y1, y2) - r), int(max(y1, y2) + r) + 1):
            for x in range(int(min(x1, x2) - r), int(max(x1, x2) + r) + 1):
                cx, cy = x + 0.5, y + 0.5
                t = max(0.0, min(1.0, ((cx - x1) * dx + (cy - y1) * dy) / length))
                radius = r1 + (r2 - r1) * t
                nx = (cx - x1 - dx * t) / radius
                ny = (cy - y1 - dy * t) / radius
                if nx * nx + ny * ny <= 1.0:
                    self.put(x, y, material, self._shade(nx, ny, x, y, bias))

    def ball(self, cx, cy, rx, ry, material, bias=0.0):
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
                if nx * nx + ny * ny <= 1.0:
                    self.put(x, y, material, self._shade(nx, ny, x, y, bias))

    def outline(self, material="ink"):
        edge = []
        for y in range(self.h):
            for x in range(self.w):
                if self.get(x, y) is None and any(
                    self.get(x + i, y + j) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))
                ):
                    edge.append((x, y))
        for x, y in edge:
            self.put(x, y, material, 0)

    def paste(self, other, ox, oy):
        for y in range(other.h):
            for x in range(other.w):
                value = other.px[y * other.w + x]
                if value:
                    self.put(x + ox, y + oy, *value)

    def save(self, path, ramps, only=None, skip=()):
        rows = bytearray()
        for y in range(self.h):
            rows.append(0)
            for x in range(self.w):
                value = self.px[y * self.w + x]
                if value is None or (only and value[0] not in only) or value[0] in skip:
                    rows += b"\0\0\0\0"
                else:
                    rows += bytes(ramps[value[0]][value[1]]) + b"\xff"
        write_png(path, self.w, self.h, rows)


def write_png(path, width, height, rows):
    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    with open(path, "wb") as file:
        file.write(b"\x89PNG\r\n\x1a\n")
        file.write(chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)))
        file.write(chunk(b"IDAT", zlib.compress(bytes(rows), 9)))
        file.write(chunk(b"IEND", b""))
