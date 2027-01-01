"""21 to 40: the Legionnaire (3B in ../Legionnaires), when the iron no longer fits what is in it."""
from corrupt import *  # noqa: F403


def helmless(m, where=lambda x, y, z: True, cols=DEEP):
    """The helm gone, or broken away where that says, and what was under it."""
    strip(m, lambda b, x, y, z: b == 'Hat' and where(x, y, z))
    paint(m, lambda b, x, y, z: b == 'Head', mottle(cols))


def torn_mail(m, where, cols=DEEP):
    """Flesh where the rings have given way."""
    flesh = mottle(cols)
    paint(m, lambda b, x, y, z: where(b, x, y, z) and m.colors[(x, y, z)] in IRONS, flesh)


def tentacle_armed():
    m = legionnaire()
    tentacle_arm(m, 1)
    for x, reach_ in ((5, 2), (6, 2), (7, 1)):  # the sleeve it came out of
        for y in range(-2, 3):
            for z in range(16, 21):
                if max(abs(y), abs(z - 18)) == 2 and (x == 5 or (x + y * 2 + z) % 3):
                    put(m, 'LeftUpperArm', x, x, y, y, z, z, iron_mail)
    return done(m)


def visor_feelers():
    m = legionnaire()
    strip(m, lambda b, x, y, z: b == 'Hat' and y == -5 and z <= 23)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 24, DEEP[1])
    face_feelers(m, (18, 15, 17, 13, 16, 14, 18), top=23, y=-5)
    for s in SIDES:
        m.recolor(s, -5, 24, SICKLY), m.recolor(2 * s, -5, 24, SICKLY)
        feeler(m, both_ways([(4, -4, 22), (6, -5, 20), (7, -6, 17), (6, -6, 15)], s), 'Hat', DEEP, 2, blunt=0.1)
    return done(m)


def burst_helm():
    m = legionnaire()
    gone = lambda x, y, z: z >= 27 + (x < 0) + (x * 3 + y) % 2  # noqa: E731
    helmless(m, gone)
    paint(m, lambda b, x, y, z: b == 'Head' and z <= 24, IRON_DARK)
    disk(m, 28, 3.6, mottle(DEEP)), disk(m, 27, 3.9, mottle(DEEP))
    for way in ([(-2, -2, 28), (-3, -4, 30), (-5, -5, 30), (-7, -5, 28), (-7, -5, 26)], [(2, -2, 28), (2, -4, 30), (4, -6, 30), (5, -6, 27)], [(3, 0, 28), (6, 0, 30), (9, 0, 29), (10, 0, 26), (9, 0, 24)],
                [(-3, 1, 28), (-6, 1, 31), (-9, 1, 30), (-10, 1, 28)], [(1, 2, 28), (2, 5, 30), (3, 6, 27), (3, 6, 23), (4, 6, 21)], [(-1, 2, 28), (-3, 5, 29), (-4, 6, 26), (-4, 6, 24)], [(0, 0, 28), (0, 0, 31), (1, -1, 31)]):
        feeler(m, way, 'Hat', DEEP, 2, blunt=0.4)
    for s in SIDES:
        m.recolor(s, -5, 24, SICKLY)
    return done(m)


def burst_back():
    m = legionnaire()
    from_his_back(m, (BACK_UP, BACK_OUT, BACK_LOW))
    torn_mail(m, lambda b, x, y, z: b in ('LeftHand', 'RightHand'))
    for s in SIDES:
        m.recolor(s, -5, 24, SICKLY)
    return done(m)


def crab_claws():
    m = legionnaire()
    shell_ = mottle(CARAPACE)
    claw(m, 1, big=1), claw(m, -1)
    paint(m, lambda b, x, y, z: b == 'LeftUpperArm', shell_)
    m.put('LeftPauldron', 4, 9, -3, 3, 20, 21, shell_), rounded(m, (9,), (-3, 3), (20, 21)), m.put('LeftPauldron', 5, 8, -2, 2, 22, 22, shell_)
    for y in (-3, 3):
        m.put('LeftPauldron', 5, 9, y, y, 18, 19, shell_)
    for x, y in ((9, -2), (9, 2), (7, 0), (6, -2), (6, 2)):
        m.put('LeftPauldron', x, x, y, y, 22 if x == 9 else 23, 23, BONE)
    for s in SIDES:
        m.recolor(s, -5, 24, SICKLY)
        m.put('Hat', 2 * s, 2 * s, -5, -5, 29, 31, lambda x, y, z: SICKLY if z == 31 else CARAPACE[0]), m.put('Hat', 2 * s, 2 * s, -4, -4, 29, 29, CARAPACE[1])
    return done(m)


def eye_in_the_visor():
    m = legionnaire()
    strip(m, lambda b, x, y, z: b == 'Hat' and y == -5 and abs(x) <= 2 and 21 <= z <= 27)
    paint(m, lambda b, x, y, z: b == 'Head', RAW[1])
    great_eye(m, 0, 24, -5, 'Hat', r=2, lid=RAW[0])
    m.put('Hat', -3, 3, -4, -4, 21, 27, RAW[1])
    for x, z in ((-2, 21), (-2, 27), (2, 27), (2, 21), (-3, 24), (3, 24)):
        put(m, 'Hat', x, x, -5, -5, z, z, RAW[2])
    for x, low in ((-2, 18), (0, 19), (2, 17)):
        put(m, 'Hat', x, x, -5, -5, low, 20, lambda a, b, z: RAW[2] if z == low else RAW[0])
    small_eyes(m, [], back=True)
    return done(m)


def horns_grown():
    m = legionnaire()
    for s, k in ((1, 1), (-1, 0)):
        way = [(4, 1, 27), (6, 1, 29), (9, 1, 30), (11, 0, 28), (12, -1, 25), (11, -2, 22), (9, -3, 21), (7, -4, 22), (7, -5, 24)] if k else [(4, 1, 27), (6, 1, 29), (8, 1, 29), (10, 0, 27), (10, -1, 24), (9, -2, 22), (7, -3, 23)]
        feeler(m, both_ways(way, s), 'Hat', (BONE, BONE_DARK, BONES[2]), 3 if k else 2, blunt=0.3)
        for y in range(-1, 4):  # the iron round them has split
            for z in (25, 26, 27, 28):
                if (y * 2 + z) % 3 == 0 and m.bones.get((4 * s, y, z)) == 'Hat' and m.colors[(4 * s, y, z)] in IRONS:
                    m.recolor(4 * s, y, z, RAW[1])
        m.recolor(s, -5, 24, SICKLY)
        S = dwarf._side(s)
        for y, z in ((-1, 19), (1, 19), (0, 17)):
            put(m, S + 'Hand', 15 * s, 17 * s, y, y, z, z, lambda x, a, c: BONES[2] if abs(x) == 17 else BONE)
    spines(m, [(0, 19, 2, 1), (0, 16, 2, 1), (0, 13, 2, 1)])
    return done(m)


def half_helm():
    m = legionnaire()
    helmless(m, lambda x, y, z: x >= 1 + (z * 2 + y) % 2 or x >= 1 and z > 26)
    paint(m, lambda b, x, y, z: b == 'Head' and x <= 0, IRON_DARK)
    skin = mottle(DEEP)
    for z, r in ((28, 4.3), (29, 3.6), (27, 4.6), (26, 4.6)):
        disk(m, z, r, skin, only=lambda x, y: x >= 1)
    m.put('Hat', 1, 2, -4, -4, 24, 25, lambda x, y, z: PUPIL if (x, z) == (1, 24) else SICKLY), m.put('Hat', 1, 3, -5, -4, 26, 26, DEEP[1])
    for x, low in ((1, 16), (2, 18), (3, 15), (4, 18)):
        put(m, 'Hat', x, x, -5 + (x % 2), -5 + (x % 2), low, 23, lambda a, b, z: DEEP[2] if (z + a) % 3 == 0 else DEEP[0]), put(m, 'Hat', x, x, -4, -4, 20, 23, DEEP[1])
    feeler(m, [(4, 0, 24), (6, 0, 23), (8, 0, 24), (9, 0, 26)], 'Hat', DEEP, 2, blunt=0.2)
    m.recolor(-1, -5, 24, SICKLY)
    return done(m)


def legless():
    m = legionnaire()
    no_legs(m)
    for s in SIDES:
        feeler(m, both_ways([(5, -3, 8), (7, -5, 6), (9, -5, 7), (9, -5, 9)], s), 'Front' + dwarf._side(s) + 'Flap', DEEP, 2, blunt=0.2)
        m.recolor(s, -5, 24, SICKLY)
    torn_mail(m, lambda b, x, y, z: 'Hand' in b)
    return done(m)


def living_eye():
    m = legionnaire()
    strip(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y <= -3 and abs(x) <= 3 and 14 <= z <= 18)
    m.put('Spine', -3, 3, -3, -3, 14, 15, RAW[1]), m.put('Chest', -3, 3, -3, -3, 16, 18, RAW[1])  # the one on his coat opened
    for x in range(-3, 4):
        for z in range(13, 20):
            far = math.hypot(x, (z - 16) * 1.2)
            if far <= 3.7:
                color = RAW[0] if far > 2.9 else PUPIL if x == 0 and abs(z - 16) <= 1 else SICKLY if far <= 1.7 else LINEN_LIGHT
                put(m, trunk(z), x, x, -4, -4, z, z, color)
                if far <= 1.7:
                    put(m, trunk(z), x, x, -5, -5, z, z, color)
    for s in SIDES:
        for way in ([(4, -4, 17), (5, -5, 19), (4, -5, 21)], [(4, -4, 15), (6, -5, 14), (7, -6, 12)], [(2, -4, 13), (2, -5, 11), (3, -6, 8), (4, -6, 7)]):
            feeler(m, both_ways(way, s), 'Chest', RAW, 1)
    return done(m)


def torn_open():
    m = legionnaire()
    strip(m, lambda b, x, y, z: y <= -3 and abs(x) <= 2 and (b in ('Spine', 'Chest') or b == 'Hips' and z >= 8))
    for z in range(8, 20):  # a mouth from his collar to below his belt, on its side
        m.put(trunk(z), -2, 2, -3, -3, z, z, lambda x, y, c: (48, 26, 40) if abs(x) < 2 else GORE)
        put(m, trunk(z), -3, -3, -4, -4, z, z, RAW[0]), put(m, trunk(z), 3, 3, -4, -4, z, z, RAW[0])
        if z % 2:
            for s in SIDES:
                put(m, trunk(z), 2 * s, 2 * s, -4, -4, z, z, BONE), put(m, trunk(z), s, s, -4, -4, z, z, BONES[2]) if z % 4 == 1 else None
    m.put('Chest', -2, 2, -4, -4, 19, 19, RAW[0]), m.put('Hips', -2, 2, -4, -4, 8, 8, RAW[0])
    feeler(m, [(0, -3, 12), (0, -5, 11), (1, -7, 9), (1, -7, 6), (2, -7, 5)], 'Hips', RAW, 2, blunt=0.2)
    for s in SIDES:
        m.recolor(s, -5, 24, SICKLY)
    return done(m)


def four_armed():
    m = legionnaire()
    for s in SIDES:  # a second pair, and somebody made them sleeves
        for way, a, b in (([(4, 4, 18), (7, 4, 19), (10, 4, 21)], 3, iron_mail), ([(10, 3, 21), (11, 2, 25), (10, 0, 27)], 3, iron_mail)):
            for x, y, z in path(both_ways(way, s)):
                put(m, 'Chest', x, x + (a - 1) * s, y, y + 2, z, z + 1, b)
        put(m, 'Chest', 9 * s, 12 * s, 0, 2, 28, 29, mottle(DEEP))
        for x, y in ((9, 0), (11, 0), (12, 2)):
            put(m, 'Chest', x * s, x * s, y, y, 30, 31, lambda a, b, z: BONE if z == 31 else DEEP[0])
        m.recolor(s, -5, 24, SICKLY)
    torn_mail(m, lambda b, x, y, z: 'Hand' in b)
    small_eyes(m, [(-3, 19), (3, 19)])
    return done(m)


def reef():
    m = legionnaire()
    crust = lambda x, y, z: CARAPACE[2] if (x + y * 2 + z) % 4 == 0 else CARAPACE[0] if (x * 2 + y + z) % 3 else BONE_DARK  # noqa: E731
    helmless(m, lambda x, y, z: x >= 2 and z >= 25, CARAPACE)
    paint(m, lambda b, x, y, z: b == 'Hat' and x + z * 0.9 + (y * 3 + z) % 3 > 26.5, crust)
    paint(m, lambda b, x, y, z: (b.startswith('Left') and 'Arm' in b or b == 'LeftPauldron') and (x * 2 + y + z) % 5, crust)
    paint(m, lambda b, x, y, z: b in ('Chest', 'Spine') and y < 0 and x >= 3 and (x * 3 + z * 2) % 4, crust)
    disk(m, 27, 3.6, crust, only=lambda x, y: x >= 1), disk(m, 28, 3.2, crust, only=lambda x, y: x >= 1)
    coral_growth(m, [('Hat', 3, -2, 27, 4), ('Hat', 2, 1, 28, 3), ('Hat', 4, 1, 26, 3), ('Hat', 4, -1, 24, 2), ('Hat', 4, 3, 24, 3), ('LeftPauldron', 5, -1, 21, 3),
                     ('LeftPauldron', 7, 1, 21, 5), ('LeftPauldron', 8, -1, 21, 3), ('LeftPauldron', 6, 2, 21, 2), ('LeftPauldron', 9, 0, 19, 3)])
    m.put('Hat', 2, 3, -4, -4, 24, 25, lambda x, y, z: PUPIL if (x, z) == (2, 24) else SICKLY)
    m.recolor(-1, -5, 24, SICKLY)
    return done(m)


def ridden():
    m = legionnaire()
    strip(m, lambda b, x, y, z: b == 'Hat' and z >= 28)
    rider(m, z=27, r=(5.2, 5.6, 5.4, 4.8, 3.4))
    for s in SIDES:
        for way in ([(3, -6, 27), (4, -6, 25), (3, -6, 23), (4, -6, 20), (3, -6, 18)], [(5, -2, 27), (6, -3, 24), (7, -4, 21), (6, -5, 19)], [(5, 2, 27), (6, 3, 24), (7, 4, 20), (6, 5, 17)], [(2, 5, 27), (2, 6, 23), (3, 6, 19), (2, 6, 16)], [(5, 0, 27), (8, 0, 25), (10, 0, 26), (11, 0, 28)]):
            feeler(m, both_ways(way, s), 'Hat', CARAPACE, 2, blunt=0.3)
    return done(m)


def finned():
    m = legionnaire()
    scales = scaly(DEEP)
    fin = lambda x, y, z: BONE if z % 3 == 0 else DEEP[1] if (y + z) % 2 else DEEP[0]  # noqa: E731
    for z in range(13, 21):  # a sail down his back, and another over his head
        put(m, trunk(z), 0, 0, 4, 4 + min(2, (z - 11) // 2), z, z, fin)
    for y in range(-4, 7):
        top = 31 if -2 <= y <= 3 else 30
        put(m, 'Hat', 0, 0, y, y, 24 if y > 4 else 28, top - max(0, y - 4) * 2, lambda x, b, z: BONE if b % 3 == 0 else DEEP[0] if z % 2 else DEEP[1])
    paint(m, lambda b, x, y, z: 'Hand' in b or 'LowerArm' in b, scales)
    for s in SIDES:
        S = dwarf._side(s)
        for x in range(8, 14):
            put(m, S + reach(x), x * s, x * s, 2, 1 + min(x - 7, 3), 18, 18, lambda a, b, c: BONE if x % 3 == 0 else DEEP[2] if b % 2 else DEEP[1])
        for z in range(21, 28):
            put(m, 'Hat', 5 * s, (5 + min(z - 21, 3)) * s, 1, 1, z, z, lambda x, y, c: BONE if z % 3 == 0 else DEEP[0] if (x + z) % 2 else DEEP[1])
        for y in (-1, 1):
            put(m, S + 'Hand', 16 * s, 17 * s, y, y, 18, 18, BONE)
        m.recolor(s, -5, 24, SICKLY)
    clawed_feet(m, DEEP)
    return done(m)


def headless():
    m = legionnaire()
    strip(m, lambda b, x, y, z: b in ('Hat', 'Head'))
    flesh = mottle(RAW)
    m.put('Head', -2, 2, -2, 2, 21, 22, flesh), m.put('Head', -1, 1, -1, 1, 23, 24, flesh)
    for z in range(23, 30):  # what looks out, where he did
        for x in range(-3, 4):
            for y in range(-3, 4):
                if x * x + y * y + (z - 26) ** 2 <= 9.5 and (x, y, z) not in m.bones:
                    far = math.hypot(x, z - 26)
                    front_ = y < 0
                    m.put('Head', x, x, y, y, z, z, PUPIL if front_ and x == 0 and abs(z - 26) <= 1 else SICKLY if front_ and far <= 1.5 else LINEN_LIGHT if y <= 0 else RAW[0] if (x + z) % 3 else RAW[1])
    for s in SIDES:
        for way in ([(2, -2, 21), (4, -4, 22), (5, -6, 20), (5, -6, 18)], [(2, 0, 21), (5, 0, 23), (8, 0, 23), (9, 0, 26)], [(2, 2, 21), (4, 4, 23), (6, 5, 26), (5, 5, 28)], [(1, -2, 21), (1, -5, 20), (2, -6, 17), (1, -6, 15)]):
            feeler(m, both_ways(way, s), 'Hat', RAW, 2, blunt=0.2)
    return done(m)


def angler():
    m = legionnaire()
    strip(m, lambda b, x, y, z: b == 'Hat' and y == -5 and z <= 24)
    paint(m, lambda b, x, y, z: b == 'Head', INK[1])
    strip(m, lambda b, x, y, z: b == 'Hat' and y == -4 and z <= 23 and abs(x) < 4)
    m.put('Hat', -4, 4, -6, -4, 19, 20, mottle(INK)), rounded(m, (-4, 4), (-6,), (19, 20)), m.put('Hat', -3, 3, -5, -4, 21, 23, GORE)
    for x in range(-3, 4):
        if x % 2 == 0:
            put(m, 'Hat', x, x, -6, -6, 21, 22, BONE)
        else:
            put(m, 'Hat', x, x, -6, -6, 22 + (abs(x) == 1), 24, BONE)
    m.put('Hat', -3, 3, -5, -5, 24, 24, INK[0])
    for s in SIDES:
        m.put('Hat', 2 * s, 3 * s, -6, -5, 25, 25, lambda x, y, z: PUPIL if abs(x) == 2 else LINEN_LIGHT), m.put('Hat', s, 4 * s, -5, -5, 26, 27, IRON_DARK), m.put('Hat', 4 * s, 4 * s, -4, -1, 21, 23, lambda x, y, z: BONE if (y + z) % 2 else GORE)
    lure(m, y=-4)
    torn_mail(m, lambda b, x, y, z: 'Hand' in b, INK)
    return done(m)


def great_arm():
    m = legionnaire()
    no_arm(m, 1)
    flesh = lambda x, y, z: RAW[1] if (x * 3 + y * 5 + z * 7) % 11 == 0 else RAW[2] if (x + y * 2 + z) % 9 == 0 else RAW[0]  # noqa: E731
    for x in range(5, 18):  # it did not stop growing
        r = 2.3 if x < 8 else 3.3 if x < 10 else 2.9 if x < 12 else 3.9 if x < 16 else 3.2
        for y in range(-4, 5):
            for z in range(13, 23):
                if math.hypot(y, z - 18) <= r:
                    put(m, 'Left' + reach(x), x, x, y, y, z, z, flesh)
    for y, z in ((-2, 21), (0, 21), (2, 21), (-3, 17)):
        put(m, 'LeftHand', 17, 17, y, y, z, z, BONE)
    for (x, y, z), b in list(m.bones.items()):  # a cuff of mail is left at the shoulder, and a band that has sunk in
        if b.startswith('Left') and 'Arm' in b and (x == 5 or x == 6 and (y + z) % 3 or x == 12):
            m.recolor(x, y, z, iron_mail(x, y, z) if x < 7 else STEEL_LIGHT if z % 2 else IRON_LIGHT)
    ball(m, 11, -4, 18, 'LeftLowerArm', look=0), ball(m, 7, -4, 17, 'LeftUpperArm', look=1)
    for s in SIDES:
        m.recolor(s, -5, 24, SICKLY)
    return done(m)


def lit_within():
    m = legionnaire()
    hot = (212, 238, 146)
    crack = lambda x, y, z: (x * 2 + z * 3 + y) % 10 == 0 or (x * 3 - z * 2 + y * 2) % 13 == 0  # noqa: E731
    paint(m, lambda b, x, y, z: b == 'Hat' and m.colors[(x, y, z)] in IRONS and crack(x, y, z), lambda x, y, z: hot if (x + z) % 3 == 0 else SICKLY)
    paint(m, lambda b, x, y, z: 'Arm' in b and crack(x, y + 1, z), lambda x, y, z: SICKLY)
    for x in (-3, -2, -1, 1, 2, 3):
        m.recolor(x, -5, 24, hot if abs(x) < 3 else SICKLY)
    for x in (-1, 1):
        m.recolor(x, -5, 23, SICKLY), m.recolor(x, -5, 22, SICKLY_DARK)
    strip(m, lambda b, x, y, z: b == 'Hat' and z >= 30)
    for x, y, top in ((-2, -1, 31), (0, 0, 31), (2, 1, 31), (1, -2, 30), (-1, 2, 30), (3, -1, 30), (-3, 1, 30), (2, -1, 30)):  # and it gets out at the top
        put(m, 'Hat', x, x, y, y, 30, top, hot if top == 31 else SICKLY)
    for x, z in ((0, 19), (1, 18), (-1, 14), (0, 13), (3, 18), (-3, 14), (3, 13), (-3, 19)):
        m.recolor(*outer(m, x, z), SICKLY)
    for (x, y, z), b in list(m.bones.items()):
        if 'Hem' in b and z <= 4:
            m.recolor(x, y, z, SICKLY if z == 3 else SICKLY_DARK)
    eye(m, 16, shape=BIG_EYE, color=SICKLY), eye(m, 16, back=True, shape=BIG_EYE, color=SICKLY)
    return done(m)


def winged():
    m = legionnaire()
    wing(m, 1), wing(m, -1)
    for s in SIDES:
        m.recolor(s, -5, 24, SICKLY)
    strip(m, lambda b, x, y, z: b == 'Hat' and y == -5 and z <= 22)
    face_feelers(m, (20, 19, 18, 19, 18, 19, 20), top=22, y=-5)
    torn_mail(m, lambda b, x, y, z: 'Hand' in b)
    return done(m)


CHOSEN = [('Tentacle Arm', tentacle_armed), ('Visor Feelers', visor_feelers), ('Burst Helm', burst_helm), ('Burst Back', burst_back),
          ('Crab Claws', crab_claws), ('Eye in the Visor', eye_in_the_visor), ('Horns Grown', horns_grown), ('Half Helm', half_helm),
          ('Legless', legless), ('Living Eye', living_eye), ('Torn Open', torn_open), ('Four Arms', four_armed),
          ('Reef', reef), ('Ridden', ridden), ('Finned', finned), ('Headless', headless),
          ('Angler', angler), ('Great Arm', great_arm), ('Lit Within', lit_within), ('Winged', winged)]
