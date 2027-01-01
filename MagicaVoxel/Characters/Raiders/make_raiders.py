"""Twenty Raiders to choose from, the Freemen's assault unit: quick, hard to hit, first over the wall, and best with friends round
whoever they have picked ("a fair fight is what happens when somebody made a mistake"). On the person of ../Human, in the same blue
as the Infantry (the Militiaman, 1 in ../Infantry) and the Marksman (the Gamekeeper, 9 in ../Marksmen). The first eight are
soldiers, the next six townsfolk who mean it, the last six outlaws and wild men.

    python make_raiders.py <folder> [numbers]

Writes into the folder, for each, Raider<n>.vox, .json and .lay, as ../Infantry/make_infantry.py does.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Marksmen'))

from make_marksmen import *  # noqa: E402,F403

WOAD = (70, 104, 158)
SCAR = (236, 196, 172)


def fur(main, dark, light):
    return lambda x, y, z: (main, dark, light, main)[(x * 3 + y * 2 + z) % 4]


def front(m, x, z0, z1, color, y=-3):
    """What is worn down the front of his trunk, [x] to either side."""
    for z in range(z0, z1 + 1):
        m.put(trunk(z), -x, x, y, y, z, z, color)


def plates(m, main=STEEL, dark=STEEL_DARK, light=STEEL_LIGHT, back=True):
    """Breast and back."""
    face = lambda x, y, z: light if x == 0 else dark if abs(x) == 4 or z == 13 else main  # noqa: E731
    front(m, 4, 13, 19, face)
    rounded(m, (-4, 4), (-3,), (13, 19))
    front(m, 1, 15, 18, lambda x, y, z: light if x == 0 else main, -4)
    if back:
        front(m, 4, 13, 19, face, 3)
        rounded(m, (-4, 4), (3,), (13, 19))


def big_fists(m, main, dark, from_=12, hands=True):
    """Gauntlets wider than the arm."""
    for s in (1, -1):
        S = dwarf._side(s)
        m.put(S + 'LowerArm', from_ * s, 13 * s, -2, 2, 16, 20, lambda x, y, z: dark if abs(x) == from_ else main)
        rounded(m, (from_ * s, 13 * s), (-2, 2), (16, 20))
        if hands:
            paint(m, lambda b, x, y, z, S=S: b == S + 'Hand', main)


def bare(m, arms=True, chest=False):
    skin = lambda x, y, z: SKIN_DARK if abs(x) in (9, 12) and z == 17 else SKIN  # noqa: E731
    if arms:
        paint(m, lambda b, x, y, z: 'Arm' in b or 'Hand' in b, skin)
    if chest:
        paint(m, lambda b, x, y, z: b in ('Spine', 'Chest'), SKIN)
        for x, z in ((0, 18), (0, 17), (0, 15), (0, 14), (-2, 16), (-1, 16), (1, 16), (2, 16), (-3, 17), (3, 17), (-2, 14), (2, 14)):
            m.recolor(x, -2, z, SKIN_DARK)


def pistols(m, xs, z=11):
    """Their butts, out of a belt or a sash."""
    for x in xs:
        m.put('Hips', x, x, -5, -4, z, z + 1, lambda a, b, c: BRASS if b == -5 and c == z else BROWN if c > z else LEATHER_DARK)


# --- Soldiers ---

def stormer():
    padded = quilt(BLUE, BLUE_DARK, BLUE_LIGHT)
    m = person(padded, folds(BROWN, BROWN_DARK), hair=BLACK_HAIR)
    skirt(m, padded, low=8)
    plates(m)
    belt(m, LEATHER_DARK)
    pouch(m, 3)
    pouch(m, -4)
    shoulders(m, STEEL, STEEL_DARK, long=8)
    big_fists(m, STEEL, STEEL_DARK, hands=False)
    for s in (1, -1):
        m.put(dwarf._side(s) + 'LowerLeg', 2 * s, 3 * s, -2, -2, 2, 4, lambda x, y, z: STEEL_LIGHT if z == 4 else STEEL)
        m.put(dwarf._side(s) + 'UpperLeg', 2 * s, 3 * s, -2, -2, 5, 5, STEEL_LIGHT)
    m.put('Head', -3, 3, -4, -4, 21, 22, lambda x, y, z: STEEL_LIGHT if x == 0 else STEEL)  # a plate over his jaw
    m.put('Head', -1, 1, -5, -5, 21, 22, lambda x, y, z: STEEL_LIGHT if x == 0 else STEEL_DARK if z == 21 else STEEL)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 22, STEEL_DARK)
    kettle(m)
    m.put('Hat', -3, 3, -4, -4, 25, 25, STEEL_DARK)
    return m


def trench_raider():
    m = person(folds(BLUE, BLUE_DARK), folds(DRAB, DRAB_DARK), hair=BROWN_HAIR, hand=LEATHER_DARK, tall=1)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and z >= 2, lambda x, y, z: DRAB_LIGHT if z % 2 else DRAB_DARK)
    hide = folds(LEATHER, LEATHER_DARK, 4)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest'), hide)
    skirt(m, hide, low=8)
    belt(m, LEATHER_DARK)
    for s in (1, -1):  # a bag of bombs either side, their handles up
        m.put('Chest', 1 * s, 4 * s, -4, -3, 16, 18, lambda x, y, z: BUFF_DARK if z == 18 or abs(x) == 1 else BUFF)
        m.put('Spine', 1 * s, 4 * s, -4, -3, 14, 15, lambda x, y, z: BUFF_DARK if abs(x) == 1 or z == 14 else BUFF)
        for x in (2, 3, 4):
            m.put('Chest', x * s, x * s, -4 if x == 3 else -3, -4 if x == 3 else -3, 19, 20 if x == 3 else 19, BROWN_LIGHT if x == 3 else BROWN)
        m.put('Chest', 3 * s, 3 * s, -2, 2, 20, 20, BUFF_DARK)
    collar(m, BLUE_LIGHT)
    bracers(m, LEATHER, LEATHER_DARK, 11)
    m.put('Hips', -6, -5, -1, 0, 4, 11, lambda x, y, z: STEEL_LIGHT if z in (5, 7) and (x + y) % 2 else BROWN_DARK if z < 9 else BROWN)  # his club
    for x, z in ((-2, 23), (-1, 23), (1, 22), (2, 23), (-2, 22), (2, 21), (0, 21), (-1, 21)):
        m.recolor(x, -3, z, BLACK_LIGHT)
    disk(m, 26, 6.0, lambda x, y, z: SLATE_DARK if math.hypot(x, y) > 5.1 else SLATE, 3.0)
    dome(m, lambda x, y, z: BLUE if (x + 2 * y) % 7 < 2 else SLATE, (4.5, 3.9, 2.4), light=SLATE_LIGHT)
    return m


def breacher():
    padded = quilt(BLUE, BLUE_DARK, BLUE_LIGHT)
    m = person(padded, padded, hair=BLACK_HAIR, hand=LEATHER_DARK, boots=(BLACK, BLACK_LIGHT))
    iron = lambda x, y, z: STEEL_LIGHT if abs(x) in (1, 3) and z % 3 == 0 else BLACK_LIGHT if z % 3 == 1 else STEEL_DARK  # noqa: E731
    skirt(m, padded, low=4)
    paint(m, lambda b, x, y, z: 'Front' in b and abs(x) <= 4 or b == 'Hips' and y <= -3, iron)
    front(m, 4, 13, 19, iron)
    front(m, 4, 13, 19, padded, 3)
    front(m, 3, 13, 18, iron, -4)
    belt(m, LEATHER_DARK, STEEL_LIGHT)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 9 * s, -3, 3, 20, 20, lambda x, y, z: STEEL_LIGHT if abs(x) == 9 or abs(y) == 3 else STEEL)
        m.put(P, 5 * s, 8 * s, -2, 2, 21, 21, STEEL)
        for y in (-3, 3):
            m.put(P, 5 * s, 9 * s, y, y, 17, 19, lambda x, y, z: STEEL_LIGHT if z == 17 else STEEL_DARK)
    big_fists(m, LEATHER, LEATHER_DARK, 11)
    shell(m, 21, 27, padded)
    dome(m, padded, (3.9, 3.0), z=28, light=BLUE_LIGHT)
    m.put('Hat', -4, 4, -5, -5, 20, 28, lambda x, y, z: BLACK if z == 24 and 0 < abs(x) <= 2 else STEEL_LIGHT if abs(x) == 4 or z in (20, 28) else STEEL)
    rounded(m, (-4, 4), (-5,), (20, 28))
    m.put('Hat', -4, 4, -4, -4, 21, 28, STEEL_DARK)
    for s in (5, -5):  # hinged at the sides
        m.put('Hat', s, s, -4, -1, 24, 25, STEEL)
    for x, z in ((-3, 27), (3, 27), (-3, 21), (3, 21), (-1, 21), (1, 21)):
        m.recolor(x, -5, z, BLACK_LIGHT)
    for x in (-2, -1, 1, 2):
        m.put('Hat', x, x, -4, -4, 24, 24, BLACK)
    return m


def mitre_cap():
    coat = folds(BLUE, BLUE_DARK, 4)
    m = person(coat, folds(WHITE, LINEN, 4), hair=BROWN_HAIR, boots=(BLACK, BLACK_LIGHT), tall=4)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and abs(x) == 4 and z > 1 and z % 2 == 0 and y == 0, BRASS_LIGHT)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 2, lambda x, y, z: WHITE if x == 0 else BRASS_LIGHT if abs(x) == 2 and z % 2 else OCHRE)
    skirt(m, coat, lambda x, y, z: OCHRE if abs(x) <= 2 else tone(coat, x, y, z), low=5, open_=2)
    belt(m, WHITE)
    collar(m, WHITE)
    cuffs(m, OCHRE)
    strap(m, 1, WHITE, wide=3)
    m.put('Hips', -7, -5, -2, 2, 6, 11, lambda x, y, z: BLACK if z >= 9 else BLACK_LIGHT)  # his bag of grenades
    m.put('Hips', -6, -6, -3, -3, 9, 10, BRASS_LIGHT)
    for s in (1, -1):
        m.put(dwarf._side(s) + 'Pauldron', 5 * s, 8 * s, -2, 2, 20, 20, lambda x, y, z: WHITE if abs(x) % 2 else BLUE)
    shell(m, 26, 26, OCHRE)
    for i, r in enumerate((4.2, 3.9, 3.3, 2.5)):  # the bag of it, up behind the plate
        disk(m, 27 + i, r, OCHRE_DARK if i % 2 else OCHRE, y0=0.4)
    for z, wide in zip(range(25, 32), (4, 4, 4, 4, 3, 2, 1)):
        m.put('Hat', -wide, wide, -5, -5, z, z, lambda x, y, c, w=wide: BRASS_LIGHT if abs(x) == w or c in (25, 31) else BLUE)
        if z >= 27:
            m.put('Hat', -wide, wide, -4, -4, z, z, BLUE_DARK)
    for x, z in ((-1, 26), (0, 26), (1, 26), (-1, 27), (0, 27), (1, 27), (0, 28), (-1, 29), (1, 29), (0, 30)):  # a bomb, burning
        m.recolor(x, -5, z, FLAME if z >= 28 else WHITE if (x, z) == (-1, 27) else STEEL)
    m.put('Hat', 0, 0, 0, 0, 31, 31, WHITE)
    moustache(m, BROWN_HAIR)
    return m


def sapper():
    m = person(folds(BLUE, BLUE_DARK, 5), folds(BLUE_DARK, NAVY), hair=BLACK_HAIR, boots=(BLACK, BLACK_LIGHT))
    skirt(m, folds(BLUE, BLUE_DARK, 5), low=5)
    apron = lambda x, y, z: BUFF if (x + z) % 7 == 0 else BUFF_LIGHT  # noqa: E731
    paint(m, lambda b, x, y, z: 'Front' in b and y <= -3 or b == 'Hips' and y <= -3, apron)
    front(m, 3, 13, 18, apron)
    belt(m, LEATHER)
    strap(m, 1, WHITE)
    strap(m, -1, WHITE)
    m.put('Chest', 0, 0, -4, -4, 16, 16, BRASS_LIGHT)
    big_fists(m, BUFF_LIGHT, BUFF, 11)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 8 * s, -2, 2, 20, 20, lambda x, y, z: OCHRE_LIGHT if (x + y) % 2 else OCHRE)
        for y in (-2, 0, 2):
            m.put(P, 9 * s, 9 * s, y, y, 19, 20, OCHRE)
    bear = fur(BLACK, (42, 38, 40), BLACK_LIGHT)
    shell(m, 25, 28, bear, open_=True)
    m.put('Hat', -3, 3, -5, -4, 26, 30, bear)
    for z, r in ((27, 5.4), (28, 5.5), (29, 5.4), (30, 4.8), (31, 3.6)):
        disk(m, z, r, bear)
    m.put('Hat', 5, 6, -1, 0, 26, 30, lambda x, y, z: WHITE if z == 30 else BLUE_LIGHT)
    beard(m, BLACK_HAIR, low=20)
    m.put('Head', -2, 2, -5, -5, 17, 21, lambda x, y, z: BLACK_HAIR[(x + z) % 3 == 0])
    for x in (-2, 2):
        for z in (17, 18):
            m.cut(x, -5, z)
    return m


def cuirassier():
    m = person(folds(BLUE, BLUE_DARK), folds(WHITE, LINEN, 4), hair=BLACK_HAIR, hand=WHITE, boots=(BLACK, BLACK_LIGHT), tall=4)
    for s in (1, -1):  # boots to over the knee
        m.put(dwarf._side(s) + 'UpperLeg', s, 4 * s, -2, 1, 5, 6, lambda x, y, z: BLACK_LIGHT if z == 6 else BLACK)
    skirt(m, folds(BLUE, BLUE_DARK), low=9)
    plates(m, STEEL_LIGHT, STEEL, WHITE)
    for s in (1, -1):  # scaled straps over his shoulders
        m.put('Chest', 3 * s, 3 * s, -3, 3, 20, 20, lambda x, y, z: BRASS if y % 2 else BRASS_LIGHT)
        m.recolor(3 * s, -3, 19, BRASS)
    collar(m, OCHRE)
    cuffs(m, OCHRE)
    belt(m, folds(OCHRE, OCHRE_DARK, 2), None, wide=1)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 5 * s, 8 * s, -2, 2, 20, 20, OCHRE_LIGHT)
        for y in (-2, 0, 2):
            m.put(P, 9 * s, 9 * s, y, y, 18, 20, OCHRE)
    shell(m, 25, 26, fur(BLACK, BLACK, BLACK_LIGHT), open_=True)
    m.put('Hat', -3, 3, -5, -5, 26, 26, STEEL_LIGHT)
    dome(m, STEEL_LIGHT, (4.4, 4.1, 3.2), light=WHITE)
    m.put('Hat', 0, 0, -4, 4, 29, 30, BRASS)
    m.put('Hat', 0, 0, -3, 4, 31, 31, BRASS_LIGHT)
    m.put('Hat', 0, 0, -5, -5, 28, 30, BRASS_LIGHT)
    m.put('Hat', -1, 1, 5, 6, 18, 30, lambda x, y, z: BLUE_LIGHT if z == 30 else BLACK if (x + z) % 3 else BLACK_LIGHT)  # horsehair
    m.put('Hat', -5, -5, -1, -1, 27, 31, lambda x, y, z: WHITE if z == 31 else BLUE_LIGHT)
    moustache(m, BLACK_HAIR)
    return m


def hussar():
    frogs = lambda x, y, z: BRASS_LIGHT if y == -2 and z % 2 and abs(x) <= 3 else BRASS if y == -2 and x == 0 else BLUE_DARK if (x + y) % 5 == 0 else BLUE  # noqa: E731
    m = person(frogs, lambda x, y, z: OCHRE if abs(x) == 4 and y == 0 else GREY_DARK if (x + y) % 3 == 0 else GREY, hair=FAIR_HAIR, sleeve=folds(BLUE, BLUE_DARK, 5),
               boots=(BLACK, BLACK_LIGHT))
    cuffs(m, BRASS_LIGHT)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and z == 4 and x in (2, -2) and y == -1, BRASS_LIGHT)
    collar(m, BRASS)
    belt(m, folds(OCHRE, WHITE, 2), None, wide=2)
    pelt = fur(FUR, FUR_DARK, FUR_LIGHT)
    lace = lambda x, y, z: BRASS_LIGHT if z % 2 and abs(x) % 5 else BLUE_DARK  # noqa: E731
    m.put('LeftPauldron', 4, 9, -3, 3, 20, 20, lambda x, y, z: pelt(x, y, z) if abs(y) == 3 or x in (4, 9) else BLUE_DARK)  # a second jacket, hung from one shoulder
    for y in (-3, 3):
        m.put('LeftPauldron', 5, 9, y, y, 14, 19, lambda x, y, z: pelt(x, y, z) if z == 14 or x in (5, 9) else lace(x, y, z))
    m.put('LeftPauldron', 9, 9, -2, 2, 15, 19, pelt)
    m.put('Chest', 0, 4, 3, 4, 13, 20, lambda x, y, z: pelt(x, y, z) if z in (13, 20) or x == 0 else lace(x, y, z))
    over(m, 2, -3, 19, BRASS), over(m, 1, -3, 19, BRASS), over(m, 0, -3, 19, BRASS)
    m.put('Hips', 5, 6, -1, 2, 6, 10, lambda x, y, z: BRASS_LIGHT if y in (-1, 2) or z in (6, 10) else BLUE)  # and a satchel, for show
    shell(m, 26, 26, pelt)
    for z in range(27, 31):
        disk(m, z, 4.7, pelt)
    disk(m, 31, 4.0, BLUE_LIGHT)
    m.put('Hat', -5, -5, -1, 1, 24, 30, lambda x, y, z: BRASS if z == 24 else BLUE_LIGHT)
    m.put('Hat', 1, 1, -5, -5, 28, 31, lambda x, y, z: WHITE if z > 28 else BRASS)
    moustache(m, FAIR_HAIR)
    for s in (3, -3):
        m.put('Head', s, s, -4, -4, 23, 23, FAIR_HAIR[0])
    return m


def doorkicker():
    m = person(folds(BLUE, BLUE_DARK, 5), folds(GREY_DARK, BLACK_LIGHT, 4), hair=BLACK_HAIR, hand=BLACK, boots=(BLACK, BLACK_LIGHT))
    for y in (-3, 3):
        front(m, 4, 13, 18, lambda x, y, z: SLATE_DARK if z in (13, 18) or abs(x) == 4 else SLATE, y)
        rounded(m, (-4, 4), (y,), (13, 18))
    for s in (1, -1):
        m.put('Chest', 3 * s, 3 * s, -3, 3, 19, 20, SLATE_DARK)
        m.put(dwarf._side(s) + 'LowerLeg', s, 4 * s, -2, -2, 4, 4, BLACK)
        m.put(dwarf._side(s) + 'UpperLeg', s, 4 * s, -2, -2, 5, 6, lambda x, y, z: BLACK_LIGHT if z == 6 else BLACK)
        m.put(dwarf._side(s) + 'LowerArm', 10 * s, 10 * s, -2, 2, 16, 20, BLACK)
        rounded(m, (10 * s,), (-2, 2), (16, 20))
    for x in (-4, -1, 2):
        m.put('Spine', x, x + 1, -4, -4, 13, 15, lambda a, b, c: SLATE_LIGHT if c == 15 else SLATE_DARK)
    m.put('Chest', -3, 3, -4, -4, 17, 17, WHITE)
    belt(m, BLACK, STEEL)
    pouch(m, 3, BLACK, BLACK_LIGHT)
    pouch(m, -4, BLACK, BLACK_LIGHT)
    m.put('RightUpperLeg', -5, -5, -1, 1, 6, 9, BLACK)
    paint(m, lambda b, x, y, z: b == 'Head' and not (z == 24 and y == -3 and abs(x) <= 2), BLACK)
    m.put('Head', 0, 0, -4, -4, 23, 23, BLACK_LIGHT)
    m.put('Neck', -2, 2, -2, 2, 20, 20, BLACK)
    shell(m, 25, 27, lambda x, y, z: BLUE_DARK if z == 25 else BLUE)
    for s in (4, -4):
        m.put('Hat', s, s, -1, 2, 23, 24, BLUE_DARK)
    dome(m, BLUE, (4.2, 3.2), z=28, light=BLUE_LIGHT)
    goggles(m, BLACK, GLASS, GLASS_LIGHT, 26)
    return m


# --- Townsfolk who mean it ---

def fire_brigade():
    wool = folds(BLUE_DARK, NAVY, 4)
    m = person(wool, folds(GREY_DARK, BLACK_LIGHT), hair=RED_HAIR, hand=LEATHER, boots=(BLACK, BLACK_LIGHT))
    skirt(m, wool, lambda x, y, z: OCHRE_LIGHT if z == 5 else tone(wool, x, y, z), low=4)
    front(m, 3, 13, 19, lambda x, y, z: BRASS_LIGHT if abs(x) == 2 and z % 2 == 0 else BLUE if abs(x) <= 2 else BLUE_DARK)
    belt(m, LEATHER, BRASS_LIGHT, wide=2)
    collar(m, OCHRE)
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) == 12, OCHRE_LIGHT)
    hose = lambda x, y, z: LINEN_DARK if (x + z) % 3 == 0 else LINEN_LIGHT  # noqa: E731
    strap(m, 1, hose, wide=3, low=12)
    m.put('Hips', -7, -5, -2, 2, 8, 12, lambda x, y, z: hose(x, y, z) if abs(y) == 2 or z in (8, 12) else BLUE_DARK)
    rounded(m, (-7, -5), (-2, 2), (8, 12))
    m.put('Hips', -7, -6, -4, -3, 9, 9, BRASS)
    disk(m, 26, 5.4, BRASS_DARK, 3.0)
    disk(m, 25, 5.4, BRASS_DARK, 3.9, only=lambda x, y: y >= 2)
    m.put('Hat', -4, 4, 5, 6, 24, 24, BRASS_DARK)
    dome(m, BRASS, (4.4, 4.2, 3.4), light=BRASS_LIGHT)
    m.put('Hat', 0, 0, -4, 5, 29, 30, BRASS_LIGHT)
    m.put('Hat', 0, 0, -3, 3, 31, 31, BRASS)
    m.put('Hat', -1, 1, -5, -5, 27, 30, lambda x, y, z: BLUE_LIGHT if x == 0 and z in (28, 29) else BRASS_LIGHT)
    moustache(m, RED_HAIR)
    for s in (3, -3):
        m.put('Head', s, s, -4, -4, 21, 22, RED_HAIR[0])
    paint(m, lambda b, x, y, z: b == 'Head' and abs(x) == 3 and z in (22, 23) and y <= 0, RED_HAIR[0])
    return m


def butcher():
    m = person(folds(WHITE, SNOW_DARK), folds(GREY_DARK, BLACK_LIGHT), hair=BLACK_HAIR, forearm=SKIN, boots=(BLACK, BLACK_LIGHT))
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) == 10, WHITE)
    for s in (1, -1):  # arms like hams
        m.put(dwarf._side(s) + 'LowerArm', 11 * s, 13 * s, -2, 1, 16, 19, lambda x, y, z: SKIN_DARK if z == 16 else SKIN)
        rounded(m, (13 * s,), (-2,), (16, 19))
    stripes = lambda x, y, z: WHITE if x % 2 else BLUE  # noqa: E731
    skirt(m, stripes, low=4, flare=0)
    for at in [p for p, b in m.bones.items() if b.startswith('Back') or b == 'Hips' and p[1] >= 3]:
        m.cut(*at)
    front(m, 4, 13, 18, stripes)
    front(m, 3, 12, 15, stripes, -4)  # and what is under it
    for s in (1, -1):
        m.put('Chest', 2 * s, 2 * s, -3, 3, 19, 20, BLUE)
        for z in range(13, 20):
            x = 2 - (19 - z) // 2
            m.put(trunk(z), x * s, x * s, 3, 3, z, z, BLUE)
    m.put('Hips', -4, 4, 3, 3, 12, 12, BLUE)
    m.put('Hips', -1, 1, 4, 4, 9, 12, lambda x, y, z: BLUE if z == 12 or x else None)
    for at in [p for p, c in m.colors.items() if c is None]:
        m.cut(*at)
    m.put('Hips', -4, 4, -5, -5, 12, 12, LEATHER)
    for s in (5, -5):
        m.put('Hips', s, s, -4, 2, 12, 12, LEATHER)
    m.put('Hips', 5, 5, -4, -1, 7, 10, lambda x, y, z: STEEL_LIGHT if z == 7 else STEEL)  # the tool of the trade
    m.put('Hips', 5, 5, -2, -1, 11, 13, BROWN)
    collar(m, WHITE)
    m.put('Chest', -1, 1, -4, -4, 19, 19, BLACK)
    disk(m, 26, 6.2, lambda x, y, z: STRAW_DARK if math.hypot(x, y) > 5.3 else STRAW, 3.0)
    disk(m, 27, 4.6, BLUE)
    disk(m, 28, 4.6, STRAW)
    disk(m, 29, 4.5, lambda x, y, z: STRAW_DARK if (x + y) % 3 == 0 else STRAW)
    moustache(m, BLACK_HAIR)
    for s in (3, -3):
        m.put('Head', s, s, -4, -4, 21, 23, BLACK_HAIR[0])
    return m


def bareknuckle():
    check = lambda x, y, z: BROWN_LIGHT if (x + y) % 3 == 0 or z % 3 == 0 else BROWN  # noqa: E731
    vest = lambda x, y, z: BLUE if z % 2 else LINEN_LIGHT  # noqa: E731
    m = person(vest, check, hair=RED_HAIR, sleeve=SKIN, boots=(BLACK, BLACK_LIGHT), tall=2)
    bare(m)
    for s in (1, -1):
        S = dwarf._side(s)
        m.put(S + 'UpperArm', 6 * s, 8 * s, -2, 1, 17, 20, lambda x, y, z: SKIN if z > 17 else SKIN_DARK)
        rounded(m, (6 * s, 8 * s), (-2,), (17, 20))
        m.put(S + 'UpperArm', 5 * s, 5 * s, -1, 1, 17, 19, vest)
        m.put(S + 'LowerArm', 12 * s, 13 * s, -1, 1, 17, 19, lambda x, y, z: LINEN_DARK if (x + z) % 2 else LINEN_LIGHT)
        m.put(S + 'Hand', 14 * s, 15 * s, -1, 1, 17, 19, lambda x, y, z: LINEN_LIGHT if abs(x) == 14 else SKIN)
        for z in range(13, 20):
            m.recolor(3 * s, -2, z, LEATHER_DARK)
            m.recolor((1 if z < 17 else 3) * s, 2, z, LEATHER_DARK)
    belt(m, folds(OCHRE, OCHRE_DARK, 2), None, wide=1)
    m.put('Hips', 5, 5, -2, -1, 8, 12, lambda x, y, z: OCHRE_DARK if z % 2 else OCHRE)
    m.recolor(1, -3, 25, SCAR), m.recolor(2, -3, 23, SKIN_DARK)
    m.recolor(1, -3, 23, (150, 110, 112))  # he has had better mornings
    disk(m, 26, 5.4, lambda x, y, z: BLACK, 3.0)
    for s in (5, -5):
        m.put('Hat', s, s, -2, 2, 27, 27, BLACK)
    dome(m, BLACK_LIGHT, (4.4, 4.3, 3.9, 2.8), light=GREY_DARK)
    disk(m, 27, 4.7, BLUE, 3.7, only=lambda x, y: abs(x) < 5)
    m.put('Head', -3, 3, -4, -4, 22, 22, RED_HAIR[0])
    for s in (3, -3):
        m.put('Head', s, s, -4, -4, 23, 23, RED_HAIR[1])
    m.recolor(0, -4, 22, RED_HAIR[1])
    return m


def scarecrow():
    patches = lambda x, y, z: OCHRE_DARK if (x, z) in ((2, 14), (3, 14), (2, 15), (3, 15)) else NAVY if (x + y) % 3 == 0 else BLUE_DARK  # noqa: E731
    m = person(patches, folds(BROWN_DARK, (66, 52, 40)), hair=(BUFF, BUFF_DARK), hand=LEATHER_DARK, boots=(BOOT, BOOT_DARK))
    straw = lambda x, y, z: STRAW if (x * 3 + y + z) % 2 else STRAW_DARK  # noqa: E731
    skirt(m, patches, low=5)
    for (x, y, z) in [p for p, b in m.bones.items() if 'Hem' in b and p[2] == 5 and (p[0] * 2 + p[1]) % 3 == 0]:
        m.cut(x, y, z)
    twist = lambda x, y, z: BUFF_DARK if (x + z) % 2 else BUFF_LIGHT  # noqa: E731
    belt(m, twist, None)
    m.put('Hips', -2, -1, -4, -4, 8, 12, lambda x, y, z: BUFF_LIGHT if (x + z) % 2 else BUFF_DARK)
    sack = lambda x, y, z: BUFF_DARK if (x + z) % 4 == 0 else BUFF  # noqa: E731
    paint(m, lambda b, x, y, z: b == 'Head', sack)
    m.put('Head', 0, 0, -4, -4, 23, 23, BUFF_DARK)
    for x, z, c in ((-2, 24, BLACK), (-1, 24, BLACK), (-2, 25, BLACK), (-1, 25, BLACK), (1, 24, BLACK), (2, 24, BLACK), (1, 25, BLACK), (2, 25, BLACK)):
        m.recolor(x, -3, z, c)
    for x in range(-3, 4):  # sewn shut, and smiling
        m.recolor(x, -3, 22 if abs(x) > 1 else 21, BLACK_LIGHT)
    for x in (-2, 0, 2):
        m.put('Head', x, x, -4, -4, 21, 22, BLACK)
    m.put('Chest', -4, 4, -4, 3, 20, 20, straw)
    rounded(m, (-4, 4), (-4, 3), (20,))
    for x in (-3, -1, 2):
        m.put('Chest', x, x, -4, -4, 18, 19, straw)
    for s in (1, -1):
        m.put(dwarf._side(s) + 'LowerArm', 13 * s, 13 * s, -2, 2, 16, 20, straw)
        rounded(m, (13 * s,), (-2, 2), (16, 20))
        for y in (-1, 1):
            m.put(dwarf._side(s) + 'Hand', 14 * s, 14 * s, 2 * y, 2 * y, 18, 18, STRAW)
        m.put(dwarf._side(s) + 'LowerLeg', s, 4 * s, -2, -2, 4, 4, straw)
    disk(m, 26, 6.4, lambda x, y, z: BROWN_DARK if (x * 2 + y) % 5 == 0 else BROWN, 3.0, only=lambda x, y: (x * 7 + y * 5) % 11 or math.hypot(x, y) < 5.4)
    for i, (r, x0) in enumerate(((4.3, 0), (3.7, 0.3), (3.0, 0.8), (2.3, 1.6), (1.5, 2.8))):
        disk(m, 27 + i, r, BLUE if i == 0 else BROWN_DARK if i % 2 else BROWN, x0=x0)
    m.put('Hat', 4, 5, 0, 0, 29, 30, BROWN)
    m.put('Hat', -3, -2, -4, -4, 28, 28, OCHRE)
    return m


def bottle_thrower():
    m = person(folds(BROWN, BROWN_DARK), folds(DRAB, DRAB_DARK), hair=RED_HAIR, hand=LEATHER, boots=(BLACK, BLACK_LIGHT))
    paint(m, lambda b, x, y, z: b == 'Chest' and z >= 18, folds(BLUE, BLUE_DARK))
    skirt(m, folds(BROWN, BROWN_DARK), lambda x, y, z: BLACK_LIGHT if z == 6 and (x + y) % 2 else BROWN_DARK, low=6, flare=0)
    belt(m, LEATHER, BRASS, wide=1)
    strap(m, 1, LEATHER_DARK, wide=2)

    def bottle(bone, x, y, z):
        m.put(bone, x, x + 1, y - 1, y, z, z + 2, lambda a, b, c: GLASS_LIGHT if a == x and c == z + 2 else GLASS)
        m.put(bone, x, x, y, y, z + 3, z + 3, GLASS)
        m.put(bone, x, x, y, y, z + 4, z + 4, WHITE)
    for x in (-5, -2, 2, 4):
        bottle('Hips', x, -4, 7)
    bottle('Chest', 2, -4, 15)
    bottle('Spine', -2, -4, 13)
    hood(m, folds(BLUE, BLUE_DARK, 4), BLUE_DARK, tail=4)
    scarf(m, OCHRE, OCHRE_DARK, tail=False)
    m.put('Head', -2, 2, -4, -4, 21, 23, lambda x, y, z: BLACK_LIGHT if (x + z) % 4 == 0 else OCHRE if (x + z) % 2 else OCHRE_DARK)
    m.put('Hat', -2, 2, -4, -4, 24, 25, lambda x, y, z: BRASS_DARK if x == 0 or z == 25 else GLASS_LIGHT)
    bracers(m, LEATHER, LEATHER_DARK, 11)
    return m


def outrider():
    hide = folds(LEATHER, LEATHER_DARK, 4)
    m = person(hide, folds(BLUE, BLUE_DARK), hair=BROWN_HAIR, hand=LEATHER_DARK, boots=(LEATHER_DARK, LEATHER))
    for s in (1, -1):  # breeches cut wide for the saddle
        m.put(dwarf._side(s) + 'UpperLeg', 5 * s, 5 * s, -1, 1, 6, 9, folds(BLUE, BLUE_DARK))
        m.put(dwarf._side(s) + 'LowerLeg', 2 * s, 3 * s, -2, -2, 2, 4, LEATHER)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and x == 1, BRASS_LIGHT)
    skirt(m, hide, low=10)
    belt(m, LEATHER_DARK, BRASS)
    pouch(m, 2)
    wool = fur(LINEN_LIGHT, LINEN, WHITE)
    m.put('Chest', -4, 4, -3, 3, 19, 20, wool)
    rounded(m, (-4, 4), (-3, 3), (19, 20))
    big_fists(m, LEATHER_LIGHT, LEATHER, 11, hands=False)
    m.put('Chest', -3, 3, -3, 3, 21, 21, BLUE)
    rounded(m, (-3, 3), (-3, 3), (21,))
    m.put('Head', -2, 2, -4, -4, 21, 22, lambda x, y, z: BLUE_DARK if (x + z) % 3 == 0 else BLUE_LIGHT)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 22, BLUE)
    for i in range(9):  # the ends of it, streaming
        y = 4 + min(i, 5) // 2
        m.put('Chest', 1, 3, y, y, 20 - i, 20 - i, lambda x, y, z: WHITE if i == 8 else BLUE_LIGHT if (x + z) % 3 else BLUE)
        if i < 6:
            m.put('Chest', -2, -1, y, y, 20 - i, 20 - i, lambda x, y, z: WHITE if i == 5 else BLUE)
    shell(m, 21, 27, hide, open_=True)
    m.put('Hat', -3, 3, -4, -4, 26, 27, LEATHER)
    dome(m, LEATHER, (4.0, 3.0), z=28, light=LEATHER_LIGHT)
    for y in range(-3, 4):
        m.put('Hat', 0, 0, y, y, 28, 28, LEATHER_LIGHT)
    goggles(m, BRASS_DARK, GLASS, GLASS_LIGHT, 24)
    return m


# --- Outlaws and wild men ---

def highwayman():
    coat = folds(BLACK_LIGHT, BLACK, 4)
    m = person(coat, folds(BUFF_LIGHT, BUFF, 4), hair=FAIR_HAIR, hand=BLACK, boots=(BLACK, BLACK_LIGHT))
    for s in (1, -1):
        m.put(dwarf._side(s) + 'UpperLeg', s, 4 * s, -2, 1, 5, 5, LEATHER)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 2, lambda x, y, z: BRASS_LIGHT if x == 0 and z % 2 else BLUE if abs(x) < 2 else STEEL_LIGHT)
    skirt(m, coat, low=4, open_=2)
    belt(m, folds(BLUE_LIGHT, BLUE, 2), None, wide=2)
    pistols(m, (-3, 3))
    cape(m, folds(BLUE, BLUE_DARK, 4), STEEL_LIGHT, low=17)
    for z in (17, 18, 19):
        for x in (-1, 0, 1):
            m.cut(x, -3, z)
    m.put('Chest', -4, 4, 3, 4, 6, 20, lambda x, y, z: BLUE_DARK if (x + y) % 4 == 0 else BLUE)  # to his heels, behind
    rounded(m, (-4, 4), (3, 4), (6,))
    m.put('Chest', -1, 1, -4, -3, 16, 19, lambda x, y, z: LINEN if (x + z) % 2 else WHITE)  # lace
    cuffs(m, WHITE, 13)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 23 and y <= 2, BLUE)  # a kerchief to the eyes
    m.put('Head', -2, 2, -4, -4, 21, 23, lambda x, y, z: BLUE_LIGHT if z == 23 or abs(x) == 2 else BLUE)
    m.put('Head', -1, 1, -4, -4, 20, 20, BLUE_LIGHT)
    tricorne(m, BLACK, STEEL_LIGHT)
    m.put('Hat', -5, -4, -3, -2, 28, 29, BLUE_LIGHT)
    m.put('Hat', -1, 1, 4, 4, 21, 24, lambda x, y, z: BLUE_LIGHT if z == 22 else FAIR_HAIR[z % 2])
    return m


def buccaneer():
    m = person(lambda x, y, z: BLUE if z % 2 else LINEN_LIGHT, lambda x, y, z: SKIN if z <= 3 + (x + y) % 2 else DRAB_DARK if (x + y) % 3 == 0 else DRAB,
               hair=BLACK_HAIR, boots=(BLACK, BLACK_LIGHT), tall=1)
    vest = folds(BROWN, BROWN_DARK, 4)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and not (y == -2 and abs(x) <= 2), vest)
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) >= 11, SKIN)
    m.recolor(12, 0, 19, BLUE), m.recolor(12, -1, 18, BLUE), m.recolor(11, -1, 18, BLUE)
    skirt(m, vest, low=9, open_=2)
    belt(m, folds(OCHRE, OCHRE_DARK, 2), BRASS_LIGHT, wide=2)
    m.put('Hips', 5, 6, -3, -2, 6, 12, lambda x, y, z: OCHRE_LIGHT if z == 12 else OCHRE_DARK if z % 2 else OCHRE)
    strap(m, 1, LEATHER, wide=2)
    for x, z in ((1, 17), (-2, 14)):
        m.put(trunk(z), x, x + 1, -4, -4, z, z + 1, lambda a, b, c, z=z: BRASS if c == z else BROWN_LIGHT)
    pistols(m, (-4,))
    dots = lambda x, y, z: WHITE if (x + 2 * y + 3 * z) % 7 == 0 else BLUE  # noqa: E731
    shell(m, 26, 27, dots)
    disk(m, 28, 3.9, dots)
    m.put('Hat', 3, 4, 4, 5, 21, 27, lambda x, y, z: BLUE_LIGHT if z == 27 else BLUE_DARK if (x + z) % 3 == 0 else BLUE)
    m.put('Hat', 2, 5, 5, 5, 26, 27, BLUE_LIGHT)
    m.recolor(1, -3, 24, BLACK)
    m.put('Head', 1, 2, -4, -4, 24, 24, BLACK)
    m.recolor(-3, 0, 22, BRASS_LIGHT), m.put('Head', -4, -4, 0, 0, 22, 22, BRASS_LIGHT)
    beard(m, BLACK_HAIR, low=20)
    for x in (-2, 0, 2):  # in three tails, tied
        m.put('Head', x, x, -5, -5, 17, 20, lambda a, b, z: OCHRE_LIGHT if z == 18 else BLACK_HAIR[0])
    m.recolor(1, -3, 22, BRASS_LIGHT)
    return m


def swashbuckler():
    m = person(folds(LINEN_LIGHT, LINEN), folds(BROWN_DARK, (66, 52, 40)), hair=BLACK_HAIR, hand=BUFF, boots=(LEATHER_DARK, LEATHER))
    for s in (1, -1):  # boots past the knee, turned down
        m.put(dwarf._side(s) + 'UpperLeg', s, 4 * s, -2, 1, 5, 7, lambda x, y, z: LEATHER if z >= 6 else LEATHER_DARK)
        m.put(dwarf._side(s) + 'UpperArm', 7 * s, 9 * s, -2, 2, 16, 20, folds(LINEN_LIGHT, LINEN))
        rounded(m, (7 * s, 9 * s), (-2, 2), (16, 20))
    corset = folds(BLUE, BLUE_DARK, 4)
    paint(m, lambda b, x, y, z: b == 'Spine' or b == 'Chest' and z <= 17, corset)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and z <= 17 and y == -2 and x == 0, lambda x, y, z: BRASS_LIGHT if z % 2 else BLUE_DARK)
    for y in range(-2, 3):
        for z in (13, 14, 15):
            m.cut(4, y, z), m.cut(-4, y, z)
    skirt(m, corset, low=8, open_=2)
    belt(m, folds(OCHRE, OCHRE_DARK, 2), BRASS_LIGHT, wide=2)
    m.put('Hips', -6, -5, -3, -2, 6, 12, lambda x, y, z: OCHRE_LIGHT if z == 12 else OCHRE_DARK if z % 2 else OCHRE)
    pistols(m, (3,))
    strap(m, -1, LEATHER, BRASS_LIGHT)
    big_fists(m, BUFF, BUFF_LIGHT, 11, hands=False)
    drape = lambda x, y, z: OCHRE if z == 13 or x == 9 else BLUE_DARK if (x + y) % 3 == 0 else BLUE  # noqa: E731
    m.put('LeftPauldron', 4, 9, -3, 3, 20, 20, drape)  # half a cloak
    for y in (-3, 3):
        m.put('LeftPauldron', 6, 9, y, y, 16, 19, lambda x, y, z: OCHRE if z == 16 or x == 9 else BLUE)
    m.put('Chest', 0, 4, 3, 4, 10, 20, lambda x, y, z: OCHRE if z == 10 or x == 0 else BLUE_DARK if (x + y) % 3 == 0 else BLUE)
    m.put('Chest', 0, 3, -3, -3, 19, 19, OCHRE)
    long_hair(m, BLACK_HAIR)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 22 and y == -3 and abs(x) == 1, SKIN)
    for s in (1, -1):
        m.recolor(2 * s, -3, 24, BLACK_HAIR[1])
        m.put('Hat', 3 * s, 4 * s, -3, -2, 18, 22, lambda x, y, z: BLACK_HAIR[(x + z) % 3 == 0])
    wide_hat(m, BLUE_DARK, NAVY, OCHRE, r=6.8, up=lambda x, y: x >= 4)
    feather(m, [(5, -3, 29), (5, -2, 30), (5, -1, 31), (5, 0, 31), (5, 1, 31), (5, 2, 31), (5, 3, 30), (5, 4, 30), (5, 5, 29), (5, 6, 28), (5, 7, 27)], WHITE, LINEN)
    feather(m, [(4, -2, 29), (4, -1, 30), (4, 0, 30), (4, 1, 30), (4, 2, 30), (4, 3, 29), (4, 4, 29), (4, 5, 28), (4, 6, 27)], WHITE, LINEN)
    return m


def woad_warrior():
    check = lambda x, y, z: OCHRE if (x + y) % 4 == 0 else WHITE if z % 4 == 0 else BLUE_DARK if (x + z) % 2 else BLUE  # noqa: E731
    m = person(SKIN, check, hair=(LINEN_LIGHT, LINEN), sleeve=SKIN, boots=(LEATHER, LEATHER_LIGHT), tall=1)
    bare(m, chest=True)
    for x, z in ((-3, 19), (-3, 18), (-2, 17), (-1, 17), (-1, 18), (-2, 19), (3, 18), (2, 19), (1, 18), (1, 17), (2, 16), (3, 16),  # what he wears instead
                 (0, 14), (-1, 13), (1, 13), (-2, 14), (2, 14), (-3, 15), (3, 15)):
        m.recolor(x, -2, z, WOAD)
    for x, z in ((0, 19), (0, 18), (0, 17), (0, 16), (0, 15), (0, 14), (-1, 18), (1, 18), (-2, 17), (2, 17), (-1, 15), (1, 15), (-2, 14), (2, 14), (-3, 16), (3, 16)):
        m.recolor(x, 2, z, WOAD)
    paint(m, lambda b, x, y, z: 'Arm' in b and (abs(x) + z) % 4 == 0 and abs(x) not in (12, 13), WOAD)
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) == 12, BRASS_LIGHT)
    paint(m, lambda b, x, y, z: b == 'Head' and x < 0 and z <= 24 and y <= 0 and not (z == 24 and x == -1), WOAD)
    m.put('Head', 0, 0, -4, -4, 23, 23, WOAD)
    m.put('Chest', -3, 3, -3, 2, 20, 20, lambda x, y, z: BRASS if (x + y) % 2 else BRASS_LIGHT)  # a torc
    rounded(m, (-3, 3), (-3, 2), (20,))
    m.cut(0, -3, 20)
    m.put('Neck', -2, 2, -2, 2, 20, 20, SKIN_DARK)
    belt(m, LEATHER, BRASS_LIGHT, wide=2)
    for s in (1, -1):
        m.put('Hips', 4 * s, 5 * s, 3, 3, 7, 11, fur(FUR, FUR_DARK, FUR_LIGHT))
    m.put('Hips', -4, 4, 3, 4, 7, 11, fur(FUR, FUR_DARK, FUR_LIGHT))
    lime = lambda x, y, z: WHITE if z >= 30 else (LINEN_LIGHT, LINEN)[(x + y) % 3 == 0]  # noqa: E731
    disk(m, 28, 3.4, lime)
    for x, y, top in ((0, -3, 30), (-2, -2, 30), (2, -2, 30), (0, -1, 31), (-3, 0, 30), (3, 0, 30), (-1, 1, 31), (1, 1, 31), (-3, 3, 29), (3, 3, 29), (0, 3, 31),
                      (-2, 4, 30), (2, 4, 30), (0, 5, 30)):  # stiff with lime
        m.put('Hat', x, x, y, y, 27 if y >= 4 else 28, top, lime)
    m.put('Hat', -2, 2, 4, 4, 22, 27, lime)
    moustache(m, (LINEN_LIGHT, LINEN))
    for s in (2, -2):
        m.put('Head', s, s, -4, -4, 20, 21, LINEN)
    return m


def northman():
    m = person(mail, folds(BROWN, BROWN_DARK), hair=FAIR_HAIR, forearm=folds(BLUE, BLUE_DARK), boots=(LEATHER, LEATHER_LIGHT), tall=2)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b and z >= 3, lambda x, y, z: LEATHER if (x + z) % 2 else LINEN_DARK)
    skirt(m, mail, folds(BLUE, BLUE_DARK), low=6, flare=0)
    belt(m, LEATHER_DARK, BRASS)
    bracers(m, LEATHER, LEATHER_DARK, 11)
    pelt = fur(FUR, FUR_DARK, FUR_LIGHT)
    m.put('Chest', -4, 4, -3, 3, 19, 20, pelt)
    rounded(m, (-4, 4), (-3, 3), (19, 20))
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 8 * s, -3, 3, 20, 21, pelt)
        rounded(m, (8 * s,), (-3, 3), (20, 21))
        for y in (-3, 3):
            m.put(P, 5 * s, 8 * s, y, y, 18, 19, pelt)
    m.put('Chest', -4, 4, 3, 4, 7, 20, lambda x, y, z: pelt(x, y, z) if z >= 18 else BLUE_DARK if (x + y) % 3 == 0 else BLUE)
    m.put('Chest', 0, 0, -4, -4, 18, 19, BRASS_LIGHT)
    long_hair(m, FAIR_HAIR)
    shell(m, 26, 27, lambda x, y, z: BRASS if z == 26 else STEEL)
    dome(m, STEEL, (4.2, 3.4, 2.2, 1.0), z=28, light=STEEL_LIGHT)
    m.put('Hat', 0, 0, -4, 4, 28, 28, BRASS)
    m.put('Hat', -3, 3, -4, -4, 23, 25, lambda x, y, z: STEEL if z != 24 or x in (-3, 0, 3) else None)  # rims round his eyes
    for at in [p for p, c in m.colors.items() if c is None]:
        m.cut(*at)
    m.put('Hat', 0, 0, -5, -5, 22, 26, BRASS)
    beard(m, FAIR_HAIR, low=20)
    m.put('Head', -1, 1, -5, -5, 15, 21, lambda x, y, z: BRASS_LIGHT if z == 16 else FAIR_HAIR[(x + z) % 2])
    return m


def gladiator():
    m = person(SKIN, SKIN, hair=BLACK_HAIR, sleeve=SKIN, boots=(LEATHER, LEATHER_LIGHT), tall=0)
    bare(m, chest=True)
    paint(m, lambda b, x, y, z: 'Foot' in b and z == 1, SKIN)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and z >= 13 and abs(y) == 2 and x - 4 <= -(19 - z) * 1.2 < x - 2, LEATHER)
    cloth = lambda x, y, z: OCHRE if z == 6 else BLUE_DARK if (x + y) % 3 == 0 else BLUE  # noqa: E731
    skirt(m, folds(BLUE, BLUE_DARK), cloth, low=6, flare=0)
    belt(m, BRASS, BRASS_LIGHT, wide=2)
    m.put('Hips', -2, 2, -4, -4, 10, 12, lambda x, y, z: BRASS_LIGHT if (x + z) % 2 else BRASS_DARK)
    paint(m, lambda b, x, y, z: b.startswith('Right') and 'Arm' in b, lambda x, y, z: BRASS_DARK if x % 2 else BRASS)  # one arm in rings
    m.put('RightPauldron', -9, -4, -3, 3, 20, 20, lambda x, y, z: BRASS_LIGHT if x == -9 or abs(y) == 3 else BRASS)
    m.put('RightPauldron', -4, -4, -3, 3, 21, 23, lambda x, y, z: BRASS_LIGHT if z == 23 else BRASS)
    for y in (-3, 3):
        m.put('RightPauldron', -9, -5, y, y, 17, 19, lambda x, y, z: BRASS_LIGHT if z == 17 else BRASS)
    m.put('LeftLowerArm', 12, 13, -2, 2, 16, 20, STEEL_DARK)  # what he left with
    rounded(m, (12, 13), (-2, 2), (16, 20))
    for i in range(4):
        m.put('LeftLowerArm', 13 + i // 2, 13 + i // 2, -2, -2, 15 - i // 2 - i % 2, 15 - i // 2 - i % 2, STEEL_LIGHT if i % 2 else STEEL)
    for s in (1, -1):
        S = dwarf._side(s)
        m.put(S + 'LowerLeg', s, 4 * s, -2, -2, 1, 4, lambda x, y, z: BRASS_LIGHT if z == 4 or abs(x) in (2, 3) else BRASS)
        paint(m, lambda b, x, y, z, S=S: b == S + 'LowerLeg' and z in (2, 4), LEATHER)
        m.put(S + 'LowerLeg', s, 4 * s, -2, -2, 1, 4, lambda x, y, z: BRASS_LIGHT if z == 4 or abs(x) in (2, 3) else BRASS)
    disk(m, 26, 6.2, lambda x, y, z: BRASS_DARK if math.hypot(x, y) > 5.3 else BRASS, 3.0)
    shell(m, 21, 25, BRASS)
    m.put('Hat', -3, 3, -4, -4, 21, 25, lambda x, y, z: BLACK if z in (22, 23, 24) and (x + z) % 2 else BRASS)
    dome(m, BRASS, (4.5, 4.1, 3.2), light=BRASS_LIGHT)
    m.put('Hat', 0, 0, -5, 5, 28, 30, lambda x, y, z: BRASS_LIGHT if z == 28 else BLUE_LIGHT)
    m.put('Hat', 0, 0, -4, 6, 31, 31, WHITE)
    return m


RAIDERS = [('Stormer', stormer), ('Trench Raider', trench_raider), ('Breacher', breacher), ('Mitre Cap', mitre_cap),
           ('Sapper', sapper), ('Cuirassier', cuirassier), ('Hussar', hussar), ('Doorkicker', doorkicker),
           ('Fire Brigade', fire_brigade), ('Butcher', butcher), ('Bareknuckle', bareknuckle), ('Scarecrow', scarecrow),
           ('Bottle Thrower', bottle_thrower), ('Outrider', outrider), ('Highwayman', highwayman), ('Buccaneer', buccaneer),
           ('Swashbuckler', swashbuckler), ('Woad Warrior', woad_warrior), ('Northman', northman), ('Freed Gladiator', gladiator)]


if __name__ == '__main__':
    human.write_all(RAIDERS, 'Raider', __doc__)
