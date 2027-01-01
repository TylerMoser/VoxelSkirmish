"""Twenty-four Infantry to choose from, the Freemen's basic soldier: "townsfolk, tenants and second sons who decided one morning
that nobody owned them". People who came as they were, those who found a uniform, and those who made do. All are the person of
../Human, and all wear some of the same blue, so that whichever is chosen the faction's other three can follow him.

    python make_infantry.py <folder> [numbers]

Writes into the folder, for each, Infantry<n>.vox, Infantry<n>.json (which bone every voxel is drawn for) and Infantry<n>.lay (his
layout for vcom/Scripts/Characters/VoxelRig.gd, made from the HUMAN parts there).
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Human'))

from human import *  # noqa: E402,F403
import human  # noqa: E402

rounded = human.dwarf._round_corners

SLATE, SLATE_DARK, SLATE_LIGHT = (104, 122, 146), (82, 98, 120), (128, 146, 168)
STRAW, STRAW_DARK = (222, 188, 108), (192, 154, 78)
FUR, FUR_DARK, FUR_LIGHT = (134, 112, 90), (104, 84, 66), (166, 144, 118)
WHITE = (232, 228, 216)


# --- Hats. A skull is 7 by 7 and z 21 to 27 ---

def shell(m, z0, z1, color, x=4, y0=-4, y1=4, bone='Hat', open_=False):
    """A snug one: a box round the head, its corners off. [open_] leaves the face."""
    for z in range(z0, z1 + 1):
        for a in range(-x, x + 1):
            for b in range(y0, y1 + 1):
                if abs(a) == x and b in (y0, y1) or open_ and b == y0 and abs(a) <= 2:
                    continue
                if abs(a) == x or b in (y0, y1) or z >= 28:
                    on(m, a, b, z, color, bone)


def dome(m, color, rs, z=27, light=None):
    for i, r in enumerate(rs):
        disk(m, z + i, r, light if light and i == len(rs) - 1 else color)


def kettle(m):
    disk(m, 26, 6.3, lambda x, y, z: STEEL_DARK if math.hypot(x, y) > 5.4 else STEEL, 3.0)
    dome(m, lambda x, y, z: STEEL_DARK if z == 27 and (x + y) % 3 == 0 else STEEL, (4.5, 4.2, 3.2), light=STEEL_LIGHT)


def flat_cap(m, main, dark):
    shell(m, 26, 26, dark)
    disk(m, 27, 5.2, lambda x, y, z: dark if (x + y) % 4 == 0 else main, y0=-0.4)
    disk(m, 28, 4.6, lambda x, y, z: dark if (x + y) % 4 == 0 else main)
    m.put('Hat', -2, 2, -6, -5, 26, 26, dark)


def tricorne(m, felt, trim):
    inside = lambda x, y: y <= 4 and abs(x) <= 7.4 * (y + 7.6) / 11.6  # noqa: E731
    for x in range(-8, 9):
        for y in range(-8, 5):
            if inside(x, y):
                edge = not all(inside(x + a, y + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                on(m, x, y, 26, felt)
                if edge:
                    on(m, x, y, 27, felt)
                    on(m, x, y, 28, trim)
    dome(m, felt, (3.9, 3.7, 2.8))


def morion(m):
    disk(m, 26, 4.8, STEEL_DARK, 3.0, deep=1.5, only=lambda x, y: abs(y) <= 5)
    disk(m, 27, 4.8, STEEL_LIGHT, 3.0, deep=1.5, only=lambda x, y: abs(y) >= 5)
    dome(m, STEEL, (4.4, 4.1, 3.2))
    m.put('Hat', 0, 0, -4, 4, 29, 30, STEEL_LIGHT)
    m.put('Hat', 0, 0, -2, 2, 31, 31, STEEL_LIGHT)


def wide_hat(m, felt, dark, band, r=6.3, crown=(3.9, 3.8, 3.4), up=lambda x, y: False, weave=None):
    """A brim all round, turned [up] where that says."""
    paint_ = weave or (lambda x, y, z: dark if math.hypot(x, y) > r - 0.9 else felt)
    disk(m, 26, r, paint_, 3.0, only=lambda x, y: not up(x, y))
    for x in range(-9, 10):
        for y in range(-9, 10):
            if 3.0 < math.hypot(x, y) <= r and up(x, y):
                on(m, max(-5, min(5, x)), y, 27, felt)
                if abs(x) > 5:
                    on(m, max(-5, min(5, x)), y, 28, dark)
    dome(m, weave or felt, crown)
    disk(m, 27, crown[0] + 0.5, band, crown[0] - 1.0)


def feather(m, points, color, dark):
    for i, at in enumerate(points):
        on(m, *at, dark if i % 3 == 2 else color)


def hood(m, color, dark, tail=5):
    """Drawn round the face, to a point behind."""
    shell(m, 21, 27, color, y0=-3, open_=True)
    m.put('Hat', -3, 3, -4, -4, 26, 27, dark)
    for s in (3, -3):
        m.put('Hat', s, s, -4, -4, 21, 25, dark)
    m.put('Hat', -3, 3, -3, 3, 28, 28, color)
    rounded(m, (-3, 3), (-3, 3), (28,))
    m.put('Hat', -1, 1, 1, 4, 29, 29, color)
    for i in range(tail):
        m.put('Hat', -1, 1, 5, 5, 28 - i, 28 - i, dark if i % 2 else color)


# --- The twenty-four ---

def militiaman(m=None):
    padded = quilt(BLUE, BLUE_DARK, BLUE_LIGHT)
    m = person(padded, folds(BROWN, BROWN_DARK))
    collar(m, LINEN)
    skirt(m, padded, low=7)
    belt(m, LEATHER_DARK)
    pouch(m, 3)
    moustache(m, BROWN_HAIR)
    kettle(m)
    return m


def townsman():
    m = person(folds(LINEN, LINEN_DARK), folds(BROWN, BROWN_DARK), RED_HAIR, forearm=SKIN, tall=2)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and not (abs(x) <= 1 and y < 0 and z >= 17), folds(BLUE, BLUE_DARK))
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and x == 0 and y == -2 and z in (13, 15), BRASS_LIGHT)
    cuffs(m, SKIN)
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) == 10, LINEN_LIGHT)
    scarf(m, OCHRE, OCHRE_DARK, tail=False)
    flat_cap(m, GREY, GREY_DARK)
    beard(m, RED_HAIR)
    return m


def minuteman():
    coat = folds(BLUE, BLUE_DARK, 4)
    m = person(coat, folds(LINEN, LINEN_DARK, 4), hair=FAIR_HAIR, boots=(BLACK, BLACK_LIGHT))
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 1, lambda x, y, z: LINEN_LIGHT if x else LINEN_DARK)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) == 2, OCHRE)
    skirt(m, coat, low=4, open_=2)
    collar(m, LINEN_LIGHT)
    strap(m, 1, WHITE)
    strap(m, -1, WHITE)
    over(m, 0, -3, 16, BRASS)
    cuffs(m, OCHRE)
    tricorne(m, BLACK, OCHRE_LIGHT)
    m.put('Hat', -1, 1, 4, 5, 19, 24, lambda x, y, z: BLACK if z == 23 else FAIR_HAIR[z % 2])
    for z in (19, 20):
        m.cut(1, 4, z), m.cut(-1, 4, z), m.cut(1, 5, z), m.cut(-1, 5, z)
    return m


def pikeman():
    m = person(folds(BUFF, BUFF_DARK, 4), folds(GREY, GREY_DARK), boots=(LEATHER, LEATHER_LIGHT), hand=LEATHER_DARK,
               sleeve=lambda x, y, z: BLUE if x % 2 else LINEN)
    skirt(m, folds(BUFF, BUFF_DARK, 4), low=7)
    paint(m, lambda b, x, y, z: b == 'Chest' and y < 0 and z >= 18, STEEL)
    collar(m, STEEL_LIGHT)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and x == 0 and y == -2 and z in (13, 15, 17), BRASS)
    belt(m, folds(BLUE, BLUE_DARK, 2), None, wide=2)
    m.put('Hips', 5, 6, -3, -2, 9, 12, lambda x, y, z: BLUE_LIGHT if z == 12 else BLUE_DARK if z % 2 else BLUE)
    morion(m)
    beard(m, BROWN_HAIR)
    return m


def bandoleer():
    m = person(folds(BROWN, BROWN_DARK), folds(BLUE, BLUE_DARK), hair=BLACK_HAIR, boots=(LEATHER_DARK, LEATHER))
    long_hair(m, BLACK_HAIR)
    skirt(m, folds(BROWN, BROWN_DARK), low=8)
    belt(m, LEATHER_DARK)
    strap(m, 1, LEATHER)
    for z, x in ((18, 2), (16, 0), (14, -2)):  # a charge in each wooden bottle
        m.put(trunk(z), x, x, -4, -4, z - 1, z, lambda a, b, c, z=z: BRASS_LIGHT if c == z else BUFF)
    collar(m, WHITE)
    m.put('Chest', -4, 4, -3, -3, 19, 19, WHITE)
    m.put('Chest', -4, 4, 3, 3, 19, 19, WHITE)
    cuffs(m, WHITE, 13)
    wide_hat(m, BLACK_LIGHT, BLACK, BLUE_LIGHT, up=lambda x, y: x <= -4)
    feather(m, [(-5, -1, 29), (-5, 0, 30), (-5, 1, 30), (-5, 2, 31), (-5, 3, 31), (-5, 4, 30), (-5, 5, 29), (-5, 6, 28)], WHITE, BLUE_LIGHT)
    moustache(m, BLACK_HAIR)
    return m


def landsknecht():
    slashed = lambda x, y, z: OCHRE if (x + z // 2) % 3 == 0 else BLUE  # noqa: E731
    m = person(slashed, lambda x, y, z: (OCHRE if x > 0 else BLUE) if z % 3 else (OCHRE_DARK if x > 0 else BLUE_DARK),
               hair=RED_HAIR, sleeve=slashed, forearm=lambda x, y, z: BLUE if (y + z) % 2 else OCHRE, boots=(LEATHER_DARK, LEATHER), tall=1)
    for s in (1, -1):  # great puffed sleeves
        S = dwarf._side(s)
        m.put(S + 'UpperArm', 6 * s, 9 * s, -2, 2, 16, 20, lambda x, y, z: WHITE if (y + z) % 3 == 0 else OCHRE if abs(x) % 2 else BLUE)
        rounded(m, (6 * s, 9 * s), (-2, 2), (16, 20))
    collar(m, WHITE)
    belt(m, LEATHER_DARK)
    skirt(m, slashed, low=9)
    disk(m, 26, 5.0, BLUE_DARK, 3.0)
    disk(m, 27, 6.0, BLUE, x0=0.8)
    disk(m, 28, 4.4, BLUE_LIGHT, x0=0.8)
    feather(m, [(-4, -2, 28), (-5, -1, 29), (-5, 0, 30), (-4, 1, 30), (-4, 2, 31), (-3, 3, 31), (-3, 4, 31), (-2, 5, 30), (-2, 6, 29), (-2, 7, 28)], WHITE, LINEN)
    feather(m, [(-3, -2, 28), (-4, -1, 29), (-4, 0, 30), (-3, 1, 30), (-3, 2, 31), (-2, 3, 31), (-2, 4, 31), (-1, 5, 30), (-1, 6, 29), (-1, 7, 28)], OCHRE_LIGHT, OCHRE)
    moustache(m, RED_HAIR)
    return m


def trencher():
    coat = folds(SLATE, SLATE_DARK, 4)
    m = person(coat, coat, hand=SKIN, tall=1)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and z >= 2, lambda x, y, z: SLATE_LIGHT if z % 2 else SLATE_DARK)  # wound puttees
    skirt(m, coat, low=5)
    belt(m, LEATHER)
    for s in (1, -1):
        for z in range(13, 21):
            over(m, 3 * s, -3, z, LEATHER) if z < 20 else None
            over(m, 3 * s, 3, z, LEATHER) if z < 20 else None
        m.put('Chest', 3 * s, 3 * s, -2, 2, 20, 20, LEATHER)
    pouch(m, 2)
    pouch(m, -3)
    m.put('Chest', -1, 1, -4, -3, 16, 18, lambda x, y, z: DRAB_LIGHT if z == 18 else DRAB)  # a gas mask, in its bag
    paint(m, lambda b, x, y, z: b == 'LeftUpperArm' and abs(x) in (7, 8), BLUE)
    collar(m, SLATE_LIGHT)
    disk(m, 26, 5.4, SLATE_DARK, 3.0)
    dome(m, SLATE, (4.5, 4.1, 3.0))
    m.put('Hat', 0, 0, -2, 3, 30, 30, SLATE_LIGHT)
    m.put('Hat', -1, 1, -5, -5, 27, 28, BRASS)
    stubble(m)
    pack(m, DRAB, LEATHER, low=15, high=18, deep=2)
    roll(m, SLATE_LIGHT, LEATHER, 3, 19)
    return m


def farmhand():
    m = person(folds(LINEN, LINEN_DARK), folds(BLUE, BLUE_DARK), hair=FAIR_HAIR, forearm=SKIN, belt=BLUE_DARK, tall=3)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and z <= 17 and y < 0 and abs(x) <= 3, BLUE)
    paint(m, lambda b, x, y, z: b == 'Spine' and z <= 14, folds(BLUE, BLUE_DARK))
    for s in (1, -1):
        paint(m, lambda b, x, y, z, s=s: b == 'Chest' and x == 2 * s and (z >= 18 or y > 0), BLUE_DARK)
        m.recolor(2 * s, -2, 17, BRASS_LIGHT)
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) == 10, LINEN_LIGHT)
    paint(m, lambda b, x, y, z: b == 'LeftUpperLeg' and y == -1 and x in (2, 3) and z in (5, 6), OCHRE_DARK)  # patches
    paint(m, lambda b, x, y, z: b == 'RightLowerLeg' and y == -1 and x in (-3, -2) and z == 4, BROWN_LIGHT)
    m.put('Spine', -1, 1, -3, -3, 14, 15, BLUE_LIGHT)
    wide_hat(m, STRAW, STRAW_DARK, BLUE, r=6.8, weave=lambda x, y, z: STRAW_DARK if (x + y + z) % 3 == 0 else STRAW)
    return m


def man_at_arms():
    halves = lambda x, y, z: (BLUE_DARK if (x + y) % 3 == 0 else BLUE) if x > 0 else (LINEN_DARK if (x + y) % 3 == 0 else LINEN)  # noqa: E731
    m = person(halves, folds(BROWN, BROWN_DARK), sleeve=mail, hand=LEATHER, boots=(LEATHER_DARK, LEATHER))
    skirt(m, halves, low=5)
    belt(m, LEATHER_DARK)
    for x, z in ((-1, 19), (0, 19), (-2, 18), (-2, 17), (-2, 16), (-1, 15), (0, 15), (1, 15), (2, 16), (2, 18)):  # a broken link
        m.recolor(x, -2, z, LINEN_LIGHT if x > 0 else BLUE_DARK)
    paint(m, lambda b, x, y, z: b == 'Head' and not (y == -3 and abs(x) <= 2 or z == 23 and y == -4), mail)
    collar(m, mail)
    shoulders(m, mail, long=7, sides=False)
    shell(m, 25, 27, STEEL, open_=True)
    m.put('Hat', -3, 3, -4, -4, 26, 26, STEEL_DARK)
    dome(m, STEEL, (4.2, 3.2, 1.6), z=28, light=STEEL_LIGHT)
    m.put('Hat', 0, 0, -5, -5, 23, 26, STEEL_LIGHT)
    return m


def unshackled():
    ragged = lambda x, y, z: SKIN if abs(x) >= 7 + (y + z) % 2 else LINEN_DARK if (x + y) % 3 == 0 else LINEN  # noqa: E731
    m = person(folds(LINEN, LINEN_DARK), lambda x, y, z: SKIN if z <= 2 + (x + y) % 2 else BROWN_DARK if (x + y) % 3 == 0 else BROWN,
               hair=BLACK_HAIR, sleeve=ragged, forearm=SKIN, boots=(SKIN, SKIN), tall=0)
    paint(m, lambda b, x, y, z: 'Foot' in b, lambda x, y, z: SKIN_DARK if z == 0 else SKIN)
    paint(m, lambda b, x, y, z: b == 'Chest' and y == -2 and abs(x) <= 19 - z + 1 and z >= 18 or b == 'Chest' and y == -2 and x == 0 and z == 17, SKIN)
    paint(m, lambda b, x, y, z: b == 'Hips' and z == 12, BLUE)
    belt(m, folds(BLUE, BLUE_DARK, 2), None, wide=2)
    m.put('Hips', -4, -3, -4, -4, 8, 12, lambda x, y, z: BLUE_DARK if (x + z) % 2 else BLUE)
    for s in (1, -1):
        S = dwarf._side(s)
        m.put(S + 'LowerArm', 12 * s, 13 * s, -2, 2, 16, 20, lambda x, y, z: STEEL_DARK if abs(y) == 2 or z in (16, 20) else SKIN)
        rounded(m, (12 * s, 13 * s), (-2, 2), (16, 20))
        for i in range(4):  # what is left of the chain
            m.put(S + 'LowerArm', (13 + i) * s, (13 + i) * s, -3 if i % 2 else -2, -2, 16, 16, STEEL_LIGHT if i % 2 else STEEL_DARK)
    m.put('LeftLowerLeg', 1, 5, -2, 2, 2, 3, lambda x, y, z: STEEL_DARK)
    m.put('LeftLowerLeg', 1, 4, -1, 1, 2, 3, SKIN)
    collar(m, STEEL_DARK)
    m.put('Chest', 0, 0, -4, -4, 19, 20, STEEL_LIGHT)
    long_hair(m, BLACK_HAIR)
    crop(m, BLACK_HAIR)
    shell(m, 25, 25, BLUE)
    beard(m, BLACK_HAIR)
    return m


def poacher():
    m = person(folds(LEATHER, LEATHER_DARK), folds(DRAB, DRAB_DARK), sleeve=folds(LINEN, LINEN_DARK),
               forearm=lambda x, y, z: LEATHER_LIGHT if abs(x) % 2 else LEATHER_DARK, boots=(LEATHER_DARK, LEATHER))
    skirt(m, folds(LEATHER, LEATHER_DARK), low=8)
    belt(m, LEATHER_DARK)
    cape(m, folds(BLUE, BLUE_DARK), BLUE_DARK)
    for x in (-4, -2, 0, 2, 4):  # its edge cut in points
        for y in (-3, 3):
            m.put('Spine', x, x, y, y, 15, 15, BLUE_DARK)
    hood(m, folds(BLUE, BLUE_DARK, 4), BLUE_DARK)
    m.put('Hips', 5, 6, -2, -1, 6, 11, lambda x, y, z: WHITE if z == 6 else FUR if z % 2 else FUR_LIGHT)  # supper
    m.put('Hips', -6, -6, -1, 0, 7, 11, lambda x, y, z: BRASS if z == 11 else LEATHER_DARK)
    stubble(m)
    return m


def liberty_cap():
    m = person(folds(BROWN, BROWN_DARK), lambda x, y, z: BLUE if (x + (y if abs(x) in (1, 4) else 0)) % 2 else WHITE,
               hair=BROWN_HAIR, boots=(BUFF_DARK, BUFF), tall=1)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 1, lambda x, y, z: LINEN_LIGHT if z % 3 else LINEN_DARK)
    for s in (1, -1):
        paint(m, lambda b, x, y, z, s=s: b in ('Spine', 'Chest') and y == -2 and x == 2 * s and z % 2 == 0, BRASS_LIGHT)
    belt(m, folds(OCHRE, OCHRE_DARK, 2), None, wide=2)
    m.put('Hips', 5, 6, -2, -1, 8, 12, lambda x, y, z: OCHRE_LIGHT if z == 12 else OCHRE_DARK if z % 2 else OCHRE)
    scarf(m, LINEN_LIGHT, LINEN, tail=False)
    long_hair(m, BROWN_HAIR)
    shell(m, 25, 27, lambda x, y, z: BLUE_DARK if z == 25 else BLUE)
    for i, (r, y0) in enumerate(((3.7, 0.3), (3.2, 0.2), (2.5, -0.6), (2.0, -1.8))):  # up to a soft point, fallen forward
        disk(m, 28 + i, r, BLUE_LIGHT if i > 1 else BLUE, y0=y0)
    m.put('Hat', -1, 1, -5, -4, 30, 31, BLUE_LIGHT)
    m.put('Hat', -1, 1, -6, -5, 29, 30, BLUE_LIGHT)
    m.put('Hat', 5, 5, -2, 0, 25, 27, lambda x, y, z: WHITE if y == -1 and z == 26 else OCHRE)
    return m


def dockhand():
    knit = lambda x, y, z: BLUE_DARK if z % 2 else BLUE  # noqa: E731
    m = person(knit, folds(LINEN_DARK, DRAB), hair=GREY_HAIR, sleeve=lambda x, y, z: BLUE_DARK if x % 2 else BLUE, boots=(BLACK, BLACK_LIGHT))
    cuffs(m, BLUE_LIGHT, 13)
    paint(m, lambda b, x, y, z: b == 'Hips' and z == 12, BLUE_LIGHT)
    collar(m, BLUE_LIGHT)
    twist = lambda x, y, z: BUFF_DARK if (x + z) % 2 else BUFF_LIGHT  # noqa: E731
    strap(m, 1, twist, wide=3, low=12)
    m.put('Hips', -6, -5, -2, 1, 10, 13, twist)
    m.put('Hips', -6, -6, -1, 0, 11, 12, BUFF_DARK)
    shell(m, 25, 26, lambda x, y, z: OCHRE_DARK if (x + y) % 2 else OCHRE, y0=-4)
    shell(m, 27, 28, OCHRE)
    disk(m, 29, 3.4, OCHRE_LIGHT)
    beard(m, GREY_HAIR, low=20)
    return m


def frontiersman():
    hide = folds(BUFF, BUFF_DARK, 4)
    m = person(hide, folds(BLUE, BLUE_DARK), hair=BROWN_HAIR, boots=(LEATHER, LEATHER_LIGHT), tall=3)
    skirt(m, hide, low=5, lower=lambda x, y, z: BUFF_DARK if (x + y) % 2 else BUFF_LIGHT, flare=0)
    for (x, y, z) in [p for p in m.bones if 'Hem' in m.bones[p] and p[2] == 5 and (p[0] + p[1]) % 2]:
        m.cut(x, y, z)
    for s in (1, -1):  # fringes under the arms, and across the chest
        for x in range(5, 14):
            if x % 2:
                m.put(dwarf._side(s) + ('UpperArm' if x <= 9 else 'LowerArm'), x * s, x * s, 0, 0, 16, 16, BUFF_LIGHT)
    for y in (-3, 3):
        m.put('Chest', -4, 4, y, y, 17, 19, lambda x, y, z: BUFF_LIGHT if x % 2 else BUFF_DARK)
        for x in (-3, -1, 1, 3):
            m.cut(x, y, 17)
    belt(m, folds(BLUE, BLUE_DARK, 2), None)
    m.put('Hips', -6, -5, -3, -1, 10, 11, lambda x, y, z: LEATHER_DARK if y == -3 else LINEN_LIGHT)  # a powder horn
    m.put('Hips', -6, -5, 0, 1, 11, 12, LINEN)
    fur = lambda x, y, z: (FUR, FUR_DARK, FUR_LIGHT, FUR)[(x * 3 + y * 2 + z) % 4]  # noqa: E731
    shell(m, 25, 28, fur)
    disk(m, 29, 3.7, fur)
    m.put('Hat', -1, 1, 5, 6, 18, 26, lambda x, y, z: BLACK_LIGHT if z // 2 % 2 else FUR_LIGHT)
    beard(m, BROWN_HAIR)
    return m


def drover():
    oilskin = folds(BROWN_DARK, (66, 52, 40), 4)
    m = person(oilskin, folds(GREY_DARK, BLACK_LIGHT), hair=BLACK_HAIR, hand=LEATHER, boots=(LEATHER_DARK, LEATHER))
    skirt(m, oilskin, low=3, open_=1)
    belt(m, LEATHER)
    cape(m, folds(BROWN, BROWN_DARK, 4), BROWN_DARK, low=15)
    scarf(m, BLUE, BLUE_DARK)
    m.put('Head', -3, 3, -4, -4, 21, 22, lambda x, y, z: BLUE_LIGHT if (x + z) % 3 == 0 else BLUE)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 22, lambda x, y, z: BLUE_DARK if (x + y) % 3 == 0 else BLUE)
    wide_hat(m, LEATHER, LEATHER_DARK, BLACK, r=6.6, crown=(3.9, 3.8, 3.6, 3.0), up=lambda x, y: abs(x) >= 5)
    for y in range(-2, 3):
        m.recolor(0, y, 30, LEATHER_DARK)
    return m


def homesteader():
    stripes = lambda x, y, z: {13: WHITE, 14: OCHRE, 17: WHITE, 18: OCHRE}.get(z, BLUE_DARK if (x + y) % 4 == 0 else BLUE)  # noqa: E731
    m = person(folds(LINEN, LINEN_DARK), folds(BROWN, BROWN_DARK), hair=BLACK_HAIR, boots=(LEATHER_DARK, LEATHER), belt=LEATHER)
    for y in (-3, 3):
        for z in range(10, 20):
            wide = 5 if z >= 13 else 5 - (13 - z) * 1
            m.put(trunk(z), -wide, wide, y, y, z, z, lambda x, y, z: WHITE if z == 10 or abs(x) == wide and z < 13 else stripes(x, y, z))
    m.put('Chest', -4, 4, -2, 2, 20, 20, BLUE)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        across = lambda x, y, z: WHITE if abs(x) in (7, 11) else OCHRE if abs(x) == 8 else BLUE  # noqa: E731
        m.put(P, 4 * s, 11 * s, -2, 2, 20, 20, across)
        for y in (-2, 2):
            m.put(P, 5 * s, 11 * s, y, y, 17, 19, across)
    collar(m, BLUE_LIGHT)
    wide_hat(m, BUFF, BUFF_DARK, OCHRE, r=6.5, crown=(3.9, 3.8))
    moustache(m, BLACK_HAIR)
    stubble(m)
    return m


def regular():
    coat = folds(BLUE, BLUE_DARK, 5)
    m = person(coat, folds(SLATE, SLATE_DARK, 4), hair=BROWN_HAIR, boots=(BLACK, BLACK_LIGHT), tall=2)
    paint(m, lambda b, x, y, z: 'Leg' in b and abs(x) == 4 and y == 0 and z > 2, OCHRE)
    skirt(m, coat, low=7)
    belt(m, BLACK)
    for z in (14, 16, 18):
        m.recolor(0, -2, z, BRASS_LIGHT)
    collar(m, OCHRE)
    strap(m, 1, lambda x, y, z: LEATHER_DARK if z == 16 else GREY_LIGHT if (x + z) % 3 else GREY, wide=3, low=12)
    for (x, y, z) in [p for p in list(m.colors) if p[1] in (-3, 3) and p[2] >= 13 and m.colors[p] in (GREY, GREY_LIGHT)]:
        if y > 0:
            m.put(trunk(z), x, x, 4, 4, z, z, m.colors[(x, y, z)])
    disk_ = lambda x, y, z: SLATE_DARK if (y, z) in ((0, 10), (0, 9)) else DRAB  # noqa: E731
    m.put('Hips', -6, -6, -1, 1, 8, 10, disk_)
    pouch(m, 2, BLACK, BLACK_LIGHT)
    shell(m, 26, 28, lambda x, y, z: BLACK if z == 26 else BLUE)
    disk(m, 29, 3.8, BLUE_LIGHT, y0=-0.9)
    m.put('Hat', -3, 3, -5, -5, 26, 26, BLACK)
    m.put('Hat', -2, 2, -6, -6, 25, 25, BLACK)
    m.put('Hat', -1, 1, -5, -5, 27, 28, BRASS)
    moustache(m, BROWN_HAIR)
    return m


def brigandine():
    plates = lambda x, y, z: BRASS_LIGHT if z % 2 == 0 and (x + y + z // 2) % 2 == 0 else BLUE_DARK if z % 2 else BLUE  # noqa: E731
    m = person(plates, folds(LEATHER, LEATHER_DARK), sleeve=mail, hand=LEATHER_DARK, boots=(LEATHER_DARK, LEATHER))
    skirt(m, plates, low=8)
    belt(m, LEATHER_DARK)
    collar(m, mail)
    shoulders(m, STEEL, STEEL_DARK, long=7)
    for s in (1, -1):
        m.put(dwarf._side(s) + 'UpperLeg', s, 4 * s, -2, -2, 5, 6, lambda x, y, z: STEEL_LIGHT if z == 6 else STEEL)
        m.put(dwarf._side(s) + 'LowerLeg', 2 * s, 3 * s, -2, -2, 2, 4, STEEL)
    shell(m, 24, 27, lambda x, y, z: STEEL_DARK if z == 24 else STEEL, open_=True)
    m.put('Hat', -3, 3, -4, -4, 25, 27, lambda x, y, z: BLACK if z == 25 and abs(x) <= 2 else STEEL)
    m.put('Hat', -3, 3, 5, 5, 23, 25, STEEL)
    m.put('Hat', -2, 2, 6, 6, 23, 24, STEEL_DARK)
    dome(m, STEEL, (4.2, 3.0), z=28, light=STEEL_LIGHT)
    m.put('Hat', 0, 0, -4, 4, 28, 28, STEEL_LIGHT)
    for x in range(-2, 3):  # its sight lifted off his eyes
        m.cut(x, -4, 25) if abs(x) <= 2 else None
    stubble(m)
    return m


def grenadier():
    m = person(folds(BLUE, BLUE_DARK, 5), folds(WHITE, LINEN, 4), hair=BLACK_HAIR, hand=WHITE, boots=(BLACK, BLACK_LIGHT))
    for s in (1, -1):
        m.put('Back' + dwarf._side(s) + 'Flap', s, 3 * s, 3, 3, 7, 11, lambda x, y, z: OCHRE if abs(x) == 1 or z == 7 else BLUE)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 1, lambda x, y, z: BRASS_LIGHT if x and z % 2 else OCHRE)
    strap(m, 1, WHITE)
    strap(m, -1, WHITE)
    over(m, 0, -3, 16, BRASS)
    paint(m, lambda b, x, y, z: b == 'Hips' and z == 12, WHITE)
    collar(m, OCHRE)
    cuffs(m, OCHRE)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 7 * s, -2, 2, 20, 20, OCHRE_LIGHT)
        m.put(P, 8 * s, 8 * s, -2, 2, 19, 20, lambda x, y, z: OCHRE if (y + z) % 2 else OCHRE_LIGHT)
        for y in (-2, 2):
            m.put(P, 6 * s, 7 * s, y, y, 19, 19, OCHRE)
    shell(m, 26, 29, lambda x, y, z: BRASS if z == 26 else BLACK)
    disk(m, 30, 5.2, lambda x, y, z: OCHRE if math.hypot(x, y) > 4.4 else BLACK_LIGHT)
    m.put('Hat', -3, 3, -5, -5, 25, 25, BLACK)
    m.put('Hat', -2, 2, -5, -5, 27, 28, lambda x, y, z: BRASS_LIGHT if abs(x) <= 1 else BRASS)
    m.put('Hat', -1, 1, -6, -6, 29, 31, lambda x, y, z: WHITE if z == 31 else BLUE_LIGHT)
    m.put('Hat', -1, 1, -5, -4, 31, 31, WHITE)
    moustache(m, BLACK_HAIR)
    return m


def potlid():
    patches = lambda x, y, z: (LINEN_DARK, BLUE, LINEN, BROWN_LIGHT, BLUE)[((x + 20) // 3 + 2 * (z // 3) + (y > 0)) % 5]  # noqa: E731
    m = person(patches, folds(DRAB, DRAB_DARK), hair=RED_HAIR, forearm=SKIN, boots=(BOOT, BOOT_DARK), tall=3)
    paint(m, lambda b, x, y, z: b == 'RightLowerLeg' and z <= 3, lambda x, y, z: LINEN_DARK if z % 2 else LINEN)  # one boot, and rags
    paint(m, lambda b, x, y, z: b == 'LeftUpperLeg' and y == -1 and x in (2, 3) and z in (6, 7), BLUE)
    m.put('Spine', -3, 3, -3, -3, 13, 15, STEEL)
    m.put('Chest', -3, 3, -3, -3, 16, 18, STEEL)  # a baking tray
    paint(m, lambda b, x, y, z: y == -3 and b in ('Spine', 'Chest') and (abs(x) == 3 or z in (13, 18)), STEEL_LIGHT)
    for x, z in ((1, 16), (0, 15), (1, 15)):
        m.recolor(x, -3, z, STEEL_DARK)
    for s in (1, -1):
        m.put('Chest', 2 * s, 2 * s, -3, 3, 19, 20, BUFF)
        for z in range(13, 19):
            m.put(trunk(z), 2 * s, 2 * s, 3, 3, z, z, BUFF)
    belt(m, lambda x, y, z: BUFF_DARK if (x + y) % 2 else BUFF_LIGHT, None)
    m.put('LeftPauldron', 4, 9, -3, 3, 20, 20, lambda x, y, z: STEEL_DARK if math.hypot(x - 6.5, y) > 2.6 else STEEL)  # its lid
    rounded(m, (4, 9), (-3, 3), (20,))
    m.put('LeftPauldron', 6, 7, 0, 0, 21, 21, BLACK)
    pot = lambda x, y, z: BLACK if (x * 2 + y + z) % 5 == 0 else BLACK_LIGHT  # noqa: E731
    disk(m, 26, 5.2, BLACK, 3.0)
    dome(m, pot, (4.6, 4.6, 4.4, 3.6))
    m.put('Hat', 5, 10, 0, 1, 28, 28, lambda x, y, z: BROWN if x >= 8 else BLACK)
    stubble(m)
    return m


def burgher():
    halves = lambda x, y, z: (OCHRE_DARK if (x + y) % 3 == 0 else OCHRE) if x > 0 else (BLUE_DARK if (x + y) % 3 == 0 else BLUE)  # noqa: E731
    m = person(halves, lambda x, y, z: BLUE if x > 0 else OCHRE, hair=GREY_HAIR, boots=(LEATHER_DARK, LEATHER), tall=1)
    for z in range(13, 20):
        m.recolor(0, -2, z, WHITE if z % 2 else LEATHER_DARK)
    skirt(m, halves, low=8)
    belt(m, LEATHER_DARK)
    collar(m, WHITE)
    cuffs(m, WHITE, 13)
    m.put('Hips', -5, -3, -5, -4, 8, 11, lambda x, y, z: BRASS_LIGHT if z == 11 else LEATHER_LIGHT if z == 10 else LEATHER)  # what he is paid
    m.put('Hips', -4, -4, -6, -6, 9, 10, BRASS_LIGHT)
    twist = lambda x, y, z: OCHRE if (math.degrees(math.atan2(y, x)) // 24 + z) % 2 else OCHRE_DARK  # noqa: E731
    disk(m, 26, 5.6, twist, 3.0)
    disk(m, 27, 5.6, twist)
    disk(m, 28, 3.8, BLUE)
    disk(m, 29, 2.8, BLUE_LIGHT, x0=1.2)
    m.put('Hat', 6, 6, -3, 2, 21, 27, lambda x, y, z: BLUE_LIGHT if z % 3 == 0 else BLUE)
    for y in (-3, 1):
        m.cut(6, y, 21)
    m.put('Hat', 3, 6, -2, 1, 28, 28, BLUE)
    moustache(m, GREY_HAIR)
    m.put('Head', -1, 1, -4, -4, 20, 21, GREY_HAIR[0])
    return m


def rifleman():
    m = person(folds(BLUE, BLUE_DARK, 5), folds(DRAB, DRAB_DARK, 4), hair=FAIR_HAIR, forearm=SKIN, boots=(BLACK, BLACK_LIGHT))
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) == 10, BLUE_LIGHT)
    for s in (1, -1):
        m.put('Chest', 2 * s, 3 * s, -3, -3, 16, 17, lambda x, y, z: BLUE_LIGHT if z == 17 else BLUE)
        for z in (18, 19):
            m.put('Chest', 3 * s, 3 * s, -3, -3, z, z, LINEN_DARK)
        for z in range(13, 20):
            m.put(trunk(z), 3 * s, 3 * s, 3, 3, z, z, LINEN_DARK)
        m.put('Chest', 3 * s, 3 * s, -2, 2, 20, 20, LINEN_DARK)
        m.put(dwarf._side(s) + 'UpperLeg', 5 * s, 5 * s, -1, 1, 6, 8, lambda x, y, z: DRAB_LIGHT if z == 8 else DRAB)
        m.put(dwarf._side(s) + 'LowerLeg', 2 * s, 3 * s, -2, -2, 4, 4, DRAB_DARK)
    skirt(m, folds(BLUE, BLUE_DARK, 5), low=10)
    belt(m, LINEN_DARK, STEEL)
    pouch(m, 2, DRAB, DRAB_LIGHT)
    pouch(m, -3, DRAB, DRAB_LIGHT)
    pouch(m, 1, DRAB, DRAB_LIGHT, back=True, wide=3)
    scarf(m, OCHRE, OCHRE_DARK, tail=False)
    shell(m, 25, 27, lambda x, y, z: BLUE_DARK if z == 25 else BLUE)
    disk(m, 28, 4.2, BLUE_LIGHT)
    m.put('Hat', -3, 3, -5, -5, 25, 25, BLUE_DARK)
    m.put('Hat', -2, 2, -6, -6, 25, 25, BLUE_DARK)
    m.put('Hat', -1, 0, -5, -5, 26, 27, BRASS)
    pack(m, DRAB, DRAB_DARK, low=14, high=18, deep=2)
    roll(m, SLATE, LEATHER, 5, 13)
    return m


def campaigner():
    m = person(folds(BLUE, BLUE_DARK), folds(BROWN, BROWN_DARK), hair=BLACK_HAIR, boots=(LEATHER_DARK, LEATHER))
    skirt(m, folds(BLUE, BLUE_DARK), lambda x, y, z: BLUE_LIGHT if z == 6 else BLUE_DARK if (x + y) % 3 == 0 else BLUE, low=6, flare=0)
    belt(m, LEATHER)
    pouch(m, 3)
    pack(m, BUFF, LEATHER, low=12, high=20, deep=4)
    roll(m, SLATE_LIGHT, LEATHER_DARK, 5, 10, wide=5)
    m.put('Chest', 4, 4, 3, 5, 14, 16, lambda x, y, z: STEEL if z < 16 else STEEL_LIGHT)  # a cup, and on the other side a pan
    m.put('Chest', -4, -4, 3, 6, 13, 16, BLACK)
    m.put('Chest', -4, -4, 4, 5, 17, 20, BLACK_LIGHT)
    collar(m, LINEN)
    cuffs(m, LINEN, 13)
    shell(m, 26, 27, LEATHER)  # a felt hat turned up behind, its peak over his eyes
    dome(m, LEATHER, (3.9, 3.2), z=28, light=LEATHER_LIGHT)
    for i, wide in enumerate((3, 2, 1)):
        m.put('Hat', -wide, wide, -5 - i, -5 - i, 26, 26, LEATHER_DARK)
    for x in range(-5, 6):
        for y in range(-1, 6):
            if abs(x) == 5 and y < 5 or y == 5 and abs(x) < 5:
                m.put('Hat', x, x, y, y, 26, 28 if y > 2 else 27, LEATHER_DARK)
    feather(m, [(-5, -2, 27), (-5, -1, 28), (-5, 0, 29), (-5, 1, 29), (-5, 2, 30), (-5, 3, 30), (-5, 4, 31), (-5, 5, 31)], WHITE, BLUE_LIGHT)
    beard(m, BLACK_HAIR)
    return m


def winter_levy():
    padded = quilt(BLUE, BLUE_DARK, BLUE_LIGHT)
    fur = lambda x, y, z: (FUR, FUR_DARK, FUR_LIGHT)[(x * 2 + y + z * 2) % 3]  # noqa: E731
    m = person(padded, folds(DRAB, DRAB_DARK), hair=FAIR_HAIR, hand=LEATHER, boots=(GREY, GREY_LIGHT))
    skirt(m, padded, lambda x, y, z: fur(x, y, z) if z <= 4 else padded(x, y, z), low=4)
    belt(m, LEATHER_DARK)
    collar(m, fur)
    m.put('Chest', -4, 4, -3, -3, 19, 20, fur)
    m.put('Chest', -4, 4, 3, 3, 19, 20, fur)
    for z in range(13, 19):
        m.put(trunk(z), 0, 0, -3, -3, z, z, fur)
    for s in (1, -1):
        m.put(dwarf._side(s) + 'LowerArm', 12 * s, 13 * s, -2, 2, 16, 20, fur)
        rounded(m, (12 * s, 13 * s), (-2, 2), (16, 20))
    shell(m, 26, 28, lambda x, y, z: fur(x, y, z) if y == -4 or z == 26 else BLUE)
    m.put('Hat', -3, 3, -5, -5, 26, 28, fur)
    disk(m, 29, 3.7, BLUE_LIGHT)
    for s in (4, -4):
        m.put('Hat', s, s, -2, 2, 21, 25, fur)
    m.put('Hat', -3, 3, 4, 4, 21, 25, fur)
    beard(m, FAIR_HAIR)
    return m


INFANTRY = [('Militiaman', militiaman), ('Townsman', townsman), ('Farmhand', farmhand), ('Dockhand', dockhand), ('Burgher', burgher),
            ('Liberty Cap', liberty_cap), ('Unshackled', unshackled), ('Poacher', poacher), ('Potlid', potlid), ('Frontiersman', frontiersman),
            ('Drover', drover), ('Homesteader', homesteader), ('Man-at-Arms', man_at_arms), ('Brigandine', brigandine), ('Pikeman', pikeman),
            ('Landsknecht', landsknecht), ('Bandoleer', bandoleer), ('Minuteman', minuteman), ('Grenadier', grenadier), ('Regular', regular),
            ('Trencher', trencher), ('Rifleman', rifleman), ('Campaigner', campaigner), ('Winter Levy', winter_levy)]


def build(number):
    return INFANTRY[number - 1][1]()


if __name__ == '__main__':
    human.write_all(INFANTRY, 'Infantry', __doc__)
