"""Twelve of one Chosen, A to L, mixed by the user from four of the sixty: the crab's claw, its shell and one of its stalks from 25; on
the other side of him the reef from 33, over the helm and the shoulder, and at the end of that arm the tentacle from 21; and on his
chest the eye from 30. A is that and nothing else. Each of the others changes one thing about it, and L most of them at once; from C on, the
eye has only the feelers that hang from it, which leaves both arms easier to read.

    python make_mixed.py <folder> [numbers]

Writes into the folder, for each (A is 1), Mixed<n>.vox, .json and .lay, as make_chosen.py does.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from corrupt import *  # noqa: E402,F403

CRAB, REEF = 1, -1  # the side of him each is on: his left, and his right
BLEACHED = ((224, 212, 182), (184, 168, 136), (240, 230, 206))
NIGHT_SHELL = ((84, 62, 112), (58, 42, 84), (132, 106, 158))


def crusted(cols):
    return lambda x, y, z: cols[2] if (x + y * 2 + z) % 4 == 0 else cols[0] if (x * 2 + y + z) % 3 else cols[1]


def crab_side(m, cols=CARAPACE, great=False):
    s, S, shell_ = CRAB, dwarf._side(CRAB), mottle(cols)
    claw(m, s, cols, big=2 if great else 1)
    paint(m, lambda b, x, y, z: b == S + 'UpperArm', shell_)
    m.put(S + 'Pauldron', 4 * s, 9 * s, -3, 3, 20, 21, shell_), rounded(m, (9 * s,), (-3, 3), (20, 21)), m.put(S + 'Pauldron', 5 * s, 8 * s, -2, 2, 22, 22, shell_)
    for y in (-3, 3):
        m.put(S + 'Pauldron', 5 * s, 9 * s, y, y, 18, 19, shell_)
    for x, y in ((9, -2), (9, 2), (7, 0), (6, -2), (6, 2)):
        m.put(S + 'Pauldron', x * s, x * s, y, y, 22 if x == 9 else 23, 23, BONE)
    if great:
        for y in (-3, 3):
            put(m, S + 'LowerArm', 11 * s, 13 * s, y, y, 15, 22, shell_), put(m, S + 'Hand', 14 * s, 16 * s, y, y, 20, 24, shell_), put(m, S + 'Hand', 14 * s, 15 * s, y, y, 13, 15, shell_)
        for x, y in ((11, -1), (11, 1), (13, 0), (15, -1), (15, 1)):
            put(m, S + reach(x), x * s, x * s, y, y, 24 if x < 13 else 25, 25 if x < 13 else 26, BONE)
        put(m, S + 'LowerArm', 10 * s, 12 * s, -1, 1, 23, 23, cols[2])


def stalk(m, cols=CARAPACE):
    """The one that is left him."""
    m.put('Hat', 2 * CRAB, 2 * CRAB, -5, -5, 29, 31, lambda x, y, z: SICKLY if z == 31 else cols[0]), m.put('Hat', 2 * CRAB, 2 * CRAB, -4, -4, 29, 29, cols[1])


def branch(m, bone, points, cols, thick=2):
    line = path(both_ways(points, REEF))
    for i, (x, y, z) in enumerate(line):
        for a in range(thick if i < len(line) * 0.6 else 1):
            put(m, bone, x, x, y + a, y + a, z, z, cols[2] if i == len(line) - 1 else cols[1] if (i + a) % 4 == 3 else cols[0])


def reef_side(m, cols=CARAPACE, broken=False, antlers=False, arm=True):
    s, S, crust = REEF, dwarf._side(REEF), crusted(cols)
    if broken:
        strip(m, lambda b, x, y, z: b == 'Hat' and (x * s >= 1 + (z * 2 + y) % 2 or x * s >= 1 and z > 26))
        paint(m, lambda b, x, y, z: b == 'Head', lambda x, y, z: crust(x, y, z) if x * s > 0 else IRON_DARK)
        for z, r in ((26, 4.4), (27, 4.5), (28, 4.2), (29, 3.4)):
            disk(m, z, r, crust, only=lambda x, y: x * s >= 1)
        m.put('Hat', 4 * s, 4 * s, -2, 3, 21, 25, lambda x, y, z: crust(x, y, z) if (y + z) % 4 else cols[1])
        m.put('Hat', s, 3 * s, -4, -4, 21, 26, lambda x, y, z: cols[1] if z in (22, 26) else cols[0])
        m.put('Hat', s, 3 * s, -5, -5, 23, 25, lambda x, y, z: PUPIL if x * s == 2 and z < 25 else LINEN_LIGHT if x * s != 2 and z != 24 else SICKLY), m.put('Hat', s, 3 * s, -5, -5, 26, 26, cols[1])
        for x, z in ((1, 21), (2, 20), (3, 21), (3, 22)):
            put(m, 'Hat', x * s, x * s, -4, -4, z, z, cols[2] if x % 2 else cols[0])
    else:
        strip(m, lambda b, x, y, z: b == 'Hat' and x * s >= 2 and z >= 28)
        paint(m, lambda b, x, y, z: b == 'Hat' and x * s + z * 0.9 + (y * 3 + z) % 3 > 26.5, crust)
        disk(m, 28, 3.6, crust, only=lambda x, y: x * s >= 1)
        m.recolor(s, -5, 24, SICKLY)
    m.recolor(-s, -5, 24, SICKLY)
    if arm:
        paint(m, lambda b, x, y, z: (b.startswith(S) and 'Arm' in b or b == S + 'Pauldron') and (x * 2 + y + z) % 5, crust)
    m.put(S + 'Pauldron', 5 * s, 9 * s, -3, 3, 20, 20, crust), rounded(m, (9 * s,), (-3, 3), (20,))
    paint(m, lambda b, x, y, z: b in ('Chest', 'Spine') and y < 0 and x * s >= 3 and (x * 3 + z * 2) % 4, crust)
    coral_growth(m, [('Hat', 3 * s, -2, 28, 3), ('Hat', 2 * s, 1, 29, 2), ('Hat', 4 * s, 1, 26, 3), ('Hat', 4 * s, -1, 24, 2), ('Hat', 4 * s, 3, 24, 3), (S + 'Pauldron', 5 * s, -1, 21, 3),
                     (S + 'Pauldron', 7 * s, 1, 21, 5), (S + 'Pauldron', 8 * s, -1, 21, 3), (S + 'Pauldron', 6 * s, 2, 21, 2), (S + 'Pauldron', 9 * s, 0, 19, 3)], cols)
    if antlers:
        for way in ([(4, 0, 26), (7, 0, 26), (8, 0, 31)], [(7, 0, 26), (10, 0, 28), (11, 0, 31)], [(4, 2, 24), (7, 3, 24), (9, 3, 28)], [(5, 0, 26), (5, -2, 29), (6, -3, 31)], [(3, 3, 27), (4, 5, 29), (5, 5, 31)], [(10, 0, 28), (12, -1, 27), (13, -1, 29)]):
            branch(m, 'Hat', way, cols)
        for way in ([(6, 0, 21), (7, 0, 24), (6, 0, 27)], [(8, 1, 21), (10, 1, 24), (11, 1, 27)], [(7, -1, 22), (9, -2, 23), (9, -3, 26)]):
            branch(m, S + 'Pauldron', way, cols)


def tentacle_hand(m, cols=DEEP, reef_=CARAPACE, from_=11, ends=3):
    """Out of the coral from [from_] on, as thick there as the arm; [ends] is how many it goes off in."""
    s, S = REEF, dwarf._side(REEF)
    main, dark, light = cols
    no_arm(m, s, from_)
    for x in range(from_, 18 if ends == 3 else 14):
        wide = 2 if x < (14 if ends == 3 else 13) else 1
        for y in range(-wide, wide + 1):
            for z in range(18 - wide, 19 + wide):
                if wide == 2 and abs(y) == 2 and abs(z - 18) == 2 or x == 17 and abs(y) + abs(z - 18) == 2:
                    continue
                put(m, S + reach(x), x * s, x * s, y, y, z, z, light if y == -wide and x % 2 and abs(z - 18) < wide else dark if z == 18 - wide or y == -wide and abs(z - 18) < wide else main)
    if ends == 3:
        ways, fat = ([(17, 0, 19), (17, 0, 22), (15, 0, 23), (14, 0, 22)], [(17, -1, 18), (17, -3, 17), (16, -4, 16), (15, -3, 16)], [(17, 1, 17), (17, 2, 15), (16, 2, 14)]), 1
    else:  # no hand at all: it has come apart into arms of its own
        ways, fat = ([(13, 0, 19), (15, 0, 21), (17, 0, 22), (17, 0, 25), (15, 0, 26)], [(13, -1, 18), (15, -2, 18), (17, -3, 18), (17, -5, 19), (16, -6, 20)], [(13, 1, 18), (16, 2, 18), (17, 4, 17), (16, 5, 16)],
                     [(13, -1, 17), (15, -2, 15), (17, -2, 13), (16, -2, 11), (14, -2, 11)], [(13, 1, 17), (15, 2, 14), (15, 2, 11)], [(13, 0, 18), (17, 0, 18)]), 2
    for way in ways:
        feeler(m, both_ways(way, s), S + ('Hand' if fat == 1 else 'LowerArm' if way[0][0] < 13 else 'Hand'), cols, fat, blunt=0.3)
    lip = crusted(reef_)
    for y in range(-3, 4):  # the coral stands open round it
        for z in range(15, 22):
            if 2.1 < math.hypot(y, z - 18) <= 3.2 and (y * 2 + z) % 5:
                for x in (from_ - 1, from_ - 2):
                    put(m, S + reach(x), x * s, x * s, y, y, z, z, lip) if x < from_ - 1 or (y + z) % 2 else None


def chest_eye(m, lids=RAW, arms=RAW, feelers='short', r=3.7):
    """The one on his coat, open. It is all on the one bone, or its pupil bends where he does."""
    strip(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y <= -3 and abs(x) <= 3 and 14 <= z <= 18)
    m.put('Spine', -3, 3, -3, -3, 14, 15, lids[1]), m.put('Chest', -3, 3, -3, -3, 16, 18, lids[1])
    for x in range(-5, 6):
        for z in range(11, 20):
            far = math.hypot(x, (z - 16) * 1.2) if r < 4 else math.hypot(x, (z - 15.5) * 1.15)
            if far <= r and (x, -3, z) in m.bones or far <= r and abs(x) <= 4:
                k = far * 3.7 / r
                tall = abs(z - 16) <= 1 if r < 4 else 14 <= z <= 17
                color = lids[0] if k > 2.9 else PUPIL if x == 0 and tall else SICKLY if k <= 1.75 else LINEN_LIGHT
                put(m, 'Chest', x, x, -4, -4, z, z, color)
                if k <= 1.75:
                    put(m, 'Chest', x, x, -5, -5, z, z, color)
    ways = {'none': (), 'short': ([(4, -4, 17), (5, -5, 19), (4, -5, 21)], [(4, -4, 15), (6, -5, 14), (7, -6, 12)], [(2, -4, 13), (2, -5, 11), (3, -6, 8), (4, -6, 7)]),
            'low': ([(3, -4, 13), (4, -5, 11), (5, -6, 8), (4, -6, 6)], [(1, -4, 13), (1, -5, 10), (2, -6, 8)])}[feelers]
    for s in SIDES:
        for way in ways:
            feeler(m, both_ways(way, s), 'Chest', arms, 1)


def mixed(crab=CARAPACE, great=False, coral=CARAPACE, broken=False, antlers=False, whole_arm=False, ends=3, lids=RAW, arms=RAW, feelers='low', r=3.7):
    m = dark_templar(trim=STEEL_LIGHT)
    crab_side(m, crab, great)
    reef_side(m, coral, broken, antlers)
    stalk(m, crab)
    tentacle_hand(m, DEEP, coral, 7 if whole_arm else 11, ends)
    chest_eye(m, lids, arms, feelers, r)
    whole(m)
    return m


MIXED = [('As Asked', lambda: mixed(feelers='short')),
         ('Bare Eye', lambda: mixed(feelers='none')),
         ('Sea-Green Eye', lambda: mixed(lids=DEEP, arms=DEEP)),
         ('Great Eye', lambda: mixed(feelers='none', r=4.9)),
         ('Long Tentacle', lambda: mixed(whole_arm=True)),
         ('Many Ends', lambda: mixed(ends=6)),
         ('Broken Helm', lambda: mixed(broken=True)),
         ('Coral Antlers', lambda: mixed(antlers=True)),
         ('Bleached Reef', lambda: mixed(coral=BLEACHED)),
         ('Great Claw', lambda: mixed(great=True)),
         ('Violet Claw', lambda: mixed(crab=NIGHT_SHELL)),
         ('All at Once', lambda: mixed(great=True, broken=True, antlers=True, ends=6, lids=DEEP, arms=DEEP))]


if __name__ == '__main__':
    human.write_all(MIXED, 'Mixed', __doc__)
