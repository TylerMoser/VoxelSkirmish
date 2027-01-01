"""Twenty Legionnaires to choose from, the Dark Ones' elite: still people, as their Cultist is, and of a rank with the Freemen's
Freeknight (2 in ../Freeknights, the Great Helm), so armoured as well as he is. What ties them to the Cultist (21B in ../Cultists) is his plum
robe, torn, under or over the iron, his rope for a belt on many, and the mark he does not wear himself: their god's eye, in sickly green.

The first seven are the faithful, armed; the next six wear a helm that hides them; the last seven have been to the sea, or it to them. After them, as 21, comes 3B: the Dark Templar, whom the user liked best, in silver.

    python make_legionnaires.py <folder> [numbers]

Writes into the folder, for each, Legionnaire<n>.vox, .json and .lay, as ../Infantry/make_infantry.py does.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Cultists'))

from make_torn_cultists import *  # noqa: E402,F403

IRONS = (IRON, IRON_DARK, IRON_LIGHT) = (82, 84, 98), (58, 59, 72), (120, 123, 138)
OLD_GOLDS = (OLD_GOLD, OLD_GOLD_DARK, OLD_GOLD_LIGHT) = (172, 130, 68), (124, 92, 50), (210, 172, 102)
VERDS = (VERD, VERD_DARK, VERD_LIGHT) = (102, 148, 130), (70, 110, 100), (148, 188, 162)
CORAL, CORAL_DARK, CORAL_LIGHT = OCTO, OCTO_DARK, OCTO_LIGHT
deep = folds(PLUM_DARK, PLUM_DEEP)
iron_mail = lambda x, y, z: (IRON_DARK, IRON, IRON_DARK, IRON_LIGHT)[(x + y + 2 * (z % 2)) % 4]  # noqa: E731
EYE = EYE_MARK | {(-1, 0): 3, (1, 0): 3}
BIG_EYE = {(x, z): 1 for x, z in ((-1, 2), (0, 2), (1, 2), (-2, 1), (2, 1), (-3, 0), (3, 0), (-2, -1), (2, -1), (-1, -2), (0, -2), (1, -2))} | {at: 2 for at in ((0, 1), (-1, 0), (1, 0), (0, -1), (0, 0))}


# --- What most of them share ---

def lay(m, other):
    m.bones.update(other.bones), m.colors.update(other.colors)


def torn_cloak(m, color, edge, low=4, seed=1, lows=(4, 5, 6, 8), wide=4):
    other = Model()
    cloak(other, color, edge, low=low, wide=wide)
    for at in [p for p, b in other.bones.items() if b.startswith('Back') and p[1] < 3]:
        other.cut(*at)  # down his back alone: a strip of it at his side would hang by nothing
    tatters(other, seed, lows, edge=edge)
    lay(m, other)


def torn_surcoat(m, color, edge, low=4, wide=3, seed=1, lows=(4, 5, 6, 8), top=True):
    other = Model()
    surcoat(other, color, edge, low=low, wide=wide)
    tatters(other, seed, lows, edge=edge)
    if not top:
        for at in [p for p in other.bones if p[2] >= 13]:
            other.cut(*at)
    lay(m, other)


def eye(m, z=16, x=0, back=False, shape=EYE, color=SICKLY, arms=LINEN_LIGHT, pupil=PUPIL):
    mark(m, shape, x, z, color, inner=pupil if shape is EYE else SICKLY, arms=arms, back=back)
    if shape is BIG_EYE:
        mark(m, {(0, 0): 1}, x, z, pupil, back=back)


def iron_robe(hair=BROWN_HAIR, seed=5, cloth=plum, low=3, metal=IRONS, legs=True, bell_=False, long=8):
    """The Cultist's robe with iron over it: breast and back, shoulders, forearms and shins."""
    main, dark, light = metal
    m = person(cloth, deep, hair, boots=(main, light), tall=4)
    if legs:
        paint(m, lambda b, x, y, z: 'LowerLeg' in b, lambda x, y, z: dark if z == 2 or y == 1 else light if abs(x) == 2 and y == -1 else main)
    skirt(m, cloth, low=low)
    tatters(m, seed, (3, 4, 5, 6))
    plates(m, *metal)
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) >= 11, lambda x, y, z: light if abs(x) == 11 else dark if z == 17 else main)
    paint(m, lambda b, x, y, z: 'Hand' in b, dark)
    pauldrons(m, metal, light, long=long, high=False)
    return m


def face_guard(m, color, slit=24):
    """His whole head under metal, for a helm to go over."""
    paint(m, lambda b, x, y, z: b == 'Head', color)
    m.cut(0, -4, 23)


def limb(m, points, main, light, bone='Hat', thick=1):
    """Something that winds, a face at a time so that it holds together, its suckers showing every third voxel."""
    last = points[0]
    for i, at in enumerate(points):
        way = list(last)
        for axis in (2, 1, 0):
            way[axis] = at[axis]
            for k in range(thick if i < len(points) - 3 else 1):
                if m.bones.get((way[0], way[1] + k, way[2])) not in ('Head',):
                    m.put(bone, way[0], way[0], way[1] + k, way[1] + k, way[2], way[2], light if i % 3 == 1 else main)
        last = at


def grown(m):
    """The last thing done to each: sallow, as the Cultist is."""
    return young(m)


# --- The faithful, armed ---

def risen():
    m = iron_robe(BROWN_HAIR)
    rope(m)
    hood_down(m, plum, PLUM_DARK)
    eye(m, 16)
    mop(m, BROWN_HAIR)
    for z in (22, 23):  # he has been in fights since
        m.recolor(-2, -3, z, WEAL)
    return grown(m)


def iron_hood():
    m = iron_robe(seed=12, low=3)
    torn_surcoat(m, plum, PLUM_LIGHT, low=3, wide=2, seed=6, lows=(3, 4, 5))
    rope(m, end=2)
    eye(m, 16)
    cape(m, plum, PLUM_DEEP, low=17)
    for x, y in ((-3, -3), (0, -3), (1, -3), (4, -3), (-2, 3), (2, 3)):
        m.cut(x, y, 17)
    torn_cloak(m, deep, PLUM_DEEP, seed=4)
    face_guard(m, IRON)
    m.put('Head', -2, 2, -4, -4, 21, 26, lambda x, y, z: BLACK if z == 24 and x else IRON_LIGHT if x == 0 or z == 25 else IRON_DARK if z <= 22 and x % 2 == 0 else IRON)
    m.put('Head', 0, 0, -5, -5, 22, 24, IRON_LIGHT)
    for x in (-1, 1):
        m.recolor(x, -4, 24, SICKLY)
    hood(m, plum, PLUM_DARK, tail=4)
    m.put('Hat', -3, 3, -5, -5, 27, 28, PLUM_DARK), rounded(m, (-3, 3), (-5,), (28,))
    return grown(m)


def templar_helm(m, trim):
    face_guard(m, IRON_DARK)
    shell(m, 21, 28, lambda x, y, z: IRON_DARK if z == 21 else IRON_LIGHT if z == 28 else IRON)
    m.put('Hat', -3, 3, -5, -5, 21, 28, lambda x, y, z: trim if x == 0 and z < 27 or z == 25 else BLACK if z == 24 else IRON)
    for x, top in ((-3, 23), (-2, 22), (2, 22), (3, 23)):  # where the other order has a cross, his has arms hanging down
        m.put('Hat', x, x, -5, -5, 21, top, lambda a, b, c: trim if c > 21 or abs(a) == 2 else IRON_DARK)
    for x in (-1, 1):
        m.recolor(x, -5, 23, IRON_DARK), m.recolor(x, -5, 21, IRON_DARK)
    disk(m, 29, 4.4, IRON_LIGHT), disk(m, 30, 3.4, IRON)
    m.put('Hat', -4, 4, 5, 5, 25, 25, trim)
    for s in (5, -5):
        m.put('Hat', s, s, -3, 3, 25, 25, trim)


def dark_templar(trim=OLD_GOLD):
    m = person(plum, deep, sleeve=iron_mail, hand=iron_mail, boots=(IRON, IRON_LIGHT), tall=4)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b, iron_mail)
    skirt(m, plum, low=3)
    tatters(m, 31, (3, 4, 5, 6))
    front(m, 4, 13, 19, plum), front(m, 4, 13, 19, plum, 3)
    eye(m, 16, shape=BIG_EYE, color=SICKLY_DARK), eye(m, 16, back=True, shape=BIG_EYE, color=SICKLY_DARK)
    belt(m, LEATHER_DARK, trim)
    collar(m, iron_mail)
    shoulders(m, iron_mail, IRON_LIGHT, long=8)
    templar_helm(m, trim)
    return grown(m)


def sworn():
    m = iron_robe(seed=9, long=9)
    for s in (1, -1):
        S = dwarf._side(s)
        paint(m, lambda b, x, y, z, S=S: b == S + 'LowerArm' and abs(x) < 12 or b == S + 'UpperArm', SKIN)
        for x in (8, 10):
            paint(m, lambda b, a, y, z, S=S, x=x: b.startswith(S) and 'Arm' in b and abs(a) == x and (y + z) % 3, SICKLY_DARK)
    pauldrons(m, IRONS, IRON_LIGHT, long=9)
    torn_surcoat(m, plum, PLUM_LIGHT, low=3, wide=2, seed=2, lows=(3, 4, 5), top=False)
    belt(m, LEATHER_DARK, OLD_GOLD, wide=2)
    eye(m, 16)
    m.put('Chest', -4, 4, -3, 3, 20, 20, IRON), m.put('Chest', -3, 3, -4, -4, 19, 20, IRON_LIGHT), rounded(m, (-4, 4), (-3, 3), (20,))
    shaved(m, (176, 150, 134))
    paint(m, lambda b, x, y, z: b == 'Head' and m.colors[(x, y, z)] in BROWN_HAIR, SKIN)
    grown(m)
    for z in range(21, 28):  # a hand's breadth of paint down one side of him
        for x in (1, 2, 3):
            if m.bones.get((x, -3, z)) == 'Head' and not (z == 24 and x == 1):
                m.recolor(x, -3, z, SICKLY_DARK)
    for y in range(-2, 4):
        m.recolor(2, y, 27, SICKLY_DARK), m.recolor(1, y, 27, SICKLY_DARK)
    for at in ((-2, -3, 25), (-2, -3, 24), (-2, -3, 23), (-2, -3, 22)):
        m.recolor(*at, WEAL)
    return m


def sister():
    m = iron_robe(seed=14, cloth=deep)
    torn_surcoat(m, plum, PLUM_LIGHT, low=3, wide=3, seed=3, lows=(3, 4, 5))
    rope(m, end=3)
    eye(m, 16)
    white = lambda x, y, z: LINEN if (x + y + z) % 4 == 0 else LINEN_LIGHT  # noqa: E731
    m.put('Chest', -4, 4, -3, 2, 20, 20, white), rounded(m, (-4, 4), (-3,), (20,))
    m.put('Chest', -3, 3, -4, -4, 19, 19, white), m.put('Chest', -1, 1, -5, -5, 18, 18, white)
    paint(m, lambda b, x, y, z: b == 'Head' and (abs(x) == 3 or y >= -2 or z >= 26 or z == 21 and abs(x) == 2), white)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 25 and y == -3 and abs(x) <= 2, SKIN)
    m.put('Head', -2, 2, -4, -4, 26, 26, white)
    shell(m, 21, 27, lambda x, y, z: PLUM_LIGHT if y == -3 else plum(x, y, z), y0=-3, open_=True)
    m.put('Hat', -4, 4, -4, 4, 28, 28, lambda x, y, z: PLUM_LIGHT if y == -4 else plum(x, y, z)), rounded(m, (-4, 4), (-4, 4), (28,))
    m.put('Hat', -3, 3, -4, -4, 27, 27, PLUM_LIGHT)
    disk(m, 29, 3.3, plum)
    torn_cloak(m, plum, PLUM_LIGHT, seed=7)
    grown(m)
    for x in (-1, 0, 1):
        m.recolor(x, -3, 22, (160, 106, 104))
    return m


def inquisitor():
    coat = folds(PLUM_DARK, PLUM_DEEP, 4)
    m = person(coat, BLACK, LANK_HAIR, hand=BLACK, boots=(BLACK, BLACK_LIGHT), tall=4)
    skirt(m, coat, low=3, open_=2)
    tatters(m, 18, (3, 4, 5, 6))
    plates(m, *IRONS, back=False)
    for z in range(13, 20):
        for s in (1, -1):
            m.put(trunk(z), 3 * s, 4 * s, -4, -4, z, z, PLUM_LIGHT if z % 3 == 0 and s > 0 else PLUM)
    belt(m, LEATHER, OLD_GOLD)
    strap(m, 1, LEATHER, wide=1)
    eye(m, 16)
    cuffs(m, PLUM, 11), cuffs(m, BLACK, 13)
    m.put('Chest', -4, 4, 3, 3, 19, 22, PLUM_DARK), m.put('Chest', -3, 3, 4, 4, 20, 22, PLUM_DARK)  # its collar, up
    for s in (1, -1):
        m.put('Chest', 4 * s, 4 * s, -2, 3, 20, 21, PLUM_DARK), m.put('Chest', 3 * s, 3 * s, -3, -3, 20, 20, PLUM)
    shoulders(m, coat, PLUM_LIGHT, 7, sides=False)
    long_hair(m, LANK_HAIR)
    c = strands(LANK_HAIR)
    for s in (1, -1):
        m.put('Hat', 4 * s, 4 * s, -2, 2, 22, 25, c)
    m.put('Hat', -3, 3, 4, 4, 21, 25, c)
    wide_hat(m, BLACK, BLACK_LIGHT, PLUM_LIGHT, r=6.6, crown=(4.2, 3.8, 3.6, 3.2))
    m.put('Hat', -1, 1, -5, -5, 27, 29, OLD_GOLD), m.recolor(0, -5, 28, SICKLY)
    for x, low in ((-4, 7), (3, 8)):  # what he has sworn, in writing, with the wax still on it
        m.put('Hips', x, x + 1, -5, -5, low, 11, lambda a, b, z: SICKLY_DARK if z == 11 else LINEN_LIGHT if z % 2 else LINEN)
        m.put('Hips', x, x + 1, -4, -4, 11, 12, LEATHER_DARK)
    return grown(m)


def candle_knight():
    m = harness(IRONS, IRON_LIGHT, under=deep, low=8, belt_=LEATHER_DARK)
    torn_surcoat(m, plum, PLUM_LIGHT, low=4, wide=2, seed=5)
    torn_cloak(m, plum, PLUM_LIGHT, seed=9)
    eye(m, 16)
    closed_helm(m, IRONS, IRON_LIGHT)
    drips = lambda x, y, z: WAX_DARK if (x + y + z) % 3 == 0 else WAX  # noqa: E731
    disk(m, 29, 3.4, drips)
    for x, y, low in ((-3, -4, 27), (-1, -5, 27), (2, -5, 26), (4, -2, 25), (4, 1, 27), (-4, 0, 25), (-4, 2, 26), (1, 4, 25), (-2, 4, 26)):
        m.put('Hat', x, x, y, y, low, 28, drips)
    for x, y, tall in ((0, 0, 1), (-2, -1, 1), (2, 1, 1), (0, 2, 1), (1, -2, 1), (-2, 2, 1)):
        candle(m, 'Hat', x, y, 30, tall)
    for s in (1, -1):  # and at either side of his neck
        m.put('Chest', 4 * s, 5 * s, -3, 1, 21, 21, drips), m.put('Chest', 4 * s, 4 * s, -4, -4, 17 + (s > 0), 20, drips), m.put('Chest', 5 * s, 5 * s, -4, -4, 19, 20, drips)
        m.put('Chest', 4 * s, 4 * s, -3, -3, 20, 21, drips)
        for x, y, tall in ((4, -2, 2 if s > 0 else 1), (5, 0, 1 if s > 0 else 2)):
            if (x * s, y, 22) not in m.bones:
                candle(m, 'Chest', 5 * s, y, 22, tall)
    return grown(m)


# --- Helms ---

def tentacle_horns():
    m = harness(IRONS, OLD_GOLD, hair=BLACK_HAIR, under=deep, low=8, belt_=LEATHER_DARK)
    torn_surcoat(m, plum, OLD_GOLD, low=4, wide=2, seed=8)
    torn_cloak(m, plum, PLUM_LIGHT, seed=3)
    eye(m, 16)
    shell(m, 21, 27, lambda x, y, z: IRON_LIGHT if y == -4 else IRON_DARK if z == 21 else IRON, open_=True)
    m.put('Hat', -3, 3, -4, -4, 25, 27, IRON), m.put('Hat', -3, 3, -5, -5, 25, 25, OLD_GOLD)
    for s in (3, -3):
        m.put('Hat', s, s, -4, -4, 21, 25, IRON_LIGHT)
    m.put('Hat', 0, 0, -5, -5, 23, 27, OLD_GOLD)
    dome(m, IRON, (4.2, 3.2), z=28, light=IRON_LIGHT)
    for s in (1, -1):  # ram's horns, until you look at them
        limb(m, [(x * s, y, z) for x, y, z in ((4, 1, 27), (5, 1, 28), (6, 1, 29), (7, 1, 29), (8, 0, 28), (9, 0, 27), (9, -1, 26), (9, -1, 25), (8, -2, 24), (7, -2, 23), (6, -3, 24), (6, -3, 25), (7, -3, 26))], OLD_GOLD, OLD_GOLD_LIGHT, thick=2)
    return grown(m)


def kraken_helm():
    m = harness(IRONS, IRON_LIGHT, under=deep, low=8, belt_=LEATHER_DARK)
    torn_surcoat(m, plum, PLUM_LIGHT, low=4, wide=3, seed=4, top=False)
    torn_cloak(m, plum, PLUM_LIGHT, seed=5)
    face_guard(m, IRON_DARK)
    shell(m, 21, 27, IRON)
    m.put('Hat', -3, 3, -5, -5, 23, 27, IRON), rounded(m, (-3, 3), (-5,), (27,))
    for z, r, y0 in ((28, 4.9, 0.4), (29, 4.8, 0.8), (30, 4.3, 1.2), (31, 3.2, 1.6)):
        disk(m, z, r, lambda x, y, c: IRON_LIGHT if c == 31 or (x * 2 + y * 3 + c) % 9 == 0 else IRON, y0=y0)
    for s in (1, -1):
        for x, z in ((1, 24), (2, 25), (3, 25)):
            m.put('Hat', x * s, x * s, -6, -6, z + 1, z + 1, IRON_LIGHT), m.put('Hat', x * s, x * s, -5, -5, z, z, SICKLY)
    for x, low, y in ((-3, 18, -5), (-2, 16, -6), (-1, 18, -5), (0, 14, -6), (1, 17, -5), (2, 15, -6), (3, 19, -5)):
        m.put('Hat', x, x, y, y, low, 23, lambda a, b, z: IRON_LIGHT if z == low else IRON if a % 2 else IRON_DARK)
        m.put('Hat', x, x, y - 1, y - 1, low, low, IRON_LIGHT)
    m.put('Hat', -3, 3, -5, -5, 22, 23, IRON_DARK)
    return grown(m)


def watcher():
    m = person(plum, deep, sleeve=iron_mail, hand=IRON_DARK, boots=(IRON, IRON_LIGHT), tall=4)
    skirt(m, plum, low=3)
    tatters(m, 26, (3, 4, 5, 6))
    plates(m, *IRONS)
    front(m, 2, 13, 18, plum, -4)
    rope(m)
    big_fists(m, IRON, IRON_LIGHT, 11, hands=False)
    pauldrons(m, IRONS, IRON_LIGHT, long=8, high=False)
    torn_cloak(m, deep, PLUM, seed=2)
    collar(m, iron_mail)
    face_guard(m, IRON_DARK)
    pale = lambda x, y, z: IVORY_DARK if (x * 3 + y * 5 + z * 7) % 13 == 0 else IVORY  # noqa: E731
    shell(m, 21, 27, pale)
    m.put('Hat', -3, 3, -5, -5, 22, 28, pale), rounded(m, (-3, 3), (-5,), (22, 28))
    dome(m, pale, (4.5, 4.0, 3.0), z=28, light=IVORY_LIGHT)
    for x in range(-3, 4):  # nothing to see out of, so far as anybody can tell
        for z in range(23, 28):
            far = abs(x) + abs(z - 25) * 1.2
            if far <= 3.4:
                m.recolor(x, -5, z, BLACK if x == 0 and abs(z - 25) <= 1 else SICKLY if far <= 2.2 else BLACK_LIGHT)
    for z in (21, 22):  # and it weeps
        m.put('Hat', 1, 1, -5, -5, z, z, SICKLY_DARK)
    return grown(m)


def bronze_mask():
    m = person(plum, deep, sleeve=iron_mail, hand=LEATHER_DARK, boots=(OLD_GOLD, OLD_GOLD_LIGHT), tall=4)
    skirt(m, lambda x, y, z: LEATHER_DARK if x % 2 else LEATHER, plum, low=3)
    tatters(m, 15, (3, 4, 5, 6))
    plates(m, *OLD_GOLDS)
    for x, z in ((-2, 18), (-1, 18), (1, 18), (2, 18), (-1, 15), (1, 15), (-1, 14), (1, 14), (0, 16)):  # a chest better than his own
        at = outer(m, x, z)
        m.recolor(*at, OLD_GOLD_DARK)
    belt(m, LEATHER_DARK, None), m.put('Hips', -4, -3, -4, -4, 6, 12, lambda x, y, z: PLUM if x % 2 else PLUM_LIGHT), m.put('Hips', -4, 4, -4, -4, 12, 12, PLUM_LIGHT)
    bracers(m, OLD_GOLD, OLD_GOLD_DARK, 11)
    cape(m, plum, PLUM_DEEP, low=18)
    torn_cloak(m, plum, PLUM_LIGHT, seed=8)
    face_guard(m, OLD_GOLD)
    m.put('Head', -3, 3, -4, -4, 21, 26, lambda x, y, z: OLD_GOLD_LIGHT if z in (23, 25) and abs(x) in (1, 2) or x == 0 and z > 22 else OLD_GOLD)
    rounded(m, (-3, 3), (-4,), (21,))
    for s in (1, -1):
        m.recolor(s, -4, 24, BLACK), m.recolor(2 * s, -4, 24, BLACK), m.recolor(2 * s, -4, 23, OLD_GOLD_DARK)
        m.recolor(2 * s, -4, 22, OLD_GOLD_DARK)
        m.recolor(s, -4, 21, OLD_GOLD_DARK)
    m.recolor(0, -4, 21, OLD_GOLD_DARK)  # a smile, just
    m.put('Head', 0, 0, -5, -5, 23, 23, OLD_GOLD_LIGHT)
    m.recolor(-2, -4, 21, SICKLY_DARK), m.recolor(-2, -4, 22, SICKLY_DARK), m.recolor(-2, -4, 23, SICKLY_DARK)
    hood(m, plum, PLUM_DARK, tail=3)
    m.put('Hat', -3, 3, -5, -5, 27, 28, PLUM_DARK), rounded(m, (-3, 3), (-5,), (28,))
    return grown(m)


def veiled():
    lace = lambda x, y, z: PLUM_LIGHT if z % 3 == 0 and (x + y) % 2 else IRON_DARK if z % 3 == 0 else IRON_LIGHT if z % 3 == 2 and (x + y) % 2 else IRON  # noqa: E731
    m = person(lace, deep, sleeve=iron_mail, hand=LEATHER_DARK, boots=(LEATHER_DARK, LEATHER), tall=4)
    skirt(m, lace, plum, low=3)
    tatters(m, 20, (3, 4, 5, 6))
    front(m, 4, 13, 19, lace), front(m, 4, 13, 19, lace, 3)
    belt(m, lambda x, y, z: PLUM if x % 2 else PLUM_LIGHT, None, wide=2)
    m.put('Hips', -3, -2, -4, -4, 5, 12, lambda x, y, z: PLUM if x % 2 else PLUM_LIGHT), m.cut(-3, -4, 5)
    bracers(m, IRON, IRON_LIGHT, 11)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 8 * s, -3, 3, 20, 20, lace)
        for y in (-3, 3):
            m.put(P, 5 * s, 8 * s, y, y, 17, 19, lace)
    torn_cloak(m, plum, PLUM_LIGHT, seed=6)
    paint(m, lambda b, x, y, z: b == 'Head' and not (y == -3 and abs(x) <= 2 and z >= 23) and z != 23 or b == 'Head' and z == 23 and y > -3, iron_mail)
    shell(m, 20, 25, iron_mail, y0=-3, open_=True)
    m.put('Head', -3, 3, -4, -4, 19, 22, iron_mail), m.put('Head', -2, 2, -5, -5, 18, 21, iron_mail)  # all to be seen of him is his eyes
    for x in (-3, -1, 1, 3):
        m.cut(x, -4, 19), m.cut(x, -5, 18)
    shell(m, 26, 27, lambda x, y, z: OLD_GOLD if z == 26 else IRON)
    for i, r in enumerate((4.2, 3.2, 2.0, 0.9)):
        disk(m, 28 + i, r, IRON_LIGHT if i % 2 else IRON)
    m.put('Hat', -1, 1, -5, -5, 26, 28, OLD_GOLD), m.recolor(0, -5, 27, SICKLY), m.cut(-1, -5, 28), m.cut(1, -5, 28)
    return grown(m)


def trench_apostle():
    coat = folds(PLUM, PLUM_DARK, 4)
    m = person(coat, coat, hand=BLACK, boots=(BOOT, BOOT_DARK), tall=1)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and z >= 2, lambda x, y, z: SACK_DARK if z % 2 else LINEN_DARK)
    skirt(m, coat, low=4, open_=1)
    tatters(m, 10, (4, 5, 6, 7))
    plates(m, *IRONS, back=False)
    belt(m, LEATHER, IRON_LIGHT)
    pouch(m, 3), pouch(m, -4)
    for s in (1, -1):
        for z in range(13, 20):
            over(m, 3 * s, 3, z, LEATHER)
    collar(m, PLUM_LIGHT)
    shoulders(m, IRON, IRON_LIGHT, 7, sides=False)
    hide = lambda x, y, z: BLACK_LIGHT if (x + y + z) % 5 == 0 else BLACK  # noqa: E731
    paint(m, lambda b, x, y, z: b == 'Head', hide), m.cut(0, -4, 23)
    m.put('Head', -2, 2, -4, -4, 21, 24, hide)
    for s in (1, -1):
        m.put('Head', s, 2 * s, -5, -5, 24, 25, lambda x, y, z: SICKLY if z == 24 or abs(x) == 1 else LINEN_LIGHT)
        m.put('Head', s, 2 * s, -4, -4, 24, 25, IRON_DARK)
    m.put('Head', -1, 1, -5, -5, 21, 22, IRON_DARK), m.put('Head', 0, 0, -6, -6, 21, 22, IRON_LIGHT)
    hose = lambda x, y, z: IRON_DARK if z % 2 else BLACK_LIGHT  # noqa: E731
    m.put('Head', -1, -1, -6, -6, 20, 21, hose), m.put('Chest', -2, -2, -5, -5, 15, 19, hose), m.put('Head', -2, -2, -6, -5, 19, 20, hose)
    m.put('Chest', -3, -1, -5, -4, 13, 15, lambda x, y, z: IRON_LIGHT if z == 15 else IRON)
    disk(m, 26, 5.4, IRON_DARK, 3.0)
    dome(m, lambda x, y, z: PLUM_DARK if (x * 3 + y * 5 + z) % 11 == 0 else IRON, (4.5, 4.1, 3.0))
    m.put('Hat', 0, 0, -2, 3, 30, 30, IRON_LIGHT)
    roll(m, PLUM_LIGHT, LEATHER, 3, 19)
    return grown(m)


# --- From the sea ---

def drowned_legionary():
    bands = lambda x, y, z: VERD_DARK if z % 2 else OLD_GOLD if (x * 3 + z) % 7 == 0 else VERD_LIGHT if (x + z) % 5 == 0 else VERD  # noqa: E731
    m = person(plum, SKIN, hair=BLACK_HAIR, sleeve=lambda x, y, z: SKIN if abs(x) >= 9 else plum(x, y, z), forearm=SKIN, boots=(LEATHER_DARK, LEATHER), tall=1)
    paint(m, lambda b, x, y, z: 'Foot' in b and y <= -2 and z or 'LowerLeg' in b and z in (1, 3), lambda x, y, z: SKIN if y == -3 else LEATHER_DARK)
    front(m, 4, 13, 19, bands), front(m, 4, 13, 19, bands, 3)
    for y in (-3, 3):
        rounded(m, (-4, 4), (y,), (13, 19))
    skirt(m, lambda x, y, z: OLD_GOLD if z == 7 else LEATHER_DARK if x % 2 else LEATHER, plum, low=4, flare=0)
    tatters(m, 7, (4, 5, 6, 7))
    belt(m, LEATHER_DARK, OLD_GOLD)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 8 * s, -3, 3, 20, 20, lambda x, y, z: VERD_DARK if abs(x) % 2 else VERD_LIGHT if y % 3 else VERD)
        for y in (-3, 3):
            m.put(P, 5 * s, 8 * s, y, y, 18, 19, lambda x, y, z: VERD_DARK if abs(x) % 2 else VERD)
    bracers(m, LEATHER, LEATHER_DARK, 11)
    torn_cloak(m, plum, PLUM_LIGHT, seed=11, lows=(4, 5, 7, 9))
    m.put('Chest', -4, 4, -3, 2, 20, 20, plum), collar(m, PLUM_DARK)
    eye(m, 16)
    for x, low in ((-4, 14), (-3, 17), (3, 15)):  # it has not all come off him
        for z in range(low, 20):
            over(m, x, -3, z, WEED if z % 2 else WEED_DARK)
    shell(m, 25, 27, lambda x, y, z: OLD_GOLD if z == 25 else VERD_LIGHT if (x + y + z) % 5 == 0 else VERD, open_=True)
    m.put('Hat', -3, 3, -5, -4, 26, 26, OLD_GOLD), m.put('Hat', -3, 3, -4, -4, 27, 27, VERD)
    for s in (4, -4):
        m.put('Hat', s, s, -3, -1, 21, 24, lambda x, y, z: OLD_GOLD if z == 21 else VERD)
    m.put('Hat', -3, 3, 4, 5, 22, 24, VERD_DARK)
    dome(m, VERD, (4.2, 3.4), z=28, light=VERD_LIGHT)
    for y in range(-4, 7):  # his crest, what is left of it
        top = 31 if y < 4 else 30 - (y - 4) * 2
        if y not in (1,):
            m.put('Hat', 0, 0, y, y, max(28 if y < 4 else top - 2, 24), top - (y in (-4, 0, 3)), lambda a, b, c: PLUM_LIGHT if (b + c) % 2 else PLUM)
            m.put('Hat', -1, 1, y, y, 30 if y < 4 else top - 1, 30 if y < 4 else top - 1, PLUM) if y % 2 == 0 else None
    return grown(m)


def reef_knight():
    m = harness(IRONS, IRON_LIGHT, under=deep, low=8, belt_=LEATHER_DARK)
    torn_surcoat(m, plum, PLUM_LIGHT, low=4, wide=2, seed=10)
    torn_cloak(m, plum, PLUM_DEEP, seed=13)
    eye(m, 16)
    closed_helm(m, IRONS, IRON_LIGHT)
    crust = lambda x, y, z: CORAL_LIGHT if (x + y * 2 + z) % 4 == 0 else CORAL if (x * 2 + y + z) % 3 else BONE_DARK  # noqa: E731
    paint(m, lambda b, x, y, z: b == 'Hat' and x + z * 0.9 + (y * 3 + z) % 3 > 28.2, crust)  # it grew over him on one side
    paint(m, lambda b, x, y, z: b == 'LeftPauldron' and (x * 2 + y + z) % 5 != 0, crust)
    paint(m, lambda b, x, y, z: b in ('Chest', 'Spine') and x >= 2 and y < 0 and m.colors[(x, y, z)] in IRONS and (x * 3 + z * 2) % 4, lambda x, y, z: BONE_DARK if (x + z) % 3 else CORAL_LIGHT)
    for x, y, top in ((3, -1, 31), (2, 1, 30), (4, 2, 31), (1, -2, 30)):
        m.put('Hat', x, x, y, y, 28, top, lambda a, b, c: CORAL_LIGHT if c == top else CORAL)
    for x, y, z in ((5, 2, 30), (4, -1, 30), (5, -1, 30), (3, 1, 30), (2, -2, 30), (5, -1, 31)):
        m.put('Hat', x, x, y, y, z, z, CORAL)
    for x, y, top in ((6, 0, 24), (8, 1, 23), (7, -2, 23), (5, 2, 23)):
        m.put('LeftPauldron', x, x, y, y, 21, top, lambda a, b, c: CORAL_LIGHT if c == top else CORAL)
    for x, y, z in ((7, 0, 23), (9, 1, 22), (6, -2, 22), (8, -2, 22)):
        m.put('LeftPauldron', x, x, y, y, z, z, CORAL)
    for x, y, z in ((-2, -5, 15), (-3, -4, 10), (-3, -4, 18)):
        over(m, x, -3, z, BONE_DARK)
    return grown(m)


def diver():
    suit = folds(PLUM, PLUM_DARK, 4)
    m = person(suit, suit, LANK_HAIR, hand=LEATHER_DARK, boots=(IRON, IRON_LIGHT), tall=2)
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) == 13, OLD_GOLD)
    paint(m, lambda b, x, y, z: 'Foot' in b and y == -3, OLD_GOLD)
    patch(m, -3, 14, BROWN_LIGHT)
    skirt(m, suit, low=6)
    tatters(m, 16, (6, 7, 8, 9))
    belt(m, LEATHER_DARK, None, wide=2)
    for x in (-4, -1, 2):  # lead, to stay down with
        m.put('Hips', x, x + 2, -4, -4, 10, 12, lambda a, b, c: IRON_LIGHT if c == 12 else IRON) if x != -1 else m.put('Hips', 0, 0, -4, -4, 11, 12, OLD_GOLD)
    brass = lambda x, y, z: OLD_GOLD_DARK if (abs(x) + abs(y)) % 4 == 0 and z == 19 else OLD_GOLD  # noqa: E731
    m.put('Chest', -4, 4, -3, 3, 20, 20, OLD_GOLD)
    for y in (-3, 3):
        m.put('Chest', -4, 4, y, y, 18, 19, brass), rounded(m, (-4, 4), (y,), (18,))
    for s in (1, -1):
        m.put(dwarf._side(s) + 'Pauldron', 4 * s, 7 * s, -3, 3, 20, 20, lambda x, y, z: OLD_GOLD_DARK if abs(x) == 7 or abs(y) == 3 else OLD_GOLD)
    m.put('Chest', -2, 2, -4, -4, 14, 17, lambda x, y, z: IRON_LIGHT if z == 17 else IRON), rounded(m, (-2, 2), (-4,), (14,))
    m.put('Chest', -2, -2, -4, -4, 18, 19, twist), m.put('Chest', 2, 2, -4, -4, 18, 19, twist)
    for x, z in ((-1, 16), (0, 16), (1, 16), (-1, 15), (1, 15)):
        m.recolor(x, -4, z, SICKLY_DARK)
    m.recolor(0, -4, 15, SICKLY)
    globe = lambda x, y, z: OLD_GOLD_LIGHT if z >= 29 or (x, y) in ((-2, -5), (-3, -4)) else OLD_GOLD_DARK if z == 21 else OLD_GOLD  # noqa: E731
    for z, r in ((21, 4.6), (22, 5.1), (23, 5.4), (24, 5.4), (25, 5.4), (26, 5.1), (27, 4.8), (28, 4.3), (29, 3.4), (30, 2.0)):
        disk(m, z, r, globe, 3.4 if z < 27 else -1.0)
    for x in range(-2, 3):  # a window, and him behind it
        for z in range(22, 27):
            for y in (-6, -5, -4):
                if abs(x) == 2 and z in (22, 26):
                    continue
                if m.bones.get((x, y, z)) == 'Hat':
                    m.cut(x, y, z)
    for x in range(-3, 4):
        for z in range(21, 28):
            edge = max(abs(x), abs(z - 24))
            if edge == 3 and not (abs(x) == 3 and abs(z - 24) == 3) or abs(x) == 2 and abs(z - 24) == 2:
                m.put('Hat', x, x, -6, -5, z, z, OLD_GOLD_LIGHT if edge == 3 else OLD_GOLD)
    paint(m, lambda b, x, y, z: b == 'Head' and z >= 25 and y == -3 and abs(x) <= 2, LANK_HAIR[0])
    for s in (1, -1):
        m.put('Hat', 6 * s, 6 * s, -1, 1, 23, 25, lambda x, y, z: SICKLY if (y, z) == (0, 24) else SICKLY_DARK if y == 0 or z == 24 else OLD_GOLD_LIGHT)
    hose = lambda x, y, z: BLACK if (y + z) % 2 else BLACK_LIGHT  # noqa: E731
    limb(m, [(0, 5, 25), (0, 6, 25), (1, 6, 24), (1, 6, 23), (1, 6, 22)], BLACK, BLACK_LIGHT)
    m.put('Chest', -3, 3, 4, 6, 12, 19, lambda x, y, z: OLD_GOLD_DARK if z in (13, 18) else VERD if (x * 2 + z) % 7 == 0 else OLD_GOLD if abs(x) != 0 else IRON_DARK), rounded(m, (-3, 3), (6,), range(12, 20))  # his air
    m.put('Chest', 1, 1, 6, 6, 20, 21, BLACK)
    m.put('Chest', 1, 1, 5, 6, 20, 20, BLACK_LIGHT)
    return grown(m)


def scaled():
    scales = lambda x, y, z: TEAL_LIGHT if (x + z // 2 * 2 + y) % 3 == 0 and z % 2 else (74, 116, 109) if (x + y + z) % 2 == 0 else TEAL  # noqa: E731
    m = person(scales, deep, BLACK_HAIR, sleeve=scales, forearm=LEATHER_DARK, hand=BLACK, boots=(LEATHER_DARK, LEATHER), tall=4)
    skirt(m, scales, plum, low=3)
    tatters(m, 22, (3, 4, 5, 6))
    front(m, 4, 13, 19, scales), front(m, 4, 13, 19, scales, 3)
    rope(m)
    for s in (1, -1):  # fins, at his forearms
        S = dwarf._side(s) + 'LowerArm'
        m.put(S, 10 * s, 12 * s, 2, 2, 17, 19, lambda x, y, z: TEAL_LIGHT if abs(x) == 12 else TEAL), m.put(S, 11 * s, 12 * s, 3, 3, 18, 19, TEAL_LIGHT)
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 8 * s, -3, 3, 20, 20, scales), m.put(P, 5 * s, 7 * s, -2, 2, 21, 21, TEAL_LIGHT)
        for y in (-3, 3):
            m.put(P, 5 * s, 8 * s, y, y, 18, 19, scales)
        m.put(P, 7 * s, 7 * s, 0, 2, 22, 22, TEAL_LIGHT), m.put(P, 8 * s, 8 * s, 1, 2, 21, 21, TEAL_LIGHT)
    torn_cloak(m, plum, PLUM_LIGHT, seed=15)
    cape(m, plum, PLUM_DEEP, low=18)
    hood(m, plum, PLUM_DARK, tail=4)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 22 and y <= 0, deep), m.put('Head', -2, 2, -4, -4, 20, 22, lambda x, y, z: PLUM_DEEP if (x + z) % 3 == 0 else PLUM_DARK)
    for x, low in ((-2, 25), (-1, 26), (2, 25)):
        m.put('Hat', x, x, -4, -4, low, 25, BLACK_HAIR[0]) if low <= 25 else None
    return grown(m)


def shellback():
    shell_ = lambda x, y, z: CORAL_LIGHT if (x * 3 + y * 5 + z * 2) % 9 == 0 else CORAL_DARK if (x + y * 2 + z * 3) % 7 == 0 else CORAL  # noqa: E731
    m = person(plum, deep, BLACK_HAIR, hand=LEATHER_DARK, boots=(LEATHER_DARK, LEATHER), tall=3)
    skirt(m, plum, low=3)
    tatters(m, 24, (3, 4, 5, 6))
    front(m, 4, 13, 19, lambda x, y, z: BONE if abs(x) <= 2 and z % 2 == 0 else BONE_DARK if abs(x) <= 2 else shell_(x, y, z)), front(m, 2, 14, 18, lambda x, y, z: BONE_DARK if z % 2 else BONE, -4)
    front(m, 4, 13, 19, shell_, 3), front(m, 3, 14, 18, shell_, 4)
    for x, z in ((-2, 17), (2, 17), (0, 15), (-2, 14), (2, 14)):
        m.put(trunk(z), x, x, 5, 5, z, z, CORAL_LIGHT)
    rope(m)
    for s in (1, -1):
        P, S = dwarf._side(s) + 'Pauldron', dwarf._side(s) + 'LowerArm'
        m.put(P, 4 * s, 9 * s, -3, 3, 20, 20, shell_), m.put(P, 5 * s, 8 * s, -2, 2, 21, 21, shell_), rounded(m, (9 * s,), (-3, 3), (20,))
        for y in (-3, 3):
            m.put(P, 5 * s, 9 * s, y, y, 18, 19, shell_)
        for x, y in ((9, -2), (9, 0), (9, 2), (7, 0)):
            m.put(P, x * s, x * s, y, y, 21 if x == 9 else 22, 22 if x == 9 else 23, BONE)
        m.put(S, 10 * s, 13 * s, -2, 2, 16, 20, shell_), rounded(m, (10 * s, 13 * s), (-2, 2), (16, 20))
        m.put(S, 11 * s, 11 * s, 3, 3, 18, 18, BONE), m.put(S, 13 * s, 13 * s, 3, 3, 18, 18, BONE)
    collar(m, PLUM_DARK)
    eye(m, 16, color=SICKLY_DARK)
    for z, r in ((26, 5.6), (27, 5.9), (28, 5.5), (29, 4.5), (30, 3.0)):  # its back, for a helmet
        disk(m, z, r, shell_, 3.3 if z < 28 else -1.0, deep=0.9)
    for x in range(-3, 4, 2):
        on(m, x, -5, 26, BONE)
    for s in (1, -1):
        m.put('Hat', 2 * s, 2 * s, -5, -5, 28, 30, lambda x, y, z: BLACK if z == 30 else CORAL_LIGHT)  # its eyes
        limb(m, [(5 * s, -2, 26), (5 * s, -2, 25), (5 * s, -3, 24), (5 * s, -3, 23), (4 * s, -4, 22), (4 * s, -4, 21)], CORAL_DARK, CORAL_LIGHT)
        limb(m, [(5 * s, 1, 26), (5 * s, 1, 25), (5 * s, 1, 24), (5 * s, 0, 23), (5 * s, 0, 22)], CORAL, CORAL_LIGHT)
    stubble(m, PALLID_DARK)
    return grown(m)


def whalebone():
    bone = lambda x, y, z: BONE_DARK if (x + y + z) % 4 == 0 else BONE  # noqa: E731
    m = person(deep, deep, LANK_HAIR, hand=LEATHER_DARK, boots=(LEATHER_DARK, LEATHER), tall=2)
    skirt(m, plum, low=3)
    tatters(m, 27, (3, 4, 5, 6))
    for z in (13, 15, 17, 19):  # ribs, to go round his own
        for y in (-3, 3):
            m.put(trunk(z), -4, 4, y, y, z, z, bone)
    for z in range(13, 20):
        m.put(trunk(z), 0, 0, -4, -4, z, z, BONE if z % 2 else BONE_DARK), m.put(trunk(z), 0, 0, 3, 4, z, z, BONE if z % 2 else BONE_DARK)
    for s in (1, -1):
        for z in (15, 17):
            m.put(trunk(z), s, 2 * s, -4, -4, z, z, bone)
    rope(m, end=2)
    bracers(m, BONE, LEATHER_DARK, 11)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 9 * s, -2, 2, 20, 21, bone), rounded(m, (9 * s,), (-2, 2), (20, 21)), rounded(m, (4 * s, 9 * s), (-2, 2), (21,))
        for x in (5, 7, 9):  # a jaw each, teeth down
            m.put(P, x * s, x * s, -3, -3, 18, 20, lambda a, b, c: BONE_DARK if c == 18 else BONE), m.put(P, x * s, x * s, 3, 3, 18, 20, lambda a, b, c: BONE_DARK if c == 18 else BONE)
        m.put(dwarf._side(s) + 'LowerLeg', 2 * s, 3 * s, -2, -2, 2, 5, bone)
    torn_cloak(m, plum, PLUM_LIGHT, seed=17)
    collar(m, PLUM_DARK)
    shell(m, 21, 27, deep, y0=-3, open_=True)  # cloth at his cheeks, and the skull of something over that
    m.put('Hat', -4, 4, -5, 4, 27, 28, bone), rounded(m, (-4, 4), (-5, 4), (27, 28))
    m.put('Hat', -3, 3, -6, 4, 29, 29, bone), m.put('Hat', -2, 2, -7, 3, 28, 28, bone), m.put('Hat', -2, 2, -2, 4, 30, 30, bone), m.put('Hat', -1, 1, 0, 5, 31, 31, BONE)
    for x in (-3, -1, 1, 3):
        m.put('Hat', x, x, -5, -5, 25 if abs(x) == 3 else 26, 26, BONE)
    for s in (1, -1):
        m.put('Hat', 4 * s, 4 * s, -4, -2, 28, 29, BLACK), m.put('Hat', 4 * s, 4 * s, -3, -3, 29, 29, SICKLY), m.put('Hat', 4 * s, 4 * s, -1, 2, 29, 29, bone)
        m.put('Hat', 5 * s, 5 * s, -4, -1, 27, 27, BONE_DARK)
        m.put('Hat', 4 * s, 4 * s, -4, -2, 30, 30, BONE_DARK)
    paint(m, lambda b, x, y, z: (x, y, z) in ((-1, -3, 23), (1, -3, 23), (-2, -3, 23), (2, -3, 23)), SKIN)
    return grown(m)


def angler():
    m = harness(IRONS, IRON_LIGHT, under=deep, low=8, belt_=LEATHER_DARK)
    torn_surcoat(m, plum, PLUM_LIGHT, low=4, wide=2, seed=12)
    torn_cloak(m, plum, PLUM_LIGHT, seed=1)
    face_guard(m, BLACK)
    for x in (-1, 1):
        m.put('Head', x, x, -3, -3, 24, 24, SICKLY)
    shell(m, 20, 27, lambda x, y, z: IRON_LIGHT if (x + y + z) % 6 == 0 else IRON, open_=True)
    m.put('Hat', -4, 4, -6, -4, 20, 21, lambda x, y, z: IRON_LIGHT if y == -6 else IRON), rounded(m, (-4, 4), (-6,), (20, 21))  # a jaw
    m.put('Hat', -4, 4, -6, 3, 27, 28, lambda x, y, z: IRON_LIGHT if y == -6 and z == 27 else IRON), rounded(m, (-4, 4), (-6, 3), (27, 28))
    dome(m, IRON, (4.5, 3.9, 2.6), z=28, light=IRON_LIGHT)
    for x in (-3, -1, 1, 3):
        m.put('Hat', x, x, -6, -6, 22, 23 if abs(x) == 3 else 22, BONE)
    for x in (-3, -2, 0, 2, 3):
        m.put('Hat', x, x, -6, -6, 25 if x % 2 == 0 and x else 26, 26, BONE)
    for s in (3, -3):
        m.put('Hat', s, s, -4, -4, 22, 26, IRON_DARK)
    for s in (1, -1):
        m.put('Hat', 5 * s, 5 * s, -4, -3, 28, 29, lambda x, y, z: OLD_GOLD_LIGHT if y == -4 else BLACK)
        m.put('Hat', 5 * s, 5 * s, 0, 3, 23, 25, lambda x, y, z: IRON_LIGHT if y == 3 or z == 24 else IRON_DARK), m.put('Hat', 6 * s, 6 * s, 2, 4, 23, 25, IRON_LIGHT)
    for y in range(0, 5):
        m.put('Hat', 0, 0, y, y, 30, 31 if y < 3 else 30, IRON_LIGHT)
    limb(m, [(0, 0, 31), (0, -1, 31), (0, -2, 31), (0, -3, 31), (0, -4, 31), (0, -5, 31), (0, -6, 31), (0, -7, 31), (0, -7, 30)], IRON_DARK, IRON_DARK)  # and what it hunts with
    m.put('Hat', -1, 1, -7, -7, 29, 29, SICKLY_DARK), m.put('Hat', 0, 0, -7, -6, 29, 29, SICKLY), m.put('Hat', 0, 0, -7, -7, 30, 30, SICKLY)
    return grown(m)


LEGIONNAIRES = [('Risen Acolyte', risen), ('Iron Hood', iron_hood), ('Dark Templar', dark_templar), ('Sworn', sworn),
                ('Sister', sister), ('Inquisitor', inquisitor), ('Candle Knight', candle_knight), ('Tentacle Horns', tentacle_horns),
                ('Kraken Helm', kraken_helm), ('Watcher', watcher), ('Bronze Mask', bronze_mask), ('Veiled', veiled),
                ('Trench Apostle', trench_apostle), ('Drowned Legionary', drowned_legionary), ('Reef Knight', reef_knight), ('Diver', diver),
                ('Scaled', scaled), ('Shellback', shellback), ('Whalebone', whalebone), ('Angler', angler),
                ('Dark Templar, silver', lambda: dark_templar(trim=STEEL_LIGHT))]  # 3B: the user keeps gold for the Lord


if __name__ == '__main__':
    human.write_all(LEGIONNAIRES, 'Legionnaire', __doc__)
