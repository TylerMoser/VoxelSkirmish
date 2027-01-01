"""1 to 20: the Cultist (21B in ../Cultists), and what he got for it."""
from corrupt import *  # noqa: F403


def tentacle_armed():
    m = cultist()
    turn(m, lambda b, x, y, z: x > 0 and ('Chest' in b or b == 'Neck') or b == 'Head' and x > 0 and z <= 22)
    tentacle_arm(m, 1)
    for y in range(-2, 3):
        for z in range(16, 21):
            if max(abs(y), abs(z - 18)) == 2 and (y + z) % 3:
                m.put('LeftUpperArm', 5, 6, y, y, z, z, PLUM if (y + z) % 2 else PLUM_DEEP)  # what is left of that sleeve
    return done(m)


def bearded():
    m = cultist()
    turn(m, lambda b, x, y, z: b == 'Head' and z <= 23 or b in ('Neck', 'Chest'))
    face_feelers(m)
    for s in SIDES:
        feeler(m, both_ways([(4, -2, 22), (5, -3, 20), (6, -4, 18), (5, -5, 16)], s), 'Hat', DEEP, 1)
        m.recolor(s, -3, 24, SICKLY)
    return done(m)


def many_eyed():
    m = cultist()
    strip(m, lambda b, x, y, z: b == 'Hat' and y <= -4)
    paint(m, lambda b, x, y, z: b == 'Head' and y == -3 and z >= 23, PALLID)
    for x, z, s, look in ((-3, 24, 1, 1), (2, 24, 1, 0), (-1, 26, 1, 0), (1, 21, 1, 2)):  # apart, or they are only a mask
        ball(m, x, -4, z, 'Head', s, look=look)
    m.recolor(0, -3, 24, PUPIL), m.recolor(-2, -3, 22, PALLID_DARK)
    for x, z, look in ((-3, 16, 1), (1, 14, 2)):
        ball(m, x, -4, z, trunk(z), 1, look=look)
    for s in SIDES:
        S = dwarf._side(s)
        ball(m, 7 * s, -3, 18, S + 'UpperArm', s), ball(m, 12 * s, -3, 17, S + 'LowerArm', s, look=1)
        ball(m, 2 * s, -2, 2, S + 'LowerLeg', s, look=1)
    return done(m)


def burst_back():
    m = cultist()
    from_his_back(m, (BACK_UP, BACK_LOW))
    hole(m, [(x, z) for x in range(-3, 4) for z in range(14, 18) if (x + z) % 4], back=True, under=DEEP[1])
    turn(m, lambda b, x, y, z: b in ('Chest', 'Spine', 'Neck'))
    return done(m)


def crab_claw():
    m = cultist()
    claw(m, 1, big=1)
    shell_ = mottle(CARAPACE)
    paint(m, lambda b, x, y, z: b == 'LeftUpperArm', shell_)
    m.put('LeftPauldron', 4, 9, -3, 3, 20, 21, shell_), rounded(m, (9,), (-3, 3), (20, 21)), m.put('LeftPauldron', 5, 8, -2, 2, 22, 22, shell_)
    for y in (-3, 3):
        m.put('LeftPauldron', 5, 9, y, y, 18, 19, shell_)
    for x, y in ((9, -2), (9, 2), (7, 0), (6, -2), (6, 2)):
        m.put('LeftPauldron', x, x, y, y, 22 if x == 9 else 23, 23, BONE)
    for x, y, z in ((3, -3, 21), (3, -3, 22), (2, -3, 21), (3, -2, 21), (3, -1, 22), (2, -2, 19), (3, -2, 19), (3, -2, 18)):  # it has got as far as his jaw
        m.recolor(x, y, z, CARAPACE[1] if z % 2 else CARAPACE[0])
    return done(m)


def half_turned():
    m = cultist()
    strip(m, lambda b, x, y, z: b == 'Hat' and x > 0)
    scales = scaly(DEEP)
    paint(m, lambda b, x, y, z: b == 'Head' and x > 0, scales)
    turn(m, lambda b, x, y, z: x > 0)
    paint(m, lambda b, x, y, z: b.startswith('Left') and ('Arm' in b or 'Leg' in b or 'Hand' in b or 'Foot' in b), scales)
    ball(m, 1, -4, 24, 'Head', look=0), m.put('Head', 3, 3, -3, -3, 24, 25, DEEP[1])
    m.put('Head', 1, 3, -4, -4, 21, 22, lambda x, y, z: BONE if z == 22 and x % 2 else GORE)
    for z in range(21, 27):  # a fin for an ear
        put(m, 'Hat', 4, 4 + (z > 22) + (z > 24), 1, 1, z, z, lambda x, y, c: DEEP[2] if (c + x) % 2 else DEEP[1])
    for z in range(28, 31):
        put(m, 'Hat', 1, 1, z - 31, 31 - z, z, z, DEEP[2] if z == 30 else DEEP[0])
    for x in range(8, 13):  # and along his arm
        put(m, 'Left' + reach(x), x, x, 2, 2 + (9 < x), 18, 18, DEEP[2] if x % 2 else DEEP[1])
    clawed = lambda x, y, z: BONE if x == 16 else DEEP[0]  # noqa: E731
    for y in (-1, 1):
        put(m, 'LeftHand', 16, 17, y, y, 18, 18, clawed)
    return done(m)


def legless():
    m = cultist()
    no_legs(m)
    for s in SIDES:
        feeler(m, both_ways([(5, -3, 8), (6, -5, 5), (8, -6, 4), (9, -5, 6)], s), 'Front' + dwarf._side(s) + 'Hem', DEEP, 1)
    turn(m, lambda b, x, y, z: z <= 17 or 'Hand' in b)
    return done(m)


def medusa():
    m = cultist()
    bald(m)
    flesh = mottle(DEEP)
    paint(m, lambda b, x, y, z: b == 'Head' and (z >= 26 or y >= -1 and z >= 24 or y >= 2), flesh)
    disk(m, 28, 3.9, flesh)
    for s in SIDES:
        for way in ([(1, -3, 28), (2, -5, 28), (4, -6, 26), (5, -5, 24), (6, -5, 25)], [(3, -2, 28), (5, -3, 28), (7, -3, 25), (7, -3, 22), (8, -3, 21)], [(3, 1, 28), (6, 1, 29), (8, 1, 26), (8, 1, 22), (9, 0, 21)],
                    [(3, 2, 28), (4, 4, 28), (5, 5, 24), (5, 5, 20), (6, 5, 18)], [(1, 2, 28), (1, 5, 28), (2, 6, 24), (2, 6, 19), (1, 6, 17)], [(2, 0, 29), (3, 0, 31), (5, 0, 31), (6, -1, 30)]):
            feeler(m, both_ways(way, s), 'Hat', DEEP, 2, blunt=0.2)
        m.recolor(s, -3, 24, SICKLY)
    feeler(m, [(0, -3, 28), (0, -4, 30), (0, -6, 30), (-1, -6, 28)], 'Hat', DEEP, 1)
    return done(m)


def belly_maw():
    m = cultist()
    strip(m, lambda b, x, y, z: b in ('Spine', 'Chest', 'Hips') and y <= -3 and z >= 11)
    m.put('Hips', -4, 4, -3, -3, 10, 12, RAW[1]), m.put('Spine', -4, 4, -3, -3, 13, 15, RAW[0]), m.put('Chest', -3, 3, -3, -3, 16, 18, lambda x, y, z: plum(x, y, z) if z == 18 or abs(x) == 3 and z == 17 else RAW[1])
    maw(m, ((16, 2), (15, 3), (14, 3), (13, 3), (12, 2)), -4)
    feeler(m, [(0, -5, 13), (1, -6, 11), (1, -7, 8), (2, -7, 6)], 'Hips', RAW, 2, blunt=0.1)  # its tongue
    turn(m, lambda b, x, y, z: b in ('Neck', 'Chest'), RAW)
    for s in SIDES:
        m.recolor(s, -3, 24, SICKLY)
    return done(m)


def one_eye():
    m = cultist()
    bald(m)
    paint(m, lambda b, x, y, z: b == 'Head', lambda x, y, z: PALLID_DARK if (x * 3 + y * 5 + z) % 9 == 0 else PALLID)
    m.cut(0, -4, 23)
    great_eye(m, 0, 24, -4, 'Head', r=2, lid=PALLID_DARK)
    for x, z in ((-3, 26), (3, 22), (2, 27), (-3, 22), (3, 25)):  # what runs out to either side of it
        m.recolor(x, -3, z, RAW[0])
    for x in (-1, 0, 1):
        m.recolor(x, -3, 21, GORE)
    for s in SIDES:
        for y in (-2, 0, 2):
            m.recolor(3 * s, y, 24 + y // 2, RAW[0]), m.recolor(3 * s, y + 1, 25, RAW[0])
    return done(m)


def fish_faced():
    m = cultist()
    bald(m, DEEP)
    scales = scaly(DEEP)
    paint(m, lambda b, x, y, z: b == 'Head', lambda x, y, z: BONE_DARK if z <= 21 else scales(x, y, z))
    m.cut(0, -4, 23)
    m.put('Head', -3, 3, -5, -4, 21, 23, lambda x, y, z: GORE if z == 22 else BONE_DARK if z == 21 else DEEP[0]), rounded(m, (-3, 3), (-5,), (21, 22, 23))
    for x in (-2, 0, 2):
        m.recolor(x, -5, 22, BONE)
    for s in SIDES:
        m.put('Hat', 4 * s, 4 * s, -3, -1, 24, 26, lambda x, y, z: PUPIL if (y, z) == (-2, 25) else SICKLY), m.put('Head', 3 * s, 3 * s, -4, -4, 24, 26, lambda x, y, z: PUPIL if z == 25 else SICKLY)
        for z in range(21, 25):
            put(m, 'Hat', 4 * s, (4 + (z > 21) + (z > 23)) * s, 2, 2, z, z, lambda x, y, c: DEEP[2] if (x + c) % 2 else DEEP[1])
        for y in (0, 1):
            m.recolor(3 * s, y, 22, RAW[0])
    for y in range(-2, 5):
        put(m, 'Hat', 0, 0, y, y, 28 if y < 4 else 24, 30 - abs(y - 1) // 2, DEEP[2] if y % 2 else DEEP[1])
    turn(m)
    return done(m)


def faceless():
    m = cultist()
    paint(m, lambda b, x, y, z: b == 'Head' and y == -3 and abs(x) <= 2 and z <= 25, PALLID)
    m.cut(0, -4, 23)
    for z in range(21, 26):  # where it was; it opens, now and then
        m.recolor(0, -3, z, SICKLY if z in (22, 23, 24) else SICKLY_DARK)
    for s in SIDES:
        m.recolor(s, -3, 23, PALLID_DARK), m.recolor(2 * s, -3, 21, PALLID_DARK)
        for y in (-1, 1):  # his fingers go on longer than they did
            put(m, dwarf._side(s) + 'Hand', 16 * s, 17 * s, y, y, 17 + (y > 0), 17 + (y > 0), PALLID_DARK)
    for z, x in ((18, 0), (17, 0), (16, 0), (15, 0), (14, 0)):
        over(m, x, -3, z, SICKLY_DARK if z % 2 else SICKLY)
    return done(m)


def praying():
    m = cultist()
    limb_ = lambda bone, way, s: [put(m, bone, x, x + s, y, y, z - 1, z, lambda a, b, c: PALLID_DARK if c < z else PALLID) for x, y, z in path(both_ways(way, s))]  # noqa: E731
    for s in SIDES:  # four more hands than he had: two at prayer, two held up to whoever listens
        limb_('Chest', [(3, -3, 17), (5, -4, 16), (6, -5, 14), (4, -6, 14), (1, -6, 15)], s)
        limb_('Chest', [(4, 4, 18), (7, 4, 18), (9, 3, 20), (9, 2, 25)], s)
        put(m, 'Chest', s, s, -6, -6, 15, 19, PALLID), put(m, 'Chest', 8 * s, 11 * s, 2, 2, 26, 27, PALLID)
        for x, top in ((8, 29), (10, 30), (11, 29)):
            put(m, 'Chest', x * s, x * s, 2, 2, 28, top, PALLID)
        put(m, 'Chest', 7 * s, 7 * s, 1, 2, 26, 27, PALLID_DARK)
        put(m, 'Chest', 9 * s, 10 * s, 3, 3, 19, 21, PLUM_DEEP)
        m.recolor(s, -3, 24, SICKLY)
    put(m, 'Chest', 0, 0, -6, -6, 15, 19, PALLID_DARK)
    small_eyes(m, [(0, 25)])
    return done(m)


def coral_grown():
    m = cultist()
    crust = lambda x, y, z: CARAPACE[2] if (x + y * 2 + z) % 4 == 0 else CARAPACE[0] if (x * 2 + y + z) % 3 else BONE_DARK  # noqa: E731
    strip(m, lambda b, x, y, z: b == 'Hat' and x >= 1)
    paint(m, lambda b, x, y, z: b == 'Head' and (x >= 2 or x >= 0 and z >= 26), crust)
    paint(m, lambda b, x, y, z: b.startswith('Left') and 'Arm' in b and (x * 2 + y + z) % 5, crust)
    m.put('LeftPauldron', 4, 8, -3, 3, 20, 20, crust), rounded(m, (8,), (-3, 3), (20,))
    coral_growth(m, [('Hat', 2, -2, 28, 3), ('Hat', 1, 1, 28, 2), ('Hat', 3, 1, 28, 2), ('Hat', 4, -1, 25, 3), ('Hat', 4, 2, 23, 2), ('Hat', 1, -3, 28, 1),
                     ('LeftPauldron', 5, -2, 21, 3), ('LeftPauldron', 7, 1, 21, 4), ('LeftPauldron', 8, -1, 21, 2), ('LeftPauldron', 5, 2, 21, 2)])
    for x, z in ((3, 18), (4, 17), (3, 16), (2, 17), (4, 15), (3, 14), (2, 15)):
        over(m, x, -3, z, crust(x, -3, z))
    m.put('Head', 1, 1, -4, -4, 24, 24, SICKLY)
    return done(m)


def ridden():
    m = cultist()
    bald(m)
    skin = rider(m, z=25, r=(4.8, 5.2, 5.4, 5.2, 4.6, 3.6, 2.2))
    for s in SIDES:
        for way, bone in (([(2, -5, 24), (3, -5, 22), (2, -5, 20), (3, -5, 17), (2, -5, 15)], 'Hat'), ([(4, -2, 24), (5, -3, 21), (6, -4, 18), (5, -5, 16), (4, -5, 15)], 'Hat'),
                          ([(4, 2, 24), (5, 4, 21), (6, 5, 17), (5, 5, 14)], 'Hat'), ([(1, 4, 24), (1, 5, 20), (2, 5, 16), (1, 5, 14)], 'Hat'), ([(5, 0, 24), (7, 0, 22), (10, 0, 22), (11, 0, 24)], 'Hat')):
            feeler(m, both_ways(way, s), bone, CARAPACE, 2, blunt=0.2)
    paint(m, lambda b, x, y, z: b == 'Head' and z >= 23 and m.colors[(x, y, z)] != LIPS, skin)
    return done(m)


def swollen():
    m = cultist()
    lump = lambda x, y, z: RAW[1] if (x * 3 + y * 5 + z * 7) % 11 == 0 else RAW[0] if (x + y + z) % 6 == 0 else PALLID_DARK if (x * 2 + z) % 5 == 0 else PALLID  # noqa: E731
    for x in range(-4, 11):
        for y in range(-4, 8):
            for z in range(14, 29):
                if ((x - 5) / 4.6) ** 2 + ((y - 2.4) / 4.4) ** 2 + ((z - 21) / 5.6) ** 2 <= 1 and (x, y, z) not in m.bones and not (x <= 4 and y <= 4 and z > 20):
                    put(m, 'Chest', x, x, y, y, z, z, lump)
    for x, y, z, look in ((5, -2, 21, 0), (7, -2, 24, 1), (3, -3, 17, 2)):
        out = min((b for (a, b, c), _ in m.bones.items() if (a, c) in ((x, z), (x + 1, z), (x, z + 1))), default=-2)
        ball(m, x, out - 1, z, 'Chest', look=look)
    for x, y, z in ((6, 3, 27), (8, 2, 25), (4, 5, 25), (6, 6, 21), (2, 6, 20), (8, 4, 20)):
        put(m, 'Chest', x, x + 1, y, y, z, z + 1, SICKLY_DARK)
    turn(m, lambda b, x, y, z: b == 'Head' and x > 1 or b in ('Neck', 'Chest') and x > 0, RAW)
    return done(m)


def filled_with_light():
    m = cultist()
    grey = lambda x, y, z: PALLID_DARK if (x + y * 2 + z) % 5 else HOLLOW  # noqa: E731
    paint(m, lambda b, x, y, z: m.colors[(x, y, z)] in SKINS + SHADES, grey)
    crack = lambda x, y, z: (x * 2 + z * 3 + y) % 9 == 0 or (x * 3 - z * 2 + y * 2) % 11 == 0  # noqa: E731
    paint(m, lambda b, x, y, z: m.colors[(x, y, z)] in (PALLID_DARK, HOLLOW) and crack(x, y, z), lambda x, y, z: SICKLY if (x + z) % 3 else (208, 236, 142))
    for s in SIDES:
        m.recolor(s, -3, 24, (226, 244, 170)), m.recolor(2 * s, -3, 24, SICKLY), m.recolor(s, -3, 23, SICKLY), m.recolor(s, -3, 22, SICKLY_DARK)
    for x in (-1, 0, 1):
        m.recolor(x, -3, 21, SICKLY)
    for x, z in ((0, 18), (0, 17), (1, 16), (0, 15), (-1, 14), (0, 13), (1, 17), (-2, 16), (-1, 15), (2, 15), (3, 14)):
        over(m, x, -3, z, SICKLY) if (x + z) % 4 else over(m, x, -3, z, (208, 236, 142))
    strip(m, lambda b, x, y, z: b == 'Hat')
    hair = WHITE_HAIR
    paint(m, lambda b, x, y, z: b == 'Head' and m.colors[(x, y, z)] in BROWN_HAIR, strands(hair))
    disk(m, 28, 3.9, strands(hair))
    for x, y, top, lean in ((-3, -2, 30, -1), (-1, -2, 31, 0), (2, -2, 31, 1), (-2, 1, 31, -1), (1, 1, 31, 0), (3, 1, 30, 1), (0, 3, 30, 0)):  # on end, and staying there
        put(m, 'Hat', x, x + 1, y, y + 1, 28, 29, lambda a, b, c: hair[(a + c) % 2]), put(m, 'Hat', x + lean, x + lean, y, y, 29, top, lambda a, b, c: SICKLY if c == top else hair[0])
    for s in SIDES:
        put(m, 'Hat', 4 * s, 4 * s, -2, 2, 24, 27, strands(hair)), put(m, 'Hat', 5 * s, 5 * s, -1, 1, 26, 28, strands(hair))
    return done(m)


def angler():
    m = cultist()
    bald(m, INK)
    m.cut(0, -4, 23)
    m.put('Head', -3, 3, -5, -4, 20, 22, lambda x, y, z: GORE if z > 20 else INK[0]), rounded(m, (-3, 3), (-5,), (20, 21, 22))
    m.put('Head', -3, 3, -4, -4, 23, 23, INK[0])
    for s in SIDES:
        for x in (4,):
            m.put('Hat', x * s, x * s, -4, 0, 20, 23, lambda a, y, z: BONE if z in (21, 22) and y % 2 == 0 else GORE if z in (21, 22) else INK[0])
        m.put('Head', 2 * s, 2 * s, -4, -4, 25, 25, SICKLY)
    for x in range(-3, 4):
        m.put('Head', x, x, -6 if abs(x) < 3 else -5, -6 if abs(x) < 3 else -5, 21 if x % 2 else 20, 23 if x % 2 == 0 and abs(x) < 3 else 22, BONE) if x % 2 == 0 or abs(x) < 3 else None
    lure(m)
    turn(m, cols=INK)
    return done(m)


def bone_spined():
    m = cultist()
    spines(m, [(0, 18, 3, 1), (0, 14, 3, 1), (3, 19, 3, 1), (-3, 19, 3, 1), (3, 16, 3, 1), (-3, 16, 3, 1), (3, 13, 2, 1), (-3, 13, 2, 1)])
    for s in SIDES:
        S = dwarf._side(s)
        for y, z in ((-1, 19), (1, 19), (0, 17)):  # his hands have gone to knives
            put(m, S + 'Hand', 15 * s, 17 * s, y, y, z, z, lambda x, a, c: BONES[2] if abs(x) == 17 else BONE)
        feeler(m, both_ways([(10, 2, 18), (9, 4, 18), (8, 5, 18)], s), S + 'LowerArm', BONES, 1)
        for x, z in ((5, 20), (7, 20), (9, 20)):
            put(m, S + 'UpperArm', x * s, x * s, 0, 0, z, z + (x == 7), BONE)
        feeler(m, both_ways([(2, -3, 28), (3, -4, 30), (4, -3, 31)], s), 'Hat', BONES, 1)
    for z in (14, 16, 18):  # and his ribs are not where they were
        for s in SIDES:
            over(m, 2 * s, -3, z, BONE), over(m, 3 * s, -3, z, BONE), over(m, s, -3, z, BONE_DARK)
    for s in SIDES:
        m.recolor(s, -3, 24, SICKLY)
    return done(m)


def second_face():
    m = cultist()
    face = lambda x, y, z: PALLID_DARK if (x + y + z) % 5 == 0 else PALLID  # noqa: E731
    m.put('Chest', 5, 10, -2, 3, 20, 26, face), rounded(m, (5, 10), (-2, 3), range(20, 27))  # somebody he knew
    m.put('Chest', 5, 10, -2, 3, 27, 27, strands(BLACK_HAIR)), rounded(m, (5, 10), (-2, 3), (27,))
    m.put('Chest', 6, 9, -1, 2, 28, 28, strands(BLACK_HAIR))
    paint(m, lambda b, x, y, z: b == 'Chest' and 5 <= x <= 10 and z >= 21 and (y >= 2 or z >= 26), strands(BLACK_HAIR))
    for x in (6, 9):
        m.recolor(x, -2, 24, PUPIL), m.recolor(x, -2, 25, HOLLOW)
    for x in (7, 8):
        m.put('Chest', x, x, -2, -2, 21, 22, GORE)
    m.put('Chest', 7, 7, -3, -3, 23, 23, PALLID)
    turn(m, lambda b, x, y, z: b == 'Head' and x >= 2 or b in ('Chest', 'Neck') and 1 <= x <= 4 and y <= 0, RAW)
    return done(m)


CHOSEN = [('Tentacle Arm', tentacle_armed), ('Bearded', bearded), ('Many-Eyed', many_eyed), ('Burst Back', burst_back),
          ('Crab Claw', crab_claw), ('Half-Turned', half_turned), ('Legless', legless), ('Tentacle Hair', medusa),
          ('Belly Maw', belly_maw), ('One Eye', one_eye), ('Fish-Faced', fish_faced), ('Faceless', faceless),
          ('Praying Hands', praying), ('Coral-Grown', coral_grown), ('Ridden', ridden), ('Swollen', swollen),
          ('Filled with Light', filled_with_light), ('Angler', angler), ('Bone-Spined', bone_spined), ('Second Face', second_face)]
