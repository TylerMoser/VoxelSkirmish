"""What their god does to a man: the pieces the Chosen are made from, for from_cultist.py, from_legionnaire.py and original.py."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Lords'))

from make_lords import *  # noqa: E402,F403
from make_torn_cultists import acolyte  # noqa: E402

DEEP = ((104, 146, 134), (74, 108, 106), (158, 194, 166))  # the flesh it gives
RAW = ((158, 92, 122), (118, 64, 94), (204, 150, 166))  # and where that is still new
CARAPACE = (OCTO, OCTO_DARK, OCTO_LIGHT)
INK = ((56, 50, 68), (38, 34, 46), (90, 82, 106))
BONES = (BONE, BONE_DARK, (240, 230, 206))
LILAC = ((186, 168, 200), (150, 132, 168), (218, 206, 226))
GORE = (74, 36, 54)
SKINS = (PALLID, SKIN, WEAL)
SHADES = (PALLID_DARK, SKIN_DARK, SHADE, HOLLOW, LIPS)
SIDES = (1, -1)


def cultist():
    return acolyte(pendant=False)


def legionnaire():
    return dark_templar(trim=STEEL_LIGHT)


def done(m):
    """The last thing done to each: whatever hangs by nothing goes."""
    whole(m)
    return m


def mottle(cols):
    main, dark, light = cols
    return lambda x, y, z: dark if (x * 3 + y * 5 + z * 7) % 11 == 0 else light if (x * 5 + y * 3 + z * 2) % 13 == 0 else main


def scaly(cols):
    main, dark, light = cols
    return lambda x, y, z: light if (x + z) % 3 == 0 and (y + z) % 2 else dark if (x + y + z) % 4 == 0 else main


def put(m, bone, x0, x1, y0, y1, z0, z1, color):
    """As the model's own, but never over his head, nor outside the box a unit fills."""
    for x in range(min(x0, x1), max(x0, x1) + 1):
        for y in range(max(-7, min(y0, y1)), max(y0, y1) + 1):
            for z in range(max(0, min(z0, z1)), min(31, max(z0, z1)) + 1):
                if abs(x) <= 17 and m.bones.get((x, y, z)) != 'Head':
                    b = bone(x, y, z) if callable(bone) else bone
                    m.put(b, x, x, y, y, z, z, tone(color, x, y, z))


def turn(m, where=lambda b, x, y, z: True, cols=DEEP):
    """His skin, where that says, no longer his own."""
    flesh = mottle(cols)
    for (x, y, z), b in m.bones.items():
        if where(b, x, y, z):
            if m.colors[(x, y, z)] in SKINS:
                m.colors[(x, y, z)] = flesh(x, y, z)
            elif m.colors[(x, y, z)] in SHADES:
                m.colors[(x, y, z)] = cols[1]


def strip(m, where):
    for at in [p for p, b in m.bones.items() if where(b, *p)]:
        m.cut(*at)


def bald(m, cols=None, where=lambda x, y, z: True):
    """Nothing on his head, hair or helm; with [cols], a skull of that, no face on it."""
    strip(m, lambda b, x, y, z: b == 'Hat' and where(x, y, z))
    if cols:
        paint(m, lambda b, x, y, z: b == 'Head' and where(x, y, z), mottle(cols))


def path(points):
    """Every voxel from point to point, a face at a time."""
    out = [tuple(points[0])]
    for q in points[1:]:
        p = out[-1]
        n = max(abs(q[i] - p[i]) for i in range(3)) or 1
        for k in range(1, n + 1):
            way = list(out[-1])
            for axis in (2, 0, 1):
                at = p[axis] + round((q[axis] - p[axis]) * k / n)
                while way[axis] != at:
                    way[axis] += 1 if at > way[axis] else -1
                    out.append(tuple(way))
    return out


def feeler(m, points, bone='Chest', cols=DEEP, fat=1, blunt=0.35):
    """A tentacle by way of the points, [fat] across where it starts and one at its end, its suckers underneath."""
    main, dark, light = cols
    line = path(points)
    side = 1 if sum(x for x, _, _ in line) >= 0 else -1
    for i, (x, y, z) in enumerate(line):
        size = max(1, min(fat, math.ceil(fat * (1 - i / len(line)) + blunt - 0.5)))
        for a in range(size):
            for b in range(size):
                for c in range(size):
                    sucker = c == size - 1 and i % 4 == 1 and b == 0
                    put(m, bone, x + a * side, x + a * side, y + b, y + b, z - c, z - c, light if sucker else dark if c == size - 1 and b and size > 1 else main)


def both_ways(points, s):
    return [(x * s, y, z) for x, y, z in points]


def reach(x):
    return 'UpperArm' if abs(x) <= 9 else 'LowerArm' if abs(x) <= 13 else 'Hand'


def no_arm(m, s, from_=5):
    S = dwarf._side(s)
    strip(m, lambda b, x, y, z: b in (S + 'UpperArm', S + 'LowerArm', S + 'Hand') and abs(x) >= from_)


def tentacle_arm(m, s, cols=DEEP, from_=5, fat=2):
    """In place of his own, from [from_] on: thick at the shoulder, its end curled round whatever he holds."""
    main, dark, light = cols
    S = dwarf._side(s)
    no_arm(m, s, from_)
    for x in range(from_, 18):
        wide = fat if x < 12 else 1
        for y in range(-wide, wide + 1):
            for z in range(18 - wide, 19 + wide):
                if fat == 2 and wide == 2 and abs(y) == 2 and abs(z - 18) == 2 or x == 17 and abs(y) + abs(z - 18) == 2:
                    continue
                color = light if y == -wide and x % 2 and abs(z - 18) < wide else dark if z == 18 - wide or y == -wide and abs(z - 18) < wide else main
                put(m, S + reach(x), x * s, x * s, y, y, z, z, color)
    for way in ([(17, 0, 19), (17, 0, 22), (15, 0, 23), (14, 0, 22)], [(17, -1, 18), (17, -3, 17), (16, -4, 16), (15, -3, 16)], [(17, 1, 17), (17, 2, 15), (16, 2, 14)]):  # it ends in three
        feeler(m, both_ways(way, s), S + 'Hand', cols, 1)


def claw(m, s, cols=CARAPACE, big=0):
    """A crab's, from the elbow: the jaw that stays still on the outside, the one that does not on the inside."""
    main, dark, light = cols
    S, shell_ = dwarf._side(s), mottle(cols)
    no_arm(m, s, 9)
    m.put(S + 'UpperArm', 9 * s, 9 * s, -1, 1, 17, 19, dark)
    put(m, S + 'LowerArm', 10 * s, 12 * s, -2, 2, 15, 21 + big, shell_), rounded(m, (10 * s,), (-2, 2), range(15, 22 + big))
    for jaws, teeth in (({13: (19, 23), 14: (20, 24), 15: (20, 24), 16: (20, 23), 17: (19, 22)}, 0), ({13: (13, 17), 14: (13, 16), 15: (13, 16), 16: (14, 16), 17: (15, 17)}, 1)):
        for x, (low, high) in jaws.items():
            inside = high if teeth else low
            put(m, S + reach(x), x * s, x * s, -2, 2, low, high, lambda a, y, z: BONE if z == inside and abs(y) < 2 and x % 2 == 0 else light if z == (low if teeth else high) else dark if abs(y) == 2 and z == inside else shell_(a, y, z))
            for y in (-2, 2):
                m.cut(x * s, y, low if teeth else high)


def ball(m, x, y, z, bone, s=1, color=SICKLY, look=0):
    """An eye, two by two, looking out to the front; [look] is the corner its pupil is in."""
    for a in (0, 1):
        for c in (0, 1):
            m.put(bone, x + a * s, x + a * s, y, y, z + c, z + c, PUPIL if (a, c) == (look % 2, look // 2) else color)


def great_eye(m, x0, z0, y, bone, r=2, lid=None, cols=DEEP):
    """One to fill a face with, its lids round it."""
    for x in range(-r - 1, r + 2):
        for z in range(-r, r + 1):
            far = math.hypot(x, z * 1.25)
            if far <= r + 0.9:
                edge = far > r + 0.1
                m.put(bone, x0 + x, x0 + x, y, y, z0 + z, z0 + z, (lid or cols[1]) if edge else PUPIL if x == 0 and abs(z) <= 1 else SICKLY if far <= 1.6 else LINEN_LIGHT)


def maw(m, rows, y, bone=trunk, lip=RAW[0]):
    """A mouth where there was none: [rows] is, from the top down, (z, half its width); teeth along both edges."""
    top, low = rows[0][0], rows[-1][0]
    for z, w in rows:
        b = bone(z) if callable(bone) else bone
        for x in range(-w - 1, w + 2):
            at_edge = abs(x) == w + 1
            color = lip if at_edge else BONE if z in (top, low) and (x + w) % 2 == 0 else GORE if (x + z) % 3 else (48, 26, 40)
            m.put(b, x, x, y - at_edge, y - at_edge, z, z, color)
    for x in range(-rows[0][1], rows[0][1] + 1):
        m.put(bone(top + 1) if callable(bone) else bone, x, x, y - 1, y - 1, top + 1, top + 1, lip)
        m.put(bone(low - 1) if callable(bone) else bone, x, x, y - 1, y - 1, low - 1, low - 1, lip)
        if (x + rows[0][1]) % 2 == 0:
            m.put(bone(top) if callable(bone) else bone, x, x, y - 1, y - 1, top, top, BONES[2])


BACK_UP = [(2, 4, 17), (4, 5, 20), (7, 5, 23), (9, 4, 26), (9, 2, 29), (7, 1, 30)]
BACK_OUT = [(3, 4, 16), (6, 5, 17), (10, 5, 20), (13, 4, 23), (13, 2, 25), (11, 1, 26)]
BACK_LOW = [(3, 4, 14), (7, 5, 13), (11, 4, 12), (13, 2, 14), (12, 0, 16)]


def from_his_back(m, ways=(BACK_UP, BACK_LOW), cols=DEEP, fat=2, sides=SIDES):
    for s in sides:
        for way in ways:
            feeler(m, both_ways(way, s), 'Chest', cols, fat)


def face_feelers(m, lows=(19, 16, 18, 14, 17, 15, 19), cols=DEEP, top=22, y=-4, bone='Hat'):
    """A beard of them, from under his nose, each x from -3 with how low it hangs."""
    main, dark, light = cols
    for i, low in enumerate(lows):
        x, out = i - 3, y - (i % 2)
        for z in range(low, top + 1):
            put(m, bone, x, x, out, out, z, z, light if (z + i) % 3 == 0 else dark if i % 2 == 0 and z % 2 else main)
            if z >= 20 and out < y:
                put(m, bone, x, x, y, y, z, z, dark)
        put(m, bone, x, x, out - 1, out - 1, low, low, light)


def no_legs(m, cols=DEEP):
    """Tentacles to go about on."""
    main, dark, light = cols
    strip(m, lambda b, x, y, z: 'Leg' in b or 'Foot' in b)
    flesh = mottle(cols)
    for s in SIDES:
        S = dwarf._side(s)
        m.put(S + 'UpperLeg', s, 4 * s, -1, 1, 5, 9, flesh)
        m.put(S + 'LowerLeg', s, 4 * s, -1, 1, 1, 4, lambda x, y, z: light if y == -1 and z % 2 and abs(x) in (2, 3) else flesh(x, y, z))
        m.put(S + 'Foot', s, 4 * s, -1, 1, 0, 0, dark)
        for way in ([(4, -1, 2), (6, -2, 1), (9, -3, 1), (11, -3, 2), (11, -3, 4), (10, -3, 4)], [(2, -2, 2), (3, -4, 1), (5, -6, 1), (7, -6, 2), (7, -6, 3)], [(4, 1, 2), (7, 2, 1), (9, 2, 1), (9, 2, 3)], [(2, 2, 2), (2, 4, 1), (4, 5, 1), (5, 5, 3)]):
            feeler(m, both_ways(way, s), S + 'Foot', cols, 2, blunt=0.45)


def spines(m, places, bone='Chest', cols=BONES):
    """Bone out through his back: (x, z, how long, how steep); those down the middle are the thick ones."""
    for x, z, long, steep in places:
        start = max(y for (a, y, c), b in m.bones.items() if a == x and abs(c - z) <= 0 and b in ('Chest', 'Spine', 'Hips'))
        feeler(m, [(x, start + 1, z), (x, start + 1 + long // 2, z + long * steep // 2), (x, start + long, z + long * steep)], bone, cols, 1 if x else 2, blunt=0.1)


def rider(m, cols=CARAPACE, z=27, r=(4.6, 5.0, 5.0, 4.4, 3.2)):
    """An octopus with somebody's head in its arms."""
    skin = mottle(cols)
    for i, a in enumerate(r):
        if z + i <= 31:
            disk(m, z + i, a, skin, y0=0.3 * i)
    for s in SIDES:
        m.put('Hat', 2 * s, 3 * s, -5, -5, z, z + 1, lambda x, y, c: PUPIL if c == z and abs(x) == 2 else SICKLY)
        m.put('Hat', 2 * s, 4 * s, -5, -4, z + 2, z + 2, cols[1])
    return skin


def wing(m, s, cols=DEEP, web=RAW, y=5, big=1.0):
    """A sail of skin on four fingers, off his shoulder blade."""
    hub = (4, 18)
    tips = [(11, 29), (14, 26), (15, 21), (12, 15)]
    tips = [(hub[0] + round((x - hub[0]) * big), min(31, hub[1] + round((z - hub[1]) * big))) for x, z in tips]
    for (x0, z0), (x1, z1) in zip(tips, tips[1:]):  # the web, scalloped between the fingers
        for x in range(hub[0], 18):
            for z in range(6, 32):
                det = (x0 - hub[0]) * (z1 - hub[1]) - (x1 - hub[0]) * (z0 - hub[1])
                u = ((x - hub[0]) * (z1 - hub[1]) - (x1 - hub[0]) * (z - hub[1])) / det
                v = ((x0 - hub[0]) * (z - hub[1]) - (x - hub[0]) * (z0 - hub[1])) / det
                if u >= 0 and v >= 0 and u + v <= 1 - 1.1 * min(u, v) * (1 if u + v else 0):
                    put(m, 'Chest', x * s, x * s, y, y, z, z, web[1] if (x + z) % 5 else web[0])
    for x, z in tips:
        feeler(m, [(hub[0] * s, y, hub[1]), (x * s, y, z)], 'Chest', (cols[0], cols[1], cols[0]), 1)
        put(m, 'Chest', x * s, x * s, y, y, z, z, BONE)
    put(m, 'Chest', 2 * s, 5 * s, 4, y, 17, 19, cols[0]), put(m, 'Chest', 2 * s, 4 * s, 3, 3, 17, 19, cols[0])


def coral_growth(m, places, cols=CARAPACE):
    """(bone, x, y, z, how tall), each a stem with a branch or two."""
    for i, (bone, x, y, z, tall) in enumerate(places):
        for k in range(tall + 1):
            put(m, bone, x, x, y, y, z + k, z + k, cols[2] if k == tall else cols[0])
        if tall > 1:
            out = 1 if x >= 0 else -1
            put(m, bone, x + out, x + out, y, y, z + tall - 1, z + tall - 1, cols[0]), put(m, bone, x + out, x + out, y, y, z + tall, z + tall, cols[2])
            put(m, bone, x, x, y - 1, y - 1, z + 1 + i % 2, z + 1 + i % 2, cols[1])


def lure(m, y=-4, top=31, glow=SICKLY, stem=INK):
    """What an angler fish hunts with, over his own face."""
    feeler(m, [(0, y + 2, 28), (0, y + 2, top), (0, y - 1, top), (0, y - 3, top - 1)], 'Hat', (stem[0], stem[1], stem[0]), 1)
    put(m, 'Hat', -1, 1, -7, -6, top - 3, top - 2, lambda x, a, z: glow if x == 0 or z == top - 2 else SICKLY_DARK)


def loincloth(m, color, edge, low=4, wide=2):
    other = Model()
    skirt(other, color, low=low)
    for (x, y, z), b in other.bones.items():
        if abs(x) <= wide and abs(y) >= 3:
            m.bones[(x, y, z)], m.colors[(x, y, z)] = b, tone(edge if z == low or abs(x) == wide and z % 3 == 0 else color, x, y, z)


def clawed_feet(m, cols, nails=BONE):
    for s in SIDES:
        S = dwarf._side(s)
        m.put(S + 'Foot', s, 4 * s, -3, 1, 0, 0, cols[1]), m.put(S + 'Foot', s, 4 * s, -3, -2, 1, 1, cols[0])
        for x in (1, 3):
            m.put(S + 'Foot', x * s, x * s, -4, -4, 0, 0, nails)
        m.put(S + 'Foot', 4 * s, 4 * s, -4, -4, 0, 0, nails), m.cut(4 * s, -3, 1)


def octopus(m, cols=DEEP, lows=(17, 15, 18, 13, 17, 14, 18), eyes=SICKLY, tall=True):
    """A head of that kind, where his was."""
    skin = mottle(cols)
    bald(m, cols)
    m.cut(0, -4, 23)
    shell(m, 21, 24, skin)
    rows = [(25, 4.8, 0.2), (26, 5.2, 0.5), (27, 5.4, 0.9), (28, 5.4, 1.2), (29, 5.0, 1.6), (30, 4.3, 2.0), (31, 3.0, 2.3)]
    for z, r, y0 in rows if tall else rows[:5]:
        disk(m, z, r, skin, y0=y0)
    for s in SIDES:
        m.put('Hat', 2 * s, 4 * s, -5, -4, 24, 25, lambda x, y, z: eyes if abs(x) < 4 else cols[1]), m.put('Hat', 2 * s, 2 * s, -5, -5, 24, 24, PUPIL)
        m.put('Hat', 1 * s, 4 * s, -5, -4, 26, 26, cols[1])
    face_feelers(m, lows, cols, top=23)


def small_eyes(m, places, back=False, bones=('Spine', 'Chest', 'Hips', 'Head')):
    """One voxel each, a lid over it: (x, z)."""
    for x, z in places:
        for dz, color in ((0, SICKLY), (1, GORE)):
            ys = [y for y in range(-7, 9) if m.bones.get((x, y, z + dz)) in bones]
            if ys:
                m.recolor(x, max(ys) if back else min(ys), z + dz, color)
