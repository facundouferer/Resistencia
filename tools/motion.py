"""Human motion: joint angles over time, in degrees, seen from the side.

Hip, knee and ankle curves follow the usual shape of measured human gait. Angles are
flexion: hip and shoulder positive forward, knee and elbow positive bent, ankle positive toes up.
Thigh and upper arm are measured from the vertical, not from the trunk.
"""
import math

# Segment lengths as fractions of body height, as in standard anthropometric tables.
THIGH, SHANK, ANKLE_HEIGHT, FOOT = 0.245, 0.246, 0.039, 0.115
TRUNK, UPPER_ARM, FOREARM = 0.288, 0.180, 0.146

REST = dict(lean=2, hip_n=3, knee_n=4, ankle_n=1, hip_f=-4, knee_f=5, ankle_f=9, sho_n=-3, elb_n=14,
            sho_f=6, elb_f=18, twist=0, roll=0, wrist=70, eyes=0, head=0, breath=0, sway=0, lift=0, shift=0,
            mouth=False, weapon=None)

# Percent of the cycle from heel strike: angle.
GAITS = {
    "walk": dict(
        stance=0.61, lean=3, height=(0.519, 0.007, 0.05),
        hip={0: 29, 10: 25, 20: 15, 30: 5, 40: -5, 50: -11, 60: -4, 70: 13, 80: 26, 90: 32},
        knee={0: 4, 8: 14, 14: 18, 20: 16, 30: 8, 40: 5, 50: 13, 60: 37, 70: 60, 74: 62, 82: 46, 91: 16, 97: 3},
        ankle={0: 0, 7: -7, 20: 3, 40: 10, 48: 9, 60: -15, 65: -17, 75: -3, 85: 1},
        shoulder=(2, 19), elbow=(20, 9)),
    "jog": dict(
        stance=0.40, lean=7, height=(0.487, 0.017, 0.18),
        hip={0: 32, 10: 28, 20: 14, 30: 0, 40: -11, 48: -10, 60: 8, 72: 30, 84: 39, 94: 35},
        knee={0: 13, 8: 28, 16: 36, 26: 28, 36: 18, 42: 20, 52: 45, 64: 80, 72: 82, 84: 50, 94: 17},
        ankle={0: 4, 15: 18, 26: 15, 40: -19, 47: -20, 62: -5, 80: 4},
        shoulder=(-4, 27), elbow=(82, 12)),
    "run": dict(
        stance=0.31, lean=11, height=(0.479, 0.021, 0.15),
        hip={0: 41, 8: 36, 16: 20, 24: 2, 31: -13, 40: -16, 52: 4, 64: 32, 76: 53, 88: 54, 95: 47},
        knee={0: 17, 7: 33, 13: 40, 22: 28, 31: 17, 38: 24, 48: 58, 60: 102, 68: 110, 78: 90, 90: 40, 96: 20},
        ankle={0: 6, 12: 22, 20: 16, 31: -20, 38: -23, 55: -8, 80: 5},
        shoulder=(-6, 42), elbow=(92, 16)),
}


def _slope(x0, y0, x1, y1, x2, y2):
    """Monotone slope, so curves never overshoot a joint limit."""
    a, b = (y1 - y0) / (x1 - x0), (y2 - y1) / (x2 - x1)
    return 0.0 if a * b <= 0 else 2 * a * b / (a + b)


def _hermite(t, y1, y2, m1, m2, h):
    return ((2 * t**3 - 3 * t**2 + 1) * y1 + (t**3 - 2 * t**2 + t) * h * m1
            + (-2 * t**3 + 3 * t**2) * y2 + (t**3 - t**2) * h * m2)


def cyclic(curve, percent):
    points = sorted(curve.items())
    points = [(x - 100, y) for x, y in points[-2:]] + points + [(x + 100, y) for x, y in points[:3]]
    percent %= 100
    i = max(k for k in range(len(points)) if points[k][0] <= percent)
    (x0, y0), (x1, y1), (x2, y2), (x3, y3) = points[i - 1:i + 3]
    m1, m2 = _slope(x0, y0, x1, y1, x2, y2), _slope(x1, y1, x2, y2, x3, y3)
    return _hermite((percent - x1) / (x2 - x1), y1, y2, m1, m2, x2 - x1)


def leg_points(pose, side):
    """Knee, ankle, heel and toe relative to the hip joint, for a body of height 1."""
    a = math.radians(pose["hip_" + side])
    b = a - math.radians(pose["knee_" + side])
    f = b + math.radians(90 + pose["ankle_" + side])
    knee = (math.sin(a) * THIGH, math.cos(a) * THIGH)
    ankle = (knee[0] + math.sin(b) * SHANK, knee[1] + math.cos(b) * SHANK)
    down = f - math.pi / 2
    sole = (ankle[0] + math.sin(down) * ANKLE_HEIGHT, ankle[1] + math.cos(down) * ANKLE_HEIGHT)
    heel = (sole[0] - math.sin(f) * FOOT * 0.24, sole[1] - math.cos(f) * FOOT * 0.24)
    ball = (sole[0] + math.sin(f) * FOOT * 0.62, sole[1] + math.cos(f) * FOOT * 0.62)
    # Toes stay flat on the ground while the heel rises.
    toe_angle = max(f, math.pi / 2 - 0.12)
    toe = (ball[0] + math.sin(toe_angle) * FOOT * 0.38, ball[1] + math.cos(toe_angle) * FOOT * 0.38)
    return knee, ankle, heel, ball, toe


def reach_down(pose, side):
    return max(point[1] for point in leg_points(pose, side)[2:])


def gait_pose(name, phase, weapon=None):
    g = GAITS[name]
    pose = dict(REST)
    for side, offset in (("n", 0), ("f", 50)):
        angles = planted_leg(name, phase + offset / 100)
        pose["hip_" + side], pose["knee_" + side], pose["ankle_" + side] = angles
        # Arms counter the opposite leg, slightly late, and bend more going forward.
        swing = -math.cos(2 * math.pi * (phase + offset / 100 - 0.03))
        pose["sho_" + side] = g["shoulder"][0] + g["shoulder"][1] * swing
        pose["elb_" + side] = g["elbow"][0] + g["elbow"][1] * swing
    if weapon:
        pose["sho_n"] = pose["sho_n"] * 0.45 - 4
        pose["elb_n"] = 34 + (pose["elb_n"] - g["elbow"][0]) * 0.4
    twice = 4 * math.pi * phase
    pose["lean"] = g["lean"] + 1.3 * math.sin(twice + 0.6)
    pose["head"] = -pose["lean"] * 0.65
    pose["sway"] = math.sin(twice - 1.1) * (3 if name == "walk" else 6) + (4 if name == "walk" else 13)
    pose["twist"] = -math.cos(2 * math.pi * (phase - 0.03)) * (0.014 if name == "walk" else 0.022)
    pose["hip_height"] = hip_height(name, phase)
    return pose


def hip_height(name, phase):
    """Lowest just after contact, highest at mid stance (walking) or mid flight (running)."""
    mean, amplitude, lowest = GAITS[name]["height"]
    return mean - amplitude * math.cos(4 * math.pi * (phase - lowest))


def _raw_leg(name, phase):
    return {k + "_n": cyclic(GAITS[name][k], phase * 100) for k in ("hip", "knee", "ankle")}


def _contact(pose):
    """The part of the sole that carries the weight: its lowest point."""
    return max(leg_points(pose, "n")[2:4], key=lambda point: point[1])


def stride(name):
    """Distance covered in one cycle, for height 1."""
    first, last = 0.15 * GAITS[name]["stance"], 0.85 * GAITS[name]["stance"]
    xs = [leg_points(_raw_leg(name, p), "n")[3][0] for p in (first, last)]
    return (xs[0] - xs[1]) / (last - first)


def _correction(name, phase):
    """How far the supporting foot must move to stay planted on the ground."""
    stance = GAITS[name]["stance"]
    points = leg_points(_raw_leg(name, phase), "n")
    middle = leg_points(_raw_leg(name, stance / 2), "n")[3][0]
    dx = middle - stride(name) * (phase - stance / 2) - points[3][0]
    return dx, hip_height(name, phase) - max(p[1] for p in points[2:])


def planted_leg(name, phase):
    """Hip, knee and ankle angles with the foot locked to the ground during stance."""
    stance, phase = GAITS[name]["stance"], phase % 1
    raw = _raw_leg(name, phase)
    if phase <= stance:
        dx, dy = _correction(name, phase)
    else:
        # Release the correction early in the swing and prepare the next one at its end.
        t = (phase - stance) / (1 - stance)
        out, into = _correction(name, stance), _correction(name, 0.0)
        keep, ready = max(0.0, 1 - t / 0.45) ** 2, max(0.0, (t - 0.55) / 0.45) ** 2
        dx, dy = (out[i] * keep + into[i] * ready for i in (0, 1))
        lowest = max(p[1] for p in leg_points(raw, "n")[2:]) + dy
        # A swinging foot clears the ground.
        dy = min(dy, dy - (lowest - hip_height(name, phase) + 0.012 * math.sin(math.pi * t)))
    hip, knee, ankle = raw["hip_n"], raw["knee_n"], raw["ankle_n"]
    foot = hip - knee + ankle
    _, (x, y), *_ = leg_points(raw, "n")
    x, y = x + dx, y + dy
    length = min(math.hypot(x, y), (THIGH + SHANK) * 0.9995)
    inner = math.acos((THIGH**2 + SHANK**2 - length**2) / (2 * THIGH * SHANK))
    knee = 180 - math.degrees(inner)
    lead = math.degrees(math.acos((THIGH**2 + length**2 - SHANK**2) / (2 * THIGH * length)))
    hip = math.degrees(math.atan2(x, y)) + lead
    return hip, knee, foot - hip + knee


def keyed(frames, *keys):
    """Smooth motion through (time, changes) keys. Unnamed joints keep the previous key's angle."""
    poses, current = [], dict(REST)
    for time, changes in keys:
        current = {**current, **changes}
        poses.append((time, current))
    result = []
    for i in range(frames):
        t = i / max(1, frames - 1)
        k = max(j for j in range(len(poses)) if poses[j][0] <= t)
        k = min(k, len(poses) - 2) if len(poses) > 1 else 0
        if len(poses) == 1:
            result.append(dict(poses[0][1]))
            continue
        around = [poses[max(0, k - 1)], poses[k], poses[k + 1], poses[min(len(poses) - 1, k + 2)]]
        span = around[2][0] - around[1][0]
        pose = {}
        for joint, value in around[1][1].items():
            y = [p[1][joint] for p in around]
            if not isinstance(value, (int, float)) or isinstance(value, bool):
                pose[joint] = value
                continue
            m1 = _slope(around[0][0], y[0], around[1][0], y[1], around[2][0], y[2]) if k else 0.0
            m2 = _slope(around[1][0], y[1], around[2][0], y[2], around[3][0], y[3]) if k + 2 < len(poses) else 0.0
            pose[joint] = _hermite((t - around[1][0]) / span, y[1], y[2], m1, m2, span)
        result.append(pose)
    return result


def idle(frames=12, **changes):
    """Breathing and a slow weight shift from one leg to the other."""
    result = []
    for i in range(frames):
        a = 2 * math.pi * i / frames
        breath = 0.5 - 0.5 * math.cos(a)
        base = {**REST, **changes}
        base["breath"] = breath
        base["sho_n"] += 1.5 * breath
        base["elb_n"] += 2.5 * breath
        base["elb_f"] += 2.0 * breath
        base["lean"] += 0.7 * math.sin(a)
        base["head"] += 1.0 * math.sin(a - 0.7)
        base["knee_f"] += 1.2 * math.sin(a)
        base["hip_f"] += 0.6 * math.sin(a)
        base["sway"] = 1.2 * math.sin(a - 1.0)
        result.append(base)
    return result
