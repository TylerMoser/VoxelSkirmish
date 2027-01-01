"""Twenty Freeknights to choose from, the Freemen's elite: the best of them at everything, and the one whose short, loud speech the
others fight better for. On the person of ../Human, in the same blue as the Militiaman (1 in ../Infantry), the Gamekeeper (9 in
../Marksmen) and the Cuirassier (6 in ../Raiders). The first nine are knights in full plate or near it, the next five leaders from
elsewhere, the last six the Freemen's own.

1 is the white knight of the old branch (upstream/claude/happy-cray-yvpnrb), drawn again on this body, his stripe blue for red.

    python make_freeknights.py <folder> [numbers]

Writes into the folder, for each, Freeknight<n>.vox, .json and .lay, as ../Infantry/make_infantry.py does.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Raiders'))

from make_raiders import *  # noqa: E402,F403

IVORY, IVORY_DARK, IVORY_LIGHT = (222, 218, 208), (188, 186, 182), (240, 238, 230)
COAL, COAL_DARK, COAL_LIGHT = (66, 66, 76), (48, 48, 56), (96, 98, 110)
BRONZE, BRONZE_DARK, BRONZE_LIGHT = (164, 116, 66), (122, 84, 50), (200, 152, 92)
STEELS, IVORIES, COALS = (STEEL, STEEL_DARK, STEEL_LIGHT), (IVORY, IVORY_DARK, IVORY_LIGHT), (COAL, COAL_DARK, COAL_LIGHT)
GOLDS = (BRASS, BRASS_DARK, BRASS_LIGHT)
CLOTH = folds(BLUE, BLUE_DARK)


# --- Harness ---

def drop_none(m):
    for at in [p for p, c in m.colors.items() if c is None]:
        m.cut(*at)


def harness(metal, trim=BRASS_LIGHT, hair=BROWN_HAIR, under=folds(BLUE, BLUE_DARK), low=8, belt_=LEATHER_DARK, pads=True):
    """Plate from the neck to the ground, over [under]; metal is (it, its shadow, its light)."""
    main, dark, light = metal
    arm_ = lambda x, y, z: trim if abs(x) == 10 else dark if abs(x) in (7, 12) or z == 17 else light if z == 19 else main  # noqa: E731
    m = person(main, under, hair=hair, sleeve=arm_, hand=dark, boots=(main, light), tall=4)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b, lambda x, y, z: dark if z == 2 or y == 1 else light if abs(x) == 2 and y == -1 else main)
    paint(m, lambda b, x, y, z: 'Foot' in b and z == 1, light)
    for s in (1, -1):
        S = dwarf._side(s)
        m.put(S + 'UpperLeg', 2 * s, 3 * s, -2, -2, 5, 6, lambda x, y, z: trim if z == 6 else light)
        m.put(S + 'UpperLeg', s, 4 * s, -1, -1, 7, 9, main)
        m.put(S + 'LowerLeg', 2 * s, 3 * s, -2, -2, 2, 4, lambda x, y, z: light if abs(x) == 2 else main)
        m.put(S + 'LowerArm', 12 * s, 13 * s, -2, 2, 16, 20, lambda x, y, z: light if abs(x) == 12 else main)
        rounded(m, (12 * s, 13 * s), (-2, 2), (16, 20))
    lames = lambda x, y, z: dark if z % 2 else main  # noqa: E731
    if low:
        skirt(m, lames, low=low)
    plates(m, main, dark, light)
    belt(m, belt_, trim)
    collar(m, light)
    if pads:
        pauldrons(m, metal, trim)
    return m


def pauldrons(m, metal, trim, long=9, high=True):
    main, dark, light = metal
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, long * s, -3, 3, 20, 20, lambda x, y, z: trim if abs(x) == long or abs(y) == 3 else main)
        if high:
            m.put(P, 5 * s, (long - 1) * s, -2, 2, 21, 21, light)
        for y in (-3, 3):
            m.put(P, 5 * s, long * s, y, y, 17, 19, lambda x, y, z: trim if z == 17 or abs(x) == long else dark if z == 18 else main)


def cloak(m, color, edge, low=4, wide=4, lining=None):
    """Down his back to [low], hung so that it swings with his legs below the belt as a skirt does. Needs a skirt drawn before it."""
    for z in range(13, 21):
        m.put(trunk(z), -wide, wide, 4, 4, z, z, lambda x, y, z: tone(edge if abs(x) == wide else color, x, y, z))
    m.put('Chest', -wide, wide, 3, 3, 20, 20, color)
    skirt_ = Model()
    skirt(skirt_, color, low=low)
    for (x, y, z), bone in skirt_.bones.items():
        if y >= 3 or bone.startswith('Back') and y >= 1:
            m.bones[(x, y, z)], m.colors[(x, y, z)] = bone, tone(edge if z == low or abs(x) >= 6 else color, x, y, z)
    for x in range(-4, 5):
        m.put('Hips', x, x, 3, 4, 12, 12, tone(edge if abs(x) == wide else color, x, 4, 12))


def surcoat(m, color, edge, low=4, wide=3):
    """Cloth over the breastplate and down in front, a slit up the middle."""
    front(m, wide, 13, 18, lambda x, y, z: tone(edge if abs(x) == wide else color, x, y, z), -4)
    skirt_ = Model()
    skirt(skirt_, color, low=low)
    for (x, y, z), bone in skirt_.bones.items():
        if y <= -3 and abs(x) <= wide:
            m.bones[(x, y, z)], m.colors[(x, y, z)] = bone, tone(edge if z == low or abs(x) == wide else color, x, y, z)


def link(m, y, color, x0=0, z0=16, bone=None):
    """The Freemen's badge: a link of a chain, broken."""
    for x, z in ((-1, 2), (-2, 1), (-2, 0), (-2, -1), (-1, -2), (1, 2), (2, 1), (2, 0), (2, -1), (1, -2)):
        m.put(bone or trunk(z0 + z), x0 + x, x0 + x, y, y, z0 + z, z0 + z, color)


def closed_helm(m, metal, trim, slit=24, domed=(4.0, 3.0), keel=True):
    main, dark, light = metal
    paint(m, lambda b, x, y, z: b == 'Head', dark)
    m.cut(0, -4, 23)
    shell(m, 21, 27, lambda x, y, z: light if z == 27 else dark if z == 21 else main)
    m.put('Hat', -3, 3, -5, -5, 22, 26, lambda x, y, z: BLACK if z == slit and 0 < abs(x) <= 2 else dark if z == 22 and x % 2 else main)
    rounded(m, (-3, 3), (-5,), (22, 26))
    if keel:
        m.put('Hat', 0, 0, -6, -6, 22, 26, trim)
    dome(m, main, domed, z=28, light=light)


def plume(m, color, tip, back=True):
    """Out of the crown of a helm and down behind it."""
    for i, (y, z) in enumerate(((0, 30), (1, 31), (2, 31), (3, 31), (4, 30), (5, 29), (6, 27), (6, 25), (6, 23))[:9 if back else 6]):
        m.put('Hat', -1, 1, y, y + 1, max(28 if y < 4 else z - 1, z - 1), z, lambda a, b, c: tip if (a + b + c) % 4 == 0 else color)


# --- Knights ---

def white_knight():
    m = person(IVORY, lambda x, y, z: GREY_DARK if (x + z) % 2 else COAL, hair=FAIR_HAIR, sleeve=mail, hand=GREY_DARK, boots=(STEEL, STEEL_LIGHT), tall=2)
    linen = lambda x, y, z: IVORY_DARK if (x + y) % 4 == 3 else IVORY  # noqa: E731
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest'), linen)
    stripe = lambda x, y, z: BLUE if abs(x) <= (1 if z > 9 else 2 if z > 6 else 3) else linen(x, y, z)  # noqa: E731
    skirt(m, stripe, low=4)
    front(m, 4, 13, 19, stripe)
    front(m, 4, 13, 19, stripe, 3)
    for y in (-3, 3):
        rounded(m, (-4, 4), (y,), (19,))
    belt(m, LEATHER, BRASS)
    big_fists(m, STEEL, STEEL_LIGHT, 11, hands=False)
    pauldrons(m, STEELS, BRASS, long=8, high=False)
    collar(m, mail)
    paint(m, lambda b, x, y, z: b == 'Head' and not (y == -3 and abs(x) <= 2) and z <= 24 and not (z == 23 and y == -4), mail)
    long = FAIR_HAIR
    crop(m, long)
    m.put('Hat', -3, 2, -4, -4, 26, 27, lambda x, y, z: long[x % 3 == 0])
    m.put('Hat', -3, -2, -4, -4, 25, 25, long[1])
    for s in (4, -4):
        for y in range(-2, 4):
            m.put('Hat', s, s, y, y, 26 - (y + 3) // 2, 27, long[y % 3 == 0])
    m.put('Hat', -3, 3, 4, 4, 22, 27, lambda x, y, z: long[x % 3 == 0])
    return m


def great_helm():
    m = person(CLOTH, folds(BLUE_DARK, NAVY), hair=BROWN_HAIR, sleeve=mail, hand=mail, boots=(STEEL, STEEL_LIGHT), tall=4)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b, mail)
    skirt(m, CLOTH, lambda x, y, z: IVORY if z == 3 else tone(CLOTH, x, y, z), low=3)
    front(m, 4, 13, 19, CLOTH)
    front(m, 4, 13, 19, CLOTH, 3)
    link(m, -4, IVORY_LIGHT)
    link(m, 4, IVORY_LIGHT)
    belt(m, LEATHER, BRASS)
    collar(m, mail)
    shoulders(m, mail, STEEL_LIGHT, long=8)
    paint(m, lambda b, x, y, z: b == 'Head', STEEL_DARK)
    m.cut(0, -4, 23)
    shell(m, 21, 28, lambda x, y, z: STEEL_DARK if z == 21 else STEEL_LIGHT if x == 0 else STEEL)
    m.put('Hat', -3, 3, -5, -5, 21, 28, lambda x, y, z: BRASS if x == 0 or z == 25 else BLACK if z == 24 or z in (22,) and x % 2 else STEEL)
    disk(m, 29, 4.4, STEEL_LIGHT)
    disk(m, 30, 3.6, STEEL)
    m.put('Hat', -4, 4, 5, 5, 25, 25, BRASS)
    for s in (5, -5):
        m.put('Hat', s, s, -3, 3, 25, 25, BRASS)
    return m


def gothic():
    m = harness((STEEL_LIGHT, STEEL, WHITE), STEEL_DARK, low=8)
    for z in range(13, 20):  # fluted, in fans from the waist
        for x in (-3, -1, 1, 3):
            m.recolor(x, -3, z, STEEL), m.recolor(x, -4, z, STEEL_LIGHT if z % 2 else STEEL)
    for s in (1, -1):
        m.put(dwarf._side(s) + 'LowerArm', 10 * s, 10 * s, 2, 3, 17, 19, WHITE)  # points at the elbows and the knees
        m.put(dwarf._side(s) + 'UpperLeg', 5 * s, 5 * s, -1, 0, 5, 6, WHITE)
        m.put(dwarf._side(s) + 'Foot', 2 * s, 3 * s, -4, -4, 0, 0, STEEL_LIGHT)
    front(m, 1, 9, 11, lambda x, y, z: CLOTH(x, y, z), -4)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 23, STEEL)
    m.put('Head', -3, 3, -5, -4, 20, 22, lambda x, y, z: WHITE if x == 0 else STEEL_LIGHT if z < 22 else STEEL)
    m.put('Head', -1, 1, -6, -6, 20, 22, lambda x, y, z: WHITE if x == 0 else STEEL_LIGHT)
    rounded(m, (-3, 3), (-5,), (20, 21, 22))
    shell(m, 24, 27, lambda x, y, z: BLACK if y == -4 and z == 24 and abs(x) <= 2 else STEEL_LIGHT)
    m.put('Hat', -3, 3, -5, -5, 25, 27, STEEL_LIGHT)
    rounded(m, (-3, 3), (-5,), (25, 27))
    dome(m, STEEL_LIGHT, (4.2, 3.1), z=28, light=WHITE)
    for i in range(4):  # swept to a tail behind
        m.put('Hat', -3 + i, 3 - i, 5 + i, 5 + i, 23 - i // 2, 25 - i // 2, STEEL_LIGHT if i % 2 else STEEL)
    m.put('Hat', 0, 0, -5, 5, 28, 29, WHITE)
    for x, y, z in ((-1, 2, 30), (0, 3, 30), (1, 2, 30), (0, 4, 31), (0, 5, 31), (1, 5, 30), (-1, 5, 30), (0, 6, 30), (0, 7, 29), (1, 6, 29), (-1, 6, 29), (0, 8, 27), (0, 8, 28), (0, 2, 30)):
        on(m, x, y, z, BLUE_LIGHT if (x + z) % 2 else BLUE)
    return m


def jouster():
    checks = lambda x, y, z: OCHRE_LIGHT if ((x + 20) // 2 + z // 2) % 2 else BLUE  # noqa: E731
    m = harness(STEELS, BRASS_LIGHT, low=0, under=checks, belt_=BRASS)
    skirt(m, checks, lambda x, y, z: BRASS_LIGHT if z == 5 else checks(x, y, z), low=5)
    belt(m, BRASS, BRASS_LIGHT)
    front(m, 4, 13, 18, checks)
    front(m, 4, 13, 18, checks, 3)
    m.put('LeftPauldron', 3, 9, -4, -4, 15, 21, lambda x, y, z: BRASS_LIGHT if x in (3, 9) or z in (15, 21) else BLUE if x < 6 else OCHRE_LIGHT)  # a shield fast to his shoulder
    rounded(m, (3, 9), (-4,), (15,))
    paint(m, lambda b, x, y, z: b == 'Head', STEEL_DARK)
    m.cut(0, -4, 23)
    shell(m, 20, 27, STEEL)
    m.put('Hat', -4, 4, -5, -5, 20, 24, lambda x, y, z: STEEL_LIGHT if z == 24 or x == 0 else STEEL)  # a frog's mouth
    m.put('Hat', -3, 3, -6, -6, 21, 24, lambda x, y, z: STEEL_LIGHT if z == 24 else STEEL)
    m.put('Hat', -3, 3, -4, -4, 25, 25, BLACK)
    dome(m, STEEL, (4.2, 3.2), z=28, light=STEEL_LIGHT)
    twist = lambda x, y, z: BLUE if (math.degrees(math.atan2(y, x)) // 40) % 2 else OCHRE_LIGHT  # noqa: E731
    disk(m, 28, 4.6, twist, 3.0)
    for s in (1, -1):  # a pair of painted wings
        for i, top in enumerate((31, 31, 30)):
            m.put('Hat', (2 + i) * s, (2 + i) * s, 0, 1, 29, top, lambda x, y, z: OCHRE_LIGHT if (abs(x) + z) % 2 else BLUE)
    for i in range(6):
        m.put('Hat', -2, 2, 5, 5, 26 - i, 26 - i, lambda x, y, z: BLUE if x < 0 else OCHRE_LIGHT)
    return m


def black_knight():
    m = harness(COALS, BRASS_LIGHT, under=COAL_DARK, low=8, belt_=BLACK)
    surcoat(m, CLOTH, BRASS_LIGHT, low=5, wide=2)
    cloak(m, folds(BLUE_DARK, NAVY), BLUE, low=4)
    closed_helm(m, COALS, BRASS_LIGHT)
    plume(m, BLUE_LIGHT, WHITE)
    return m


def winged_lancer():
    m = harness(STEELS, BRASS_LIGHT, hair=BLACK_HAIR, under=folds(BLUE, BLUE_DARK), low=9)
    spots = lambda x, y, z: BLACK if (x * 3 + z * 5 + y) % 7 == 0 else OCHRE_LIGHT if (x + z) % 5 else OCHRE  # noqa: E731
    for z in range(13, 20):  # a cat's skin, over one shoulder
        w = z - 14
        m.put(trunk(z), 4 - max(w, 0), 4, -4, -4, z, z, spots)
    m.put('LeftPauldron', 4, 9, -3, 3, 20, 21, spots)
    front(m, 0, 17, 18, BRASS_LIGHT, -5)
    for s in (1, -1):  # and what makes the noise
        for i in range(18):
            z = 13 + i
            y = 4 if i < 9 else 4 - (i - 11) // 3 if i > 11 else 4
            m.put('Chest', 4 * s, 4 * s, y, y, z, z, LEATHER if i % 4 else BRASS)
            if i > 1:
                wide = 2 if i < 15 else 1
                m.put('Chest', 5 * s, (4 + wide) * s, y, y, z, z, lambda x, y, c: BLUE_LIGHT if abs(x) == 4 + wide and c % 3 == 0 else WHITE if c % 3 else LINEN)
    m.put('Chest', -3, 3, 4, 4, 14, 14, LEATHER)
    m.put('Chest', -3, 3, 4, 4, 17, 17, LEATHER)
    shell(m, 25, 27, lambda x, y, z: BRASS_LIGHT if z == 25 else STEEL, open_=True)
    m.put('Hat', -3, 3, -5, -5, 26, 26, BRASS_LIGHT)
    m.put('Hat', 0, 0, -5, -5, 23, 27, STEEL_LIGHT)
    for s in (4, -4):
        m.put('Hat', s, s, -2, 0, 21, 24, lambda x, y, z: BRASS if z == 21 else STEEL)
    m.put('Hat', -3, 3, 4, 5, 22, 24, lambda x, y, z: STEEL_DARK if z % 2 else STEEL)
    dome(m, STEEL, (4.2, 3.4, 2.2), z=28, light=BRASS_LIGHT)
    moustache(m, BLACK_HAIR)
    return m


def dawn_knight():
    m = harness(GOLDS, WHITE, under=folds(WHITE, LINEN), low=8, belt_=BLUE_DARK)
    surcoat(m, folds(WHITE, LINEN), BLUE, low=4)
    for x, z in ((0, 18), (0, 14), (-2, 16), (2, 16), (-1, 17), (1, 17), (-1, 15), (1, 15), (0, 16), (0, 17), (0, 15), (-1, 16), (1, 16)):
        m.recolor(x, -4, z, BRASS_LIGHT if abs(x) + abs(z - 16) < 2 else OCHRE)
    cloak(m, CLOTH, BLUE_LIGHT, low=4)
    closed_helm(m, GOLDS, BRASS_LIGHT, keel=False)
    m.put('Hat', 0, 0, -6, -6, 22, 27, WHITE)
    for x in range(-9, 10):  # the sun, coming up behind his head
        for z in range(25, 32):
            r, a = math.hypot(x, z - 25), math.degrees(math.atan2(z - 25, x))
            if r <= 6.4:
                m.put('Hat', x, x, 5, 5, z, z, WHITE if r > 5.5 else BRASS_LIGHT)
            elif r <= 9 and min(abs(a - k) for k in (0, 26, 52, 128, 154, 180)) < 5:
                m.put('Hat', x, x, 5, 5, z, z, OCHRE_LIGHT)
    return m


def stag_knight():
    m = harness((BRONZE, BRONZE_DARK, BRONZE_LIGHT), BRASS_LIGHT, under=folds(BLUE, BLUE_DARK), low=8)
    surcoat(m, CLOTH, LINEN_LIGHT, low=5, wide=2)
    pelt = fur(FUR, FUR_DARK, FUR_LIGHT)
    cloak(m, CLOTH, LINEN_LIGHT, low=5)
    m.put('Chest', -4, 4, 3, 4, 18, 20, pelt)
    m.put('Chest', -4, 4, -3, 2, 20, 20, pelt)
    closed_helm(m, (BRONZE, BRONZE_DARK, BRONZE_LIGHT), BRONZE_LIGHT)
    horn = lambda x, y, z: IVORY if z >= 30 else LINEN_DARK if (abs(x) + z) % 3 == 0 else LINEN  # noqa: E731
    for s in (1, -1):
        for x, y, z in ((4, 0, 28), (5, 0, 28), (6, 0, 28), (7, 0, 29), (8, 0, 29), (8, 0, 30), (9, 0, 30), (9, 0, 31), (5, 0, 29), (5, -1, 30), (5, -1, 31), (7, 0, 30), (7, -1, 31),
                        (6, 1, 28), (7, 1, 28), (4, 1, 28), (5, 1, 28), (10, 0, 31), (6, 1, 29)):
            on(m, x * s, y, z, horn)
    return m


def lion_knight():
    m = harness(GOLDS, OCHRE_LIGHT, hair=RED_HAIR, under=folds(BLUE, BLUE_DARK), low=8, belt_=LEATHER)
    surcoat(m, CLOTH, BRASS_LIGHT, low=5, wide=2)
    cloak(m, CLOTH, BRASS_LIGHT, low=5)
    mane = lambda x, y, z: FOX_DARK if (x * 2 + y * 3 + z // 4) % 5 == 0 else OCHRE if (x + y * 2 + z // 3) % 7 == 0 else FOX  # noqa: E731
    m.put('Chest', -4, 4, -3, 4, 20, 20, mane)
    m.put('Chest', -4, 4, 3, 5, 17, 19, mane)
    rounded(m, (-4, 4), (5,), (17, 19))
    m.put('Hat', -5, 5, -1, 5, 22, 29, mane)
    for z in range(22, 30):
        rounded(m, (-5, 5), (-1, 5), (z,))
    m.put('Hat', -4, 4, -1, 4, 30, 30, mane)
    m.put('Hat', -3, 3, -4, 0, 28, 29, BRASS_LIGHT)
    for s in (1, -1):
        m.put('Hat', 3 * s, 4 * s, -2, -2, 28, 30, lambda x, y, z: BRASS_DARK if z == 29 and abs(x) == 3 else BRASS_LIGHT)
        m.put('Hat', 4 * s, 4 * s, -4, -2, 22, 27, mane)
    m.put('Hat', -3, 3, -5, -4, 26, 27, lambda x, y, z: BLACK if z == 27 and abs(x) == 2 and y == -5 else BRASS_LIGHT)
    m.put('Hat', -1, 1, -7, -6, 26, 27, lambda x, y, z: BLACK if y == -7 and z == 27 and x == 0 else WHITE if z == 26 else BRASS)
    beard(m, RED_HAIR)
    return m


# --- Leaders from elsewhere ---

def standard_bearer():
    m = harness(STEELS, BRASS_LIGHT, hair=BROWN_HAIR, low=8)
    surcoat(m, CLOTH, OCHRE_LIGHT, low=5)
    link(m, -5, WHITE)
    m.put('Chest', 5, 5, 4, 4, 11, 31, lambda x, y, z: BRASS_LIGHT if z == 31 else BROWN)  # a pole at his shoulder, the flag to one side
    m.put('Chest', 2, 5, 3, 3, 14, 15, LEATHER)
    flag = lambda x, y, z: OCHRE_LIGHT if x == 15 or z in (22, 30) else BLUE_DARK if (x + z // 4) % 4 == 0 else BLUE  # noqa: E731
    m.put('Chest', 6, 15, 4, 4, 22, 30, flag)
    for z in (25, 26, 27):
        m.cut(15, 4, z)
    m.cut(14, 4, 26)
    for x, z in ((9, 28), (8, 27), (8, 26), (8, 25), (9, 24), (11, 28), (12, 27), (12, 26), (12, 25), (11, 24)):
        m.recolor(x, 4, z, WHITE)
    shell(m, 25, 27, lambda x, y, z: BRASS_LIGHT if z == 25 else STEEL, open_=True)
    m.put('Hat', -3, 3, -4, -4, 26, 27, STEEL_LIGHT)
    dome(m, STEEL, (4.2, 3.2), z=28, light=STEEL_LIGHT)
    m.put('Hat', -5, -5, -1, 1, 26, 30, lambda x, y, z: WHITE if z == 30 else BLUE_LIGHT)
    stubble(m)
    return m


def marshal():
    coat = folds(BLUE, BLUE_DARK, 4)
    m = person(coat, folds(WHITE, LINEN, 4), hair=GREY_HAIR, hand=WHITE, boots=(BLACK, BLACK_LIGHT))
    for s in (1, -1):
        m.put(dwarf._side(s) + 'UpperLeg', s, 4 * s, -2, 1, 5, 6, lambda x, y, z: BLACK_LIGHT if z == 6 else BLACK)
    skirt(m, coat, lambda x, y, z: BRASS_LIGHT if z == 4 else tone(coat, x, y, z), low=4, open_=2)
    plates(m, IVORY, IVORY_DARK, BRASS_LIGHT)
    belt(m, folds(OCHRE, OCHRE_DARK, 2), None, wide=2)
    strap(m, 1, BLUE_LIGHT, wide=3)
    m.put('Chest', -3, -2, -5, -5, 17, 18, BRASS_LIGHT)  # his honours
    m.put('Chest', -3, -3, -5, -5, 15, 15, WHITE)
    collar(m, BRASS_LIGHT, high=21)
    cuffs(m, BRASS_LIGHT)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 8 * s, -2, 2, 20, 21, lambda x, y, z: BRASS_LIGHT if z == 21 else BRASS)
        for y in (-2, 0, 2):
            m.put(P, 9 * s, 9 * s, y, y, 18, 20, BRASS)
    ermine = lambda x, y, z: BLACK if (x * 3 + z) % 5 == 0 and y == 4 else WHITE  # noqa: E731
    cloak(m, folds(BLUE_DARK, NAVY), BRASS_LIGHT, low=3)
    m.put('Chest', -4, 4, 3, 4, 18, 20, ermine)
    crop(m, GREY_HAIR)
    for y in range(-3, 4):  # laurels
        for s in (4, -4):
            on(m, s, y, 26, BRASS_LIGHT if y % 2 else BRASS)
            on(m, s, y, 27 if y % 2 else 25, BRASS_LIGHT)
    m.put('Hat', -3, 3, 4, 4, 26, 26, BRASS_LIGHT)
    for x in (-3, -2, 2, 3):
        m.put('Hat', x, x, -4, -4, 26, 27 if x % 2 else 26, BRASS_LIGHT)
    beard(m, GREY_HAIR)
    return m


def centurion():
    bands = lambda x, y, z: STEEL_DARK if z % 2 else BRASS_LIGHT if x == 0 and y < 0 else STEEL_LIGHT  # noqa: E731
    m = person(folds(BLUE, BLUE_DARK), SKIN, hair=BLACK_HAIR, sleeve=lambda x, y, z: SKIN if abs(x) >= 8 else BLUE_DARK if x % 3 == 0 else BLUE, forearm=SKIN,
               boots=(LEATHER, LEATHER_LIGHT), tall=1)
    front(m, 4, 13, 19, bands)
    front(m, 4, 13, 19, bands, 3)
    for y in (-3, 3):
        rounded(m, (-4, 4), (y,), (13, 19))
    leaves = lambda x, y, z: BRASS_LIGHT if z == 7 else LEATHER_DARK if x % 2 else LEATHER  # noqa: E731
    skirt(m, leaves, folds(BLUE, BLUE_DARK), low=6, flare=0)
    belt(m, LEATHER_DARK, BRASS_LIGHT)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 8 * s, -3, 3, 20, 20, lambda x, y, z: STEEL_DARK if abs(x) % 2 else STEEL_LIGHT)
        for y in (-3, 3):
            m.put(P, 5 * s, 8 * s, y, y, 18, 19, lambda x, y, z: STEEL_DARK if abs(x) % 2 else STEEL_LIGHT)
        m.put(dwarf._side(s) + 'LowerLeg', s, 4 * s, -2, -2, 1, 4, lambda x, y, z: BRASS_LIGHT if z == 4 or abs(x) in (2, 3) else BRASS)
    bracers(m, LEATHER, BRASS_LIGHT, 11)
    for x, z in ((-2, 17), (0, 17), (2, 17), (-1, 15), (1, 15)):  # discs, for this and that
        m.put(trunk(z), x, x, -4, -4, z, z, BRASS_LIGHT)
    cloak(m, CLOTH, BLUE_LIGHT, low=4)
    m.put('Chest', -4, 4, -3, 2, 20, 20, CLOTH)
    collar(m, BLUE_LIGHT)
    shell(m, 25, 27, lambda x, y, z: BRASS if z == 25 else STEEL, open_=True)
    m.put('Hat', -3, 3, -5, -4, 26, 26, BRASS)
    m.put('Hat', -3, 3, -4, -4, 27, 27, STEEL)
    for s in (4, -4):
        m.put('Hat', s, s, -3, -1, 21, 24, lambda x, y, z: BRASS_LIGHT if z == 21 else STEEL)
    m.put('Hat', -3, 3, 4, 5, 22, 24, STEEL_DARK)
    dome(m, STEEL, (4.2, 3.4), z=28, light=STEEL_LIGHT)
    for x in range(-7, 8):  # its crest from ear to ear
        r = 7.4
        top = 24 + round(math.sqrt(max(0, r * r - x * x)))
        for z in range(max(25, 24 + int(math.sqrt(max(0, 25 - x * x)))), min(31, top) + 1):
            m.put('Hat', x, x, 0, 1, z, z, lambda a, b, c: WHITE if c >= min(31, top) else BLUE if a % 2 else BLUE_LIGHT)
    stubble(m)
    return m


def boyar():
    scales = lambda x, y, z: BRASS if (x + z // 2) % 4 == 0 and z % 2 else STEEL_LIGHT if (x + z) % 2 else STEEL  # noqa: E731
    m = person(scales, folds(BLUE, BLUE_DARK), hair=BLACK_HAIR, sleeve=mail, boots=(LEATHER, LEATHER_LIGHT))
    skirt(m, scales, lambda x, y, z: OCHRE_LIGHT if z == 4 else tone(CLOTH, x, y, z), low=4)
    front(m, 4, 13, 19, scales)
    front(m, 2, 15, 18, lambda x, y, z: BRASS_DARK if abs(x) == 2 or z in (15, 18) else BRASS_LIGHT, -4)
    belt(m, LEATHER, BRASS_LIGHT)
    bracers(m, STEEL, BRASS, 11)
    pelt = fur(FUR_DARK, BROWN_DARK, FUR)
    cloak(m, CLOTH, OCHRE_LIGHT, low=4)
    m.put('Chest', -4, 4, -3, 5, 19, 20, pelt)
    rounded(m, (-4, 4), (-3, 5), (19, 20))
    for s in (1, -1):
        m.put(dwarf._side(s) + 'Pauldron', 4 * s, 8 * s, -3, 3, 20, 21, pelt)
        rounded(m, (8 * s,), (-3, 3), (20, 21))
    paint(m, lambda b, x, y, z: b == 'Head' and not (y == -3 and abs(x) <= 2 or z == 23 and y == -4), mail)
    shell(m, 20, 25, lambda x, y, z: mail(x, y, z) if y > -3 else None)
    drop_none(m)
    shell(m, 25, 26, lambda x, y, z: BRASS_LIGHT if z == 25 else STEEL)
    for i, r in enumerate((4.5, 3.7, 2.6, 1.6, 0.9)):
        disk(m, 27 + i, r, STEEL_LIGHT if i % 2 else STEEL)
    m.put('Hat', 0, 0, -5, -5, 22, 26, BRASS_LIGHT)
    m.put('Hat', 0, 1, 1, 3, 30, 31, BLUE_LIGHT)
    m.put('Hat', 0, 1, 4, 4, 28, 30, BLUE_LIGHT)
    beard(m, BLACK_HAIR, low=19)
    m.put('Head', -2, 2, -5, -5, 18, 21, lambda x, y, z: BLACK_HAIR[(x + z) % 3 == 0])
    for x in (-2, 2):
        m.cut(x, -5, 18)
    return m


def ronin():
    lace = lambda x, y, z: OCHRE_LIGHT if z % 3 == 0 and (x + y) % 2 else NAVY if z % 3 == 0 else BLUE if z % 3 == 1 else BLUE_DARK  # noqa: E731
    m = person(lace, folds(GREY_DARK, COAL), hair=BLACK_HAIR, sleeve=folds(LINEN, LINEN_DARK), forearm=lambda x, y, z: COAL if abs(x) % 2 else NAVY, hand=COAL,
               boots=(COAL, COAL_LIGHT), tall=4)
    skirt(m, lace, low=6, flare=1)
    for (x, y, z) in [p for p, b in m.bones.items() if ('Flap' in b or 'Hem' in b) and abs(p[0]) in (1,) and p[2] <= 9]:
        m.cut(x, y, z)  # in tassets
    front(m, 4, 13, 18, lace)
    front(m, 4, 13, 18, lace, 3)
    belt(m, folds(OCHRE, OCHRE_DARK, 2), None, wide=1)
    for s in (1, -1):
        P = dwarf._side(s) + 'Pauldron'
        m.put(P, 4 * s, 5 * s, -3, 3, 20, 20, COAL)
        m.put(P, 6 * s, 9 * s, -3, 3, 20, 20, lambda x, y, z: OCHRE_LIGHT if (x + y) % 2 and abs(x) % 3 == 0 else NAVY if abs(x) % 3 == 0 else BLUE)
        for y in (-3, 3):
            m.put(P, 6 * s, 9 * s, y, y, 16, 19, lace)
    collar(m, OCHRE)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 23, COAL)  # a face of its own
    m.put('Head', -3, 3, -4, -4, 21, 23, lambda x, y, z: LINEN_LIGHT if z == 22 and abs(x) in (1, 2) else COAL_LIGHT if z == 23 else COAL)
    m.put('Head', -2, 2, -5, -5, 23, 23, lambda x, y, z: COAL_LIGHT if x else COAL)
    shell(m, 26, 27, COAL)
    dome(m, lambda x, y, z: COAL_LIGHT if x % 2 == 0 else COAL, (4.2, 3.2), z=28, light=COAL_LIGHT)
    m.put('Hat', -4, 4, -5, -5, 26, 26, COAL_LIGHT)
    for i, z in enumerate((25, 24, 23, 22)):  # its skirts, flaring over his neck
        r = 5 + i // 2
        for x in range(-r, r + 1):
            for y in range(-2, r + 1):
                if (abs(x) == r) != (y == r):
                    on(m, x, y, z, lace(x, y, z + 1))
    for s in (1, -1):  # the crescent
        for x, z in ((1, 27), (2, 27), (3, 28), (4, 29), (4, 30), (5, 31), (5, 30), (3, 27)):
            m.put('Hat', x * s, x * s, -6, -6, z, z, BRASS_LIGHT)
    m.put('Hat', -1, 1, -6, -6, 26, 27, BRASS)
    return m


# --- The Freemen's own ---

def crownbreaker():
    m = harness(STEELS, BRASS_LIGHT, hair=FAIR_HAIR, low=8)
    surcoat(m, CLOTH, WHITE, low=4)
    ermine = lambda x, y, z: BLACK if (x * 3 + z * 2) % 7 == 0 else WHITE  # noqa: E731
    cloak(m, CLOTH, WHITE, low=4)
    m.put('Chest', -4, 4, -3, 4, 20, 20, ermine)
    m.put('Chest', -4, 4, 4, 5, 18, 20, ermine)
    shell(m, 21, 27, lambda x, y, z: STEEL_LIGHT if z == 27 else STEEL, open_=True)
    m.put('Hat', -3, 3, -4, -4, 26, 27, STEEL_LIGHT)
    for s in (3, -3):
        m.put('Hat', s, s, -4, -4, 21, 25, STEEL)
    m.put('Hat', 0, 0, -5, -5, 23, 27, BRASS_LIGHT)
    dome(m, STEEL, (4.1, 3.0), z=28, light=STEEL_LIGHT)
    ring = [(x, y) for x in range(-5, 6) for y in range(-5, 6) if 4.6 < math.hypot(x, y) <= 5.4]
    for x, y in ring:  # somebody else's crown, in two halves
        gap = x > 1 and y < -1
        if not gap:
            on(m, x, y, 27, BRASS)
            on(m, x, y, 28, BRASS_LIGHT)
            if (x + 2 * y) % 3 == 0:
                on(m, x, y, 29, BRASS_LIGHT)
                on(m, x, y, 30, BLUE_LIGHT if (x + y) % 2 else BRASS_LIGHT)
    beard(m, FAIR_HAIR)
    return m


def risen_militiaman():
    padded = quilt(BLUE, BLUE_DARK, BLUE_LIGHT)
    m = harness(STEELS, BRASS_LIGHT, hair=BROWN_HAIR, under=folds(BROWN, BROWN_DARK), low=0)
    paint(m, lambda b, x, y, z: 'UpperArm' in b, padded)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and abs(y) <= 2 and abs(x) == 4, padded)
    skirt(m, padded, lambda x, y, z: BRASS_LIGHT if z == 5 else padded(x, y, z), low=5)
    belt(m, LEATHER_DARK, BRASS_LIGHT)
    link(m, -5, BRASS_LIGHT)
    front(m, 2, 14, 18, STEEL_LIGHT, -4)
    link(m, -5, BRASS_LIGHT)
    cloak(m, CLOTH, OCHRE_LIGHT, low=4)
    disk(m, 26, 6.3, lambda x, y, z: BRASS_LIGHT if math.hypot(x, y) > 5.4 else STEEL, 3.0)
    dome(m, lambda x, y, z: BRASS if z == 27 else STEEL, (4.5, 4.2, 3.2), light=STEEL_LIGHT)
    m.put('Hat', 0, 0, -4, 4, 29, 30, BRASS_LIGHT)
    for y in range(-3, 6):
        m.put('Hat', 0, 0, y, y, 31, 31, BLUE_LIGHT)
        m.put('Hat', 0, 0, y, y, 30, 30, BLUE_LIGHT if y > -3 else BRASS_LIGHT)
    m.put('Hat', 0, 0, 5, 6, 26, 30, BLUE_LIGHT)
    moustache(m, BROWN_HAIR)
    return m


def hedge_knight():
    m = person(quilt(LINEN_DARK, DRAB_DARK, LINEN), folds(BROWN, BROWN_DARK), hair=BROWN_HAIR, sleeve=mail, hand=LEATHER, boots=(LEATHER_DARK, LEATHER))
    skirt(m, folds(LINEN_DARK, DRAB_DARK), low=7)
    dent = lambda x, y, z: BRONZE_DARK if (x * 5 + z * 3 + y) % 9 == 0 else STEEL_LIGHT if x == 1 else STEEL  # noqa: E731
    front(m, 4, 14, 19, dent)
    rounded(m, (-4, 4), (-3,), (14, 19))
    m.recolor(-2, -3, 16, STEEL_DARK), m.recolor(-1, -3, 15, STEEL_DARK), m.recolor(-1, -3, 16, STEEL_DARK)
    belt(m, LEATHER, BRASS)
    strap(m, 1, LEATHER, low=14)
    m.put('LeftPauldron', 4, 9, -3, 3, 20, 20, lambda x, y, z: STEEL_LIGHT if x == 9 or abs(y) == 3 else STEEL)  # no two pieces from the same man
    m.put('LeftPauldron', 5, 8, -2, 2, 21, 21, STEEL)
    for y in (-3, 3):
        m.put('LeftPauldron', 5, 9, y, y, 17, 19, STEEL_DARK)
    shoulder(m, -1, LEATHER, LEATHER_DARK, 7)
    m.put('RightLowerArm', -13, -10, -2, 2, 16, 20, lambda x, y, z: BRONZE_LIGHT if x == -10 else BRONZE)
    rounded(m, (-13, -10), (-2, 2), (16, 20))
    m.put('LeftLowerLeg', 1, 4, -2, -2, 1, 4, lambda x, y, z: STEEL_LIGHT if z == 4 else STEEL)
    m.put('RightUpperLeg', -3, -2, -2, -2, 5, 6, BRONZE_LIGHT)
    cloak(m, CLOTH, BLUE_DARK, low=5)
    for x, z, c in ((2, 16, OCHRE_DARK), (3, 16, OCHRE_DARK), (2, 17, OCHRE_DARK), (3, 17, OCHRE_DARK), (-2, 14, BROWN_LIGHT), (-3, 14, BROWN_LIGHT)):
        m.recolor(x, 4, z, c)
    for (x, y, z) in [p for p, b in m.bones.items() if b.startswith('Back') and p[2] == 5 and (p[0] * 2 + p[1]) % 3 == 0]:
        m.cut(x, y, z)
    collar(m, mail)
    m.put('Hips', -6, -5, -2, 0, 8, 11, lambda x, y, z: WHITE if z == 11 else BRONZE)  # his tankard
    m.put('Hips', -5, -5, -3, -3, 9, 10, BRONZE_DARK)
    shell(m, 25, 27, dent, open_=True)
    m.put('Hat', -3, 3, -4, -4, 26, 27, dent)
    dome(m, dent, (4.2, 3.2), z=28)
    m.put('Hat', -3, 3, -5, -5, 28, 29, lambda x, y, z: BLACK if z == 28 and abs(x) in (1, 2) else STEEL_LIGHT)  # a visor that no longer comes down
    m.put('Hat', -2, 2, -6, -6, 29, 30, STEEL)
    m.cut(2, 1, 29), m.cut(1, 1, 29)
    beard(m, BROWN_HAIR, low=20)
    return m


def unchained():
    m = harness(COALS, STEEL_LIGHT, hair=BLACK_HAIR, under=folds(BLUE, BLUE_DARK), low=8, belt_=LEATHER)
    skirt_ = Model()
    skirt(skirt_, CLOTH, low=4)
    for at, bone in skirt_.bones.items():
        if at[1] <= -3 and abs(at[0]) <= 2:
            m.bones[at], m.colors[at] = bone, tone(CLOTH, *at)
    chain = lambda x, y, z: STEEL_LIGHT if (x + z) % 2 else STEEL  # noqa: E731
    for z in range(13, 21):  # what held him, worn as another man would a sash
        for side in (1, -1):
            x = round(-4 + 8 * (z - 13) / 7) * side
            for y in (-4 if abs(x) > 1 else -5, 4):
                m.put(trunk(z), x, x, y, y, z, z, chain)
    m.put('Chest', -4, -4, -4, 4, 20, 20, chain), m.put('Chest', 4, 4, -4, 4, 20, 20, chain)
    for s in (1, -1):
        S = dwarf._side(s)
        m.put(S + 'LowerArm', 11 * s, 11 * s, -2, 2, 16, 20, STEEL_LIGHT)
        for z in range(12, 16):  # and a length still hanging from each wrist
            m.put(S + 'LowerArm', 11 * s, 11 * s, -2, -2, z, z, STEEL_LIGHT if z % 2 else STEEL)
    drop_none(m)
    closed_helm(m, COALS, STEEL_LIGHT)
    for x in range(-4, 5):
        if x not in (1, 2):
            m.put('Hat', x, x, -5 if abs(x) < 4 else -4, -5 if abs(x) < 4 else -4, 27, 28, chain)
    for i, y in enumerate(range(-3, 8)):  # and for a crest
        m.put('Hat', 0, 0, y, y, 30 if y < 5 else 28 - (y - 5) * 2, 31 if y < 5 else 30 - (y - 5) * 2, chain)
    return m


def lady_knight():
    m = harness(STEELS, BRASS_LIGHT, hair=FAIR_HAIR, low=0, pads=False)
    for y in range(-3, 4):
        for z in (13, 14):
            m.cut(4, y, z), m.cut(-4, y, z)
    skirt(m, CLOTH, lambda x, y, z: BRASS_LIGHT if z == 4 else tone(CLOTH, x, y, z), low=4, open_=2)
    for s in (1, -1):
        m.put('Front' + dwarf._side(s) + 'Flap', 2 * s, 4 * s, -4, -4, 9, 11, lambda x, y, z: STEEL_DARK if z % 2 else STEEL_LIGHT)
    belt(m, LEATHER, BRASS_LIGHT)
    link(m, -5, BRASS_LIGHT)
    front(m, 2, 14, 18, STEEL, -4)
    pauldrons(m, STEELS, BRASS_LIGHT, long=8, high=False)
    cloak(m, CLOTH, BRASS_LIGHT, low=4)
    collar(m, STEEL_LIGHT)
    long_hair(m, FAIR_HAIR)
    crop(m, FAIR_HAIR)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 25 and y == -3 and abs(x) <= 2, SKIN)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 22 and y == -3 and abs(x) <= 1, (206, 118, 112))
    paint(m, lambda b, x, y, z: b == 'Head' and abs(x) == 3, lambda x, y, z: FAIR_HAIR[y % 3 == 0])
    for s in (1, -1):
        m.put('Hat', 4 * s, 4 * s, -2, 2, 21, 25, lambda x, y, z: FAIR_HAIR[y % 3 == 0])
    m.put('Hat', -1, 1, 4, 5, 13, 25, lambda x, y, z: BLUE_LIGHT if z == 14 else FAIR_HAIR[1] if (z + abs(x)) % 3 == 0 else FAIR_HAIR[0])  # one long braid
    m.put('Hat', -3, 3, 4, 4, 21, 27, lambda x, y, z: FAIR_HAIR[x % 3 == 0])
    for x in range(-3, 4):
        on(m, x, -4, 26, BRASS_LIGHT)
    on(m, 0, -4, 27, BLUE_LIGHT), on(m, 0, -5, 26, BLUE_LIGHT)
    for s in (4, -4):
        for y in range(-3, 4):
            on(m, s, y, 26, BRASS)
    return m


def old_knight():
    m = harness(STEELS, BRONZE_LIGHT, hair=GREY_HAIR, under=folds(BLUE_DARK, NAVY), low=8, belt_=LEATHER)
    for x, z in ((-2, 17), (-1, 16), (0, 15), (2, 14), (3, 17)):  # every one with a story
        m.recolor(x, -4 if abs(x) <= 1 else -3, z, STEEL_DARK)
    pelt = fur(GREY_LIGHT, GREY, WHITE)
    cloak(m, CLOTH, GREY_LIGHT, low=4)
    m.put('Chest', -4, 4, -3, 5, 19, 20, pelt)
    rounded(m, (-4, 4), (-3, 5), (19, 20))
    for s in (1, -1):
        m.put(dwarf._side(s) + 'Pauldron', 4 * s, 8 * s, -3, 3, 20, 21, pelt)
        rounded(m, (8 * s,), (-3, 3), (20, 21))
    m.put('Chest', -2, 2, -4, -4, 19, 19, BRASS_LIGHT)
    paint(m, lambda b, x, y, z: b == 'Head' and z >= 25 and abs(x) <= 2, lambda x, y, z: SKIN if z >= 26 else SKIN if y == -3 else SKIN_DARK)
    paint(m, lambda b, x, y, z: b == 'Head' and z == 27, SKIN)
    m.put('Head', -2, 2, -2, 2, 28, 28, SKIN)
    rounded(m, (-2, 2), (-2, 2), (28,))
    rounded(m, (-3, 3), (-3, 3), (27,))
    paint(m, lambda b, x, y, z: b == 'Head' and z == 25 and y == -3 and abs(x) in (1, 2), GREY_HAIR[0])
    m.put('Head', -3, 3, 4, 4, 21, 25, lambda x, y, z: GREY_HAIR[(x + z) % 3 == 0])
    for s in (4, -4):
        m.put('Head', s, s, 0, 3, 21, 25, lambda x, y, z: GREY_HAIR[(y + z) % 3 == 0])
    m.recolor(1, -3, 24, WHITE), m.recolor(1, -3, 26, SCAR), m.recolor(1, -3, 25, SCAR), m.recolor(1, -3, 23, SCAR)
    beard(m, GREY_HAIR, low=20)
    m.put('Head', -2, 2, -5, -5, 16, 21, lambda x, y, z: BRASS_LIGHT if z == 17 and abs(x) <= 1 else GREY_HAIR[(x + z) % 3 == 0])
    for x in (-2, 2):
        for z in (16, 17):
            m.cut(x, -5, z)
    return m


FREEKNIGHTS = [('White Knight', white_knight), ('Great Helm', great_helm), ('Gothic Knight', gothic), ('Jouster', jouster),
               ('Black Knight', black_knight), ('Winged Lancer', winged_lancer), ('Dawn Knight', dawn_knight), ('Stag Knight', stag_knight),
               ('Lion Knight', lion_knight), ('Standard Bearer', standard_bearer), ('Marshal', marshal), ('Centurion', centurion),
               ('Boyar', boyar), ('Ronin', ronin), ('Crownbreaker', crownbreaker), ('Risen Militiaman', risen_militiaman),
               ('Hedge Knight', hedge_knight), ('Unchained', unchained), ('Lady Knight', lady_knight), ('Old Knight', old_knight)]


if __name__ == '__main__':
    human.write_all(FREEKNIGHTS, 'Freeknight', __doc__)
