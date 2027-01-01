"""Twenty Cultists to choose from, the Dark Ones' basic soldier: people, poor or lost, who pray to something long forgotten that
lies under the sea. Those who gave themselves to it, those it came up the beach to, and those with nothing left who found it anyway.
All are the person of ../Human, sallow and hollow-eyed; all wear some of the same worn plum, and most its mark, an eye with arms under it, in
the same sickly green, so that whichever is chosen the faction's other three can follow.

    python make_cultists.py <folder> [numbers]

Writes into the folder, for each, Cultist<n>.vox, Cultist<n>.json (which bone every voxel is drawn for) and Cultist<n>.lay (its
layout for vcom/Scripts/Characters/VoxelRig.gd).
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Freeknights'))

from make_freeknights import *  # noqa: E402,F403
import human  # noqa: E402

rounded = human.dwarf._round_corners

PLUM, PLUM_DARK, PLUM_LIGHT = (104, 70, 110), (78, 52, 86), (130, 94, 134)
SICKLY, SICKLY_DARK = (164, 206, 88), (112, 148, 62)
PALLID, PALLID_DARK, HOLLOW = (212, 186, 164), (180, 152, 134), (150, 118, 118)
PUPIL, LIPS = (40, 34, 42), (166, 122, 112)
BONE, BONE_DARK = (224, 212, 182), (184, 168, 136)
WEED, WEED_DARK = (72, 104, 66), (50, 76, 54)
TEAL, TEAL_DARK, TEAL_LIGHT = (88, 134, 124), (60, 98, 96), (130, 172, 154)
OCTO, OCTO_DARK, OCTO_LIGHT = (206, 116, 88), (168, 84, 70), (232, 164, 130)
STONE, STONE_DARK, STONE_LIGHT = (122, 128, 120), (92, 98, 94), (152, 158, 146)
WAX, WAX_DARK, FLAME_TIP = (234, 224, 194), (206, 190, 154), (240, 158, 66)
OIL, OIL_DARK, OIL_LIGHT = (182, 150, 72), (146, 116, 54), (206, 176, 98)
SACK, SACK_DARK = (176, 146, 102), (146, 118, 80)
WHITE_HAIR = ((206, 202, 192), (174, 168, 158))
LANK_HAIR = ((58, 50, 50), (44, 38, 40))

plum = folds(PLUM, PLUM_DARK)
rags = folds(BROWN, BROWN_DARK)
dirty = folds(LINEN_DARK, DRAB_DARK, 4)
twist = lambda x, y, z: SACK_DARK if (x + z) % 2 else LINEN_DARK  # noqa: E731  (a rope)


# --- What the lost have in common ---

def lost(m):
    """Sallow, and hollow under the eyes; the last thing done to each."""
    for was, now in ((SKIN, PALLID), (SKIN_DARK, PALLID_DARK), (EYE, PUPIL), (MOUTH, LIPS)):
        paint(m, lambda b, x, y, z: m.colors[(x, y, z)] == was, now)
    for at in [p for p, b in m.bones.items() if 'Hem' in b or 'Flap' in b]:  # no shred of a hem hangs by nothing
        if not any(tuple(at[i] + d * (i == a) for i in range(3)) in m.colors for a in range(3) for d in (1, -1)):
            m.cut(*at)
    for x in (-2, -1, 1, 2):
        if m.colors.get((x, -3, 23)) == PALLID:
            m.recolor(x, -3, 23, HOLLOW)
    return m


def barefoot(m, high=1):
    paint(m, lambda b, x, y, z: 'Foot' in b or 'LowerLeg' in b and z <= high, lambda x, y, z: SKIN_DARK if z == 0 and abs(x) in (2, 3) and y == -3 else SKIN)


def ragged(m, low, bones=('Hem',), more=0):
    """Its lowest rows torn."""
    for (x, y, z), b in list(m.bones.items()):
        if not (any(part in b for part in bones) or b == 'Hips' and z <= 6) or z > low + 1:
            continue
        k = (x * 5 + y * 3 + more) % 7
        if k in (0, 3, 5) if z == low else k == 3:
            m.cut(x, y, z)


def bell(m, color, edge, from_=11, torn=True):
    """Sleeves wide at the wrist."""
    for s in (1, -1):
        m.put(dwarf._side(s) + 'LowerArm', from_ * s, 13 * s, -2, 2, 16, 20, lambda x, y, z: tone(edge if abs(x) == 13 else color, x, y, z))
        rounded(m, (from_ * s, 12 * s, 13 * s), (-2, 2), (16, 20))
        for (x, y, z) in [p for p, b in m.bones.items() if 'LowerArm' in b and p[0] == 13 * s and torn and (abs(p[1]) == 2 or p[2] in (16, 20)) and (p[1] * 2 + p[2]) % 3 == 0]:
            m.cut(x, y, z)


def rope(m, color=twist, end=-2):
    """For a belt, knotted, its ends hanging."""
    belt(m, color, None)
    m.put('Hips', end, end + 1, -4, -4, 12, 12, color)
    m.put('Hips', end, end, -4, -4, 8, 11, color)
    m.put('Hips', end + 1, end + 1, -4, -4, 9, 11, color)


EYE_MARK = {(-1, 1): 1, (0, 1): 1, (1, 1): 1, (-2, 0): 1, (2, 0): 1, (0, 0): 2, (-1, -1): 1, (0, -1): 1, (1, -1): 1}
MARK = dict(EYE_MARK)
MARK.update({(x, z): 3 for x, z in ((-2, -2), (-2, -3), (0, -2), (0, -3), (0, -4), (2, -2), (2, -3))})


def mark(m, shape, x0, z0, color=SICKLY, inner=None, arms=SICKLY_DARK, back=False, bones=('Spine', 'Chest', 'Hips')):
    """The god's, painted on whatever is outermost there."""
    for (x, z), kind in shape.items():
        ys = [y for y in range(-7, 9) if m.bones.get((x0 + x, y, z0 + z)) in bones]
        if ys:
            m.recolor(x0 + x, max(ys) if back else min(ys), z0 + z, inner or color if kind == 2 else arms if kind == 3 else color)


def patch(m, x, z, color, back=False, wide=2, high=2):
    mark(m, {(a, b): 1 for a in range(wide) for b in range(high)}, x, z, color, back=back, bones=('Spine', 'Chest', 'Hips') + tuple(a + b + 'Flap' for a in ('Front', 'Back') for b in ('Left', 'Right')))


def shaved(m, shade=PALLID_DARK):
    paint(m, lambda b, x, y, z: b == 'Head' and m.colors[(x, y, z)] not in (EYE, MOUTH) and (z >= 25 or y >= -2), lambda x, y, z: shade if (x + y * 2 + z) % 4 == 0 and z >= 25 else SKIN)
    paint(m, lambda b, x, y, z: b == 'Head' and z in (23, 24) and abs(x) == 3 and y in (0, 1), SKIN_DARK)
    m.recolor(-1, -3, 25, shade), m.recolor(1, -3, 25, shade)


def drape(m, points, color, dark, bone='Hat'):
    """Something long and wet, a voxel after another."""
    for i, at in enumerate(points):
        on(m, *at, dark if i % 3 == 2 else color, bone=bone)


def candle(m, bone, x, y, z, tall):
    m.put(bone, x, x, y, y, z, z + tall - 1, WAX)
    m.put(bone, x, x, y, y, z + tall, z + tall, FLAME)


# --- The faithful ---

def penitent():
    m = person(plum, rags, LANK_HAIR)
    barefoot(m)
    skirt(m, plum, low=3)
    ragged(m, 3)
    bell(m, plum, PLUM_DARK)
    patch(m, 2, 13, BROWN), patch(m, -4, 8, PLUM_LIGHT), patch(m, -3, 16, BROWN_LIGHT, back=True), patch(m, 1, 8, BROWN, back=True)
    rope(m)
    collar(m, PLUM_DARK)
    hood(m, plum, PLUM_DARK, tail=4)
    stubble(m, PALLID_DARK)
    m.put('Chest', 0, 0, -3, -3, 17, 19, SACK_DARK)  # an eye cut out of driftwood
    m.put('Chest', -1, 1, -4, -3, 15, 16, SACK)
    m.put('Chest', 0, 0, -4, -4, 15, 15, SICKLY)
    return lost(m)


def candle_keeper():
    habit = folds(BROWN_DARK, (64, 50, 40))
    m = person(habit, rags, GREY_HAIR, boots=(LEATHER, LEATHER_DARK), tall=1)
    skirt(m, habit, low=3)
    ragged(m, 3)
    bell(m, habit, (64, 50, 40), torn=False)
    rope(m)
    cape(m, plum, PLUM_DARK, low=17)
    long_hair(m, GREY_HAIR)
    beard(m, GREY_HAIR, low=20)
    drips = lambda x, y, z: WAX_DARK if (x + y + z) % 3 == 0 else WAX  # noqa: E731
    disk(m, 28, 3.9, drips)
    for x, y, low in ((-4, -1, 25), (4, 1, 24), (-2, -4, 26), (1, -4, 27), (4, -2, 26), (-4, 2, 26), (0, 4, 24), (2, 4, 26)):
        m.put('Hat', x, x, y, y, low, 28, drips)
    for x, y, tall in ((0, 0, 2), (-2, -2, 1), (2, -2, 2), (-3, 1, 2), (3, 1, 1), (0, 3, 1)):
        candle(m, 'Hat', x, y, 29, tall)
    for s in (1, -1):  # and at either side of his neck
        m.put('Chest', 4 * s, 4 * s, -2, 2, 20, 20, drips)
        m.put('Chest', 4 * s, 4 * s, -3, -3, 18, 20, drips), m.put('Chest', 3 * s, 3 * s, -4, -4, 17 + (s > 0), 19, drips)
        candle(m, 'Chest', 4 * s, -2, 21, 1)
        candle(m, 'Chest', 4 * s, 1, 21, 2 if s > 0 else 1)
    mark(m, EYE_MARK, 0, 14)
    return lost(m)


def idol_bearer():
    m = person(plum, rags, LANK_HAIR, sleeve=SKIN, boots=(LEATHER_DARK, LEATHER), tall=2)
    bare(m)
    skirt(m, plum, low=6)
    ragged(m, 6, ('Hem', 'Flap'))
    belt(m, LEATHER_DARK, None)
    paint(m, lambda b, x, y, z: 'UpperArm' in b and abs(x) == 5, PLUM_DARK)
    bracers(m, LINEN_DARK, DRAB_DARK, 12)
    shaved(m)
    beard(m, LANK_HAIR, low=19)
    m.put('Hat', -3, 3, -4, -4, 26, 26, PLUM_DARK)
    for x in (-4, 4):
        m.put('Hat', x, x, -3, 3, 26, 26, PLUM_DARK)
    m.put('Hat', -3, 3, 4, 4, 26, 26, PLUM_DARK)
    for s in (3, -3):
        for z in range(13, 20):
            over(m, s, -3, z, twist)
        m.put('Chest', s, s, -2, 3, 20, 20, twist)
    for x in range(-4, 5):
        over(m, x, -3, 15, twist)
    old = lambda x, y, z: WEED if (x * 3 + y * 5 + z * 2) % 11 == 0 else STONE_DARK if (x + y * 2 + z) % 4 == 0 else STONE  # noqa: E731
    m.put('Chest', -3, 3, 3, 7, 10, 11, STONE_DARK)  # what it sits on
    m.put('Chest', -2, 2, 3, 6, 12, 17, old)
    for s in (1, -1):
        m.put('Chest', 3 * s, 3 * s, 4, 7, 12, 14, old)   # its knees, and its hands on them
        m.put('Chest', 2 * s, 2 * s, 7, 7, 12, 14, STONE_LIGHT)
        m.put('Chest', 3 * s, 3 * s, 4, 5, 15, 17, STONE_LIGHT)
        m.put('Chest', 4 * s, 4 * s, 4, 4, 14, 20, STONE_DARK)  # its wings
        m.put('Chest', 5 * s, 5 * s, 4, 4, 16, 22, STONE_DARK)
        m.put('Chest', 6 * s, 6 * s, 4, 4, 19, 23, STONE)
    m.put('Chest', -3, 3, 4, 7, 18, 23, lambda x, y, z: STONE_LIGHT if z >= 22 else old(x, y, z))
    rounded(m, (-3, 3), (4, 7), range(18, 24))
    m.put('Chest', -2, 2, 5, 6, 24, 24, STONE_LIGHT)
    for x, low in ((-2, 16), (-1, 14), (0, 15), (1, 13), (2, 15)):
        m.put('Chest', x, x, 8, 8, low, 19, (STONE_LIGHT if x % 2 else STONE_DARK))
    for x in (-2, -1, 1, 2):
        m.recolor(x, 7, 21, SICKLY), m.recolor(x, 7, 20, SICKLY if abs(x) == 1 else STONE_DARK)
    return lost(m)


def false_face():
    m = person(plum, rags, LANK_HAIR, boots=(LEATHER_DARK, LEATHER), tall=3)
    skirt(m, plum, low=5)
    ragged(m, 5)
    rope(m, end=2)
    cape(m, folds(PLUM_DARK, (62, 42, 70)), PLUM_LIGHT, low=17)
    long_hair(m, LANK_HAIR)
    hide = lambda x, y, z: TEAL_DARK if (x * 2 + y + z * 3) % 7 == 0 else TEAL  # noqa: E731
    for x in range(-4, 5):  # sewn from hide, tied on behind
        for z in range(21, 30):
            if abs(x) == 4 and z in (21, 22, 29):
                continue
            m.put('Hat', x, x, -4, -4, z, z, hide)
    m.put('Hat', -4, 4, -3, -1, 28, 29, hide)
    m.put('Hat', -3, 3, -4, -1, 30, 30, lambda x, y, z: TEAL_LIGHT if x % 2 == 0 else TEAL)
    for s in (4, -4):
        m.put('Hat', s, s, -3, -2, 23, 27, hide)
        m.put('Hat', s, s, -1, 3, 25, 25, LEATHER_DARK)
    m.put('Hat', -3, 3, 4, 4, 25, 25, LEATHER_DARK)
    m.put('Hat', 0, 0, -5, -5, 25, 29, TEAL_DARK)
    for s in (1, -1):
        m.put('Hat', 2 * s, 3 * s, -5, -5, 24, 25, lambda x, y, z: OCHRE_LIGHT if z == 25 else OCHRE)
        m.put('Hat', 2 * s, 2 * s, -5, -5, 24, 24, BLACK)
        m.put('Hat', 1 * s, 4 * s, -5, -5, 26, 26, TEAL_DARK)
    for x, low, y in ((-3, 19, -5), (-2, 17, -5), (-1, 18, -6), (0, 16, -5), (1, 18, -6), (2, 16, -5), (3, 18, -5)):
        m.put('Hat', x, x, y, y, low, 23, lambda a, b, z: TEAL_LIGHT if (z + a) % 3 == 0 else TEAL if a % 2 else TEAL_DARK)
        m.put('Hat', x, x, y - 1, y - 1, low, low, TEAL_LIGHT)
    return lost(m)


def sightless():
    m = person(dirty, rags, WHITE_HAIR, boots=(SKIN, SKIN_DARK), tall=1)
    barefoot(m)
    skirt(m, dirty, low=3)
    ragged(m, 3, more=2)
    bell(m, dirty, DRAB_DARK)
    belt(m, PLUM, None)
    m.put('Hips', 2, 3, -4, -4, 8, 12, lambda x, y, z: PLUM if x == 2 else PLUM_DARK)
    cape(m, plum, PLUM_LIGHT, low=16)
    long_hair(m, WHITE_HAIR)
    for z in range(15, 21):
        m.put(trunk(z), -3, 3, 4, 4, z, z, lambda x, y, c: WHITE_HAIR[(x + c) % 3 == 0])
    crop(m, WHITE_HAIR)
    wrap = lambda x, y, z: LINEN_DARK if (x + z) % 3 == 0 else LINEN_LIGHT  # noqa: E731
    shell(m, 23, 25, wrap)
    paint(m, lambda b, x, y, z: (x, y, z) == (0, -4, 23), wrap)
    for x, z in ((-1, 25), (0, 25), (1, 25), (-2, 24), (2, 24), (-1, 23), (0, 23), (1, 23)):
        m.put('Hat', x, x, -4, -4, z, z, SICKLY_DARK)
    m.put('Hat', -1, 1, -4, -4, 24, 24, lambda x, y, z: BLACK if x == 0 else SICKLY)
    m.put('Hat', 4, 4, 4, 4, 20, 24, LINEN)
    for x in range(-3, 4):  # a string of bones
        over(m, x, -4, 18 - (3 - abs(x)) // 2, BONE if x % 2 else BONE_DARK)
    for s in (1, -1):
        paint(m, lambda b, x, y, z, s=s: b == dwarf._side(s) + 'Hand' and y == 0 and z == 18 and abs(x) == 15, SICKLY_DARK)
    return lost(m)


def one_eye():
    m = person(plum, dirty, LANK_HAIR, forearm=SKIN)
    barefoot(m)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and z in (2, 3), LINEN)
    skirt(m, plum, low=5)
    ragged(m, 5)
    rope(m)
    bracers(m, LINEN, LINEN_DARK, 11)
    patch(m, -4, 14, BROWN_LIGHT), patch(m, 2, 16, PLUM_LIGHT), patch(m, 2, 9, BROWN), patch(m, 0, 15, PLUM_LIGHT, back=True, wide=3)
    weave = lambda x, y, z: SACK_DARK if (x + y + z) % 4 == 0 else SACK  # noqa: E731
    shell(m, 21, 28, weave)
    m.put('Hat', -4, 4, -3, 3, 28, 28, weave)
    disk(m, 29, 3.6, weave)
    for x, y in ((-4, 1), (4, -1)):  # its corners
        m.put('Hat', x, x + (1 if x > 0 else -1), y, y + 1, 28, 29, SACK)
        m.put('Hat', x + (1 if x > 0 else -1), x + (1 if x > 0 else -1), y, y, 30, 30, SACK_DARK)
    m.put('Hat', -3, 3, -4, 4, 20, 20, twist, )
    for s in (4, -4):
        m.put('Hat', s, s, -3, 3, 20, 20, twist)
    for (x, y, z) in [p for p, b in m.bones.items() if b == 'Hat' and p[2] == 21 and (p[0] + p[1]) % 3 == 0]:
        m.recolor(x, y, z, SACK_DARK)
    for x, z in ((-2, 26), (-1, 26), (0, 26), (1, 26), (2, 26), (-3, 25), (3, 25), (-3, 24), (3, 24), (-3, 23), (3, 23), (-2, 22), (-1, 22), (0, 22), (1, 22), (2, 22)):
        m.recolor(x, -4, z, BLACK_LIGHT)
    for x in range(-2, 3):
        for z in (23, 24, 25):
            m.recolor(x, -4, z, BLACK if (x, z) == (0, 24) else SICKLY if abs(x) <= 1 else LINEN_LIGHT)
    m.recolor(-2, -4, 21, BLACK_LIGHT), m.recolor(1, -4, 21, BLACK_LIGHT)  # it ran
    return lost(m)


def fallen_monk():
    habit = folds(BROWN, BROWN_DARK)
    m = person(habit, rags, BROWN_HAIR, boots=(LEATHER, LEATHER_DARK), tall=1)
    skirt(m, habit, low=3)
    bell(m, habit, BROWN_DARK, torn=False)
    rope(m, end=3)
    paint(m, lambda b, x, y, z: b == 'Head' and z >= 26 and abs(x) <= 2 and abs(y) <= 2 or b == 'Head' and z >= 26 and y == -3, SKIN)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 25 and y == -3, lambda x, y, z: BROWN_HAIR[0] if abs(x) in (1, 2) else SKIN)
    m.put('Chest', -3, 3, 3, 4, 17, 20, folds(BROWN_DARK, (64, 50, 40)))  # his hood, down
    m.put('Chest', -2, 2, 5, 5, 16, 18, BROWN_DARK)
    collar(m, BROWN_DARK)
    surcoat(m, plum, PLUM_DARK, low=5, wide=3)
    ragged(m, 5, ('FrontLeftHem', 'FrontRightHem'))
    mark(m, MARK, 0, 17, inner=BLACK)
    m.put('Hips', -7, -5, -2, 2, 7, 11, lambda x, y, z: LINEN_LIGHT if x == -6 and (z == 11 or abs(y) == 2) else LEATHER_DARK if (y + z) % 4 else LEATHER)  # the book, chained
    m.recolor(-7, 0, 9, SICKLY), m.recolor(-7, -1, 9, BRASS_DARK), m.recolor(-7, 1, 9, BRASS_DARK)
    for i, z in enumerate((12, 13, 14, 15)):
        over(m, -4, -3, z, STEEL_DARK if i % 2 else STEEL)
    return lost(m)


def doomsayer():
    coat = folds(PLUM_DARK, (62, 42, 70))
    m = person(coat, rags, GREY_HAIR, boots=(BOOT, BOOT_DARK), tall=2)
    skirt(m, coat, low=5)
    ragged(m, 5)
    belt(m, LEATHER_DARK, None)
    cuffs(m, SKIN, 13)
    board = lambda x, y, z: BROWN_LIGHT if x in (-2, 2) else SACK  # noqa: E731
    front(m, 3, 11, 18, board, -4)
    for z in range(8, 20):
        m.put(trunk(max(z, 13)), -4, 4, 4, 4, z, z, lambda x, y, c: BROWN_LIGHT if x in (-2, 1) else SACK)
    for s in (3, -3):
        m.put('Chest', s, s, -4, 4, 20, 20, LEATHER)
        m.put('Chest', s, s, -4, -4, 19, 19, LEATHER)
    mark(m, EYE_MARK, 0, 16, inner=BLACK)
    for x in (-2, -1, 1, 2):
        m.recolor(x, -4, 13, BLACK_LIGHT)
    for x in (-1, 0, 1):
        m.recolor(x, -4, 11, BLACK_LIGHT)
    big = {(x, z): 1 for x, z in ((-1, 3), (0, 3), (1, 3), (-2, 2), (2, 2), (-3, 1), (3, 1), (-2, 0), (2, 0), (-1, -1), (0, -1), (1, -1), (-2, -2), (-3, -3), (-3, -4), (0, -2), (0, -3), (1, -4), (0, -5), (2, -2), (3, -3), (2, -4), (3, -5), (-2, -5))}
    big.update({(0, 2): 2, (0, 1): 2, (0, 0): 2})
    mark(m, big, 0, 14, inner=BLACK, back=True)
    scarf(m, LINEN_DARK, DRAB_DARK, tail=False)
    long_hair(m, GREY_HAIR)
    beard(m, GREY_HAIR, low=19)
    m.put('Head', -1, 1, -5, -5, 19, 21, lambda x, y, z: GREY_HAIR[(x + z) % 2])
    disk(m, 26, 5.4, BLACK, 3.0)
    felt = lambda x, y, z: BLACK_LIGHT if (x + y + z) % 5 == 0 else BLACK  # noqa: E731
    disk(m, 27, 3.9, PLUM_LIGHT)
    for i, x0 in enumerate((0, 0, 0.5, 1)):  # a tall hat that has been sat on
        disk(m, 28 + i, 3.7, felt, x0=x0)
    m.cut(-3, 0, 31), m.cut(-2, -2, 31), m.cut(-2, -1, 31)
    m.put('Hips', 5, 6, -2, -1, 8, 10, lambda x, y, z: BRASS if z < 10 else BRASS_DARK)  # a hand bell
    m.put('Hips', 5, 5, -2, -2, 11, 12, BROWN_DARK)
    return lost(m)


# --- From the sea ---

def drowned():
    wet = lambda x, y, z: (62, 42, 70) if (abs(x) + abs(y) * 2) % 3 == 2 else WEED_DARK if z <= 5 and (x + z) % 2 else PLUM_DARK  # noqa: E731
    m = person(wet, rags, LANK_HAIR)
    barefoot(m)
    skirt(m, wet, low=3)
    ragged(m, 3)
    bell(m, wet, WEED_DARK)
    rope(m, lambda x, y, z: WEED if (x + z) % 2 else WEED_DARK)
    long_hair(m, LANK_HAIR)
    crop(m, LANK_HAIR)
    for z in range(14, 21):
        m.put(trunk(z), -3 if z > 15 else -2, 3 if z > 16 else 1, 3, 3, z, z, lambda x, y, c: LANK_HAIR[(x * 2 + c) % 3 == 0])
    for x, z in ((-3, 24), (-2, 24), (-3, 23), (-2, 23), (-2, 22), (-3, 22), (-3, 21)):  # plastered over one eye
        m.put('Head', x, x, -3, -3, z, z, LANK_HAIR[z % 2]) if (x, -3, z) in m.colors else None
    m.put('Hat', -3, -2, -4, -4, 21, 26, lambda x, y, z: LANK_HAIR[(x + z) % 2])
    drape(m, [(3, y, 28) for y in range(-2, 3)] + [(4, -3, z) for z in range(27, 20, -1)] + [(4, 1, z) for z in range(27, 21, -1)] + [(1, 4, z) for z in range(28, 19, -1)] + [(-2, 4, z) for z in range(28, 22, -1)] + [(x, 2, 29) for x in range(-2, 3)], WEED, WEED_DARK)
    cape(m, lambda x, y, z: WEED_DARK if (x + y + z) % 3 == 0 else WEED, WEED_DARK, low=18)
    for x, low in ((-4, 15), (-2, 16), (1, 14), (3, 12)):
        for z in range(low, 18):
            over(m, x, -3, z, WEED if z % 2 else WEED_DARK)
            over(m, -x, 3, z, WEED if z % 2 else WEED_DARK)
    shell_ = lambda x, y, z: STONE_LIGHT if (x + y + z) % 2 else BONE_DARK  # noqa: E731
    for x, y, z in ((7, -1, 21), (8, 0, 21), (7, 1, 21), (6, 0, 21), (7, 0, 21), (7, 0, 22)):
        m.put('LeftPauldron', x, x, y, y, z, z, shell_)
    for x, z in ((-3, 15), (-2, 14), (3, 9)):
        over(m, x, -3, z, shell_)
    for x, z in ((0, 17), (0, 16), (0, 15), (-1, 16), (1, 16), (-1, 14), (1, 14)):  # a starfish
        over(m, x, -3, z, OCTO if (x, z) != (0, 16) else OCTO_LIGHT)
    return lost(m)


def fisherman():
    oil = folds(OIL, OIL_DARK, 4)
    jersey = lambda x, y, z: PLUM_DARK if z % 2 else PLUM  # noqa: E731
    m = person(jersey, folds(BROWN_DARK, (64, 50, 40)), WHITE_HAIR, sleeve=oil, boots=(BLACK, BLACK_LIGHT), tall=4)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and (abs(x) >= 3 or y >= 0), oil)
    skirt(m, oil, low=5, open_=3)
    belt(m, twist, None)
    cuffs(m, OIL_DARK, 13)
    collar(m, PLUM)
    shoulders(m, oil, OIL_LIGHT, 7, sides=False)
    beard(m, WHITE_HAIR, low=19)
    m.recolor(-1, -3, 22, MOUTH), m.recolor(1, -3, 22, MOUTH)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 22 and y == -3 and abs(x) <= 1, MOUTH)
    disk(m, 26, 5.3, lambda x, y, z: OIL_DARK if math.hypot(x, y) > 4.6 else OIL, 3.0, only=lambda x, y: y < 4)
    disk(m, 25, 6.4, OIL_DARK, 3.6, only=lambda x, y: y >= 4)
    disk(m, 26, 5.6, OIL, 3.0, only=lambda x, y: y >= 3)
    dome(m, oil, (4.4, 4.2, 3.3), light=OIL_LIGHT)
    mark(m, EYE_MARK, 0, 28, SICKLY_DARK, SICKLY, bones=('Hat',))
    net = lambda x, y, z: SACK_DARK if (x + y) % 2 else LINEN_DARK  # noqa: E731
    for z in range(8, 20):  # a net over one shoulder
        for y, way in ((-3, 1), (3, -1)):
            for x in range(1, 5):
                if (x + z) % 3 != 1 and not (z < 13 and (y < 0 or x < 2)):
                    over(m, x, y, z, net) if z >= 13 else m.put('BackLeftFlap', x, x, 4, 4, z, z, net)
    m.put('LeftPauldron', 4, 7, -2, 2, 21, 21, lambda x, y, z: net(x, y, z))
    for x, z in ((3, 14), (1, 17)):
        over(m, x, -3, z, OCHRE)
    m.put('Hips', -6, -5, -3, -1, 7, 10, lambda x, y, z: SICKLY if z in (8, 9) and y == -2 else SICKLY_DARK if z in (8, 9) else BRASS_DARK)  # what burns in his lamp is not oil
    m.put('Hips', -5, -5, -2, -2, 11, 12, BRASS_DARK)
    return lost(m)


def octopus_hat():
    m = person(plum, rags, LANK_HAIR, forearm=SKIN, boots=(LEATHER, LEATHER_DARK), tall=2)
    skirt(m, plum, low=6)
    ragged(m, 6, ('Hem', 'Flap'))
    rope(m)
    patch(m, 2, 14, SACK_DARK), patch(m, -3, 8, PLUM_LIGHT), patch(m, -2, 16, SACK_DARK, back=True)
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) == 10, PLUM_DARK)
    long_hair(m, LANK_HAIR)
    stubble(m, PALLID_DARK)
    for x in (-2, 2):  # as happy as can be
        m.recolor(x, -3, 22, MOUTH)
    m.recolor(0, -3, 22, BONE)
    skin = lambda x, y, z: OCTO_LIGHT if (x * 3 + y * 5 + z) % 9 == 0 else OCTO_DARK if (x + y * 2 + z * 3) % 7 == 0 else OCTO  # noqa: E731
    shell(m, 27, 27, skin)
    disk(m, 28, 4.6, skin)
    for z, r, y0 in ((29, 4.9, 1.4), (30, 4.7, 2.0), (31, 3.6, 2.6)):  # its bag of a body, slumped back
        disk(m, z, r, skin, y0=y0)
    for y, x, low in ((5, 4, 24), (6, 4, 23), (7, 3, 23), (8, 2, 24)):
        m.put('Hat', -x, x, y, y, low, 30 if y < 7 else 29, skin)
        rounded(m, (-x, x), (y,), (low,))
    for s in (1, -1):  # it looks no better pleased than it should
        m.put('Hat', 2 * s, 4 * s, -5, -4, 28, 30, OCTO_LIGHT)
        m.put('Hat', 2 * s, 4 * s, -5, -5, 28, 29, OCHRE_LIGHT)
        m.put('Hat', 2 * s, 4 * s, -6, -6, 30, 30, OCTO_DARK)
        m.put('Hat', 2 * s, 3 * s, -5, -5, 28, 28, BLACK)
    arms = [[(-3, -5, 27), (-4, -5, 26), (-5, -5, 25), (-5, -5, 24), (-5, -5, 23), (-5, -5, 22), (-6, -5, 21), (-7, -5, 21), (-7, -5, 22)],
            [(3, -5, 27), (4, -5, 26), (5, -5, 25), (5, -5, 24), (5, -5, 23), (6, -5, 22), (7, -5, 23)],
            [(0, -5, 27), (0, -5, 26), (1, -5, 25)],
            [(5, 0, 27), (5, 0, 26), (6, 0, 25), (6, 0, 24), (6, 1, 23), (6, 1, 22), (6, 1, 21), (7, 1, 20), (8, 1, 21)],
            [(-5, 0, 27), (-5, 0, 26), (-6, 0, 25), (-6, 1, 24), (-6, 1, 23), (-7, 1, 22), (-8, 1, 23)]]
    for arm_ in arms:
        for i, (x, y, z) in enumerate(arm_):
            m.put('Hat', x, x, y, y, z, z, OCTO)
            on(m, x, y + (1 if y < 0 else 1), z, OCTO_LIGHT if i % 2 else OCTO_DARK)
    return lost(m)



def fish_head():
    m = person(plum, dirty, LANK_HAIR, forearm=SKIN)
    barefoot(m, 2)
    skirt(m, plum, low=5)
    ragged(m, 5)
    rope(m, end=1)
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) == 10, PLUM_DARK)
    bracers(m, LINEN_DARK, DRAB_DARK, 12)
    scales = lambda x, y, z: TEAL_LIGHT if (x + z) % 3 == 0 and (y + z) % 2 else TEAL_DARK if (x + y + z) % 4 == 0 else TEAL  # noqa: E731
    belly = lambda x, y, z: BONE_DARK if (x + y) % 3 == 0 else BONE  # noqa: E731
    shell(m, 20, 27, lambda x, y, z: belly(x, y, z) if z <= 21 else scales(x, y, z), y0=-3, open_=True)
    m.put('Hat', -4, 4, -4, 4, 28, 28, scales)
    m.put('Hat', -4, 4, -6, 3, 29, 29, scales)
    m.put('Hat', -3, 3, -7, 2, 30, 30, scales)
    rounded(m, (-4, 4), (-6, 3, -4, 4), (28, 29)), rounded(m, (-3, 3), (-7, 2), (30,))
    m.put('Hat', -4, 4, -5, -4, 28, 28, OCTO_DARK)  # inside its mouth
    for x in range(-4, 5, 2):
        m.put('Hat', x, x, -6, -6, 28, 28, BONE)
    for x in (-3, -1, 1, 3):
        m.put('Hat', x, x, -5, -5, 21, 21, BONE)
    m.put('Hat', -4, 4, -5, -4, 20, 20, belly)
    m.put('Hat', -3, 3, -6, -6, 19, 20, belly)
    m.put('Head', -2, 2, -3, -3, 21, 21, SKIN)
    for s in (1, -1):
        m.put('Hat', 5 * s, 5 * s, -3, -1, 26, 28, lambda x, y, z: BLACK if (y, z) == (-2, 27) else OCHRE_LIGHT)
        m.put('Hat', 5 * s, 5 * s, 1, 3, 22, 24, lambda x, y, z: TEAL_LIGHT if y == 3 else TEAL_DARK)  # its fins, spread
        m.put('Hat', 6 * s, 6 * s, 3, 4, 21, 24, TEAL_LIGHT)
    m.put('Hat', 0, 0, -2, 4, 31, 31, TEAL_LIGHT)
    m.put('Hat', 0, 0, 4, 5, 26, 30, lambda x, y, z: TEAL_LIGHT if y == 5 else TEAL_DARK)
    for s, y in ((1, -4), (-1, -4)):  # its dinner, on a string
        m.put('Hips', 3 * s, 4 * s, y - 1, y, 8, 10, lambda x, y, z: STEEL if (x + z) % 2 else STEEL_LIGHT)
        m.put('Hips', 3 * s, 4 * s, y, y, 7, 7, STEEL_DARK)
        m.put('Hips', 4 * s, 4 * s, y, y, 11, 12, twist)
    return lost(m)


def castaway():
    stripes = lambda x, y, z: PLUM if z % 2 else PLUM_DARK  # noqa: E731
    m = person(SKIN, folds(PLUM, PLUM_DARK), FAIR_HAIR, boots=(SKIN, SKIN_DARK), tall=1)
    bare(m, chest=True)
    barefoot(m, 2)
    paint(m, lambda b, x, y, z: b == 'RightLowerLeg' and z <= 4, SKIN)
    paint(m, lambda b, x, y, z: b == 'RightUpperLeg' and z == 5 and (x + y) % 2 == 0, SKIN)
    m.put('Hips', -4, 4, -2, 2, 10, 11, stripes)
    m.put('Hips', -4, 4, -3, -3, 12, 12, twist), m.put('Hips', -4, 4, 3, 3, 12, 12, twist)
    for s in (5, -5):
        m.put('Hips', s, s, -2, 2, 12, 12, twist)
    m.put('Hips', 2, 2, -4, -4, 9, 12, twist)
    ink = lambda b, x, y, z: 'Arm' in b and (abs(x) + (0 if y == -1 else 1 if z == 19 else 2 if y == 1 else 3)) % 5 in (0, 1)  # noqa: E731
    paint(m, ink, TEAL_DARK)
    for x, z in ((-4, 19), (-3, 19), (-3, 18), (-2, 17), (-1, 17), (-1, 18), (0, 16), (0, 15), (1, 14), (2, 14), (2, 15), (4, 18), (3, 18), (3, 17), (3, 16)):
        m.recolor(x, -2, z, TEAL_DARK)
    for x, z in ((-3, 19), (-2, 18), (-1, 17), (0, 17), (1, 17), (2, 16), (2, 15), (1, 14), (0, 14), (-1, 14), (-2, 15), (0, 15), (3, 19)):
        m.recolor(x, 2, z, TEAL_DARK)
    long_hair(m, FAIR_HAIR)
    crop(m, FAIR_HAIR)
    for z in range(16, 21):
        m.put(trunk(z), -3 + (z < 18), 3 - (z < 17), 3, 3, z, z, lambda x, y, c: FAIR_HAIR[(x * 2 + c) % 3 == 0])
    beard(m, FAIR_HAIR, low=18)
    m.put('Head', -1, 1, -5, -5, 18, 21, lambda x, y, z: FAIR_HAIR[(x + z) % 2])
    m.put('Head', 0, 0, -4, -4, 16, 17, FAIR_HAIR[1])
    shell(m, 26, 26, PLUM_LIGHT)
    m.put('Hat', -5, -5, 1, 2, 23, 26, PLUM_LIGHT)
    shoulder(m, 1, lambda x, y, z: SACK_DARK if (x + y) % 2 else LINEN_DARK, SACK_DARK, 8)  # what is left of a net
    for (x, y, z) in [p for p, b in m.bones.items() if b == 'LeftPauldron' and (p[0] + p[1] + p[2]) % 3 == 0]:
        m.cut(x, y, z)
    for x in (-3, 3):
        m.put('Chest', x, x, -3, -3, 19, 19, SACK_DARK)
    for x in (-2, 2):
        m.put('Chest', x, x, -3, -3, 17, 18, SACK_DARK)
    bracers(m, SACK_DARK, LINEN_DARK, 13)
    return lost(m)


def tide_caller():
    m = person(plum, rags, LANK_HAIR, sleeve=SKIN, boots=(SKIN, SKIN_DARK), tall=1)
    bare(m)
    barefoot(m)
    skirt(m, plum, lambda x, y, z: WEED_DARK if z <= 4 and (x + y) % 2 else PLUM_DARK if (abs(x) + abs(y) * 2) % 3 == 2 else PLUM, low=3)
    ragged(m, 3)
    belt(m, lambda x, y, z: BONE if (x + y) % 2 else BONE_DARK, None)
    m.put('Hips', -1, 1, -4, -4, 11, 12, OCTO_LIGHT)
    paint(m, lambda b, x, y, z: b == 'Chest' and z >= 19 and y <= 0, SKIN)
    long_hair(m, LANK_HAIR)
    crop(m, LANK_HAIR)
    for z in range(12, 21):  # down to her belt
        m.put(trunk(z), -4 + (z < 15), 4 - (z < 14), 3, 3, z, z, lambda x, y, c: LANK_HAIR[(x * 2 + c) % 3 == 0])
    for s in (1, -1):
        m.put('Head', 3 * s, 3 * s, -4, -4, 19, 24, lambda x, y, z: LANK_HAIR[z % 2])
    net = lambda x, y, z: SACK_DARK if (x + y) % 2 else LINEN_DARK  # noqa: E731
    cape_ = Model()
    cloak(cape_, net, SACK_DARK, low=5)
    for (x, y, z), b in cape_.bones.items():
        if (x + z) % 3 != 1 and (x - z) % 3 != 1 or z == 20:
            m.bones[(x, y, z)], m.colors[(x, y, z)] = b, cape_.colors[(x, y, z)]
    for x, z, c in ((-2, 15, OCTO), (2, 9, BONE), (-3, 8, OCTO_LIGHT), (3, 17, WEED), (1, 13, WEED), (-1, 7, WEED)):
        m.put(trunk(max(z, 13)) if z > 12 else ('BackLeftFlap' if x > 0 else 'BackRightFlap'), x, x, 4, 5, z, z, c)
    shoulders(m, net, SACK_DARK, 7, sides=False)
    coral = lambda x, y, z: OCTO_LIGHT if z >= 30 else OCTO  # noqa: E731
    shell(m, 26, 26, lambda x, y, z: BONE_DARK if (x + y) % 2 else BONE)
    m.put('Hat', -3, 3, -4, -4, 27, 27, coral), m.put('Hat', -3, 3, 4, 4, 27, 27, coral)
    for s in (4, -4):
        m.put('Hat', s, s, -3, 3, 27, 27, coral)
    for x, y, top in ((0, -4, 31), (-2, -4, 29), (2, -4, 30), (4, -3, 31), (-4, -2, 30), (4, 1, 29), (-4, 1, 31), (3, 4, 30), (-2, 4, 31), (0, 4, 29)):
        m.put('Hat', x, x, y, y, 28, top, coral)
    for x, y, z in ((1, -4, 30), (5, -3, 30), (-5, -2, 29), (-5, 1, 30), (3, -4, 29), (-1, 4, 30)):
        m.put('Hat', x, x, y, y, z, z, coral)
    m.recolor(0, -4, 27, SICKLY)
    for x in range(-2, 3):
        over(m, x, -3, 18 - (abs(x) < 2), BONE)
    over(m, 0, -3, 16, SICKLY)
    paint(m, lambda b, x, y, z: b == 'Head' and (x, y, z) in ((-1, -3, 25), (1, -3, 25)), LANK_HAIR[1])
    return lost(m)


# --- Lost souls ---

def beggar():
    wrap = lambda x, y, z: LINEN_DARK if (abs(x) + z) % 3 == 0 else LINEN  # noqa: E731
    m = person(dirty, wrap, LANK_HAIR, sleeve=wrap, hand=LINEN_DARK, boots=(LINEN_DARK, DRAB), tall=1)
    skirt(m, dirty, low=5)
    ragged(m, 5)
    rope(m, end=2)
    blanket = lambda x, y, z: BROWN if (x, z) in ((-3, 17), (-2, 17), (-3, 16), (-2, 16)) else plum(x, y, z)  # noqa: E731
    cloak(m, plum, PLUM_DARK, low=5)
    ragged(m, 5, ('BackLeftHem', 'BackRightHem'), more=1)
    patch(m, 1, 15, BROWN, back=True), patch(m, -3, 9, PLUM_LIGHT, back=True)
    cape(m, blanket, PLUM_DARK, low=15)
    paint(m, lambda b, x, y, z: b == 'Head' and z != 24 and not (z == 23 and y == -3 and abs(x) == 1), lambda x, y, z: LINEN_DARK if (x + z * 2) % 3 == 0 else LINEN)
    hood(m, plum, PLUM_DARK, tail=2)
    m.put('Hat', -3, 3, -5, -5, 27, 28, PLUM_DARK)
    m.put('Head', 1, 1, -4, -4, 18, 21, LINEN)
    m.put('Hips', -4, -2, -5, -4, 9, 10, lambda x, y, z: BROWN_LIGHT if z == 10 else BROWN)  # his bowl
    m.put('Hips', -3, -3, -4, -4, 11, 12, twist)
    for i in range(24):  # a crutch
        z = 5 + i
        m.put('Chest', 2 + i // 5, 2 + i // 5, 6, 6, z, z, BROWN_DARK if i % 4 == 0 else BROWN_LIGHT)
    m.put('Chest', 5, 8, 6, 6, 28, 28, LINEN_DARK)
    m.put('Chest', 4, 4, 5, 5, 17, 18, twist)
    return lost(m)


def inmate():
    canvas = folds(LINEN_LIGHT, LINEN, 4)
    stripes = lambda x, y, z: PLUM if (abs(x) + y) % 2 else LINEN_DARK  # noqa: E731
    m = person(canvas, stripes, FAIR_HAIR, hand=LINEN)
    barefoot(m)
    skirt(m, canvas, low=8)
    collar(m, LINEN)
    for z in (13, 16, 19):  # buckled up behind
        m.put(trunk(z), -4, 4, 3, 3, z, z, lambda x, y, c: BRASS_DARK if x == 0 else LEATHER)
    front(m, 4, 13, 13, LEATHER)
    m.put('Spine', 0, 0, -4, -4, 13, 13, BRASS_DARK)
    for s in (1, -1):  # the sleeves, once meant to be tied
        S = dwarf._side(s)
        m.put(S + 'Hand', 14 * s, 15 * s, -1, 1, 17, 19, canvas)
        m.put(S + 'Hand', 16 * s, 16 * s, -1, 1, 17, 19, LEATHER)
        m.put(S + 'Hand', 14 * s, 14 * s, -1, 0, 14, 16, LEATHER_DARK)
        m.put(S + 'Hand', 14 * s, 14 * s, 0, 0, 13, 13, BRASS_DARK)
        m.put(S + 'UpperArm', 7 * s, 7 * s, -2, 2, 17, 19, LEATHER)
        rounded(m, (7 * s,), (-2, 2), (17, 19))
    mark(m, MARK, 0, 18, inner=BLACK)
    hair = lambda x, y, z: FAIR_HAIR[(x * 3 + y + z) % 3 == 0]  # noqa: E731
    long_hair(m, FAIR_HAIR)
    disk(m, 28, 3.7, hair)
    for x, y, z in ((-4, -2, 26), (-4, -2, 27), (-5, -2, 28), (4, -1, 27), (5, -1, 28), (5, 0, 26), (4, 0, 26), (-4, 1, 26), (-5, 1, 26), (-4, 2, 28), (3, 3, 29), (4, 4, 30), (-2, 3, 29), (-3, 4, 30), (0, 1, 29), (0, 1, 30),
                    (1, 1, 31), (-2, -2, 29), (-3, -3, 30), (2, -2, 29), (3, -3, 30), (0, 4, 27), (0, 5, 28), (2, 4, 25), (3, 5, 25), (-3, 4, 24), (4, 2, 24), (5, 3, 24), (1, -4, 27), (-2, -4, 27)):
        on(m, x, y, z, hair)
    for x in (-1, 1):  # wide awake
        m.recolor(x, -3, 25, LINEN_LIGHT), m.recolor(x * 2, -3, 24, LINEN_LIGHT)
    m.put('Head', -2, 2, -3, -3, 22, 22, lambda x, y, z: BLACK_LIGHT if abs(x) == 2 else BONE)
    stubble_ = [(x, -3, 21) for x in range(-2, 3)]
    for at in stubble_:
        m.recolor(*at, PALLID_DARK)
    return lost(m)


def scholar():
    coat = folds(PLUM_DARK, (62, 42, 70), 4)
    m = person(folds(LINEN, LINEN_DARK), folds(GREY_DARK, (66, 68, 74)), WHITE_HAIR, sleeve=coat, boots=(BLACK, BLACK_LIGHT), tall=1)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and (y >= 0 or abs(x) >= 3), coat)
    paint(m, lambda b, x, y, z: b == 'Spine' and y == -2 and abs(x) <= 2 or b == 'Chest' and y == -2 and abs(x) == 2 and z <= 18, lambda x, y, z: OCHRE_DARK if (x + z) % 2 else BROWN)
    for z in range(15, 20):
        for s in (3, -3):
            over(m, s, -3, z, PLUM)
    skirt(m, coat, low=5, open_=2)
    ragged(m, 5)
    belt(m, LEATHER_DARK, None)
    cuffs(m, LINEN, 13)
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) in (10, 11) and y == 1, BROWN_LIGHT)
    collar(m, LINEN_LIGHT)
    m.put('Chest', -1, 0, -4, -3, 19, 19, OCHRE_DARK), m.put('Chest', 1, 1, -3, -3, 17, 18, OCHRE_DARK)  # his tie, undone
    for x, y, z in ((3, -4, 11), (4, -4, 12), (3, -4, 12), (4, -4, 13), (3, -4, 13), (-4, -4, 12), (-3, -4, 12), (-4, -4, 13)):  # notes, in every pocket
        m.put('Hips', x, x, y, y, z, z, LINEN_LIGHT if (x + z) % 2 else LINEN)
    hair = lambda x, y, z: WHITE_HAIR[(x * 3 + y + z) % 3 == 0]  # noqa: E731
    long_hair(m, WHITE_HAIR)
    paint(m, lambda b, x, y, z: b == 'Head' and z >= 26 and y <= 0 and abs(x) <= 2, SKIN)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 25 and y == -3 and abs(x) <= 2, lambda x, y, z: WHITE_HAIR[1] if abs(x) in (1, 2) else SKIN)
    for s in (1, -1):
        for x, y, z in ((4, -1, 25), (4, 0, 25), (4, 0, 26), (4, 1, 26), (4, 1, 24), (4, 2, 25), (5, 0, 26), (5, 1, 25), (5, 2, 26), (4, 2, 23), (5, 2, 24), (3, 4, 26), (2, 4, 25), (1, 4, 26), (3, 4, 24), (4, 3, 27), (5, 3, 28)):
            on(m, x * s, y, z, hair)
    m.put('Hat', -2, 2, 1, 3, 28, 28, hair)
    m.put('Hat', 0, 1, 3, 4, 29, 29, hair)
    for s in (1, -1):  # one lens gone
        m.put('Hat', s, 2 * s, -4, -4, 23, 23, BRASS)
        m.put('Hat', s, 2 * s, -4, -4, 24, 24, GLASS_LIGHT if s > 0 else HOLLOW)
        m.put('Hat', 3 * s, 3 * s, -4, -4, 24, 24, BRASS)
        m.put('Hat', 4 * s, 4 * s, -3, -1, 24, 24, BRASS_DARK)
    m.put('Head', 0, 0, -5, -5, 22, 23, SKIN)
    m.put('Hat', 0, 0, -4, -4, 24, 24, BRASS)
    m.recolor(-1, -4, 24, PUPIL)
    moustache(m, WHITE_HAIR)
    paint(m, lambda b, x, y, z: b == 'RightHand' and abs(x) == 15, BLACK_LIGHT)
    book = lambda x, y, z: LEATHER_DARK if x in (4, 8) or z in (6, 12) else LEATHER  # noqa: E731
    m.put('Hips', -3, 3, 5, 7, 7, 14, lambda x, y, z: (LINEN_LIGHT if z % 2 else LINEN_DARK) if y == 6 and (abs(x) == 3 or z in (7, 14)) else BRASS_DARK if abs(x) == 3 and z in (7, 14) else WEED_DARK if (x + z) % 5 else WEED)  # the book
    m.put('Hips', -3, 3, 4, 4, 9, 12, LEATHER_DARK)
    eye_ = {(-1, 1): 1, (0, 1): 1, (1, 1): 1, (-2, 0): 1, (2, 0): 1, (0, 0): 1, (-1, -1): 1, (0, -1): 1, (1, -1): 1}
    for (x, z) in eye_:
        m.recolor(x, 7, 10 + z, SICKLY)
    for x, z in ((-2, 16), (-1, 15), (0, 15), (1, 15), (2, 16), (-3, 17), (3, 17), (-3, 18), (3, 18), (-3, 19), (3, 19)):
        over(m, x, 3, z, STEEL if (x + z) % 2 else STEEL_DARK)
    return lost(m)


def gravedigger():
    coat = folds(BLACK, (44, 40, 44))
    m = person(coat, folds(BROWN_DARK, (64, 50, 40)), GREY_HAIR, hand=LEATHER_DARK, boots=(BOOT, BOOT_DARK), tall=4)
    skirt(m, coat, low=4, open_=2)
    ragged(m, 4, more=3)
    belt(m, LEATHER, STEEL_DARK)
    muddy = lambda b, x, y, z: ('Hem' in b and z <= 5 or 'LowerLeg' in b and z <= 2 or 'Foot' in b) and (x * 3 + y + z) % 3 == 0  # noqa: E731
    paint(m, muddy, BROWN)
    shoulders(m, coat, (44, 40, 44), 7, sides=False)
    scarf(m, PLUM, PLUM_DARK)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 22 and y <= 1, plum)
    m.put('Head', -2, 2, -4, -4, 21, 22, plum)
    long_hair(m, GREY_HAIR)
    m.put('Chest', -3, 3, -3, -3, 20, 20, PLUM_DARK)
    droop = lambda x, y, z: BLACK_LIGHT if (x + y * 2) % 5 == 0 else BLACK  # noqa: E731
    disk(m, 26, 5.6, droop, 3.0)
    disk(m, 25, 6.8, droop, 5.6, only=lambda x, y: abs(x) > 4 or y > 3)
    disk(m, 27, 4.4, PLUM_LIGHT)
    for i, (r, x0, y0) in enumerate(((3.9, 0, 0), (3.6, 0, 0.4), (2.8, -0.6, 1.0))):
        disk(m, 28 + i, r, droop, x0=x0, y0=y0)
    m.put('Chest', 5, 5, 5, 5, 9, 23, lambda x, y, z: BROWN if z % 4 == 0 else BROWN_LIGHT)  # his spade
    m.put('Chest', 4, 6, 5, 5, 8, 8, BROWN)
    m.put('Chest', 3, 7, 5, 5, 23, 29, lambda x, y, z: STEEL_DARK if z == 23 or x == 5 and z < 27 else BROWN if (x * 3 + z) % 5 == 0 and z > 25 else STEEL)
    rounded(m, (3, 7), (5,), (29,))
    m.put('Chest', 4, 4, 4, 4, 17, 18, LEATHER), m.put('Chest', 5, 5, 4, 4, 17, 18, LEATHER)
    strap(m, 1, LEATHER, wide=1)
    m.put('Hips', -7, -5, -3, -1, 7, 10, lambda x, y, z: BLACK_LIGHT if z in (7, 10) or (abs(x) != 6 and y != -2) else SICKLY)
    m.put('Hips', -6, -6, -2, -2, 11, 12, BLACK_LIGHT)
    m.put('Hips', -5, -5, -2, -2, 12, 12, BLACK_LIGHT)
    return lost(m)


def mud_prophet():
    caked = lambda x, y, z: BROWN_LIGHT if (x * 3 + y * 2 + z * 5) % 7 in (0, 1) else SKIN_DARK if (x + z) % 4 == 0 else SKIN  # noqa: E731
    m = person(SKIN, SKIN, BROWN_HAIR)
    bare(m, chest=True)
    paint(m, lambda b, x, y, z: b not in ('Head', 'Neck') and not (b in ('Spine', 'Chest') and y == -2), caked)
    barefoot(m, 0)
    paint(m, lambda b, x, y, z: 'Foot' in b or 'LowerLeg' in b and z <= 3, lambda x, y, z: BROWN if (x + y + z) % 3 else BROWN_LIGHT)
    paint(m, lambda b, x, y, z: b == 'Hips', plum)
    skirt(m, plum, low=5)
    ragged(m, 5), ragged(m, 6, ('Hem',), more=2)
    rope(m)
    mark(m, EYE_MARK, 0, 14, inner=BLACK)
    for s in (1, -1):
        for x in (6, 8, 11):
            paint(m, lambda b, a, y, z, x=x, s=s: 'Arm' in b and a == x * s, SICKLY_DARK if x != 8 else BONE)
    bracers(m, SACK_DARK, LINEN_DARK, 13)
    matted = lambda x, y, z: BROWN_HAIR[(x * 2 + z) % 3 == 0]  # noqa: E731
    long_hair(m, BROWN_HAIR)
    crop(m, BROWN_HAIR)
    for x, low in ((-4, 16), (-2, 14), (0, 15), (2, 13), (4, 17)):
        for z in range(low, 24):
            m.put('Hat', x, x, 4, 4, z, z, matted) if z >= 21 else m.put(trunk(z), x, x, 3, 3, z, z, matted)
        m.recolor(x, 3, low, BONE)
    for s in (1, -1):
        m.put('Hat', 4 * s, 4 * s, -2, -2, 19, 26, matted), m.put('Hat', 4 * s, 4 * s, 1, 1, 18, 26, matted)
        m.put('Hat', 4 * s, 4 * s, -2, -2, 19, 19, BONE)
    beard(m, BROWN_HAIR, low=18)
    m.put('Head', -1, 1, -5, -5, 17, 21, lambda x, y, z: BROWN_HAIR[(x + z) % 2])
    m.put('Head', 0, 0, -5, -5, 16, 16, BONE)
    for x in (-2, -1, 0, 1, 2):  # a hand's worth of paint across his eyes
        if m.colors[(x, -3, 24)] == SKIN:
            m.recolor(x, -3, 24, BONE)
    for x in range(-4, 5):
        over(m, x, -3, 19 - (abs(x) < 4) - (abs(x) < 2), BONE if x % 2 else BONE_DARK)
    shell(m, 26, 26, BROWN_DARK)  # a crown of driftwood
    for x, y, top, lean in ((-3, -4, 29, -1), (0, -4, 28, 0), (3, -4, 30, 1), (4, 0, 31, 1), (-4, 0, 30, -1), (-2, 4, 30, 0), (2, 4, 29, 1)):
        for z in range(27, top + 1):
            on(m, x + (lean if z > 28 else 0), y, z, BONE_DARK if z == top else BROWN if z % 2 else BROWN_LIGHT)
    return lost(m)


def widow():
    black = folds(BLACK, (44, 40, 44))
    m = person(black, black, GREY_HAIR, boots=(BLACK, BLACK_LIGHT), tall=2)
    skirt(m, black, lambda x, y, z: PLUM_DARK if z == 3 else black(x, y, z), low=3, flare=1)
    belt(m, PLUM_DARK, None)
    for x in (-1, 0, 1):
        m.recolor(x, -2, 17, BLACK_LIGHT)
    cape(m, plum, PLUM_LIGHT, low=16)
    for (x, y, z) in [p for p, b in m.bones.items() if b == 'Chest' and p[2] == 16 and abs(p[1]) == 3 and p[0] % 2]:
        m.cut(x, y, z)
        m.put('Spine', x, x, y, y, 15, 15, PLUM_LIGHT) if x % 4 == 1 else None
    m.put('Chest', 0, 0, -4, -4, 17, 18, SICKLY), m.put('Chest', 0, 0, -4, -4, 19, 19, BRASS)
    cuffs(m, BLACK_LIGHT, 13)
    collar(m, BLACK)
    long_hair(m, GREY_HAIR)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 22 and abs(x) <= 1 and y == -3, (128, 74, 86))
    veil = lambda x, y, z: BLACK_LIGHT if (x + y + z * 2) % 5 == 0 else BLACK  # noqa: E731
    shell(m, 21, 27, veil, y0=-2, open_=False)
    for (x, y, z) in [p for p, b in m.bones.items() if b == 'Hat' and p[1] == -2 and abs(p[0]) < 4 and p[2] < 28]:
        m.bones[(x, y, z)] = 'Head'
    m.put('Hat', -4, 4, -4, 4, 28, 28, veil)
    rounded(m, (-4, 4), (-4, 4), (28,))
    disk(m, 29, 3.4, veil)
    for x in range(-3, 4):  # a scrap of lace over her eyes
        for z in (25, 26, 27):
            if z > 25 or x % 2 == 0:
                m.put('Hat', x, x, -4, -4, z, z, PLUM_DARK if z == 27 else BLACK_LIGHT if (x + z) % 2 else BLACK)
    for z in range(13, 21):  # and the rest of it down her back
        m.put(trunk(z), -4, 4, 4, 4, z, z, lambda x, y, c: PLUM_DARK if c == 13 or abs(x) == 4 else veil(x, y, c))
    for z in (14, 13):
        for x in range(-4, 5):
            if (x + z) % 3 == 0:
                m.cut(x, 4, z)
    m.put('Hat', -4, 4, 4, 4, 21, 22, veil)
    for s in (1, -1):  # she has been crying for years
        m.recolor(s, -3, 22, HOLLOW)
        m.put('Hat', 4 * s, 4 * s, -3, -3, 21, 26, PLUM_DARK)
    m.put('Hat', 3, 4, -5, -4, 28, 29, lambda x, y, z: PLUM_LIGHT if (x + z) % 2 else PLUM)
    return lost(m)


CULTISTS = [('Penitent', penitent), ('Candle Keeper', candle_keeper), ('Idol Bearer', idol_bearer), ('False Face', false_face),
            ('Sightless', sightless), ('One-Eye', one_eye), ('Fallen Monk', fallen_monk), ('Doomsayer', doomsayer),
            ('Drowned', drowned), ('Fisherman', fisherman), ('Octopus Hat', octopus_hat), ('Fish Head', fish_head),
            ('Castaway', castaway), ('Tide Caller', tide_caller), ('Beggar', beggar), ('Inmate', inmate),
            ('Scholar', scholar), ('Gravedigger', gravedigger), ('Mud Prophet', mud_prophet), ('Widow', widow)]


if __name__ == '__main__':
    human.write_all(CULTISTS, 'Cultist', __doc__)
