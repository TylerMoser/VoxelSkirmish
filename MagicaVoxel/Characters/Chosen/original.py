"""41 to 60: new ones, no longer much like anything the others wear."""
from corrupt import *  # noqa: F403

GLOW = (212, 238, 146)


def husk(cols=DEEP, trousers=plum, hair=LANK_HAIR, legs=(4, 5), frayed=PLUM_DEEP, tie=True):
    """What is left of a man in a pair of torn trousers; [cols] for his skin, or None for his own."""
    m = person(plum, trousers, hair, boots=(SKIN, SKIN_DARK), sleeve=SKIN, tall=1)
    bare(m, chest=True)
    barefoot(m)
    for s, low in zip(SIDES, legs):
        torn_leg(m, s, low, frayed, seed=s)
    if tie:
        rope(m)
    lost(m)
    if cols:
        turn(m, cols=cols)
    return m


def robed(cols=DEEP, low=3, seed=5, hair=LANK_HAIR, lows=(3, 4, 5, 7, 8)):
    m = person(plum, plum, hair)
    bare_legs(m)
    skirt(m, plum, low=low)
    tatters(m, seed, lows)
    bell(m, plum, PLUM_DARK)
    lost(m)
    if cols:
        turn(m, cols=cols)
    return m


def round_head(m, rows, color, bone='Hat'):
    for z, r, y0 in rows:
        disk(m, z, r, color, y0=y0, bone=bone)


def talons(m, color=BONE):
    for s in SIDES:
        for y, z in ((-1, 19), (1, 19), (0, 17)):
            put(m, dwarf._side(s) + 'Hand', 16 * s, 17 * s, y, y, z, z, color)


def spawn():
    m = husk()
    octopus(m, lows=(17, 15, 18, 13, 17, 14, 18))
    wing(m, 1, big=0.85), wing(m, -1, big=0.85)
    talons(m), clawed_feet(m, DEEP)
    return done(m)


def squid_priest():
    m = robed(LILAC, lows=(3, 4, 3, 5))
    skin = mottle(LILAC)
    bald(m, LILAC), m.cut(0, -4, 23)
    shell(m, 21, 26, skin)
    round_head(m, ((27, 4.5, 0.4), (28, 4.3, 0.9), (29, 3.8, 1.5), (30, 3.2, 2.1), (31, 2.3, 2.7)), skin)
    for s in SIDES:  # the fins of its mantle
        for z, a, b in ((28, 5, 6), (29, 4, 8), (30, 4, 8), (31, 3, 6)):
            put(m, 'Hat', a * s, b * s, 2, 2, z, z, lambda x, y, c: LILAC[1] if abs(x) == b else LILAC[2])
        m.put('Hat', 4 * s, 5 * s, -4, -2, 23, 25, lambda x, y, z: PUPIL if (y, z) in ((-3, 24), (-4, 24)) and abs(x) == 5 or (abs(x), y, z) == (4, -4, 24) else SICKLY)
    for i, low in enumerate((13, 16, 12, 17, 12, 16, 13)):
        x = i - 3
        for z in range(low, 24):
            put(m, 'Hat', x, x, -5 - (i % 2 == 0), -5 - (i % 2 == 0), z, z, LILAC[2] if (z + i) % 3 == 0 else LILAC[i % 2])
        put(m, 'Hat', x, x, -5, -5, 21, 23, LILAC[1])
    for s in SIDES:  # the two long ones, to take hold with
        feeler(m, both_ways([(4, -4, 22), (6, -5, 20), (7, -6, 16), (7, -6, 11), (5, -6, 9)], s), 'Hat', LILAC, 1)
        m.put('Hat', 5 * s, 7 * s, -7, -6, 8, 9, LILAC[2])
        for x, top in ((2, 22), (4, 24), (5, 25)):  # a collar stiff enough to be somebody's best
            put(m, 'Chest', x * s, x * s, 5 - (x == 5), 5 - (x == 5), 17, top, lambda a, b, z: PLUM_LIGHT if z == top else PLUM_DARK)
    put(m, 'Chest', -3, 3, 5, 5, 16, 22, PLUM_DARK)
    m.put('Hips', -4, 4, -3, -3, 12, 12, PLUM_DEEP)
    eye(m, 15, shape=BIG_EYE)
    return done(m)


def deep_one():
    hide = ((74, 108, 106), (54, 82, 86), (104, 146, 134))
    m = husk(hide, tie=False)
    scales, belly = scaly(hide), (lambda x, y, z: BONE_DARK if z % 2 else BONE)
    paint(m, lambda b, x, y, z: m.colors[(x, y, z)] in hide, scales)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 2, belly)
    bald(m, hide), m.cut(0, -4, 23)
    shell(m, 23, 27, scales), m.put('Hat', -4, 4, -6, -4, 25, 27, scales), rounded(m, (-4, 4), (-6,), (25, 26, 27))
    m.put('Hat', -4, 4, -6, 1, 20, 21, lambda x, y, z: belly(x, y, z)), rounded(m, (-4, 4), (-6,), (20, 21))
    m.put('Hat', -3, 3, -5, -4, 22, 24, GORE)
    for s in SIDES:
        put(m, 'Hat', 4 * s, 4 * s, -5, 0, 22, 24, lambda x, y, z: BONE if (y + z) % 2 else GORE)
        m.put('Hat', 5 * s, 5 * s, -5, -3, 25, 27, lambda x, y, z: PUPIL if (y, z) == (-4, 26) else SICKLY)
        for z in range(21, 27):
            put(m, 'Hat', 5 * s, (5 + (z > 22) + (z > 24)) * s, 2, 3, z, z, lambda x, y, c: hide[2] if (x + c) % 2 else hide[1])
        for x in range(8, 14):
            put(m, dwarf._side(s) + reach(x), x * s, x * s, 2, 1 + min(x - 7, 3), 18, 18, hide[2] if x % 2 else hide[1])
    for x in range(-3, 4):
        put(m, 'Hat', x, x, -6, -6, 22 if x % 2 else 24, 22 if x % 2 else 24, BONE)
    for y in range(-4, 7):
        put(m, 'Hat', 0, 0, y, y, 28 if y < 5 else 24, 30 - abs(y - 1) // 3, hide[2] if y % 2 else hide[1])
    for z in range(13, 21):
        put(m, trunk(z), 0, 0, 3, 3 + min(2, (z - 11) // 2), z, z, hide[2] if z % 2 else hide[1])
    talons(m), clawed_feet(m, hide)
    loincloth(m, plum, PLUM_DEEP, 3), m.put('Hips', -4, 4, -3, 3, 12, 12, twist)
    for s in SIDES:  # somebody kept him, for a while
        S = dwarf._side(s)
        m.put(S + 'LowerArm', 13 * s, 13 * s, -2, 2, 16, 20, STEEL_DARK), rounded(m, (13 * s,), (-2, 2), (16, 20))
        for z in (13, 14, 15):
            m.put(S + 'LowerArm', 13 * s, 13 * s, 0, 0, z, z, STEEL_LIGHT if z % 2 else STEEL_DARK)
    return done(m)


def crab_man():
    m = husk(None)
    shell_, plate = mottle(CARAPACE), (lambda x, y, z: BONE_DARK if z % 2 == 0 else BONE)
    bald(m), long_hair(m, LANK_HAIR)
    for z, r in ((25, 6.2), (26, 7.2), (27, 7.5), (28, 7.2), (29, 6.2), (30, 4.6)):  # the shell came down over him
        disk(m, z, r, (lambda x, y, c: CARAPACE[1]) if z == 25 else shell_, inner=4.0 if z == 25 else -1, y0=0.8, deep=0.78)
    for x, y, z in ((-7, -2, 28), (7, -2, 28), (-5, -4, 28), (5, -4, 28), (-7, 2, 28), (7, 2, 28), (0, 1, 31), (-3, 0, 31), (3, 0, 31)):
        put(m, 'Hat', x, x, y, y, z, z + (z < 30), BONE)
    for s in SIDES:
        m.put('Hat', 2 * s, 2 * s, -5, -5, 28, 31, lambda x, y, z: PUPIL if z == 31 else SICKLY if z == 30 else CARAPACE[0])
        m.recolor(s, -3, 24, SICKLY)
        S = dwarf._side(s)
        paint(m, lambda b, x, y, z: b == S + 'UpperArm', shell_)
        for z in range(21, 25):
            put(m, 'Hat', 4 * s, 4 * s, -3, 0, z, z, CARAPACE[1])
        for way in ([(4, 1, 15), (7, 2, 17), (9, 2, 14), (9, 2, 10)], [(4, 2, 13), (7, 4, 14), (8, 4, 11), (8, 4, 7)]):  # and grew him the rest of its legs
            feeler(m, both_ways(way, s), 'Spine', (CARAPACE[0], CARAPACE[1], BONE), 1)
    m.put('Spine', -4, 4, -3, -3, 13, 15, plate), m.put('Chest', -4, 4, -3, -3, 16, 19, plate), rounded(m, (-4, 4), (-3,), (13, 19))
    claw(m, 1, big=1), claw(m, -1)
    paint(m, lambda b, x, y, z: 'LowerLeg' in b or 'Foot' in b, shell_)
    loincloth(m, plum, PLUM_DEEP, 4)
    return done(m)


def jellyfish():
    m = robed(None, lows=(3, 4, 5, 6))
    bald(m), long_hair(m, LANK_HAIR)
    bell_ = lambda x, y, z: RAW[2] if round(math.degrees(math.atan2(x, y - 0.5)) / 45) % 2 == 0 and z < 31 else LILAC[2] if z >= 30 else LILAC[0]  # noqa: E731
    for z, r, inner in ((25, 6.4, 5.3), (26, 6.6, 4.2), (27, 6.5, -1), (28, 6.2, -1), (29, 5.6, -1), (30, 4.7, -1), (31, 3.2, -1)):
        disk(m, z, r, (lambda x, y, c: LILAC[2] if (x + y) % 2 else LILAC[1]) if z == 25 else bell_, inner=inner, y0=0.5)
    for x, y, low in ((-5, -4, 15), (-3, -5, 12), (-1, -6, 16), (1, -6, 13), (3, -5, 17), (5, -4, 12), (-6, -1, 21), (6, -1, 21), (-6, 2, 21), (6, 2, 20), (-4, 5, 11), (-2, 6, 15), (0, 6, 10), (2, 6, 14), (4, 5, 9)):
        for z in range(low, 26):
            put(m, 'Hat', x, x, y + (z % 4 == 0 and y > 0) * -1, y, z, z, SICKLY if z == low else RAW[2] if z % 3 == 0 else LILAC[0])
    paint(m, lambda b, x, y, z: b == 'Head' and m.colors[(x, y, z)] in LANK_HAIR, LILAC[1])
    for s in SIDES:
        m.recolor(s, -3, 24, SICKLY)
    rope(m)
    return done(m)


def nautilus():
    m = robed(CARAPACE, seed=9)
    bald(m, (GORE, (48, 26, 40), GORE)), m.cut(0, -4, 23)
    for y in range(-7, 9):
        for z in range(20, 32):
            far, turn_ = math.hypot(y - 1.5, z - 26.2), math.degrees(math.atan2(z - 26.2, y - 1.5))
            if far > 5.6 or (y <= -3 and z <= 24):
                continue
            wide = 4 if far <= 4.4 else 3
            stripe = round((turn_ + far * 9) / 30) % 2 == 0
            put(m, 'Hat', -wide, wide, y, y, z, z, lambda x, b, c: CARAPACE[1] if abs(x) == wide and 1.2 < far < 2.2 else BONE if not stripe or far <= 1.2 else CARAPACE[0])
    put(m, 'Hat', -4, 4, -5, -4, 25, 25, CARAPACE[1]), put(m, 'Hat', -3, 3, -6, -5, 26, 26, CARAPACE[1])  # its hood, over what looks out
    for s in SIDES:
        m.put('Hat', 3 * s, 4 * s, -5, -4, 22, 24, lambda x, y, z: PUPIL if z == 23 and abs(x) == 3 else SICKLY if z > 21 else CARAPACE[2])
    for i, low in enumerate((16, 18, 14, 17, 15, 18, 16)):
        x = i - 3
        for z in range(low, 24 if abs(x) < 3 else 22):
            put(m, 'Hat', x, x, -5 - (i % 2), -4, z, z, CARAPACE[2] if (z + i) % 3 == 0 else CARAPACE[i % 2])
    rope(m)
    return done(m)


def drowned_corpse():
    dead = ((130, 172, 154), (88, 134, 124), (178, 200, 176))
    m = husk(dead, trousers=folds(PLUM_DARK, PLUM_DEEP), legs=(3, 6))
    skin = mottle(dead)
    bald(m, dead), m.put('Head', 0, 0, -4, -4, 23, 23, dead[0])
    m.put('Head', 1, 2, -3, -3, 24, 25, (30, 30, 40)), m.put('Head', -2, -1, -3, -3, 24, 24, lambda x, y, z: LINEN_LIGHT if x == -2 else PUPIL)
    m.put('Head', -1, 2, -3, -3, 21, 22, lambda x, y, z: BONE if z == 22 and x % 2 == 0 else GORE)
    m.put('Head', 1, 1, -4, -4, 24, 24, CARAPACE[0]), m.put('Head', 2, 2, -4, -4, 25, 25, CARAPACE[2])  # there is something living in there
    for z, r in ((28, 3.9), (27, 4.2)):
        disk(m, z, r, lambda x, y, c: WEED if (x + y * 2) % 3 else WEED_DARK, only=lambda x, y: y > -3 or x < 0 or z == 28)
    for x, y, low in ((-4, -2, 19), (-4, 0, 17), (-3, -4, 24), (-2, -4, 26), (4, -1, 21), (4, 1, 18), (-3, 4, 22), (3, 4, 23), (-4, 3, 20), (4, 3, 19)):
        for z in range(low, 28):
            put(m, 'Hat', x, x, y, y, z, z, WEED if z % 2 else WEED_DARK)
    for x in range(-3, 4):  # bloated
        put(m, 'Spine', x, x, -3, -3, 13, 15, skin)
    put(m, 'Spine', -2, 2, -4, -4, 13, 14, skin), put(m, 'Hips', -3, 3, -3, -3, 12, 12, twist)
    rust = lambda x, y, z: BROWN if (x + z) % 4 == 0 else IRON_LIGHT  # noqa: E731
    put(m, 'Chest', 0, 1, 3, 5, 9, 22, rust), put(m, 'Chest', -2, 3, 4, 4, 20, 21, rust), put(m, 'Chest', -1, 2, 4, 5, 23, 24, rust)  # what they tied him to
    for s in (-1, 1):
        for x, z in ((1, 8), (2, 8), (3, 8), (4, 9), (5, 9), (6, 10), (6, 11), (6, 12), (5, 11)):
            put(m, 'Chest', x if s > 0 else 1 - x, x if s > 0 else 1 - x, 5, 5, z, z, rust), put(m, 'Chest', x if s > 0 else 1 - x, x if s > 0 else 1 - x, 4, 4, z, z, IRON)
    for i, x in enumerate(range(-4, 5)):
        put(m, trunk(14 + i * 5 // 8), x, x, -4 if 14 + i * 5 // 8 < 15 and abs(x) < 3 else -3, -3, 14 + i * 5 // 8, 15 + i * 5 // 8, twist)
    m.put('Chest', -3, 3, -3, -3, 20, 20, twist), m.put('Chest', -3, 3, 3, 3, 20, 20, twist)
    for x, z in ((-3, 17), (-2, 17), (-3, 18)):
        put(m, 'Chest', x, x, -3, -3, z, z, BONE_DARK)
    return done(m)


def eye_stalks():
    m = robed(RAW)
    bald(m, RAW)
    m.cut(0, -4, 23)
    m.put('Head', -2, 2, -3, -3, 21, 22, lambda x, y, z: BONE if (x + z) % 2 else GORE)  # his own mouth, still talking
    for x in (-2, -1, 1, 2):
        m.recolor(x, -3, 24, RAW[1])
    disk(m, 28, 3.8, mottle(RAW))
    for way in ([(-3, -1, 28), (-5, -2, 29), (-8, -3, 29)], [(3, 0, 28), (6, -1, 27), (9, -2, 25)], [(0, -1, 28), (0, -2, 30)], [(-3, 0, 26), (-6, 0, 24), (-9, -2, 23)], [(2, -2, 28), (4, -3, 29), (5, -4, 29)], [(-1, 2, 28), (-3, 5, 27), (-5, 6, 24)], [(2, 2, 28), (4, 5, 28), (6, 5, 29)], [(-2, -3, 27), (-4, -5, 25), (-4, -5, 24)]):
        feeler(m, way, 'Hat', RAW, 2, blunt=0.1)
        x, y, z = way[-1]
        for a in (-1, 0, 1):
            for c in (-1, 0, 1):
                put(m, 'Hat', x + a, x + a, y - 1, y + 1, z + c, z + c, lambda p, q, o: PUPIL if (a, c) == (0, 0) and q == y - 1 else SICKLY if a * c == 0 and q == y - 1 else LINEN_LIGHT)
    rope(m)
    return done(m)


def walking_maw():
    m = person(plum, plum, LANK_HAIR, sleeve=SKIN, tall=1)
    bare(m), barefoot(m), torn_leg(m, 1, 4, PLUM_DEEP), torn_leg(m, -1, 5, PLUM_DEEP), rope(m), lost(m)
    strip(m, lambda b, x, y, z: b in ('Hat', 'Neck'))
    lump = lambda x, y, z: PALLID_DARK if (x * 3 + y * 5 + z * 7) % 9 == 0 else RAW[2] if (x + y * 2 + z) % 11 == 0 else PALLID  # noqa: E731
    paint(m, lambda b, x, y, z: b == 'Head', GORE), m.cut(0, -4, 23)
    m.put('Neck', -2, 2, -2, 2, 20, 20, GORE)
    for z in range(18, 32):  # he opened it to scream
        half, deep = (5, 3) if z in (18, 31) else (6, 4)
        for x in range(-half, half + 1):
            for y in range(-deep - (z < 22), deep + 1):
                edge = abs(x) == half or y == deep or z in (18, 31) or z <= 20 or z >= 30
                corner = abs(x) == half and (abs(y) >= deep)
                if edge and not corner:
                    bone = 'Chest' if z <= 20 else 'Hat'
                    if m.bones.get((x, y, z)) not in ('Head', 'LeftUpperArm', 'RightUpperArm'):
                        put(m, bone, x, x, y, y, z, z, RAW[0] if y <= -deep and z in (20, 30) else lump)
    m.put('Hat', -5, 5, 3, 3, 21, 29, (48, 26, 40))
    for x in range(-5, 6):
        long = 2 if x % 2 else 1
        put(m, 'Hat', x, x, -5, -5, 21, 20 + long, BONE), put(m, 'Hat', x, x, -4, -4, 30 - long, 29, BONES[2] if x % 2 else BONE)
    for s in SIDES:
        for y in (-2, 0, 2):
            put(m, 'Hat', 5 * s, 5 * s, y, y, 21, 22, BONE), put(m, 'Hat', 5 * s, 5 * s, y, y, 28, 29, BONE)
    feeler(m, [(0, -3, 23), (0, -6, 23), (1, -7, 20), (1, -7, 16), (3, -7, 14), (4, -7, 15)], 'Hat', RAW, 3, blunt=0.3)
    for x, y in ((-3, -3), (3, -3), (-4, 1), (1, -2), (4, 2)):
        put(m, 'Hat', x, x, y, y, 31, 31, SICKLY)
    return done(m)


def hollow():
    m = robed(None, hair=WHITE_HAIR)
    grey = (BONE_DARK, (150, 134, 108), BONE)
    turn(m, cols=grey)
    strip(m, lambda b, x, y, z: b in ('Spine', 'Chest') and abs(x) <= 3 and y <= 0 and 13 <= z <= 18)
    for z in range(13, 19):
        m.put(trunk(z), -3, 3, 1, 1, z, z, PLUM_DEEP)
        if z % 2 == 0:
            m.put(trunk(z), -3, 3, -3, -3, z, z, lambda x, y, c: BONE if x else BONES[2])
            for s in SIDES:
                m.put(trunk(z), 4 * s, 4 * s, -3, -2, z, z, BONE_DARK)
        m.put(trunk(z), 0, 0, -3, -3, z, z, BONE_DARK if z % 2 else BONES[2])
    for z, w in ((14, 1), (15, 2), (16, 2), (17, 1)):  # and it is at home
        m.put(trunk(z), -w, w, -1, 0, z, z, lambda x, y, c: GLOW if abs(x) + abs(c - 15.5) < 1.6 else SICKLY)
    for z in (13, 18):
        m.put(trunk(z), -3, 3, 0, 0, z, z, SICKLY_DARK)
    bald(m, grey), m.cut(0, -4, 23)
    for s in SIDES:
        m.put('Head', s, 2 * s, -3, -3, 24, 25, lambda x, y, z: GLOW if (abs(x), z) == (1, 24) else (30, 30, 40))
        m.recolor(3 * s, -3, 22, (150, 134, 108)), m.recolor(3 * s, -3, 21, (150, 134, 108))
    m.recolor(0, -3, 23, (30, 30, 40))
    for x in range(-2, 3):
        m.recolor(x, -3, 22, BONE if x % 2 else (30, 30, 40)), m.recolor(x, -3, 21, BONES[2] if x % 2 == 0 else (30, 30, 40))
    hood(m, PLUM, PLUM_DARK), rope(m)
    for x, y, z in ((-4, -2, 25), (4, 0, 26), (2, -2, 28), (-4, 2, 23)):
        m.cut(x, y, z)
    return done(m)


def chrysalis():
    m = husk(LILAC, trousers=plum, tie=False)
    skin = mottle(LILAC)
    bald(m, LILAC), m.cut(0, -4, 23)
    disk(m, 28, 3.6, skin), disk(m, 29, 2.9, skin, y0=1), disk(m, 30, 2.0, LILAC[1], y0=2)
    for s in SIDES:
        m.put('Head', 1 * s, 2 * s, -3, -3, 24, 25, BLACK), m.recolor(2 * s, -3, 25, LILAC[2]), m.put('Head', 3 * s, 3 * s, -3, -2, 23, 23, BLACK), m.put('Hat', 3 * s, 3 * s, -4, -4, 20, 22, LILAC[1]), m.put('Hat', 2 * s, 2 * s, -5, -4, 20, 20, LILAC[2])
        feeler(m, both_ways([(2, -2, 29), (3, -4, 31), (5, -5, 30)], s), 'Hat', (LILAC[1], LILAC[1], LILAC[2]), 1)
        for z in range(9, 20):  # wings, still wet
            put(m, trunk(max(z, 13)) if z > 12 else 'Chest', s, (4 - (z < 12)) * s, 4, 4, z, z, lambda x, y, c: RAW[2] if (abs(x) * 2 + c) % 4 == 0 else LILAC[2])
        talons(m, LILAC[1])
    old = lambda x, y, z: PALLID_DARK if (x + z * 2) % 5 == 0 else PALLID  # noqa: E731
    other = Model()
    skirt(other, old, low=5), tatters(other, 7, (5, 6, 7, 8), edge=PALLID_DARK)
    for at, b in other.bones.items():
        m.bones[at], m.colors[at] = b, other.colors[at]
    m.put('Hips', -4, 4, -3, 3, 12, 13, old), rounded(m, (-4, 4), (-3, 3), (12, 13)), m.put('Hips', 5, 5, -2, 2, 12, 12, PALLID_DARK), m.put('Hips', -5, -5, -2, 2, 12, 12, PALLID_DARK)
    m.put('Hips', -3, 3, -5, -4, 4, 11, old), rounded(m, (-3, 3), (-5,), (4, 5, 10, 11))  # his face, and his hair, upside down where he stepped out of them
    for x in (-2, -1, 1, 2):
        m.recolor(x, -5, 7, BLACK), m.recolor(x, -5, 8, PALLID_DARK)
    m.put('Hips', -1, 1, -5, -5, 10, 10, BLACK)
    m.put('Hips', -3, 3, -5, -4, 3, 4, strands(BROWN_HAIR)), m.put('Hips', -2, 2, -5, -5, 5, 5, strands(BROWN_HAIR))
    for s in SIDES:  # one empty glove of a hand either side
        m.put('Front' + dwarf._side(s) + 'Flap', 5 * s, 6 * s, -4, -3, 7, 11, old)
        for y in (-4, -3):
            m.put('Front' + dwarf._side(s) + 'Flap', 6 * s, 6 * s, y, y, 5 + (y == -3), 7, PALLID_DARK)
    return done(m)


def black_goat():
    pelt = fur(INK[0], INK[1], INK[2])
    m = husk(None, trousers=pelt, hair=(INK[0], INK[1]), legs=(-9, -9))
    for s in SIDES:
        S = dwarf._side(s)
        m.put(S + 'UpperLeg', s, 5 * s, -2, 2, 5, 9, pelt), rounded(m, (5 * s,), (-2, 2), range(5, 10))
        m.put(S + 'LowerLeg', s, 4 * s, -1, 2, 2, 4, pelt), m.put(S + 'LowerLeg', s, 4 * s, -1, 1, 1, 1, pelt)
        m.put(S + 'Foot', s, 4 * s, -3, 1, 0, 1, BONE_DARK)
        m.cut(2 * s, -3, 0), m.cut(2 * s, -3, 1), m.cut(4 * s, -3, 1)
        S = dwarf._side(s)
        paint(m, lambda b, x, y, z: b == S + 'LowerArm' or b == S + 'Hand', pelt)
        paint(m, lambda b, x, y, z: b == S + 'UpperArm' and x * s > 8, INK[0])
        m.put(S + 'Pauldron', 4 * s, 8 * s, -3, 3, 20, 20, pelt), rounded(m, (8 * s,), (-3, 3), (20,))
    talons(m, INK[1])
    bald(m, INK), m.cut(0, -4, 23)
    m.put('Head', -1, 1, -6, -4, 21, 24, lambda x, y, z: BONE_DARK if y == -6 or z == 21 else INK[2]), m.put('Head', -2, 2, -4, -4, 22, 25, INK[2])  # a goat's face, long in the jaw
    m.put('Head', -1, 1, -6, -6, 22, 22, GORE), m.put('Head', 0, 0, -5, -5, 24, 24, INK[2])
    disk(m, 28, 3.6, pelt)
    for s in SIDES:
        feeler(m, both_ways([(3, 1, 27), (6, 1, 30), (9, 1, 29), (11, 0, 26), (10, -1, 22), (8, -2, 21), (7, -3, 23), (8, -4, 25)], s), 'Hat', BONES, 3, blunt=0.35)
        m.put('Head', 2 * s, 2 * s, -4, -4, 24, 25, lambda x, y, z: PUPIL if z == 24 else SICKLY), m.recolor(3 * s, -3, 24, SICKLY)
        m.put('Hat', 4 * s, 6 * s, 0, 0, 23, 24, lambda x, y, z: RAW[1] if z == 24 and abs(x) > 4 else INK[0])
    m.put('Head', 0, 0, -4, -4, 26, 26, SICKLY)
    for x, low in ((-1, 17), (0, 14), (1, 16)):  # it is not a beard
        for z in range(low, 21):
            put(m, 'Hat', x, x, -5, -5, z, z, RAW[2] if (z + x) % 3 == 0 else RAW[0])
    put(m, 'Hat', -1, 1, -5, -4, 20, 20, RAW[1])
    m.put('Hips', -4, 4, -3, 3, 11, 12, pelt), rounded(m, (-4, 4), (-3, 3), (11, 12))
    loincloth(m, plum, PLUM_DEEP, 5, 1)
    return done(m)


def fungal():
    m = robed(None, seed=3)
    rot = (PALLID_DARK, (150, 134, 108), PALLID)
    turn(m, cols=rot)
    bald(m), paint(m, lambda b, x, y, z: b == 'Head' and z >= 24, BONE_DARK), paint(m, lambda b, x, y, z: b == 'Head' and y >= -1, lambda x, y, z: BONE if (x + y + z) % 3 else BONE_DARK)
    cap_ = lambda x, y, z: BONES[2] if (x * 2 + y * 3 + z * 5) % 11 in (0, 1) and z < 31 else CARAPACE[1] if z == 26 else CARAPACE[0]  # noqa: E731
    disk(m, 25, 6.3, lambda x, y, z: BONE if (round(math.degrees(math.atan2(x, y)) / 12)) % 2 else BONE_DARK, inner=3.0)
    for z, r in ((26, 7.3), (27, 7.2), (28, 6.7), (29, 5.8), (30, 4.6), (31, 2.9)):
        disk(m, z, r, cap_)
    for x in (-5, -2, 1, 4):
        put(m, 'Hat', x, x, -6, -6, 23 + (x % 2), 24, BONE)
    for bone, x, y, z, r in (('Chest', 2, 4, 18, 2), ('Chest', -2, 4, 14, 1), ('Chest', 3, 4, 13, 1)):  # more of them wherever there was room
        put(m, bone, x, x, y, y, z - 1, z + 1, BONE)
        put(m, bone, x - r, x + r, y, y + 2, z + 2, z + 2, lambda a, b, c: BONES[2] if (a + b) % 4 == 0 else CARAPACE[0]), put(m, bone, x - r + 1, x + r - 1, y, y + 1, z + 3, z + 3, CARAPACE[0]), put(m, bone, x, x, 3, y, z, z, BONE)
    for x, z in ((-3, 15), (-2, 14), (-3, 17), (3, 13), (2, 13), (-4, 16)):
        over(m, x, -3, z, BONE if (x + z) % 2 else BONE_DARK)
    for s in SIDES:
        m.recolor(s, -3, 23, SICKLY)
    rope(m)
    return done(m)


def stone_idol():
    stone = lambda x, y, z: STONE_DARK if (x * 5 + y * 3 + z * 7) % 13 in (0, 1) else STONE_LIGHT if (x * 3 + y * 7 + z * 2) % 17 == 0 else STONE  # noqa: E731
    m = husk(None, tie=False)
    paint(m, lambda b, x, y, z: True, stone)
    bald(m), m.cut(0, -4, 23)
    shell(m, 21, 28, stone), m.put('Hat', -4, 4, -3, 4, 29, 29, stone), rounded(m, (-4, 4), (-3, 4), (29,)), m.put('Hat', -3, 3, -2, 3, 30, 30, stone), rounded(m, (-3, 3), (-2, 3), (30,))
    for s in SIDES:
        m.put('Hat', s, 3 * s, -4, -4, 24, 25, (48, 52, 54)), m.put('Hat', 2 * s, 2 * s, -4, -4, 24, 24, SICKLY), m.put('Hat', s, 4 * s, -5, -5, 26, 26, STONE_LIGHT)
        m.put(dwarf._side(s) + 'Pauldron', 4 * s, 9 * s, -3, 3, 20, 21, stone), m.put(dwarf._side(s) + 'Pauldron', 5 * s, 9 * s, -3, -3, 18, 19, stone), rounded(m, (9 * s,), (-3, 3), (20, 21))
        m.put(dwarf._side(s) + 'LowerArm', 10 * s, 13 * s, -2, 2, 16, 20, stone), rounded(m, (13 * s,), (-2, 2), (16, 20))
    for i, low in enumerate((18, 16, 17, 15, 17, 16, 18)):  # as they had carved him, long before
        x = i - 3
        put(m, 'Hat', x, x, -5, -5, low, 23, lambda a, y, z: STONE_DARK if i % 2 else STONE_LIGHT if z == low else STONE), put(m, 'Hat', x, x, -4, -4, 20, 23, STONE_DARK)
    dark = (48, 52, 54)
    for x, z in ((-3, 19), (-2, 18), (-2, 17), (-1, 16), (-1, 15), (0, 14), (0, 13), (2, 16), (1, 16), (3, 17)):
        m.recolor(x, -2, z, SICKLY if (x + z) % 3 == 0 else dark)
    for x, z in ((3, 28), (3, 27), (2, 26), (-4, 24), (-4, 23)):
        if (x, -4, z) in m.bones:
            m.recolor(x, -4, z, dark)
    moss = lambda x, y, z: WEED_DARK if (x + y + z) % 3 == 0 else WEED  # noqa: E731
    for (x, y, z), b in list(m.bones.items()):
        if (x, y, z + 1) not in m.bones and b != 'Head' and (x * 7 + y * 5 + z) % 5 < 2 and z > 10:
            m.recolor(x, y, z, moss(x, y, z))
        elif z <= 2 and (x + y * 2 + z) % 3 == 0:
            m.recolor(x, y, z, moss(x, y, z))
    loincloth(m, plum, PLUM_DEEP, 3), m.put('Hips', -4, 4, -3, 3, 12, 12, twist)
    return done(m)


def lamprey():
    eel = ((92, 98, 124), (66, 70, 96), (150, 152, 170))
    m = husk(eel, legs=(3, 5))
    skin = mottle(eel)
    bald(m, eel), m.cut(0, -4, 23)
    shell(m, 20, 27, skin, y0=-4), disk(m, 28, 4.3, skin), disk(m, 29, 3.2, skin, y0=1)
    for x in range(-5, 6):  # all mouth, and in rings
        for z in range(19, 30):
            far = math.hypot(x, z - 24)
            if far <= 4.9:
                color = eel[1] if far > 4.2 else RAW[2] if far > 3.4 else (BONE if (x + z) % 2 else RAW[0]) if far > 2.3 else RAW[1] if far > 1.5 else (BONES[2] if (x + z) % 2 else GORE) if far > 0.9 else (30, 20, 32)
                put(m, 'Hat', x, x, -6 if far > 2.3 else -5, -4 if far > 2.3 else -5, z, z, color)
    for s in SIDES:
        for y in (-2, 0, 2):  # gills
            m.recolor(4 * s, y, 23, GORE), m.recolor(4 * s, y, 22, GORE)
        for x in range(1, 4):
            for z in (15, 17):
                m.recolor(x * s, -2, z, eel[1])
    for y in range(0, 6):
        put(m, 'Hat', 0, 0, y, y, 28 if y < 4 else 25, 31 - abs(y - 2) // 2, eel[2] if y % 2 else eel[1])
    for z in range(13, 21):
        put(m, trunk(z), 0, 0, 3, 4, z, z, eel[2] if z % 2 else eel[1])
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 1, eel[2])
    for x in (-3, 3):
        for z in range(13, 20):
            over(m, x, -3, z, PLUM_DARK), over(m, x, 3, z, PLUM_DARK)
        m.put('Chest', x, x, -2, 2, 20, 20, PLUM_DARK)
    talons(m)
    return done(m)


def conjoined():
    m = robed(None, seed=8)
    strip(m, lambda b, x, y, z: b in ('Hat', 'Head', 'Neck'))
    face = lambda x, y, z: PALLID_DARK if (x * 3 + y + z * 2) % 11 == 0 else PALLID  # noqa: E731
    m.put('Neck', -4, 4, -2, 2, 20, 20, PALLID_DARK)
    m.put('Head', -3, 3, -3, 3, 21, 26, face), m.put('Hat', -6, -4, -3, 3, 21, 26, face), m.put('Hat', 4, 6, -3, 3, 21, 26, face), rounded(m, (-6, 6), (-3, 3), range(21, 27))
    for s, hair, grin in ((1, BROWN_HAIR, True), (-1, LANK_HAIR, False)):  # the one is happy about it
        for x in range(1, 7):
            for y in range(-3, 5):
                for z in range(21, 30):
                    if z >= 27 or y >= 2 or x == 6 and z >= 23 and y >= -1 or y == -3 and z == 26 and x % 2:
                        if not (z == 29 and (x in (1, 6) or y in (-3, 4)) or z == 28 and x == 6 and y in (-3, 4)):
                            b = 'Head' if x <= 3 and y <= 3 and z <= 26 else 'Hat'
                            m.put(b, x * s, x * s, y, y, z, z, strands(hair))
        at = lambda x, z, color: m.put('Head' if x <= 3 else 'Hat', x * s, x * s, -3, -3, z, z, color)  # noqa: E731
        for x in range(1, 6):
            for z in range(21, 26):
                at(x, z, PALLID)
        for x in (2, 4):
            at(x, 24, PUPIL), at(x, 23, SHADE if grin else LILAC[1])
            if not grin:
                at(x, 22, LILAC[1])
        for x in (2, 3, 4):
            at(x, 21, (BONE if x == 3 else GORE) if grin else GORE if x == 3 else PALLID_DARK)
        if grin:
            at(1, 22, GORE), at(5, 22, GORE)
    for z in range(20, 30):  # and here is where they met
        for y in (-3, 4):
            put(m, 'Hat', 0, 0, y - (y < 0), y, z, z, RAW[1] if z % 2 else RAW[0]) if z < 29 else None
    m.put('Hat', 0, 0, -3, 4, 27, 28, RAW[0])
    for s in SIDES:
        m.put('Chest', 5 * s, 6 * s, -2, 2, 19, 20, plum), m.put('Chest', 4 * s, 4 * s, -2, 2, 20, 20, plum)
    for way in ([(4, -3, 16), (6, -5, 15), (5, -6, 17), (3, -6, 18)],):  # a hand between them, and it is nobody's
        for x, y, z in path(way):
            put(m, 'Chest', x, x, y, y, z - 1, z, face)
    for x, z in ((2, 19), (2, 17), (1, 18)):
        put(m, 'Chest', x, x, -6, -6, z, z, PALLID_DARK)
    rope(m)
    return done(m)


def night_sky():
    dark, deep_, pale = (40, 34, 62), (26, 24, 44), (70, 52, 104)

    def sky(x, y, z):
        k = (x * 73 + y * 151 + z * 283) % 97
        drift = math.sin(x * 0.55 + z * 0.4) + math.cos(y * 0.5 - z * 0.3)
        return BONES[2] if k < 4 else LILAC[0] if k < 7 else SICKLY if k == 7 else pale if drift > 0.9 else deep_ if drift < -0.5 else dark
    m = robed(None, lows=(4, 5, 7, 8))
    paint(m, lambda b, x, y, z: m.colors[(x, y, z)] in SKINS + SHADES or b in ('Head', 'Neck'), sky)
    torn = lambda x, z: abs(x - (1 if z % 3 else 0)) <= 1 + (z > 15) + (z > 17)  # noqa: E731  (his robe, and all there is under it)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and torn(x, z), sky)
    paint(m, lambda b, x, y, z: 'Arm' in b and abs(x) >= 11, sky)
    bald(m), m.cut(0, -4, 23)
    for (x, y, z), b in list(m.bones.items()):
        if b == 'Head' and abs(x) == 3 and abs(y) == 3:
            m.cut(x, y, z)
    disk(m, 28, 3.3, sky)
    for way in ([(-2, -1, 28), (-3, 0, 30), (-5, 1, 31)], [(1, -1, 28), (1, 0, 31), (3, 1, 31)], [(3, 0, 28), (5, 1, 29), (7, 2, 29), (8, 2, 31)], [(-3, 1, 27), (-5, 2, 28), (-8, 2, 28), (-9, 2, 30)], [(0, 3, 27), (0, 5, 28), (1, 6, 31)], [(4, 1, 25), (6, 2, 25), (7, 3, 24)], [(-4, 1, 25), (-6, 2, 24), (-7, 3, 25)]):
        line = path(way)
        for i, (x, y, z) in enumerate(line):  # and it goes up like smoke
            for a in range(2 if i < len(line) * 0.6 else 1):
                put(m, 'Hat', x, x, y + a, y + a, z, z, BONES[2] if i == len(line) - 1 else sky), put(m, 'Hat', x, x, y + a, y + a, z - 1, z - 1, sky)
    for s in SIDES:
        m.recolor(s, -3, 24, BONES[2]), m.recolor(2 * s, -3, 24, LILAC[0])
    rope(m)
    return done(m)


def spider_limbed():
    m = robed(None)
    chitin, eyes_ = (INK[0], INK[1], INK[2]), []
    for s in SIDES:
        for way in ([(2, 4, 18), (5, 5, 23), (9, 5, 28), (11, 4, 29), (13, 3, 24), (14, 2, 18), (15, 1, 12)], [(2, 4, 17), (6, 5, 19), (11, 5, 22), (14, 4, 22), (16, 3, 16), (17, 2, 9)], [(2, 4, 15), (6, 5, 14), (9, 5, 15), (11, 5, 10), (12, 4, 4)]):
            line = path(both_ways(way, s))
            for i, (x, y, z) in enumerate(line):
                thick = 2 if i < len(line) * 0.75 else 1
                for a in range(thick):
                    for c in range(thick):
                        put(m, 'Chest', x, x, y + a, y + a, z - c, z - c, BONE if i > len(line) - 4 else chitin[2] if c == 0 and i % 6 == 0 else chitin[0] if c == 0 else chitin[1])
        for x, z in ((1, 24), (3, 24), (2, 26)):
            eyes_.append((x * s, z))
        m.put('Hat', s, 2 * s, -5, -4, 20, 21, lambda x, y, z: BONE if z == 20 and abs(x) == 1 else INK[0])
    strip(m, lambda b, x, y, z: b == 'Hat' and y <= -4 and z >= 23)
    paint(m, lambda b, x, y, z: b == 'Head' and y == -3 and z >= 23, PALLID), m.cut(0, -4, 23)
    for x, z in eyes_:
        m.recolor(x, -3, z, BLACK), m.put('Head', x, x, -4, -4, z, z, SICKLY)
    put(m, 'Chest', -3, 3, 3, 4, 14, 19, lambda x, y, z: INK[2] if abs(x) == z - 14 and z < 18 else INK[0]), rounded(m, (-3, 3), (4,), (14, 19))
    paint(m, lambda b, x, y, z: 'Hand' in b or 'LowerArm' in b and abs(x) >= 12, INK[0])
    talons(m, INK[1])
    rope(m)
    return done(m)


def toad():
    hide = ((134, 152, 92), (100, 118, 72), (186, 192, 132))
    m = husk(hide, tie=False, legs=(3, 4))
    warty = lambda x, y, z: hide[1] if (x * 3 + y * 5 + z * 7) % 8 == 0 else hide[2] if (x * 5 + y * 3 + z * 2) % 11 == 0 else hide[0]  # noqa: E731
    for x in range(-7, 8):
        for y in range(-7, 6):
            for z in range(8, 20):
                if (x / 6.6) ** 2 + ((y + 0.6) / 5.6) ** 2 + ((z - 13) / 6.2) ** 2 <= 1 and (x, y, z) not in m.bones:
                    under = y < -2 and abs(x) <= 3
                    put(m, 'Hips' if z <= 12 else 'Spine', x, x, y, y, z, z, hide[2] if under and z % 3 else warty)
    for (x, y, z), b in list(m.bones.items()):
        if z == 10 and b in ('Hips', 'Spine') and abs(x) <= 7:
            m.recolor(x, y, z, twist(x, y, z))
        elif b == 'Hips' and z < 10:
            m.recolor(x, y, z, plum(x, y, z))
        elif b in ('Spine', 'Chest') and z >= 17 and (x + y * 2 + z) % 5 or b == 'Spine' and z in (15, 16) and abs(x) >= 4:
            m.recolor(x, y, z, PLUM_DEEP if z in (15, 17) and (x + y) % 2 else plum(x, y, z))  # his shirt has done what it could
    bald(m, hide), m.cut(0, -4, 23)
    m.put('Hat', -5, 5, -5, 4, 21, 26, warty), rounded(m, (-5, 5), (-5, 4), range(21, 27)), m.put('Hat', -4, 4, -4, 3, 27, 27, warty), rounded(m, (-4, 4), (-4, 3), (27,))
    m.put('Hat', -5, 5, -5, -5, 23, 23, GORE), m.put('Hat', -4, 4, -6, -5, 20, 22, hide[2]), rounded(m, (-4, 4), (-6,), (20, 21, 22))
    for s in SIDES:
        m.put('Hat', 5 * s, 5 * s, -4, -1, 23, 23, GORE), m.cut(5 * s, -5, 23)
        m.put('Hat', 2 * s, 5 * s, -5, -2, 27, 30, warty), rounded(m, (2 * s, 5 * s), (-5, -2), (30,))
        m.put('Hat', 2 * s, 5 * s, -6, -6, 27, 29, lambda x, y, z: PUPIL if z == 28 and abs(x) in (3, 4) else SICKLY)
        m.put('Hat', s, s, -6, -6, 25, 25, hide[1])
    feeler(m, [(1, -6, 22), (1, -7, 20), (2, -7, 16)], 'Hat', RAW, 2, blunt=0.3)
    clawed_feet(m, hide, hide[1])
    return done(m)


def urchin():
    m = robed(None, seed=11)
    ink = mottle(INK)
    bald(m)
    paint(m, lambda b, x, y, z: b == 'Head' and z >= 23, ink), m.cut(0, -4, 23)
    for z in range(23, 31):
        for x in range(-6, 7):
            for y in range(-6, 8):
                if x * x + (y - 0.3) ** 2 + (z - 26) ** 2 <= 5.1 ** 2 and m.bones.get((x, y, z)) != 'Head':
                    m.put('Hat', x, x, y, y, z, z, ink)
    spike = (PLUM_LIGHT, PLUM, LILAC[2])
    for a in range(0, 360, 36):
        for tilt, long in ((-14, 9.5), (14, 10.5), (40, 9)):
            turn_ = math.radians(a + (18 if tilt == 14 else 0))
            dx, dy, dz = math.sin(turn_) * math.cos(math.radians(tilt)), -math.cos(turn_) * math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
            if tilt == -12 and dy < -0.5:
                continue
            long = min([long] + [room / d for room, d in ((5.4, dz), (6.0, dy), (7.0, -dy)) if d > 0.05])
            if long < 5.4:
                continue
            tip = (round(dx * long), round(0.3 + dy * long), round(26 + dz * long))
            line = path([(round(dx * 4.5), round(0.3 + dy * 4.5), round(26 + dz * 4.5)), tip])
            for i, (x, y, z) in enumerate(line):
                put(m, 'Hat', x, x, y, y, z, z, spike[2] if i >= len(line) - 1 else spike[0] if i % 2 else spike[1])
    for x, y in ((-2, 0), (1, -2), (2, 2), (-1, 3)):
        put(m, 'Hat', x, x, y, y, 31, 31, spike[2])
    for x, z in ((-2, 25), (2, 25), (0, 27), (-2, 24), (2, 24)):
        y = min(b for (a, b, c), k in m.bones.items() if (a, c) == (x, z) and k in ('Hat', 'Head') and b >= -6)
        m.recolor(x, y, z, SICKLY)
    for s in SIDES:
        S = dwarf._side(s) + 'Pauldron'
        m.put(S, 5 * s, 8 * s, -2, 2, 20, 21, ink), rounded(m, (5 * s, 8 * s), (-2, 2), (21,))
        for x, y, dx in ((5, -2, 0), (7, 0, 1), (6, 2, 0), (8, -1, 2)):
            put(m, S, x * s, x * s, y, y, 21, 23, spike[1]), put(m, S, (x + (dx > 0)) * s, (x + (dx > 0)) * s, y, y, 23, 25, lambda a, b, z: spike[2] if z == 25 else spike[0])
    rope(m)
    return done(m)


CHOSEN = [('Spawn', spawn), ('Squid Priest', squid_priest), ('Deep One', deep_one), ('Crab Man', crab_man),
          ('Jellyfish', jellyfish), ('Nautilus', nautilus), ('Drowned', drowned_corpse), ('Eye Stalks', eye_stalks),
          ('Walking Maw', walking_maw), ('Hollow', hollow), ('Chrysalis', chrysalis), ('Black Goat', black_goat),
          ('Fungal', fungal), ('Stone Idol', stone_idol), ('Lamprey', lamprey), ('Conjoined', conjoined),
          ('Night Sky', night_sky), ('Spider-Limbed', spider_limbed), ('Toad', toad), ('Urchin', urchin)]
