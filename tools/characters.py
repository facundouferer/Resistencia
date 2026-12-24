"""Original character sprites with human proportions, posed by motion.py.

Run: python3 tools/characters.py [name...]
Each sheet has 12 columns. Frame lists are written to game/scripts/clips.gd.
"""
import math
import os
import sys

import motion
from motion import REST, gait_pose, idle, keyed
from pixel import Canvas, ramp

ROOT = os.path.join(os.path.dirname(__file__), "..", "game")
OUT = os.path.join(ROOT, "art", "characters")
COLUMNS = 12
HEIGHT = 88
GREY = ramp("4a4252", "857c86", "b9b2b4", "e2dedb", "ffffff")
RAMPS = {
    "ink": ramp(*["17111c"] * 5),
    "skin": GREY, "hair": GREY, "clothes": GREY,
    "tan": ramp("5a2a24", "94503a", "c67f52", "e5aa74", "fbd3a0"),
    "pants": ramp("1d2230", "2f3a4a", "47566a", "627488", "8496a6"),
    "khaki": ramp("33291f", "57452f", "7d6642", "a38a5a", "c9b27c"),
    "boots": ramp("22140f", "40261a", "623d27", "875a3a", "ad7f55"),
    "pack": ramp("26301c", "3f4d2a", "5d6e3b", "809252", "a5b56f"),
    "steel": ramp("333a4a", "5f6b7e", "93a1b2", "c5d0da", "ffffff"),
    "pink": ramp("5f1e3f", "9a3563", "d0588c", "ee8bb2", "ffc4d8"),
    "beard": ramp("4d0f0c", "861d12", "bd3518", "e25a27", "ff9148"),
    "wood": ramp("2f100d", "541e16", "7c3222", "a34b31", "c96f4a"),
    "rope": ramp("4b3820", "76592f", "a28148", "c9a868", "ecd295"),
    "white": ramp("8a8a96", "b0b0ba", "d6d6da", "f0f0f0", "ffffff"),
    "teal": ramp("12393a", "1f5c56", "338577", "58ad95", "8fd4b6"),
    "black": ramp("120e14", "221c26", "352d3a", "4c4353", "6a6072"),
    "gold": ramp("4a2d10", "805218", "b98426", "e2b544", "ffe58a"),
    "wine": ramp("2c0f1c", "4d1a2c", "74293e", "9c4254", "c46a74"),
}


def style(**changes):
    base = dict(size=1.0, bulk=1.0, head=1.0, belly=0.0, woman=False, skin="skin", hair="hair",
                top="clothes", sleeve="clothes", pants="pants", boots="boots", tail=False, bald=False,
                beard=None, pack=False, scarf=None, band=None, hat=None, bare=False, shield=False, skirt=False)
    base.update(changes)
    return base


def turn(point, center, degrees):
    a = math.radians(degrees)
    x, y = point[0] - center[0], point[1] - center[1]
    return center[0] + x * math.cos(a) - y * math.sin(a), center[1] + x * math.sin(a) + y * math.cos(a)


def skeleton(st, ps):
    """Joint positions in pixels with the hip at the origin, after rolling the whole body."""
    h = HEIGHT * st["size"]
    j = {"hip": (0.0, 0.0)}
    for side in "nf":
        names = ("knee_", "ankle_", "heel_", "ball_", "toe_")
        for name, (x, y) in zip(names, motion.leg_points(ps, side)):
            j[name + side] = (x * h, y * h)
    lean = math.radians(ps["lean"])
    trunk = motion.TRUNK * h
    chest = (math.sin(lean) * trunk, -math.cos(lean) * trunk - ps["breath"] * 0.7 * st["size"])
    j["chest"] = chest
    for side, sign in (("n", 1), ("f", -1)):
        sx = chest[0] + sign * ps["twist"] * h
        a = math.radians(ps["sho_" + side])
        b = a + math.radians(ps["elb_" + side])
        elbow = (sx + math.sin(a) * motion.UPPER_ARM * h, chest[1] + math.cos(a) * motion.UPPER_ARM * h)
        hand = (elbow[0] + math.sin(b) * motion.FOREARM * h, elbow[1] + math.cos(b) * motion.FOREARM * h)
        j["shoulder_" + side], j["elbow_" + side], j["hand_" + side] = (sx, chest[1]), elbow, hand
        c = b + math.radians(ps["wrist"])
        j["tip_" + side] = (hand[0] + math.sin(c), hand[1] + math.cos(c))
    tilt = math.radians(ps["lean"] + ps["head"])
    j["neck"] = (chest[0] + math.sin(tilt) * 0.045 * h, chest[1] - math.cos(tilt) * 0.045 * h)
    j["head"] = (j["neck"][0] + (math.sin(tilt) * 0.078 + 0.012) * h * st["head"],
                 j["neck"][1] - math.cos(tilt) * 0.078 * h * st["head"])
    j["crown"] = (j["head"][0] + math.sin(tilt), j["head"][1] - math.cos(tilt))
    if ps["roll"]:
        j = {name: turn(point, (0, 0), ps["roll"]) for name, point in j.items()}
    return j


def ground_offset(st, ps, j):
    """How far below the hip the floor is."""
    h = HEIGHT * st["size"]
    if "hip_height" in ps:
        return ps["hip_height"] * h
    s = st["size"]
    padding = {"knee_n": 4, "knee_f": 4, "hip": 6, "hand_n": 2, "hand_f": 2, "elbow_n": 2, "chest": 7, "head": 6}
    lowest = max(j[k][1] for k in j if k[:4] in ("heel", "ball", "toe_"))
    return max([lowest] + [j[k][1] + pad * s for k, pad in padding.items()]) + ps["lift"] * h


def person(st, ps, size, anchor_x=0.0):
    c = Canvas(*size)
    s, b = st["size"], st["bulk"]
    j = skeleton(st, ps)
    ground = size[1] - size[1] // 16
    ox, oy = size[0] / 2 - anchor_x + ps["shift"] * HEIGHT * s, ground - ground_offset(st, ps, j)
    j = {k: (x + ox, y + oy) for k, (x, y) in j.items()}
    # Body axes, so that details follow a leaning or lying body.
    dx, dy = j["crown"][0] - j["head"][0], j["crown"][1] - j["head"][1]
    front = (-dy, dx)
    tx, ty = j["chest"][0] - j["hip"][0], j["chest"][1] - j["hip"][1]
    n = math.hypot(tx, ty) or 1
    tx, ty = tx / n, ty / n

    def body(along, forward):
        """Point on the trunk: 0 at the hip and 1 at the shoulders."""
        return j["hip"][0] + tx * n * along - ty * forward * s, j["hip"][1] + ty * n * along + tx * forward * s

    def face(up, forward):
        k = s * st["head"]
        return j["head"][0] + (dx * up + front[0] * forward) * k, j["head"][1] + (dy * up + front[1] * forward) * k

    def limb(p, q, r1, r2, material, bias=0.0):
        c.limb(*p, *q, r1 * s, r2 * s, material, bias)

    def mix(p, q, t):
        return p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t

    def leg(side, bias):
        top = body(0.0, 0.6 if side == "n" else -0.4)
        knee, ankle, heel, ball, toe = (j[k + side] for k in ("knee_", "ankle_", "heel_", "ball_", "toe_"))
        wide = 0.93 + 0.07 * b
        limb(top, mix(top, knee, 0.45), 5.9 * wide * (1.05 if st["woman"] else 1), 5.1 * wide, st["pants"], bias)
        limb(mix(top, knee, 0.4), knee, 5.2 * wide, 3.7 * wide, st["pants"], bias)
        # The calf bulges behind the shin.
        back = (-(ankle[1] - knee[1]), ankle[0] - knee[0])
        length = math.hypot(*back) or 1
        calf = mix(knee, ankle, 0.32)
        calf = calf[0] + back[0] / length * -1.1 * s, calf[1] + back[1] / length * -1.1 * s
        limb(knee, ankle, 3.5 * wide, 2.5, st["pants"], bias)
        limb(calf, mix(knee, ankle, 0.7), 3.7 * wide, 2.7, st["pants"], bias - 0.1)
        limb(mix(knee, ankle, 0.62), ankle, 3.3, 2.9, st["boots"], bias)
        limb(ankle, mix(heel, ball, 0.15), 2.8, 2.1, st["boots"], bias)
        limb(mix(heel, ankle, 0.42), mix(ball, ankle, 0.22), 2.3, 2.2, st["boots"], bias)
        limb(mix(ball, ankle, 0.22), mix(toe, ankle, 0.12), 2.1, 1.5, st["boots"], bias)

    def arm(side, bias):
        shoulder, elbow, hand = (j[k + side] for k in ("shoulder_", "elbow_", "hand_"))
        limb(shoulder, mix(shoulder, elbow, 0.5), 3.9 * b, 3.3 * b, st["sleeve"], bias)
        limb(mix(shoulder, elbow, 0.4), elbow, 3.3 * b, 2.5 * b, st["sleeve"], bias)
        limb(elbow, mix(elbow, hand, 0.35), 2.4 * b, 2.6 * b, st["skin"], bias)
        limb(mix(elbow, hand, 0.3), hand, 2.6 * b, 1.7 * b, st["skin"], bias)
        limb(hand, mix(elbow, hand, 1.2), 2.1, 1.8, st["skin"], bias + 0.2)

    def weapon(side):
        kind = ps.get("weapon")
        hand, tip = j["hand_" + side], j["tip_" + side]
        ux, uy = tip[0] - hand[0], tip[1] - hand[1]
        at = lambda d: (hand[0] + ux * d * s, hand[1] + uy * d * s)
        if kind == "machete":
            limb(at(3), at(27), 1.5, 2.3, "steel", 0.6)
            limb(at(-3), at(3), 1.5, 1.5, "wood")
        elif kind == "club":
            limb(at(-5), at(33), 1.6, 3.7, "wood", 0.2)
            for d, side_step in ((17, 2), (22, -2), (27, 2), (31, -1)):
                x, y = at(d)
                c.put(x - uy * side_step, y + ux * side_step, "steel", 4)
        elif kind == "stone":
            c.ball(*at(2), 3.2 * s, 3 * s, "steel", -0.4)
        elif kind == "coins":
            c.ball(*at(5), 5.2 * s, 5.6 * s, "gold")
            limb(at(0), at(2), 2, 2.6, "rope")

    if st["tail"]:
        a = math.radians(ps["sway"] * 2.2)
        root = face(2.0, -5.2)
        back = (-front[0], -front[1])
        fall = (back[0] * math.sin(a) - dx * 0 + 0.0, back[1] * math.sin(a) + math.cos(a))
        middle = root[0] + fall[0] * 9 * s - 1.5 * s, root[1] + fall[1] * 9 * s
        a2 = a * 0.75
        end = middle[0] + (back[0] * math.sin(a2)) * 9 * s, middle[1] + math.cos(a2) * 8 * s
        limb(root, middle, 2.1, 2.7, "hair", -0.2)
        limb(middle, end, 2.6, 0.8, "hair", -0.35)
    tied = ps.get("tied")
    if not tied:
        arm("f", -0.8)
    leg("f", -0.75)
    if st["pack"]:
        limb(body(0.92, -8.2), body(0.28, -8.8), 4.6, 5.4, "pack")
        limb(body(1.06, -11.5), body(1.06, -5.0), 2.2, 2.2, "rope", -0.2)
        limb(body(0.42, -12.6), body(0.22, -12.6), 1.9, 2.1, "pack", 0.3)
    leg("n", 0.0)

    waist = 5.0 if st["woman"] else 5.9
    chest_r = (6.2 if st["woman"] else 7.2) * b
    limb(body(0.02, -0.3), body(0.14, 0.0), 6.7 if st["woman"] else 6.2 * (0.9 + 0.1 * b), waist * b, st["pants"])
    limb(body(0.18, 0.2), body(0.5, 0.0), waist * b + 0.6, waist * b + 0.4, st["top"])
    limb(body(0.45, 0.2), body(0.84, 0.9), waist * b + 0.5, chest_r, st["top"])
    if st["woman"]:
        limb(body(0.68, 3.4), body(0.60, 3.9), 3.0, 3.0, st["top"], 0.1)
    if st["belly"]:
        c.ball(*body(0.3, 3.0 + st["belly"] * 0.4), (6 + st["belly"]) * s, (7.5 + st["belly"] * 0.6) * s, st["top"])
    if st["skirt"]:
        limb(body(0.12, 0.5), body(-0.42, 1.0), 6.4, 7.6, st["top"], -0.2)
    if st["bare"]:
        limb(body(0.74, 4.4), body(0.70, 4.9), 4.4, 3.9, st["skin"], 0.3)
        for k in range(3):
            limb(body(0.50 - k * 0.11, 4.6), body(0.50 - k * 0.11, 6.4), 1.5, 1.4, st["skin"], 0.25)
    limb(body(0.13, -waist * b - 0.4), body(0.13, waist * b + 0.6 + st["belly"] * 1.4), 1.3, 1.3, "boots", -0.2)
    c.ball(*body(0.13, waist * b + st["belly"] * 1.4), 1.4 * s, 1.4 * s, "gold", 0.4)
    if st["pack"]:
        limb(body(0.98, -1.5), body(0.5, -2.5), 1.0, 1.0, "pack", 0.7)

    limb(j["chest"], j["neck"], 3.4 * b, 2.9 * b, st["skin"], -0.5)
    limb(j["neck"], face(-3.0, -1.0), 2.8 * b, 2.8 * b, st["skin"], -0.5)
    if st["scarf"]:
        a = math.radians(ps["sway"] * 2)
        knot = body(1.03, -4.4)
        limb(body(1.03, -3.2), body(1.0, 4.2), 2.6, 2.4, st["scarf"])
        end = knot[0] - (5 + math.sin(a) * 7) * s, knot[1] + math.cos(a) * 9 * s
        limb(knot, end, 1.9, 1.0, st["scarf"], 0.1)

    # Head: skull, jaw, nose, ear. The eye is a dark mark under the brow, not a cartoon eye.
    k = s * st["head"]
    skin = st["skin"]
    c.ball(*face(1.2, -0.6), 5.5 * k, 5.4 * k, skin, 0.1)
    c.limb(*face(-1.5, 1.4), *face(-4.2, 2.6), 4.0 * k, 2.5 * k, skin, 0.05)
    c.limb(*face(0.6, 4.8), *face(-1.2, 5.6), 0.9 * k, 1.2 * k, skin, 0.5)
    c.ball(*face(-0.6, -1.0), 1.2 * k, 1.7 * k, skin, -0.5)
    if st["beard"]:
        c.limb(*face(-3.4, 0.6), *face(-4.6, 3.4), 2.4 * k, 2.6 * k, st["beard"])
        c.limb(*face(-5.0, 2.8), *face(-7.6, 3.2), 2.3 * k, 1.1 * k, st["beard"], -0.1)
        c.limb(*face(-2.4, 4.2), *face(-2.5, 5.0), 0.9 * k, 0.8 * k, st["beard"], 0.4)
    else:
        for step in range(2):
            c.put(*face(-3.2, 3.6 + step), skin, 0 if ps.get("mouth") else 1)
        if ps.get("mouth"):
            for step in range(2):
                c.put(*face(-4.1, 3.6 + step), "ink", 0)
    if ps["eyes"]:
        for step in range(3):
            c.put(*face(0.2, 2.2 + step), skin, 0)
    else:
        c.put(*face(0.7, 2.6), "white", 3)
        c.put(*face(0.7, 3.5), "ink", 0)
        c.put(*face(0.7, 4.3), skin, 1)
    for step in range(3):
        c.put(*face(2.0, 2.2 + step), "ink" if st["bald"] else st["hair"], 0)
    if not st["bald"]:
        c.limb(*face(3.6, -2.4), *face(4.6, 1.4), 4.1 * k, 2.7 * k, st["hair"])
        c.limb(*face(2.6, -3.6), *face(-1.6, -4.0), 2.8 * k, 1.9 * k, st["hair"], -0.2)
        c.limb(*face(4.8, 1.4), *face(3.6, 4.0), 1.9 * k, 1.0 * k, st["hair"], 0.2)
    if st["band"]:
        c.limb(*face(2.7, -5.4), *face(2.8, 4.7), 1.1 * k, 1.1 * k, st["band"], 0.2)
        a = math.radians(ps["sway"] * 2.4)
        knot = face(2.4, -5.8)
        c.limb(*knot, knot[0] - (3 + math.sin(a) * 6) * k, knot[1] + math.cos(a) * 7 * k, 1.1 * k, 0.6 * k, st["band"])
    if st["hat"] == "helmet":
        c.limb(*face(4.0, -2.0), *face(4.2, 1.4), 5.2 * k, 5.0 * k, "steel", -0.7)
        c.limb(*face(1.8, -5.6), *face(2.2, 6.2), 1.1 * k, 1.0 * k, "steel", 0.2)
    elif st["hat"] == "brim":
        c.limb(*face(6.4, -1.6), *face(6.2, 1.8), 4.4 * k, 4.0 * k, "black", 0.3)
        c.limb(*face(3.4, -8.6), *face(3.2, 8.4), 1.3 * k, 1.1 * k, "black", 0.5)
        c.limb(*face(4.6, -5.0), *face(4.6, 5.0), 0.9 * k, 0.9 * k, "gold")

    if tied:
        limb(j["shoulder_n"], body(0.45, -5.5), 3.6 * b, 2.7 * b, st["sleeve"], 0.05)
        limb(body(0.45, -5.5), body(0.2, -5.0), 2.5 * b, 2.0 * b, skin, -0.2)
        for step in range(3):
            limb(body(0.74 - step * 0.15, -chest_r - 0.8), body(0.70 - step * 0.15, chest_r + 0.6), 0.95, 0.95, "rope", 0.3)
    else:
        weapon("n")
        arm("n", 0.12)
    if st["shield"]:
        x, y = body(0.55, 14.0)
        c.limb(x, y - 19 * s, x + 1, y + 21 * s, 3.2 * s, 3.2 * s, "steel", -0.6)
        c.rect(x - 1, y - 6 * s, 4, 12 * s, "pink", 2)
    c.outline()
    return c


# Clips. Each function returns a list of poses.


def gait(name, frames=16, **extra):
    armed = extra.get("weapon") in ("club", "machete")
    return [{**gait_pose(name, i / frames, armed), **extra} for i in range(frames)]


GUARD = dict(lean=5, hip_n=17, knee_n=24, ankle_n=7, hip_f=-13, knee_f=15, ankle_f=4)
KNEEL = dict(lean=6, hip_n=84, knee_n=88, ankle_n=4, hip_f=-4, knee_f=84, ankle_f=-30)
SITTING = dict(lean=8, hip_n=66, knee_n=146, ankle_n=-24, hip_f=62, knee_f=143, ankle_f=-24, head=10)
LYING = dict(roll=-88, lean=0, hip_n=9, knee_n=16, hip_f=2, knee_f=6, ankle_n=-20, ankle_f=-24,
             sho_n=10, elb_n=46, sho_f=4, elb_f=30, head=6, eyes=1, sway=-20)


def looped(frames, base, **amounts):
    """A held pose that keeps breathing."""
    result = []
    for i in range(frames):
        a = 2 * math.pi * i / frames
        p = {**REST, **base}
        p["breath"] = 0.5 - 0.5 * math.cos(a)
        for joint, amount in amounts.items():
            p[joint] += amount * math.sin(a - 0.5)
        result.append(p)
    return result


def jump():
    return keyed(8,
        (0.0, dict(lean=7, hip_n=38, knee_n=52, ankle_n=-6, hip_f=-17, knee_f=7, ankle_f=-32, sho_n=-34, elb_n=52, sho_f=72, elb_f=58, head=-9, sway=-6)),
        (0.45, dict(lean=9, hip_n=52, knee_n=78, ankle_n=-10, hip_f=6, knee_f=52, ankle_f=-24, sho_n=-12, elb_n=48, sho_f=46, elb_f=52, head=-3, sway=8)),
        (1.0, dict(lean=5, hip_n=25, knee_n=26, ankle_n=-10, hip_f=3, knee_f=24, ankle_f=-18, sho_n=34, elb_n=38, sho_f=-22, elb_f=30, head=5, sway=30)))


def land():
    return keyed(6,
        (0.0, dict(lean=10, hip_n=30, knee_n=40, ankle_n=8, hip_f=8, knee_f=34, ankle_f=20, sho_n=24, elb_n=36, sho_f=-14, elb_f=30, sway=18)),
        (0.35, dict(lean=26, hip_n=60, knee_n=88, ankle_n=27, hip_f=40, knee_f=80, ankle_f=30, sho_n=-22, elb_n=38, sho_f=20, elb_f=42, head=-12, sway=2)),
        (1.0, dict(REST)))


def stop():
    return keyed(6,
        (0.0, dict(lean=2, hip_n=36, knee_n=16, ankle_n=6, hip_f=-6, knee_f=48, ankle_f=-6, sho_n=-30, elb_n=70, sho_f=30, elb_f=74, sway=-8)),
        (0.4, dict(lean=-7, hip_n=33, knee_n=28, ankle_n=0, hip_f=2, knee_f=42, ankle_f=14, sho_n=14, elb_n=48, sho_f=22, elb_f=46, head=7, sway=-14)),
        (1.0, dict(REST)))


def punch():
    return keyed(10,
        (0.0, dict(GUARD, sho_n=-20, elb_n=104, sho_f=38, elb_f=108, twist=-0.02)),
        (0.2, dict(lean=1, hip_f=-9, knee_f=24, sho_n=-46, elb_n=122, sho_f=48, elb_f=96, twist=-0.045, head=2)),
        (0.44, dict(lean=17, hip_n=33, knee_n=38, ankle_n=6, hip_f=-27, knee_f=9, ankle_f=-14, sho_n=84, elb_n=5, sho_f=-4, elb_f=112, twist=0.06, head=-9, sway=-8, mouth=True)),
        (0.58, dict(lean=16, sho_n=80, elb_n=10, twist=0.055)),
        (1.0, dict(GUARD, sho_n=2, elb_n=64, sho_f=22, elb_f=70, twist=0.0, ankle_f=4, head=0, sway=6)))


def slash(weapon="machete", frames=12):
    return [{**p, "weapon": weapon} for p in keyed(frames,
        (0.0, dict(GUARD, sho_n=8, elb_n=58, sho_f=26, elb_f=60, wrist=62, twist=0.0)),
        (0.3, dict(lean=-7, hip_n=12, knee_n=20, hip_f=-10, knee_f=30, ankle_f=14, sho_n=168, elb_n=62, sho_f=52, elb_f=50, wrist=48, twist=-0.05, head=5)),
        (0.42, dict(lean=-5, sho_n=172, elb_n=66, wrist=52)),
        (0.58, dict(lean=19, hip_n=36, knee_n=42, ankle_n=6, hip_f=-26, knee_f=10, ankle_f=-14, sho_n=74, elb_n=14, sho_f=-16, elb_f=58, wrist=12, twist=0.06, head=-9, sway=-10, mouth=True)),
        (0.72, dict(lean=24, sho_n=14, elb_n=12, wrist=6, sho_f=-28, twist=0.045)),
        (1.0, dict(GUARD, sho_n=2, elb_n=44, sho_f=12, elb_f=40, wrist=50, twist=0.0, ankle_f=4, head=0, sway=4)))]


def throw(what):
    poses = keyed(10,
        (0.0, dict(GUARD, sho_n=10, elb_n=60, sho_f=16, elb_f=40, wrist=0)),
        (0.4, dict(lean=-13, hip_n=30, knee_n=22, hip_f=-4, knee_f=34, ankle_f=22, sho_n=-104, elb_n=-28, sho_f=74, elb_f=16, twist=-0.06, head=8)),
        (0.62, dict(lean=17, hip_n=34, knee_n=38, hip_f=-27, knee_f=10, ankle_f=-14, sho_n=112, elb_n=10, sho_f=-22, elb_f=40, twist=0.06, head=-8)),
        (0.78, dict(lean=24, sho_n=38, elb_n=22, sho_f=-34)),
        (1.0, dict(GUARD, sho_n=4, elb_n=34, sho_f=12, elb_f=34, twist=0.0, ankle_f=4, head=0)))
    return [{**p, "weapon": what if i < 6 else None} for i, p in enumerate(poses)]


def hurt():
    return keyed(5,
        (0.0, dict(lean=-4, head=-10, sho_n=20, elb_n=40, sho_f=30, elb_f=44)),
        (0.35, dict(lean=-17, head=16, hip_n=26, knee_n=22, hip_f=-16, knee_f=30, ankle_f=20, sho_n=52, elb_n=54, sho_f=66, elb_f=46, sway=-16, mouth=True)),
        (1.0, dict(REST, lean=6, hip_n=12, knee_n=18, hip_f=-10, knee_f=14)))


def fall():
    """Knees give way, the body drops back, hits the ground and settles."""
    return keyed(12,
        (0.0, dict(lean=-14, head=14, hip_n=22, knee_n=24, hip_f=-12, knee_f=32, sho_n=46, elb_n=50, sho_f=60, elb_f=44)),
        (0.3, dict(lean=-6, roll=-20, head=18, hip_n=44, knee_n=84, ankle_n=18, hip_f=30, knee_f=88, ankle_f=16, sho_n=64, elb_n=36, sho_f=82, elb_f=30, sway=14)),
        (0.6, dict(lean=4, roll=-72, head=10, hip_n=58, knee_n=74, ankle_n=-6, hip_f=40, knee_f=60, sho_n=96, elb_n=20, sho_f=112, elb_f=24)),
        (0.74, dict(roll=-90, lean=2, hip_n=46, knee_n=52, hip_f=26, knee_f=36, sho_n=60, elb_n=20, sho_f=70, elb_f=18, head=-6)),
        (1.0, dict(roll=-89, lean=0, hip_n=26, knee_n=48, ankle_n=-10, hip_f=2, knee_f=5, ankle_f=-26, sho_n=-16, elb_n=26, sho_f=30, elb_f=26, head=2, eyes=1, sway=0)))


def pant(weapon=None):
    """Out of breath, hands on the knees."""
    base = dict(lean=38, hip_n=24, knee_n=36, ankle_n=12, hip_f=4, knee_f=28, ankle_f=24, sho_n=18, elb_n=16, sho_f=26, elb_f=14, head=-16, mouth=True, weapon=weapon, wrist=-8)
    return looped(8, base, lean=3.5, sho_n=2, head=-4)


def grab():
    return looped(1, dict(GUARD, sho_n=62, elb_n=24, sho_f=74, elb_f=18, lean=12, head=-6))


def common(carry=None, thrown="stone"):
    held = dict(weapon=carry, wrist=18) if carry else {}
    return [
        ("IDLE", idle(**held)), ("WALK", gait("walk", **held)), ("JOG", gait("jog", **held)), ("RUN", gait("run", **held)),
        ("HURT", hurt()), ("FALLING", fall()), ("THROW", throw(thrown)), ("CLUB", slash("club")),
        ("PANT", pant(carry)), ("GRAB", grab()),
    ]


def hero():
    tied = [{**p, "tied": True} for p in looped(8, SITTING, lean=6, head=-7)]
    return [
        ("IDLE", idle()), ("WALK", gait("walk")), ("JOG", gait("jog")), ("RUN", gait("run")),
        ("JUMP", jump()), ("LAND", land()), ("STOP", stop()), ("PUNCH", punch()), ("SLASH", slash()),
        ("TIED", tied), ("HURT", hurt()), ("LYING", looped(6, LYING, sho_n=1.5)),
        ("OPEN_ARMS", looped(6, dict(KNEEL, sho_n=72, elb_n=26, sho_f=96, elb_f=18, head=-4), sho_n=3, sho_f=-2)),
        ("HUG", looped(6, dict(KNEEL, lean=13, sho_n=56, elb_n=52, sho_f=66, elb_f=44, head=12, eyes=1), lean=1.0)),
        ("GRIEF", looped(6, dict(KNEEL, lean=30, sho_n=24, elb_n=8, sho_f=30, elb_f=12, head=24, eyes=1), lean=2.5, head=5)),
        ("TIED_LYING", [{**p, "tied": True} for p in looped(6, LYING)]),
    ]


def child():
    kick = [{**REST, **dict(roll=38, lean=16, hip_n=30 + 42 * math.sin(a), knee_n=52 + 34 * math.cos(a),
             hip_f=30 - 42 * math.sin(a), knee_f=52 - 34 * math.cos(a), sho_n=96 + 26 * math.sin(a + 1), elb_n=40,
             sho_f=84 - 26 * math.sin(a), elb_f=44, head=-20, mouth=True, sway=10)} for a in (math.pi * k / 4 for k in range(8))]
    return [
        ("IDLE", idle()), ("WALK", gait("walk")), ("JOG", gait("jog")), ("RUN", gait("run")),
        ("LYING", looped(6, LYING, sho_n=1.5)),
        ("REACH", looped(6, dict(lean=9, hip_n=14, knee_n=18, hip_f=-10, knee_f=8, sho_n=84, elb_n=14, sho_f=98, elb_f=10, mouth=True), sho_n=5, sho_f=-4)),
        ("KICK", kick), ("CLUB_WALK", gait("walk", weapon="club", wrist=20)),
        ("TIED", [{**p, "tied": True} for p in looped(8, SITTING, lean=4, head=-6)]),
    ]


def sheet(st, clips, size=(192, 160)):
    poses = [(name, p) for name, clip in clips for p in clip]
    rows = math.ceil(len(poses) / COLUMNS)
    c = Canvas(size[0] * COLUMNS, size[1] * rows)
    planted = {}
    for i, (name, p) in enumerate(poses):
        anchor = 0.0
        if name in ("PUNCH", "SLASH", "CLUB", "THROW", "LAND", "HURT", "STOP"):
            # The back foot stays where it was: the body moves over it.
            x = skeleton(st, p)["ball_f"][0]
            planted.setdefault(name, x)
            anchor = x - planted[name]
        c.paste(person(st, p, size, anchor), i % COLUMNS * size[0], i // COLUMNS * size[1])
    return c


KID = dict(size=0.7, head=1.2, bulk=0.9)
LAPACHO = dict(skin="tan", hair="black", top="khaki", sleeve="tan", pants="black", scarf="pink")
BIG = (264, 220)
LAYERS = ("skin", "hair", "clothes")


def layered(name, st, clips, layers=LAYERS):
    c = sheet(st, clips)
    for layer in layers:
        c.save(f"{OUT}/{name}_{layer}.png", RAMPS, only=(layer,))
    c.save(f"{OUT}/{name}_base.png", RAMPS, skip=layers)


def plain(name, st, clips, size=(192, 160)):
    sheet(st, clips, size).save(f"{OUT}/{name}.png", RAMPS)


JOBS = {
    "woman": lambda: layered("woman", style(woman=True, tail=True, pack=True, bulk=0.88, band="teal"), hero()),
    "man": lambda: layered("man", style(pack=True, bulk=1.04), hero()),
    "son": lambda: layered("son", style(top="teal", sleeve="teal", **KID), child(), ("skin", "hair")),
    "child": lambda: plain("child", style(skin="tan", hair="black", top="pink", sleeve="pink", **KID), child()),
    "raider": lambda: plain("raider", style(band="pink", bulk=1.08, **LAPACHO), common()),
    "thrower": lambda: plain("thrower", style(bulk=0.94, hat="brim", **{**LAPACHO, "top": "wine"}), common()),
    "shield": lambda: plain("shield", style(bulk=1.16, band="pink", shield=True, **LAPACHO), common()),
    "guard": lambda: plain("guard", style(bulk=1.04, hat="helmet", **{**LAPACHO, "top": "pack"}), common("club")),
    "rosa": lambda: plain("rosa", style(woman=True, skin="tan", hair="white", top="wine", sleeve="wine", scarf="teal", skirt=True, bulk=0.98, size=0.95), common()[:2]),
    "tito": lambda: plain("tito", style(skin="tan", hair="white", top="pants", sleeve="white", pants="khaki", beard="white", belly=1.5, size=0.97), common()[:2]),
    "ignacio": lambda: plain("ignacio", style(size=1.22, bulk=1.24, skin="tan", top="tan", sleeve="tan", pants="black", bald=True, beard="beard", scarf="pink", bare=True), common("club"), BIG),
    "collector": lambda: plain("collector", style(size=1.14, bulk=1.2, belly=5.5, skin="tan", hair="black", top="wine", sleeve="white", pants="black", beard="black", hat="brim", scarf="gold"), common(thrown="coins"), BIG),
}


def write_clips():
    """Frame numbers and strides, shared with the game."""
    lines = ["class_name Clips", "extends RefCounted", "## Generated by tools/characters.py. Each clip is Vector2i(first frame, frame count).", "",
             f"const COLUMNS := {COLUMNS}", "## Distance covered by one cycle of each gait, as a fraction of body height."]
    lines += [f"const {name.upper()}_STRIDE := {motion.stride(name):.4f}" for name in motion.GAITS]
    for prefix, clips in (("", common()), ("HERO_", hero()), ("CHILD_", child())):
        lines.append("")
        first = 0
        for name, poses in clips:
            lines.append(f"const {prefix}{name} := Vector2i({first}, {len(poses)})")
            first += len(poses)
    with open(f"{ROOT}/scripts/clips.gd", "w") as file:
        file.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    write_clips()
    for job in sys.argv[1:] or JOBS:
        JOBS[job]()
