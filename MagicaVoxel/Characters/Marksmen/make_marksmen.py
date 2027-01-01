"""Twenty Marksmen to choose from, the Freemen's gun specialist: a crack shot who does best with a friend beside him, and calls in
the neighbours' fire. On the person of ../Human, in the same blue as the Infantry (../Infantry, of which the user chose 1, the
Militiaman). The first eight are soldiers, the next eight hunters, the last four characters.

    python make_marksmen.py <folder> [numbers]

Writes into the folder, for each, Marksman<n>.vox, .json and .lay, as ../Infantry/make_infantry.py does.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Infantry'))

from make_infantry import *  # noqa: E402,F403

NAVY, NAVY_DARK = (44, 56, 82), (32, 42, 62)
MOSS, MOSS_DARK, MOSS_LIGHT = (92, 102, 62), (68, 78, 48), (120, 128, 78)
FOX, FOX_DARK, FOX_LIGHT = (188, 112, 56), (152, 86, 44), (212, 140, 78)
SNOW_DARK = (202, 204, 206)
GLASS, GLASS_LIGHT, FLAME = (96, 150, 168), (150, 198, 208), (250, 206, 112)
RIGHT_EYE = -1  # the one he aims with


# --- What marksmen carry ---

def bracers(m, main, dark, from_=10):
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) >= from_, lambda x, y, z: dark if abs(x) in (from_, 13) else main)


def spyglass(m, s=1):
    """On the belt at one hip, its big end forward."""
    for y in range(-4, 4):
        c = BRASS_LIGHT if y in (-4, -1, 2) else LEATHER_DARK if y > -1 else BRASS
        m.put('Hips', 5 * s, 6 * s, y, y, 10, 11, c)
    m.put('Hips', 5 * s, 6 * s, -5, -5, 10, 11, GLASS)


def powder_horn(m, s=-1):
    m.put('Hips', 5 * s, 6 * s, -3, -1, 9, 10, lambda x, y, z: LEATHER_DARK if y == -3 else LINEN_LIGHT)
    m.put('Hips', 5 * s, 6 * s, 0, 1, 10, 11, LINEN)
    m.put('Hips', 5 * s, 5 * s, 2, 2, 11, 12, BRASS)


def goggles(m, frame, glass, light, z=24):
    """Over his eyes, or higher up on a hat."""
    m.put('Hat', -3, 3, -4, -4, z, z, frame)
    for s in (1, -1):
        m.put('Hat', s, 2 * s, -5, -5, z, z + 1, lambda x, y, c: light if c > z else glass)
        for y in range(-3, 3):
            on(m, 4 * s, y, z, frame)


def rim(m, x0, x1, z0, z1, inside, edge, y, bone='Chest'):
    m.put(bone, x0, x1, y, y, z0, z1, lambda x, y, z: edge if x in (x0, x1) or z in (z0, z1) else tone(inside, x, y, z))
    rounded(m, (x0, x1), (y,), (z0, z1))


# --- Soldiers ---

def sharp_militiaman():
    padded = quilt(BLUE, BLUE_DARK, BLUE_LIGHT)
    m = person(padded, folds(BROWN, BROWN_DARK), hair=FAIR_HAIR)
    collar(m, LINEN)
    skirt(m, padded, low=8)
    belt(m, LEATHER_DARK)
    strap(m, 1, LEATHER, BRASS_LIGHT, wide=3)
    pouch(m, 2)
    pouch(m, -4)
    shoulder(m, -1, LEATHER, LEATHER_DARK, 8)  # where the butt goes
    bracers(m, LEATHER, LEATHER_DARK)
    disk(m, 26, 6.3, lambda x, y, z: STEEL_DARK if math.hypot(x, y) > 5.4 else STEEL, 3.0, only=lambda x, y: x > -5)
    dome(m, STEEL, (4.5, 4.2, 3.2), light=STEEL_LIGHT)
    disk(m, 27, 4.7, BLUE, 3.6)
    feather(m, [(5, 1, 27), (5, 2, 28), (5, 2, 29), (5, 3, 30), (5, 3, 31)], WHITE, LINEN)
    stubble(m, (200, 156, 108))
    return m


def skirmisher():
    coat = folds(NAVY, NAVY_DARK, 5)
    m = person(coat, folds(GREY_DARK, BLACK_LIGHT), hair=BLACK_HAIR, boots=(BLACK, BLACK_LIGHT), tall=3)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 3 and z % 2 == 0,
          lambda x, y, z: STEEL_LIGHT if x in (-3, 0, 3) else BLACK)
    collar(m, BLUE_LIGHT)
    cuffs(m, BLUE_LIGHT)
    skirt(m, coat, low=9)
    belt(m, BLACK, STEEL_LIGHT)
    strap(m, 1, BLACK)
    pouch(m, 2, BLACK, BLACK_LIGHT)
    powder_horn(m)
    for s in (1, -1):
        m.put(dwarf._side(s) + 'Pauldron', 4 * s, 8 * s, -1, 1, 20, 20, lambda x, y, z: BLUE_LIGHT if abs(x) >= 7 else BLACK)
    shell(m, 26, 30, lambda x, y, z: BLACK_LIGHT if z == 26 else BLACK)
    disk(m, 31, 4.6, BLACK_LIGHT)
    m.put('Hat', -3, 3, -5, -5, 26, 26, BLACK)
    m.put('Hat', -2, 2, -6, -6, 25, 25, BLACK)
    m.put('Hat', -1, 1, -5, -5, 28, 29, lambda x, y, z: STEEL_LIGHT if x == 0 or z == 28 else STEEL)
    m.put('Hat', 5, 6, -1, 0, 28, 31, lambda x, y, z: WHITE if z < 30 else BLUE_LIGHT)
    moustache(m, BLACK_HAIR)
    return m


def captain():
    coat = folds(BLUE, BLUE_DARK, 4)
    m = person(coat, folds(WHITE, LINEN, 4), hair=GREY_HAIR, boots=(BLACK, BLACK_LIGHT))
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 2,
          lambda x, y, z: WHITE if x == 0 else BRASS_LIGHT if abs(x) == 2 and z % 2 else OCHRE)
    skirt(m, coat, low=4, open_=2)
    belt(m, folds(OCHRE, OCHRE_DARK, 2), None, wide=2)
    m.put('Hips', -6, -5, -2, -1, 7, 12, lambda x, y, z: OCHRE_LIGHT if z == 12 else OCHRE_DARK if z % 2 else OCHRE)
    collar(m, OCHRE)
    cuffs(m, OCHRE)
    spyglass(m, 1)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 8 * s, -2, 2, 20, 20, BRASS_LIGHT)
        for y in (-2, 0, 2):
            m.put(P, 9 * s, 9 * s, y, y, 19, 20, BRASS)
    for x in range(-9, 10):  # two horns, worn side to side
        top = 31 - x * x // 16
        deep = 4 if abs(x) <= 3 else 3 if abs(x) <= 5 else 2 if abs(x) <= 7 else 1
        for z in range(26 if abs(x) <= 7 else 27, top + 1):
            for y in range(-deep, deep + 1):
                if abs(x) >= 4 or z >= 28 or abs(y) == 4:
                    on(m, x, y, z, OCHRE_LIGHT if z == top and abs(y) == deep else BLACK)
    m.put('Hat', -3, -1, -5, -5, 27, 29, lambda x, y, z: WHITE if (x, z) == (-2, 28) else BLUE_LIGHT)
    moustache(m, GREY_HAIR)
    m.put('Head', -1, 1, -4, -4, 21, 21, GREY_HAIR[0])
    return m


def crossbowman():
    hide = folds(LEATHER, LEATHER_DARK, 4)
    m = person(hide, folds(BLUE, BLUE_DARK), hair=BROWN_HAIR, sleeve=quilt(LINEN, LINEN_DARK, LINEN_LIGHT), boots=(LEATHER_DARK, LEATHER))
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and x == 0, lambda x, y, z: LINEN_LIGHT if z % 2 else LEATHER_DARK)
    skirt(m, hide, low=8)
    belt(m, LEATHER_DARK)
    collar(m, mail)
    bracers(m, LEATHER, LEATHER_DARK, 11)
    m.put('Hips', -7, -5, -1, 1, 6, 11, lambda x, y, z: LEATHER_LIGHT if z in (6, 11) else LEATHER)  # bolts, feathers up
    for x, y in ((-7, -1), (-5, -1), (-6, 0), (-7, 1), (-5, 1)):
        m.put('Hips', x, x, y, y, 12, 13, lambda a, b, z: WHITE if z == 13 else BLUE_LIGHT)
    face = lambda x, y, z: BLUE if x > 0 else LINEN  # noqa: E731
    m.put('Chest', -1, 1, 3, 3, 14, 18, LEATHER_DARK)
    rim(m, -5, 5, 7, 20, face, STEEL, 4)  # his great shield, a broken link on it
    m.put('Chest', 0, 0, 5, 5, 8, 19, STEEL_LIGHT)
    for x, z in ((-1, 17), (-2, 17), (-3, 16), (-3, 15), (-3, 14), (-3, 13), (-3, 12), (-2, 11), (-1, 11)):
        m.recolor(x, 4, z, BLUE)
    for x, z in ((1, 17), (2, 17), (3, 16), (3, 15), (3, 12), (2, 11), (1, 11)):
        m.recolor(x, 4, z, LINEN_LIGHT)
    shell(m, 25, 27, lambda x, y, z: STEEL_DARK if z == 25 else STEEL, open_=True)
    m.put('Hat', -2, 2, -4, -4, 26, 27, STEEL)
    dome(m, STEEL, (4.2, 3.2), z=28, light=STEEL_LIGHT)
    m.put('Hat', -2, 2, 5, 5, 24, 25, STEEL_DARK)
    beard(m, BROWN_HAIR)
    return m


def light_horse():
    shirt = folds(DRAB_LIGHT, DRAB, 4)
    m = person(shirt, folds(BLUE, BLUE_DARK), hair=BROWN_HAIR, forearm=SKIN, boots=(LEATHER, LEATHER_LIGHT))
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) == 10, DRAB_LIGHT)
    for s in (1, -1):
        m.put('Chest', 2 * s, 3 * s, -3, -3, 17, 18, lambda x, y, z: DRAB_DARK if z == 18 else DRAB)
    strap(m, 1, LEATHER, BRASS_LIGHT, wide=2)
    for z in range(13, 19):  # a pocket of rounds at every other step
        x = round(-4 + 8 * (z - 13) / 6)
        if z % 2:
            m.put(trunk(z), x, x + 1, -4, -4, z, z, LEATHER_LIGHT)
    belt(m, LEATHER)
    for x in (2, 4, -3, -5):
        m.put('Hips', x, x, -4, -4, 11, 12, LEATHER_LIGHT)
    scarf(m, BLUE, BLUE_LIGHT, tail=False)
    wide_hat(m, DRAB, DRAB_DARK, BLUE, r=6.6, crown=(3.9, 3.8, 3.2), up=lambda x, y: x >= 4)
    plume = lambda x, y, z: (FUR_DARK, FUR, FUR_LIGHT)[(x + y * 2 + z) % 3]  # noqa: E731
    m.put('Hat', 6, 6, -2, 3, 28, 30, plume)
    m.put('Hat', 5, 6, 0, 4, 31, 31, plume)
    m.put('Hat', 5, 5, -1, 3, 29, 30, plume)
    m.recolor(5, -1, 27, BRASS_LIGHT)
    stubble(m)
    return m


def desert_rifle():
    smock = folds(LINEN, LINEN_DARK, 4)
    m = person(smock, folds(BLUE, BLUE_DARK), hair=BLACK_HAIR, hand=LEATHER, boots=(BUFF_DARK, BUFF))
    skirt(m, smock, low=6, flare=0)
    belt(m, LEATHER)
    strap(m, 1, LEATHER, BRASS_LIGHT)
    pouch(m, 2)
    scarf(m, OCHRE, OCHRE_DARK)
    m.put('Head', -3, 3, -4, -4, 21, 22, lambda x, y, z: OCHRE_DARK if (x + z) % 3 == 0 else OCHRE)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 22, lambda x, y, z: OCHRE_DARK if (x + y) % 3 == 0 else OCHRE)
    shell(m, 26, 28, lambda x, y, z: BLUE_DARK if z == 26 else BLUE)
    disk(m, 29, 3.8, BLUE_LIGHT, y0=-0.6)
    m.put('Hat', -3, 3, -5, -5, 26, 26, LEATHER_DARK)
    m.put('Hat', -2, 2, -6, -6, 26, 26, LEATHER_DARK)
    cloth = lambda x, y, z: LINEN if (x + y) % 3 == 0 else LINEN_LIGHT  # noqa: E731
    m.put('Hat', -4, 4, 4, 4, 19, 26, cloth)  # off his neck, the sun
    for s in (4, -4):
        m.put('Hat', s, s, 1, 3, 20, 26, cloth)
    goggles(m, LEATHER_DARK, GLASS, GLASS_LIGHT, 27)
    return m


def snow_smock():
    white = folds(WHITE, SNOW_DARK, 4)
    m = person(white, folds(BLUE, BLUE_DARK), hair=FAIR_HAIR, sleeve=white, hand=GREY, boots=(GREY, GREY_LIGHT))
    skirt(m, white, low=5)
    belt(m, LEATHER, STEEL_LIGHT)
    strap(m, 1, LEATHER)
    pouch(m, 2)
    pouch(m, -3)
    paint(m, lambda b, x, y, z: b == 'LeftUpperArm' and x in (7, 8), BLUE)
    scarf(m, BLUE, BLUE_DARK)
    hood(m, white, SNOW_DARK, tail=3)
    fur = lambda x, y, z: (GREY, GREY_LIGHT, WHITE)[(x * 2 + z) % 3]  # noqa: E731
    m.put('Hat', -3, 3, -4, -4, 26, 27, fur)
    for s in (3, -3):
        m.put('Hat', s, s, -4, -4, 21, 25, fur)
    m.put('Head', -2, 2, -4, -4, 21, 22, lambda x, y, z: BLUE_DARK if (x + z) % 3 == 0 else BLUE)
    m.put('Hat', -2, 2, -4, -4, 24, 25, lambda x, y, z: BLACK if x == 0 or z == 25 else GLASS_LIGHT)
    return m


def infiltrator():
    shades = (BLUE_DARK, BLUE, DRAB_DARK, SLATE_DARK, BLUE)
    blotch = lambda x, y, z: shades[((x + 21 + z // 3) // 3 * 7 + (z + abs(x) // 4) // 2 * 3 + y // 3 * 5) % 5]  # noqa: E731
    m = person(blotch, blotch, hair=BLACK_HAIR, hand=BLACK, boots=(BLACK, BLACK_LIGHT))
    skirt(m, blotch, low=9)
    belt(m, DRAB_DARK, None)
    for x in (2, -3, -5):
        pouch(m, x, DRAB, DRAB_LIGHT)
    for s in (1, -1):
        m.put('Chest', 2 * s, 3 * s, -3, -3, 16, 18, lambda x, y, z: DRAB_LIGHT if z == 18 else DRAB)
        m.put(dwarf._side(s) + 'LowerLeg', 2 * s, 3 * s, -2, -2, 4, 4, BLACK_LIGHT)
    collar(m, BLACK_LIGHT)
    pack(m, DRAB_DARK, DRAB, low=14, high=19, deep=2)
    m.put('Chest', 3, 3, 4, 4, 20, 27, BLACK)  # an aerial
    for x, z in ((-2, 23), (-1, 23), (1, 22), (2, 22), (2, 25), (-2, 21), (0, 21)):
        m.recolor(x, -3, z, MOSS_DARK)
    shell(m, 26, 26, BLACK)
    disk(m, 27, 5.6, lambda x, y, z: BLUE_DARK, x0=-0.9)
    disk(m, 28, 4.4, BLUE, x0=-0.6)
    m.put('Hat', 2, 2, -5, -5, 26, 27, BRASS_LIGHT)
    return m


# --- Hunters ---

def gamekeeper():
    tweed = lambda x, y, z: OCHRE_DARK if (x + y) % 4 == 0 else BROWN if z % 4 == 0 else BROWN_LIGHT if (x + y + z) % 2 else (134, 112, 82)  # noqa: E731
    m = person(tweed, tweed, hair=GREY_HAIR, boots=(LEATHER_DARK, LEATHER), tall=1)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and z >= 2, lambda x, y, z: BLUE_LIGHT if z == 4 else BLUE if (x + z) % 2 else BLUE_DARK)
    for s in (1, -1):
        m.put(dwarf._side(s) + 'UpperLeg', 5 * s, 5 * s, -1, 1, 5, 7, tweed)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 1, lambda x, y, z: BRASS_LIGHT if x == 0 and z % 2 else BLUE)
    skirt(m, tweed, low=8, open_=1)
    collar(m, LINEN_LIGHT)
    m.put('Chest', 0, 0, -3, -3, 19, 20, BLUE_DARK)
    strap(m, 1, LEATHER)
    m.put('Hips', -7, -5, -2, 2, 7, 11, lambda x, y, z: LEATHER_LIGHT if z >= 10 else LEATHER)  # a bag, and what is in it
    m.put('Hips', -6, -6, -3, -3, 6, 9, lambda x, y, z: MOSS if z > 7 else BLUE_LIGHT)
    shoulder(m, -1, LEATHER, LEATHER_DARK, 7)
    shell(m, 26, 27, tweed)
    dome(m, tweed, (4.1, 3.0), z=28)
    for y in (-5, 5):
        m.put('Hat', -3, 3, y, y, 26, 26, BROWN)
        m.put('Hat', -2, 2, y + (y > 0) - (y < 0), y + (y > 0) - (y < 0), 25, 25, BROWN)
    for s in (5, -5):
        m.put('Hat', s, s, -2, 2, 26, 28, BROWN)
    m.put('Hat', -1, 1, 0, 0, 30, 30, BLUE_LIGHT)
    moustache(m, GREY_HAIR)
    m.put('Head', 2, 2, -6, -5, 21, 21, BLACK)  # a pipe
    m.put('Head', 2, 2, -6, -6, 22, 22, LEATHER)
    return m


def forester():
    m = person(folds(BLUE, BLUE_DARK), folds(DRAB, DRAB_DARK), hair=RED_HAIR, boots=(LEATHER, LEATHER_LIGHT))
    hide = folds(LEATHER, LEATHER_DARK, 4)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest'), hide)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 1 and z >= 14, lambda x, y, z: BLUE if x == 0 or z % 2 else BUFF_LIGHT)
    skirt(m, hide, folds(BLUE, BLUE_DARK), low=6, flare=0)
    belt(m, LEATHER_DARK)
    bracers(m, LEATHER, LEATHER_DARK)
    strap(m, -1, LEATHER_DARK)
    m.put('Hips', 5, 6, -4, -3, 7, 8, BRASS)  # a horn to blow
    m.put('Hips', 5, 6, -3, -1, 8, 9, LINEN_LIGHT)
    m.put('Hips', 5, 5, 0, 2, 9, 10, LINEN)
    m.put('Hips', 5, 5, 2, 2, 11, 12, BRASS)
    shoulders(m, folds(BLUE, BLUE_DARK), BLUE_DARK, long=7, sides=False)
    m.put('Chest', -4, 4, -2, 2, 20, 20, BLUE)
    collar(m, BLUE)
    shell(m, 26, 27, BLUE)
    dome(m, BLUE, (4.0, 3.1), z=28, light=BLUE_LIGHT)
    for i, wide in enumerate((3, 2, 1)):  # a long peak
        m.put('Hat', -wide, wide, -5 - i, -5 - i, 26, 26, BLUE_DARK)
    for x in range(-5, 6):
        for y in range(0, 6):
            if abs(x) == 5 and y < 5 or y == 5 and abs(x) < 5:
                m.put('Hat', x, x, y, y, 26, 28, BLUE_DARK)
    feather(m, [(5, 0, 29), (5, 1, 30), (5, 2, 30), (5, 3, 31), (5, 4, 31), (5, 5, 31), (5, 6, 31), (5, 7, 30), (5, 8, 30), (5, 9, 29)], OCHRE_LIGHT, LEATHER)
    beard(m, RED_HAIR)
    return m


def alpine_hunter():
    wool = folds(GREY, GREY_DARK, 4)
    m = person(wool, LEATHER, hair=FAIR_HAIR, boots=(LEATHER_DARK, LEATHER), tall=1)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and z >= 2, lambda x, y, z: BLUE if z == 4 else LINEN if (x + z) % 2 else LINEN_LIGHT)
    paint(m, lambda b, x, y, z: 'UpperLeg' in b, lambda x, y, z: SKIN if z <= 5 else LEATHER_LIGHT if z == 6 else LEATHER)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 2, lambda x, y, z: LINEN_LIGHT if x == 0 else BLUE if abs(x) == 2 else LEATHER)
    paint(m, lambda b, x, y, z: b == 'Chest' and y == -2 and abs(x) <= 1 and z == 17, LEATHER_LIGHT)
    skirt(m, wool, low=9, open_=1)
    collar(m, BLUE)
    cuffs(m, BLUE)
    belt(m, LEATHER_DARK)
    powder_horn(m, 1)
    twist = lambda x, y, z: BUFF_DARK if (x + z) % 2 else BUFF_LIGHT  # noqa: E731
    strap(m, 1, twist, wide=3)
    disk(m, 26, 5.4, lambda x, y, z: BLUE_DARK if math.hypot(x, y) > 4.6 else BLUE, 3.0)
    dome(m, BLUE, (4.4, 3.9, 3.3, 2.6), light=BLUE_LIGHT)
    disk(m, 27, 4.6, lambda x, y, z: OCHRE_LIGHT if (x + y) % 2 else OCHRE, 3.6)
    m.put('Hat', -1, 1, 4, 5, 28, 31, lambda x, y, z: WHITE if z == 31 else (FUR_DARK, FUR)[(x + z) % 2])  # a brush of beard, not his
    m.put('Hat', -2, 2, 5, 5, 30, 31, lambda x, y, z: WHITE if z == 31 else FUR)
    m.put('Head', -3, 3, -4, -4, 22, 22, FAIR_HAIR[0])
    m.recolor(0, -4, 22, FAIR_HAIR[1])
    m.put('Head', -3, -3, -4, -4, 23, 23, FAIR_HAIR[0])
    m.put('Head', 3, 3, -4, -4, 23, 23, FAIR_HAIR[0])
    return m


def huntress():
    m = person(folds(LINEN, LINEN_DARK), folds(BROWN, BROWN_DARK), hair=RED_HAIR, boots=(LEATHER, LEATHER_LIGHT))
    hide = folds(LEATHER, LEATHER_DARK, 4)
    paint(m, lambda b, x, y, z: b == 'Spine' or b == 'Chest' and z <= 17, hide)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and z <= 17 and y == -2 and x == 0, lambda x, y, z: BUFF_LIGHT if z % 2 else LEATHER_DARK)
    for y in range(-2, 3):
        for z in (13, 14, 15):
            m.cut(4, y, z), m.cut(-4, y, z)
    skirt(m, folds(BLUE, BLUE_DARK), lambda x, y, z: OCHRE if z == 5 else BLUE_DARK if (x + y) % 3 == 0 else BLUE, low=5, open_=2)
    belt(m, LEATHER_DARK)
    bracers(m, LEATHER, LEATHER_DARK)
    pouch(m, 3)
    strap(m, 1, LEATHER_DARK, BRASS_LIGHT)
    cloth = folds(BLUE, BLUE_DARK)
    m.put('Chest', -4, 4, -3, 3, 19, 20, cloth)  # a hood, thrown back
    rounded(m, (-4, 4), (-3, 3), (19, 20))
    m.put('Chest', -3, 3, 4, 5, 18, 20, lambda x, y, z: BLUE_DARK if abs(x) == 3 or z == 18 else BLUE)
    collar(m, BLUE_LIGHT)
    shoulders(m, cloth, BLUE_DARK, long=7, sides=False)
    long_hair(m, RED_HAIR)
    crop(m, RED_HAIR)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 25 and y == -3 and abs(x) <= 2, SKIN)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 22 and y == -3 and abs(x) == 1, SKIN)
    for s in (1, -1):
        m.recolor(2 * s, -3, 24, RED_HAIR[1])
    m.put('Hat', 3, 4, -4, -3, 14, 22, lambda x, y, z: BLUE_LIGHT if z == 15 else RED_HAIR[(x + y + z) % 2])  # her braid, brought forward
    m.put('Hat', -3, 3, -4, -4, 26, 26, LEATHER)
    for y in range(-3, 4):
        on(m, 4, y, 26, LEATHER), on(m, -4, y, 26, LEATHER)
    m.put('Hat', -3, 3, 4, 4, 26, 26, LEATHER)
    feather(m, [(-5, 1, 26), (-5, 2, 27), (-5, 2, 28), (-5, 3, 29), (-5, 3, 30), (-5, 4, 31)], WHITE, BLUE_LIGHT)
    return m


def falconer():
    tunic = lambda x, y, z: OCHRE if (x + y) % 5 == 0 and z % 4 == 1 else BLUE_DARK if (x + y) % 3 == 0 else BLUE  # noqa: E731
    m = person(tunic, folds(BUFF, BUFF_DARK), hair=BROWN_HAIR, boots=(LEATHER_DARK, LEATHER))
    skirt(m, tunic, lambda x, y, z: OCHRE if z == 5 else BLUE_DARK if (x + y) % 3 == 0 else BLUE, low=5)
    belt(m, LEATHER)
    collar(m, OCHRE)
    m.put('LeftLowerArm', 10, 13, -2, 2, 16, 20, lambda x, y, z: LEATHER_DARK if x == 10 else LEATHER)  # the glove
    rounded(m, (10, 13), (-2, 2), (16, 20))
    paint(m, lambda b, x, y, z: b == 'LeftHand', LEATHER)
    m.put('LeftLowerArm', 11, 11, -1, 1, 15, 15, BUFF_LIGHT)
    pouch(m, -4)
    strap(m, -1, LEATHER)
    m.put('Chest', 4, 7, -2, 2, 20, 20, LEATHER)  # and what it is for, on his shoulder
    wing = lambda x, y, z: FUR_DARK if (y + z) % 3 == 0 else SLATE_DARK  # noqa: E731
    m.put('Chest', 5, 7, -1, 1, 22, 25, wing)
    m.put('Chest', 5, 7, -2, -2, 22, 25, lambda x, y, z: (WHITE if z % 2 else FUR_LIGHT) if x == 6 else WHITE if z == 25 else SLATE_DARK)
    m.put('Chest', 6, 6, -3, -3, 23, 25, lambda x, y, z: WHITE if z % 2 else FUR_LIGHT)
    for x in (5, 7):
        m.put('Chest', x, x, -2, -1, 21, 21, OCHRE)
    m.put('Chest', 5, 7, -2, 0, 26, 28, lambda x, y, z: SLATE_DARK if z == 28 or y == 0 else WHITE)
    rounded(m, (5, 7), (-2, 0), (28,))
    m.put('Chest', 6, 6, -4, -3, 26, 27, lambda x, y, z: OCHRE if z == 27 or y == -4 else None)
    m.cut(6, -4, 27), m.cut(6, -3, 26)
    for x in (5, 7):
        m.recolor(x, -2, 27, BLACK)
    m.put('Chest', 5, 7, 2, 3, 18, 22, lambda x, y, z: WHITE if z == 18 else SLATE_DARK if z % 2 else FUR_DARK)
    shell(m, 26, 26, OCHRE_DARK)
    disk(m, 27, 4.9, OCHRE, x0=-0.6)
    disk(m, 28, 4.0, OCHRE_LIGHT, x0=-0.6)
    feather(m, [(-5, -1, 28), (-5, 0, 29), (-5, 1, 29), (-5, 2, 30), (-5, 3, 30), (-5, 4, 30), (-5, 5, 29)], SLATE_LIGHT, SLATE_DARK)
    beard(m, BROWN_HAIR)
    return m


def trapper():
    m = person(folds(BLUE, BLUE_DARK), folds(BUFF, BUFF_DARK), hair=BLACK_HAIR, boots=(LEATHER, LEATHER_LIGHT))
    pelt = lambda x, y, z: (FOX, FOX_DARK, FOX_LIGHT, FOX)[(x * 3 + y + z * 2) % 4]  # noqa: E731
    skirt(m, folds(BLUE, BLUE_DARK), low=8)
    belt(m, LEATHER_DARK)
    bracers(m, LEATHER_LIGHT, LEATHER)
    m.put('Chest', -4, 4, 3, 4, 13, 20, pelt)
    rounded(m, (-4, 4), (3, 4), (13, 14))
    m.put('Chest', -4, 4, -2, 2, 20, 20, pelt)
    shoulders(m, pelt, FOX_DARK, long=7)
    for s in (1, -1):  # its paws, over his chest
        for z in range(15, 20):
            over(m, 3 * s, -3, z, BLACK if z == 15 else pelt)
            over(m, 2 * s, -3, z, pelt) if z > 17 else None
    m.put('Hips', -2, 2, 4, 5, 6, 12, lambda x, y, z: WHITE if z <= 7 else pelt(x, y, z))  # its brush
    rounded(m, (-2, 2), (4, 5), (6, 12))
    m.put('Hips', 5, 5, -3, 2, 6, 10, lambda x, y, z: STEEL if y in (-3, 2) or z in (6, 10) else None)  # a gin
    for at in [p for p, c in m.colors.items() if c is None]:
        m.cut(*at)
    shell(m, 25, 27, pelt, open_=True)
    m.put('Hat', -3, 3, -4, -4, 26, 27, pelt)
    m.put('Hat', -3, 3, -3, 3, 28, 28, pelt)
    m.put('Hat', -2, 2, -5, -5, 26, 28, lambda x, y, z: BLACK if z == 27 and abs(x) == 2 else WHITE if z == 26 else FOX)
    m.put('Hat', -1, 1, -7, -6, 26, 27, lambda x, y, z: BLACK if y == -7 and z == 27 and x == 0 else WHITE if z == 26 else FOX_LIGHT)
    for s in (1, -1):
        m.put('Hat', 2 * s, 4 * s, -1, 0, 29, 29, lambda x, y, z: FOX_LIGHT if y == -1 and abs(x) == 3 else FOX)
        m.put('Hat', 3 * s, 4 * s, -1, 0, 30, 30, FOX_DARK)
        m.put('Hat', 4 * s, 4 * s, -1, 0, 31, 31, BLACK)
    beard(m, BLACK_HAIR)
    return m


def brushman():
    noise = lambda x, y, z: (x * 7 + y * 13 + z * 5 + x * z) % 11  # noqa: E731
    leaves = (MOSS, MOSS_DARK, DRAB, MOSS, MOSS_DARK, DRAB_DARK, MOSS_LIGHT, MOSS, DRAB, MOSS_DARK, OCHRE_DARK)
    leaf = lambda x, y, z: leaves[noise(x, y, z)]  # noqa: E731
    m = person(leaf, folds(BROWN, BROWN_DARK), hair=BROWN_HAIR, hand=LEATHER_DARK)
    skirt(m, leaf, low=4)
    cape(m, leaf, leaf, low=14)
    hood(m, leaf, MOSS_DARK, tail=6)
    scarf(m, BLUE, BLUE_DARK)
    m.put('Head', -3, 3, -4, -4, 21, 22, lambda x, y, z: BLUE_DARK if (x + z) % 3 == 0 else BLUE)
    for x, z in ((-2, 23), (1, 23), (2, 25), (-1, 25)):
        m.recolor(x, -3, z, MOSS_DARK)
    grown = {}  # every seventh leaf stands up from the rest
    for (x, y, z), bone in m.bones.items():
        if noise(x + 3, y, z + 1) not in (2, 5, 8) or 'Leg' in bone or 'Foot' in bone or 'Hand' in bone or bone in ('Head', 'Neck'):
            continue
        if y < 0 and abs(x) <= 3 and 18 <= z <= 27:
            continue
        for dx, dy, dz in ((0, -1, 0), (0, 1, 0), (0, 0, 1), (1 if x > 0 else -1, 0, 0)):
            at = (x + dx, y + dy, z + dz)
            if at not in m.colors and at[2] <= 31 and at[1] >= -6 and not ('Arm' in bone and dx):
                grown[at] = bone
                break
    for at, bone in grown.items():
        m.bones[at], m.colors[at] = bone, leaves[(noise(*at) * 3) % 11]
    for x in range(-5, 6):  # a ragged hem
        for y in range(-6, 6):
            if (x * 5 + y * 3) % 4 == 0 and 'Hem' in m.bones.get((x, y, 4), ''):
                m.cut(x, y, 4)
    return m


def stalker():
    plaid = lambda x, y, z: WHITE if (x + y) % 6 == 0 and z % 5 == 0 else MOSS if (x + y) % 6 == 0 or z % 5 == 0 else BLUE_DARK if (x + y) % 6 in (2, 4) else BLUE  # noqa: E731
    m = person(folds(DRAB, DRAB_DARK, 4), plaid, hair=RED_HAIR, boots=(LEATHER_DARK, LEATHER), tall=2)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and z in (2, 3), lambda x, y, z: LINEN_LIGHT if x % 2 else LINEN)
    skirt(m, folds(DRAB, DRAB_DARK, 4), low=9)
    belt(m, LEATHER_DARK)
    m.put('Hips', -1, 1, -4, -4, 8, 10, lambda x, y, z: BRASS if z == 10 else FUR if (x + z) % 2 else FUR_LIGHT)
    strap(m, 1, plaid, wide=4, low=12)
    m.put('Chest', 1, 4, 4, 4, 12, 20, plaid)  # its end, down his back
    m.put('Chest', 2, 4, -3, -3, 19, 20, plaid)
    m.put('LeftPauldron', 4, 7, -2, 2, 20, 20, plaid)
    m.put('Chest', 3, 3, -4, -4, 18, 19, BRASS_LIGHT)
    collar(m, LINEN)
    shell(m, 26, 26, lambda x, y, z: WHITE if (x + y) % 2 else BLUE_DARK)
    disk(m, 27, 6.0, BLUE, x0=-0.6)
    disk(m, 28, 4.8, BLUE_LIGHT, x0=-0.6)
    m.put('Hat', -2, 0, -1, 1, 29, 30, lambda x, y, z: OCHRE if (x + y + z) % 2 else OCHRE_LIGHT)
    feather(m, [(4, -3, 28), (5, -2, 29), (5, -1, 30), (5, 0, 31)], FUR_DARK, WHITE)
    beard(m, RED_HAIR, low=20)
    return m


# --- Characters ---

def deadeye():
    coat = folds(BLUE_DARK, NAVY_DARK, 4)
    m = person(coat, folds(BLACK_LIGHT, BLACK), hair=GREY_HAIR, hand=BLACK, boots=(LEATHER_DARK, LEATHER))
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 1, lambda x, y, z: BRASS_LIGHT if x == 0 and z % 2 == 0 else GREY)
    skirt(m, coat, low=3, open_=2)
    belt(m, LEATHER, STEEL_LIGHT)
    cape(m, coat, BLUE, low=17)
    for z in (17, 18, 19):
        for x in (-1, 0, 1):
            m.cut(x, -3, z)
    long_hair(m, GREY_HAIR)
    collar(m, BLUE, high=21)
    for x in range(-2, 3):
        m.cut(x, -3, 21)
    strap_ = lambda x: 11 + (x + 4) // 4  # noqa: E731
    for x in range(-4, 5):  # a gun belt, slung low
        m.put('Hips', x, x, -4, -4, strap_(-x) - 1, strap_(-x) - 1, BRASS_LIGHT if x % 2 else LEATHER)
    m.recolor(1, -3, 24, BLACK)
    m.put('Head', 1, 2, -4, -4, 24, 24, BLACK)  # the eye he closes anyway
    for x, z in ((0, 25), (-1, 25), (-2, 25), (2, 25)):
        m.recolor(x, -3, z, BLACK)
    m.recolor(1, -3, 22, SKIN_DARK)
    stubble(m, (190, 168, 150))
    moustache(m, GREY_HAIR)
    wide_hat(m, BLACK_LIGHT, BLACK, STEEL_LIGHT, r=6.8, crown=(3.9, 3.8, 3.6), up=lambda x, y: x <= -5)
    return m


def watchmaker():
    m = person(folds(LINEN_LIGHT, LINEN), lambda x, y, z: GREY_DARK if (x + y) % 2 else BLACK_LIGHT, hair=GREY_HAIR, boots=(BLACK, BLACK_LIGHT), tall=1)
    vest = folds(BLUE, BLUE_DARK, 4)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and not (y == -2 and abs(x) <= 1 and z >= 17), vest)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and x == 0 and z in (13, 15), BRASS_LIGHT)
    paint(m, lambda b, x, y, z: 'UpperArm' in b and abs(x) == 9, BLUE_DARK)
    for x, z in ((1, 15), (2, 14), (3, 15), (4, 15)):  # his own watch chain
        over(m, x, -3, z, BRASS_LIGHT)
    collar(m, WHITE)
    m.put('Chest', -1, 1, -4, -4, 19, 19, OCHRE)
    belt(m, LEATHER, BRASS)
    for x, c in ((-4, STEEL_LIGHT), (-3, BRASS_LIGHT), (-2, STEEL_LIGHT), (2, STEEL), (3, BRASS)):
        m.put('Hips', x, x, -4, -4, 10, 13, lambda a, b, z, c=c: c if z == 13 else LEATHER_LIGHT if z >= 11 else LEATHER)
    skirt(m, vest, low=10)
    m.put('Hat', -2, 0, -5, -5, 23, 25, lambda x, y, z: GLASS_LIGHT if (x, z) == (-1, 24) else BRASS)  # his glass
    m.put('Hat', -1, -1, -6, -6, 24, 24, GLASS)
    for (x, z) in ((-2, 23), (0, 23)):
        m.cut(x, -5, z)
    m.put('Hat', -2, 0, -4, -4, 24, 25, BRASS_DARK)
    m.put('Head', -3, -3, -4, -4, 21, 22, GREY_HAIR[0])
    m.put('Head', 3, 3, -4, -4, 21, 23, GREY_HAIR[0])
    paint(m, lambda b, x, y, z: b == 'Head' and abs(x) == 3 and z in (21, 22) and y <= 1, GREY_HAIR[0])
    moustache(m, GREY_HAIR)
    disk(m, 26, 5.8, BLACK, 3.0)
    for z in range(27, 31):
        disk(m, z, 4.2, BLUE_LIGHT if z == 27 else BLACK if z % 2 else BLACK_LIGHT)
    disk(m, 31, 4.6, BLACK_LIGHT)
    return m


def night_watchman():
    coat = folds(BLUE, BLUE_DARK, 4)
    m = person(coat, folds(BROWN, BROWN_DARK), hair=GREY_HAIR, hand=LEATHER, boots=(BLACK, BLACK_LIGHT))
    skirt(m, coat, low=3)
    belt(m, LEATHER_DARK)
    cape(m, coat, BLUE_LIGHT, low=14)
    for y in (-4, 4):  # a second one over it
        m.put('Chest', -4, 4, y, y, 17, 19, lambda x, y, z: BLUE_LIGHT if z == 17 else tone(coat, x, y, z))
        rounded(m, (-4, 4), (y,), (17, 19))
    scarf(m, OCHRE, OCHRE_DARK, tail=False)
    m.put('Chest', -2, 2, -5, -5, 18, 19, lambda x, y, z: OCHRE_DARK if (x + z) % 2 else OCHRE)
    m.put('Hips', 4, 6, -6, -4, 6, 10, lambda x, y, z: BRASS_DARK if z in (6, 10) or (x != 5 and y != -5) else FLAME)  # his lantern
    m.put('Hips', 5, 5, -5, -5, 11, 11, BRASS_DARK)
    m.put('Hips', 5, 5, -4, -4, 12, 12, BRASS)
    for x, z in ((-4, 11), (-5, 10), (-5, 9), (-4, 8), (-3, 9), (-3, 10)):  # and his keys
        m.put('Hips', x, x, -4, -4, z, z, STEEL_LIGHT if z > 8 else STEEL)
    disk(m, 26, 5.6, lambda x, y, z: BLACK if math.hypot(x, y) > 4.8 else BLACK_LIGHT, 3.0)
    for s in (5, -5):
        m.put('Hat', s, s, -2, 2, 27, 27, BLACK)
    dome(m, BLACK_LIGHT, (4.4, 4.3, 4.0, 3.0))
    disk(m, 27, 4.7, BLUE_LIGHT, 3.7, only=lambda x, y: abs(x) < 5)
    beard(m, GREY_HAIR, low=20)
    m.put('Head', -2, 2, -5, -5, 20, 21, lambda x, y, z: GREY_HAIR[(x + z) % 3 == 0])
    return m


def gunslinger():
    m = person(folds(LINEN_LIGHT, LINEN), folds(BLUE, BLUE_DARK), hair=BROWN_HAIR, boots=(LEATHER_DARK, LEATHER), tall=3)
    vest = folds(BROWN, BROWN_DARK, 4)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and not (y == -2 and abs(x) <= 1), vest)
    paint(m, lambda b, x, y, z: 'Leg' in b and (abs(x) >= 3 or y == 1) and z >= 3, lambda x, y, z: LEATHER_LIGHT if abs(x) == 4 and z % 2 else LEATHER)
    for s in (1, -1):  # chaps
        m.put(dwarf._side(s) + 'LowerLeg', 5 * s, 5 * s, -1, 1, 2, 4, lambda x, y, z: LEATHER_LIGHT if y % 2 else LEATHER)
        m.put(dwarf._side(s) + 'UpperLeg', 5 * s, 5 * s, -1, 1, 5, 8, lambda x, y, z: LEATHER_LIGHT if y % 2 else LEATHER)
    belt(m, LEATHER_DARK)
    for s in (1, -1):  # two gun belts, crossed
        for x in range(-4, 5):
            z = 10 + (x * s + 4) // 4
            m.put('Hips', x, x, -4, -4, z, z, BRASS_LIGHT if x % 2 else LEATHER)
            m.put('Hips', x, x, 3, 3, z, z, BRASS_LIGHT if x % 2 else LEATHER)
        m.put('Hips', 5 * s, 6 * s, -2, 1, 7, 11, lambda x, y, z: BROWN_DARK if z >= 10 and y == 0 else LEATHER_DARK)
    m.put('Chest', 2, 4, -3, -3, 16, 18, lambda x, y, z: BRASS_LIGHT if x == 3 or z == 17 else BRASS)  # a star, given him by nobody
    m.cut(2, -3, 18), m.cut(4, -3, 18)
    scarf(m, BLUE, BLUE_LIGHT, tail=False)
    m.put('Chest', -1, 1, -4, -4, 18, 18, BLUE)
    bracers(m, LEATHER, LEATHER_DARK, 11)
    wide_hat(m, BUFF_LIGHT, BUFF, LEATHER_DARK, r=6.8, crown=(4.0, 3.9, 3.9, 3.6, 2.8), up=lambda x, y: abs(x) >= 5)
    for y in range(-2, 3):
        m.cut(0, y, 31)
    m.put('Head', -2, 2, -4, -4, 22, 22, BROWN_HAIR[0])
    for s in (2, -2):
        m.put('Head', s, s, -4, -4, 21, 21, BROWN_HAIR[1])
    stubble(m)
    return m


MARKSMEN = [('Militia Marksman', sharp_militiaman), ('Skirmisher', skirmisher), ('Captain', captain), ('Crossbowman', crossbowman),
            ('Light Horse', light_horse), ('Desert Rifle', desert_rifle), ('Snow Smock', snow_smock), ('Infiltrator', infiltrator),
            ('Gamekeeper', gamekeeper), ('Forester', forester), ('Alpine Hunter', alpine_hunter), ('Huntress', huntress),
            ('Falconer', falconer), ('Trapper', trapper), ('Brushman', brushman), ('Highland Stalker', stalker),
            ('Deadeye', deadeye), ('Watchmaker', watchmaker), ('Night Watchman', night_watchman), ('Gunslinger', gunslinger)]


if __name__ == '__main__':
    human.write_all(MARKSMEN, 'Marksman', __doc__)
