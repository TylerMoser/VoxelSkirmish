"""Twenty-four Lords to choose from, the highest of the Dark Ones and still a man or a woman: only their Chosen is changed by what they
worship. Each is made from their Legionnaire (3B in ../Legionnaires, the Dark Templar) with more on him, and with the gold that
the user keeps for him alone.

The first eight wear the Legionnaire's helm and something on it; the next eight show a face; the last eight have more on the armour.

    python make_lords.py <folder> [numbers]

Writes into the folder, for each, Lord<n>.vox, .json and .lay, as ../Infantry/make_infantry.py does.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Legionnaires'))

from make_legionnaires import *  # noqa: E402,F403

GOLD, GOLD_DARK, GOLD_LIGHT = (206, 158, 62), (154, 110, 44), (242, 206, 116)
NIGHT_FUR = fur((58, 50, 62), (44, 38, 48), (78, 68, 84))


# --- The Legionnaire, and what every Lord has over him ---

def lords_eye(m, z=16, back=False):
    """The Legionnaire's, rimmed with gold and with nothing of the cloth showing through it."""
    mark(m, {at: kind for at, kind in BIG_EYE.items() if kind == 1}, 0, z, GOLD_LIGHT, back=back)
    mark(m, {(x, y): 1 for x, y in ((-1, 1), (0, 1), (1, 1), (-2, 0), (-1, 0), (1, 0), (2, 0), (-1, -1), (0, -1), (1, -1))}, 0, z, SICKLY, back=back)
    mark(m, {(0, 0): 1}, 0, z, PUPIL, back=back)


def under_plates(m):
    """The corners of his arms come through the plates over them as they hang: they are given the plates' colour."""
    paint(m, lambda b, x, y, z: 'UpperArm' in b and abs(x) <= 6 and z == 19, IRON_LIGHT)


def lord(hair=BROWN_HAIR, seed=31, torn=True, cloth=plum, pads=True, cloaked=True, eyed=True, chest=None, hemmed=True):
    """3B without his helm: gold along every hem, torn or not, plate at his shoulders and forearms, a cloak."""
    m = person(cloth, deep, hair, sleeve=iron_mail, hand=IRON_DARK, boots=(IRON, GOLD), tall=2)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and z > 2, iron_mail)
    skirt(m, cloth, None if torn else lambda x, y, z: GOLD if z == 3 else tone(cloth, x, y, z), low=3)
    if torn:
        tatters(m, seed, (3, 4, 5, 6), edge=GOLD)
    hem = lambda x, y, z: GOLD if abs(x) == 4 and hemmed else tone(chest or cloth, x, y, z)  # noqa: E731
    front(m, 4, 13, 19, hem), front(m, 4, 13, 19, hem, 3)
    belt(m, LEATHER_DARK, None, wide=2)
    m.put('Hips', -1, 1, -4, -4, 11, 12, GOLD), m.put('Hips', 0, 0, -4, -4, 12, 12, SICKLY)
    collar(m, GOLD)
    big_fists(m, IRON, GOLD, 11, hands=False)
    if pads:
        pauldrons(m, IRONS, GOLD, long=9), under_plates(m)
    if cloaked and torn:
        torn_cloak(m, deep, GOLD, low=3, seed=seed + 1, lows=(3, 4, 5, 6))
    elif cloaked:
        cloak(m, deep, GOLD, low=3)
    if eyed:
        lords_eye(m)
    lords_eye(m, back=True)
    return m


def ring(m, z, color, a=4, front_=None, bone='Hat', only=lambda x, y: True):
    """Once round his head, [a] out from the middle of it; a helm's front stands further out."""
    f = front_ or a
    cells = {(s * a, y) for s in (1, -1) for y in range(1 - a, a)} | {(x, a) for x in range(1 - a, a)} | {(x, -f) for x in range(-3, 4)}
    if f > a:
        cells |= {(s * (a - 1), -a) for s in (1, -1)} | {(s * a, -y) for s in (1, -1) for y in range(a - 1, f - 1)}
    for x, y in cells:
        if only(x, y):
            on(m, x, y, z, color, bone)


def crown(m, z, a=4, front_=None, high=2, gem=SICKLY):
    """A gold ring with points, the one over his brow the highest."""
    f = front_ or a
    ring(m, z, GOLD_DARK, a, front_), ring(m, z + 1, GOLD, a, front_)
    for i in range(high):
        ring(m, z + 2 + i, GOLD_LIGHT if i == high - 1 else GOLD, a, front_, only=lambda x, y: (x + y + f) % 2 == 0 and (i == 0 or (x if abs(y) == a or y == -f else y) % 4 == 0))
    on(m, 0, -f, z + 1, gem)
    for s in (1, -1):
        on(m, 2 * s, -f, z + 1, PLUM_LIGHT), on(m, a * s, 0, z + 1, gem)


def pale_hair(m, hair):
    crop(m, hair), long_hair(m, hair)


def mantle(m, pelt, clasp=True):
    """Fur, over his shoulders and all round his neck."""
    m.put('Chest', -4, 4, -3, 5, 19, 20, pelt), rounded(m, (-4, 4), (-3, 5), (19, 20))
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 9 * s, -3, 3, 20, 21, pelt), rounded(m, (9 * s,), (-3, 3), (20, 21))
        for y in (-3, 3):
            m.put(P, 5 * s, 9 * s, y, y, 18, 19, pelt)
        for x, y in ((6, -3), (8, -3), (7, 3), (5, 3), (9, 0)):
            m.put(P, x * s, x * s, y, y, 17, 17, pelt)
    if clasp:
        m.put('Chest', -3, 3, -4, -4, 19, 19, lambda x, y, z: GOLD_LIGHT if abs(x) == 3 else GOLD if x % 2 else GOLD_DARK)


def ram(m, s, x0=5, main=GOLD, light=GOLD_LIGHT):
    limb(m, [(x0 * s + x * s, y, z) for x, y, z in ((0, 1, 27), (1, 1, 28), (2, 1, 29), (3, 1, 29), (4, 0, 28), (5, 0, 27), (5, -1, 26), (5, -1, 25), (4, -2, 24), (3, -2, 23), (2, -3, 23), (1, -4, 24), (1, -4, 25), (2, -4, 26))], main, light, thick=2)


# --- In the Legionnaire's helm ---

def gilded():
    m = lord()
    templar_helm(m, GOLD)
    return grown(m)


def crowned():
    m = lord(seed=12)
    templar_helm(m, GOLD)
    crown(m, 27, a=5, front_=6, high=2)
    return grown(m)


def rams():
    m = lord(seed=22)
    templar_helm(m, GOLD)
    ram(m, 1), ram(m, -1)
    return grown(m)


def tentacle_crown():
    m = lord(seed=5)
    templar_helm(m, GOLD)
    ring(m, 28, GOLD, 5, 5)
    for s in (1, -1):
        for y in (-2, 2):
            limb(m, [(5 * s, y, 28), (6 * s, y, 29), (6 * s, y, 30), (7 * s, y, 31), (8 * s, y, 31), (9 * s, y, 30), (8 * s, y, 29)], GOLD, GOLD_LIGHT)
        limb(m, [(3 * s, -5, 28), (3 * s, -5, 29), (3 * s, -5, 30), (4 * s, -6, 31), (5 * s, -6, 30)], GOLD, GOLD_LIGHT)
        limb(m, [(2 * s, 5, 28), (2 * s, 5, 29), (3 * s, 6, 30), (3 * s, 6, 31), (4 * s, 7, 31), (4 * s, 7, 30)], GOLD, GOLD_LIGHT)
    limb(m, [(0, -5, 28), (0, -5, 29), (0, -5, 30), (0, -6, 31), (0, -7, 31), (0, -7, 30)], GOLD, GOLD_LIGHT)
    return grown(m)


def halo():
    m = lord(seed=8)
    templar_helm(m, GOLD)
    for x in range(-11, 12):
        for z in range(19, 32):
            r, at = math.hypot(x, z - 25), math.degrees(math.atan2(z - 25, x)) % 30
            if 5.4 < r <= 7.0:
                m.put('Hat', x, x, 5, 5, z, z, GOLD_LIGHT if r > 6.3 else GOLD)
            elif 7.0 < r <= 10.2 and min(at, 30 - at) * r < 42:
                m.put('Hat', x, x, 5, 5, z, z, GOLD if r < 9 else GOLD_LIGHT)
            elif r <= 5.4 and z >= 21 and (x == 0 or z == 25 or abs(x) == abs(z - 25)):
                m.put('Hat', x, x, 5, 5, z, z, GOLD_DARK)
    return grown(m)


def finned():
    m = lord(seed=17)
    templar_helm(m, GOLD)
    for s in (1, -1):
        for x in range(5, 11):  # a web, and the ribs that hold it out
            for z in range(20, 31):
                r, at = math.hypot(x - 4, z - 25), math.degrees(math.atan2(z - 25, x - 4))
                if -58 <= at <= 72 and r <= 5.4:
                    m.put('Hat', x * s, x * s, 1, 1, z, z, SICKLY_DARK if r > 3 else PLUM_LIGHT)
        for at in (-58, -15, 28, 71):
            last = None
            for i in range(15):
                x, z = 5 + round(i / 2 * math.cos(math.radians(at))), 25 + round(i / 2 * math.sin(math.radians(at)))
                if z <= 31:
                    if last and last[0] != x and last[1] != z:
                        m.put('Hat', x * s, x * s, 1, 1, last[1], last[1], GOLD)
                    m.put('Hat', x * s, x * s, 1, 1, z, z, GOLD_LIGHT if i > 11 else GOLD)
                    last = x, z
        m.put('Hat', 5 * s, 5 * s, 0, 2, 24, 26, GOLD)
    return grown(m)


def crested():
    m = lord(seed=26)
    templar_helm(m, GOLD)
    for at in [p for p, b in m.bones.items() if b == 'Hat' and p[2] >= 29]:
        m.cut(*at)
    hair = lambda x, y, z: PLUM_LIGHT if (y + z) % 3 == 0 else PLUM  # noqa: E731
    m.put('Hat', -3, 3, -3, 3, 29, 29, IRON), rounded(m, (-3, 3), (-3, 3), (29,))
    m.put('Hat', 0, 0, -5, 4, 29, 29, GOLD)
    for y in range(-5, 8):  # from his brow over and down his back
        top = 31 if y <= 4 else 30 - (y - 5) * 2
        low = 30 if y <= 4 else 19 + (7 - y) * 2
        m.put('Hat', -1, 1, y, y, low, top, lambda x, b, z: GOLD_LIGHT if z == low and b > 5 or b == -5 and z == 30 else hair(x, b, z))
    m.put('Hat', -1, 1, 5, 5, 20, 28, GOLD)
    return grown(m)


def golden_face():
    m = lord(seed=3)
    face_guard(m, IRON_DARK)
    shell(m, 21, 28, lambda x, y, z: GOLD if y == -4 else IRON_DARK if z == 21 else IRON_LIGHT if z == 28 else IRON)
    face = lambda x, y, z: BLACK if z == 24 and abs(x) in (1, 2) else GOLD_LIGHT if z == 25 or x == 0 and z > 21 else GOLD  # noqa: E731
    m.put('Hat', -3, 3, -5, -5, 21, 28, face), rounded(m, (-3, 3), (-5,), (21,))
    for x in (-1, 0, 1):
        m.recolor(x, -5, 22, GOLD_DARK)  # a face a good deal calmer than his own
    m.put('Hat', 0, 0, -6, -6, 23, 24, GOLD_LIGHT)
    for x, z in ((0, 27), (-1, 27), (1, 27)):
        m.recolor(x, -5, z, SICKLY if x == 0 else GOLD_DARK)
    disk(m, 29, 4.4, IRON_LIGHT), disk(m, 30, 3.4, IRON)
    m.put('Hat', -4, 4, 5, 5, 25, 25, GOLD)
    for s in (5, -5):
        m.put('Hat', s, s, -3, 3, 25, 25, GOLD)
    return grown(m)


# --- With a face ---

def open_helm():
    m = lord(BLACK_HAIR, seed=31)
    shell(m, 21, 28, lambda x, y, z: GOLD if y == -4 else IRON_DARK if z == 21 else IRON_LIGHT if z == 28 else IRON, open_=True)
    m.put('Hat', -3, 3, -5, -5, 25, 28, lambda x, y, z: GOLD if z == 25 or x == 0 and z < 28 else IRON)
    for s in (1, -1):
        m.put('Hat', 3 * s, 3 * s, -5, -5, 21, 24, GOLD), m.put('Hat', 2 * s, 2 * s, -5, -5, 21, 21, GOLD)
        m.put('Hat', 4 * s, 4 * s, -4, -4, 25, 28, IRON)
    disk(m, 29, 4.4, IRON_LIGHT), disk(m, 30, 3.4, IRON)
    m.put('Hat', -4, 4, 5, 5, 25, 25, GOLD)
    for s in (5, -5):
        m.put('Hat', s, s, -3, 3, 25, 25, GOLD)
    stubble(m, PALLID_DARK)
    return grown(m)


def old_king():
    m = lord(GREY_HAIR, seed=14, torn=False)
    pale_hair(m, GREY_HAIR)
    beard(m, GREY_HAIR, low=19)
    m.put('Head', -1, 1, -5, -5, 19, 21, lambda x, y, z: GREY_HAIR[(x + z) % 3 == 0]), m.put('Head', -1, 1, -5, -5, 19, 19, GOLD)
    crown(m, 26, a=4, high=2)
    return grown(m)


def high_priest():
    m = lord(GREY_HAIR, seed=9, torn=False)
    beard(m, GREY_HAIR, low=20)
    for s in (1, -1):  # a stole
        for z in range(13, 19):
            over(m, 3 * s, -4, z, GOLD_DARK if z % 3 == 0 else GOLD)
        m.put('Front' + dwarf._side(s) + 'Flap', 2 * s, 3 * s, -4, -4, 7, 10, lambda x, y, z: GOLD_LIGHT if z == 7 else SICKLY_DARK if z == 9 and abs(x) == 2 else GOLD)
    ring(m, 26, GOLD, 4), ring(m, 27, plum, 4), ring(m, 28, plum, 4), disk(m, 28, 3.9, deep)
    for z, w in ((26, 3), (27, 4), (28, 4), (29, 3), (30, 2), (31, 1)):
        for y in (-4, 4):
            m.put('Hat', -w, w, y, y, z, z, lambda x, a, c: GOLD if x == 0 or abs(x) == w or c == 26 else plum(x, a, c))
    m.put('Hat', -3, 3, -3, 3, 29, 29, deep)
    for x, z in ((0, 29), (-1, 28), (1, 28), (0, 27)):
        m.recolor(x, -4, z, GOLD_LIGHT)
    m.recolor(0, -4, 28, SICKLY)
    return grown(m)


def hooded():
    m = lord(BLACK_HAIR, seed=20)
    cape(m, plum, GOLD, low=18)
    pauldrons(m, IRONS, GOLD, long=9)
    hood(m, plum, GOLD, tail=4)
    m.put('Hat', -3, 3, -5, -5, 27, 28, GOLD), rounded(m, (-3, 3), (-5,), (28,))
    for x in range(-2, 3):
        m.put('Head', x, x, -4, -4, 26, 26, SICKLY if x == 0 else GOLD_LIGHT)
    beard(m, BLACK_HAIR)
    return grown(m)


def half_mask():
    m = lord(seed=27)
    shaved(m, PALLID_DARK)
    paint(m, lambda b, x, y, z: b == 'Head' and m.colors[(x, y, z)] in BROWN_HAIR, SKIN)
    grown(m)
    m.put('Head', 1, 3, -4, -4, 21, 27, lambda x, y, z: BLACK if z == 24 and x in (1, 2) else GOLD_LIGHT if z in (25, 27) else GOLD_DARK if z == 22 and x == 1 else GOLD)
    m.put('Head', 4, 4, -3, 0, 22, 27, lambda x, y, z: GOLD_DARK if z == 24 else GOLD), m.put('Head', 0, 3, -3, 0, 28, 28, GOLD)
    m.recolor(1, -4, 24, SICKLY)
    for at in ((-2, -3, 25), (-2, -3, 23), (-2, -3, 22), (-1, -3, 21)):
        m.recolor(*at, WEAL)
    for s in (1, -1):
        m.put('Chest', 4 * s, 4 * s, -2, 2, 21, 21, GOLD)
    return m


def lady():
    m = lord(BLACK_HAIR, seed=7, torn=False)
    pale_hair(m, BLACK_HAIR)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 25 and y == -3 and abs(x) <= 2, SKIN)
    c = strands(BLACK_HAIR)
    for s in (1, -1):
        m.put('Hat', 4 * s, 4 * s, -2, 3, 20, 26, c)
        m.put('Hat', 3 * s, 3 * s, -4, -4, 23, 26, c)
    m.put('Hat', -3, 3, 4, 4, 15, 27, c), m.put('Hat', -2, 2, 5, 5, 14, 25, c)
    ring(m, 27, GOLD, 4)
    for s in (1, -1):  # arms, for a diadem
        limb(m, [(s, -4, 28), (s, -4, 29), (2 * s, -4, 30), (3 * s, -4, 30), (3 * s, -4, 29)], GOLD, GOLD_LIGHT)
        limb(m, [(4 * s, -1, 28), (5 * s, -1, 29), (6 * s, -1, 29), (6 * s, -1, 28)], GOLD, GOLD_LIGHT)
    m.put('Hat', 0, 0, -5, -5, 26, 28, lambda x, y, z: SICKLY if z == 27 else GOLD_LIGHT), m.put('Hat', 0, 0, -4, -4, 26, 30, GOLD_LIGHT)
    grown(m)
    for x in (-1, 0, 1):
        m.recolor(x, -3, 22, (160, 106, 104))
    return m


def acolyte_crowned():
    m = lord(BROWN_HAIR, seed=5)
    mop(m, BROWN_HAIR)
    crown(m, 26, a=5, high=2)
    return grown(m)


def laurels():
    m = lord(GREY_HAIR, seed=33, torn=False, cloaked=False, eyed=False)
    cloak(m, plum, GOLD, low=3)
    for z in range(13, 20):  # a cloak's end, brought round over the one shoulder
        at = round(4 - 7 * (19 - z) / 6)
        for x in range(at - 1, 5):
            over(m, x, -3, z, GOLD if x == at - 1 else plum)
    crop(m, GREY_HAIR)
    for y in range(-3, 4):
        for s in (4, -4):
            on(m, s, y, 26, GOLD_LIGHT if y % 2 else GOLD), on(m, s, y, 27 if y % 2 else 25, GOLD_LIGHT)
    m.put('Hat', -3, 3, 4, 4, 26, 26, GOLD_LIGHT)
    for x in (-3, -2, -1, 1, 2, 3):
        m.put('Hat', x, x, -4, -4, 26, 27 if x % 2 else 26, GOLD_LIGHT if x % 2 else GOLD)
    return grown(m)


# --- With more on the armour ---

def gilded_plate():
    m = harness(IRONS, GOLD, under=deep, low=8, belt_=LEATHER_DARK)
    for z in range(8, 12, 2):
        paint(m, lambda b, x, y, c, z=z: 'Flap' in b and c == z, GOLD_DARK)
    torn_surcoat(m, plum, GOLD, low=3, wide=3, seed=31, lows=(3, 4, 5))
    torn_cloak(m, deep, GOLD, low=3, seed=9, lows=(3, 4, 5, 6))
    for at in [p for p, b in m.bones.items() if 'Back' in b and 'Hem' in b and abs(p[0]) > 4]:
        m.cut(*at)  # there is no skirt at his sides for these to hang beside
    lords_eye(m), lords_eye(m, back=True), under_plates(m)
    collar(m, GOLD)
    templar_helm(m, GOLD)
    return grown(m)


def golden_scales():
    scales = lambda x, y, z: GOLD_LIGHT if z % 2 and (x + z // 2) % 2 else GOLD if (x + z // 2) % 2 or z % 2 else GOLD_DARK  # noqa: E731
    m = lord(seed=24, chest=scales, eyed=False)
    paint(m, lambda b, x, y, z: 'Flap' in b and y < 3 and z >= 8 and not b.startswith('Back') or b == 'Hips' and y == -3 and 8 <= z <= 10, scales)
    m.put('Chest', -2, 2, -4, -4, 15, 17, IRON_DARK), m.put('Chest', -1, 1, -4, -4, 14, 18, IRON_DARK)
    for x, z in ((-1, 17), (0, 17), (1, 17), (-1, 15), (0, 15), (1, 15), (-1, 16), (1, 16), (-2, 16), (2, 16)):
        m.recolor(x, -4, z, SICKLY)
    m.recolor(0, -4, 16, PUPIL)
    templar_helm(m, GOLD)
    return grown(m)


def fur_mantle():
    m = lord(seed=15)
    mantle(m, NIGHT_FUR)
    templar_helm(m, GOLD)
    return grown(m)


def golden_kraken():
    m = lord(seed=18, eyed=False, hemmed=False)
    m.put('Chest', -1, 1, -5, -4, 17, 19, lambda x, y, z: GOLD_LIGHT if z == 19 else GOLD), m.put('Chest', -2, 2, -4, -4, 17, 18, GOLD)
    for s in (1, -1):
        m.put('Chest', s, s, -5, -5, 17, 17, SICKLY)
        for cells in ([(3, 18), (4, 18), (4, 19)], [(2, 16), (3, 16), (4, 16), (4, 15)], [(1, 16), (1, 15), (2, 14), (2, 13), (3, 13)]):
            for i, (x, z) in enumerate(cells):
                m.put(trunk(z), x * s, x * s, -4, -4, z, z, GOLD_LIGHT if i % 2 else GOLD)
        m.put('Spine', 2 * s, 2 * s, -4, -4, 15, 15, GOLD)
        F = 'Front' + dwarf._side(s) + 'Flap'
        for x, low, high in ((1, 9, 10), (2, 7, 9), (3, 7, 7)):
            m.put(F, x * s, x * s, -4, -4, low, high, lambda a, b, c: GOLD_LIGHT if c % 2 else GOLD)
    templar_helm(m, GOLD)
    return grown(m)


def candelabrum():
    m = lord(seed=11)
    templar_helm(m, GOLD)
    m.put('Chest', 0, 0, 5, 6, 19, 19, GOLD), m.put('Chest', 0, 0, 6, 6, 20, 27, lambda x, y, z: GOLD_LIGHT if z % 3 == 0 else GOLD)
    for s in (1, -1):
        for x, z in ((1, 21), (2, 21), (3, 21), (4, 21), (5, 22), (6, 22), (7, 23), (8, 24), (8, 25), (5, 21), (6, 23), (7, 24), (8, 26), (8, 27)):
            m.put('Chest', x * s, x * s, 6, 6, z, z, GOLD_LIGHT if (x + z) % 3 == 0 else GOLD)
        for x in (4,):
            m.put('Chest', x * s, x * s, 6, 6, 22, 27, lambda a, b, c: GOLD_LIGHT if c % 3 == 0 else GOLD)
    for x in (-8, -4, 0, 4, 8):
        candle(m, 'Chest', x, 6, 28, 2 if x % 8 else 1 + (x == 0))
        if x:
            m.put('Chest', x - 1, x + 1, 6, 6, 27, 27, GOLD_LIGHT)
    return grown(m)


def chains():
    m = lord(seed=19, eyed=False)
    for x, z in ((-4, 19), (-4, 18), (-3, 18), (-3, 17), (-2, 17), (2, 17), (3, 17), (3, 18), (4, 18), (4, 19)):  # of his office
        m.put('Chest', x, x, -4, -4, z, z, GOLD_LIGHT if (x + z) % 2 else GOLD_DARK)
    m.put('Chest', -2, 2, -4, -4, 16, 16, GOLD), m.put('Spine', -2, 2, -4, -4, 14, 15, GOLD), m.put('Spine', -1, 1, -4, -4, 13, 13, GOLD)
    m.put('Spine', -1, 1, -4, -4, 14, 15, SICKLY), m.recolor(0, -4, 15, PUPIL), m.recolor(0, -4, 14, PUPIL)
    m.put('Hips', 3, 6, -6, -4, 7, 11, lambda x, y, z: GOLD if x in (3, 6) and z in (7, 11) else LINEN_LIGHT if y == -5 and (z == 7 or x == 6) else PLUM_DEEP)  # what is written down of it
    m.put('Hips', 4, 5, -6, -6, 9, 9, SICKLY)
    m.put('Hips', -4, -4, -4, -4, 10, 12, GOLD_DARK)  # his keys
    for x, low in ((-5, 7), (-3, 6)):
        m.put('Hips', x, x, -4, -4, low, 9, GOLD), m.put('Hips', x - 1, x - 1, -4, -4, low, low, GOLD_LIGHT)
    m.put('Hips', -5, -3, -4, -4, 10, 10, GOLD_LIGHT)
    templar_helm(m, GOLD)
    return grown(m)


def high_collar():
    m = lord(BLACK_HAIR, seed=6)
    for z in range(19, 30):  # it stands up behind his head, and opens as it goes
        wide = 4 if z < 21 else 5 + (z - 21) * 4 // 8
        for x in range(-wide, wide + 1):
            edge = abs(x) == wide or z == 29
            m.put('Chest', x, x, 5, 5, z, z, GOLD if edge else GOLD_DARK if x and abs(x) * 8 // wide == 4 else deep(x, 5, z))
    for s in (1, -1):
        for z in range(22, 29):
            wide = 5 + (z - 21) * 4 // 8
            m.put('Chest', wide * s, wide * s, 3, 4, z, z, lambda a, y, c: GOLD if y == 3 or c == 28 else PLUM)
    for s in (1, -1):
        m.put('Hat', 4 * s, 4 * s, -2, 2, 24, 27, strands(BLACK_HAIR))
    swept(m, BLACK_HAIR)
    for x in range(-3, 4):
        on(m, x, -5, 26, SICKLY if x == 0 else GOLD_LIGHT) if (x, -4, 26) in m.bones else on(m, x, -4, 26, SICKLY if x == 0 else GOLD_LIGHT)
    return grown(m)


def full_regalia():
    m = lord(seed=31)
    mantle(m, NIGHT_FUR)
    templar_helm(m, GOLD)
    crown(m, 27, a=5, front_=6, high=2)
    ram(m, 1, 6), ram(m, -1, 6)
    for x, low in ((-4, 8), (3, 8)):
        m.put('Hips', x, x + 1, -5, -5, low, 11, lambda a, b, z: GOLD_LIGHT if z == low else GOLD if a % 2 else GOLD_DARK), m.put('Hips', x, x + 1, -4, -4, 11, 12, GOLD)
    return grown(m)


LORDS = [('Gilded', gilded), ('Crowned Helm', crowned), ('Ram Horns', rams), ('Tentacle Crown', tentacle_crown),
         ('Halo', halo), ('Finned', finned), ('Crested', crested), ('Golden Face', golden_face),
         ('Open Helm', open_helm), ('Old King', old_king), ('High Priest', high_priest), ('Hooded', hooded),
         ('Half Mask', half_mask), ('Lady', lady), ('Acolyte Crowned', acolyte_crowned), ('Laurels', laurels),
         ('Gilded Plate', gilded_plate), ('Golden Scales', golden_scales), ('Fur Mantle', fur_mantle), ('Golden Kraken', golden_kraken),
         ('Candelabrum', candelabrum), ('Chains and Book', chains), ('High Collar', high_collar), ('Full Regalia', full_regalia)]


if __name__ == '__main__':
    human.write_all(LORDS, 'Lord', __doc__)
