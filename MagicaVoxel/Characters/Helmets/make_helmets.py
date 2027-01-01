"""Eight helmets for the dwarf to choose from in place of the drums, all on the dwarf of ../DwarfC with the braided
beard of ../Beards, and all else his.

    python make_helmets.py <folder>
    python make_helmets.py --layout <goat|ram|bull|antlers|wings|crest|crown|lamp>

The second prints what a dwarf's layout in VoxelRig.gd needs for that helmet, to paste there (../GUIDE.md, "Another dwarf").
The Guardian wears the ram's horns, a row shorter (../DwarfGuardian).

The first writes Helmet1.vox ... Helmet8.vox into the folder, and beside each a Helmet<n>.json: which bone every voxel is drawn for,
and what its rig needs: where the bones of what is on the helmet turn (in rig voxels) and by how much (degrees).

What stands to either side of the helmet is on LeftOrnament and RightOrnament, which the rig can hold turned; what is on the middle of it
is on Crest. All three go with the head, but are bones of their own so that hands are not kept clear of them.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Beards'))

import make_beards as beards  # noqa: E402

dwarf = beards.dwarf
GOLD, GOLD_LIGHT, GOLD_DARK = dwarf.GOLD, dwarf.GOLD_LIGHT, dwarf.GOLD_DARK
PLATE, PLATE_SHADE = dwarf.PLATE, dwarf.PLATE_SHADE
GREEN, GREEN_SHADE, GREEN_LIGHT = dwarf.ROBE, dwarf.ROBE_SHADE, (62, 112, 76)
EMERALD = (52, 168, 104)
STEEL, STEEL_DARK = (150, 156, 166), (92, 98, 110)
IVORY, IVORY_SHADE = (222, 204, 164), (194, 170, 126)
HORN, HORN_RIDGE, HORN_TIP = (190, 156, 110), (140, 106, 72), (74, 58, 48)
GOAT, GOAT_RING = (104, 88, 76), (74, 62, 56)
ANTLER, ANTLER_TIP = (140, 100, 64), (206, 178, 134)
LEATHER = (92, 60, 44)
FLAME, FLAME_LIGHT = (250, 200, 84), (255, 238, 170)


def put(m, x, y, z, color, crest=False):
    """A voxel to either side, or on the crest, wherever the head is not already."""
    for s in ((1,) if x == 0 else (-1, 1)):
        at = (s * x, y, z)
        if m.bones.get(at) in (None, 'LeftOrnament', 'RightOrnament', 'Crest'):
            bone = 'Crest' if crest or x == 0 else 'LeftOrnament' if s > 0 else 'RightOrnament'
            m.put(bone, *(v for c in at for v in (c, c)), color)


def curve(points):
    """A smooth line from the first point to the last, drawn toward those between (Bezier's)."""
    def at(t):
        now = points
        while len(now) > 1:
            now = [tuple(a + (b - a) * t for a, b in zip(p, q)) for p, q in zip(now, now[1:])]
        return now[0]
    return at


def tube(m, path, thick, color):
    """A horn along path(t), thick(t) voxels from its middle to its side, coloured by color(t)."""
    nearest = {}
    for step in range(301):
        t = step / 300.0
        c, r = path(t), thick(t)
        for x in range(math.floor(c[0] - r), math.ceil(c[0] + r) + 1):
            for y in range(math.floor(c[1] - r), math.ceil(c[1] + r) + 1):
                for z in range(math.floor(c[2] - r), math.ceil(c[2] + r) + 1):
                    off = math.dist(c, (x, y, z))
                    if off <= r and x > 0 and off < nearest.get((x, y, z), (9, 0))[0]:
                        nearest[(x, y, z)] = (off, t)
    for (x, y, z), (_, t) in nearest.items():
        put(m, x, y, z, color(t))


def goat(m):
    """Small, straight up off the brow and curving back, ringed."""
    rows = {25: (-3, -1), 26: (-3, -1), 27: (-2, 0), 28: (-1, 0), 29: (0, 1), 30: (1, 1)}
    for z, (y0, y1) in rows.items():
        for y in range(y0, y1 + 1):
            for x in (2, 3) if z < 29 else (3,):
                put(m, x, y, z, GOAT_RING if z % 2 else GOAT)
    return {'joint': (2.5, 25, 2), 'turn': (-8, 0, -20)}


RAM = """
...####...
..######..
..#######.
..##..###.
.......##.
#.....###.
##...###..
########..
.######...
"""


def ram(m):
    """A full curl to either side of the head, ridged: back from the brow, down behind the ear, and its tip forward and out."""
    rows = RAM.split()
    middle = (0.5, 24)
    for r, row in enumerate(rows):
        for c, mark in enumerate(row):
            if mark != '#':
                continue
            y, z = c - 4, 28 - r
            a = math.degrees(math.atan2(z - middle[1], y - middle[0]))
            along = (165 - a) % 360 / 345.0  # 0 at the root, 1 at the tip
            out = 4 + (along > 0.4) + (along > 0.75)
            color = HORN_TIP if along > 0.93 else HORN_RIDGE if int(along * 15) % 2 else HORN
            for x in (out,) if along > 0.93 else (out, out + 1):
                put(m, x, y, z, color)
            if along < 0.3:  # its root, let into the helmet
                put(m, 2, y, z, color)
                put(m, 3, y, z, color)
    return {'joint': (3.5, 26, 1), 'turn': (0, 14, 0)}


def bull(m):
    """Long, out to the side and up, ivory with dark tips, a gold collar at the root."""
    def color(t):
        return GOLD if t < 0.16 else HORN_TIP if t > 0.86 else IVORY_SHADE if t < 0.36 else IVORY
    tube(m, curve([(3.6, -1, 23), (9.6, -1, 21.6), (10.6, -1, 25), (9, -1, 30)]), lambda t: 1.8 - 1.15 * t, color)
    return {'joint': (3.5, 23, 0.5), 'turn': (0, 0, 0)}


def antlers(m):
    """A stag's, spreading up and out, three points a side."""
    def color(t):
        return ANTLER_TIP if t > 0.82 else ANTLER
    tube(m, curve([(2.4, -1, 25), (5.5, 1, 26), (8.8, 1, 27.5), (8, -1, 31)]), lambda t: 1.15 - 0.45 * t, color)
    tube(m, curve([(3.6, -0.5, 25.8), (4, -3, 26), (4.2, -4, 29)]), lambda t: 0.75, color)
    tube(m, curve([(5.6, 0.2, 26.6), (5.4, 0, 28), (5, -0.4, 31)]), lambda t: 0.75, color)
    return {'joint': (2.5, 25, 0.5), 'turn': (0, 0, 0)}


def wings(m):
    """A pair of wings swept up and back from the temples, gold at the root and along the front."""
    tops = {-2: (22, 26), -1: (22, 28), 0: (22, 29), 1: (23, 30), 2: (24, 31), 3: (26, 31), 4: (28, 30)}
    for y, (z0, z1) in tops.items():
        for z in range(z0, z1 + 1):
            front = z == z1 and y <= 1 or y == -2
            put(m, 4, y, z, GOLD if front else PLATE_SHADE if (y + (z - z0) // 5) % 2 else PLATE)
    for y, (z0, z1) in {-2: (22, 24), -1: (22, 25), 0: (22, 25), 1: (23, 24)}.items():
        for z in range(z0, z1 + 1):
            put(m, 5, y, z, GOLD_LIGHT if (y, z) == (-1, 23) else GOLD)
    return {'joint': (3.5, 22, 0.5), 'turn': (0, -14, -18)}


def crest(m):
    """A tall brush of dyed hair from brow to nape, on a gold ridge."""
    # The ridge follows the dome; the brush stands on it, highest a little forward, and falls behind.
    ridge = {-5: 24, -4: 25, -3: 26, -2: 26, -1: 26, 0: 26, 1: 26, 2: 25, 3: 24}
    tall = {-5: 2, -4: 3, -3: 4, -2: 5, -1: 5, 0: 5, 1: 4, 2: 5, 3: 5}
    for y, z0 in ridge.items():
        for x in (0, 1):
            put(m, x, y, z0, GOLD, True)
            for z in range(z0 + 1, z0 + tall[y] + 1):
                if x == 1 and z == z0 + tall[y]:
                    continue
                put(m, x, y, z, GREEN_LIGHT if z == z0 + tall[y] else GREEN if y % 2 else GREEN_SHADE, True)
    for z in range(18, 28):  # the tail, down the back of the hood
        for x in (0, 1):
            if z >= 21 or x == 0:
                put(m, x, 3, z, GREEN_SHADE if x else GREEN, True)
                if z >= 20:
                    put(m, x, 4, z, GREEN if x else GREEN_LIGHT, True)
    return {}


def crown(m):
    """A gold crown round the helmet, a tall point in front with an emerald in it."""
    ring = [(x, y) for x in range(0, 5) for y in range(-5, 4) if (x == 4) != (y in (-5, 3))]
    for x, y in ring:
        put(m, x, y, 23, GOLD_DARK, True)
        put(m, x, y, 24, GOLD, True)
        if (x + y) % 2 == 1:
            put(m, x, y, 25, GOLD, True)
            put(m, x, y, 26, GOLD_LIGHT, True)
    for x, z1 in ((0, 28), (1, 27)):
        for z in range(23, z1 + 1):
            put(m, x, -5, z, GOLD_LIGHT if z == z1 else GOLD, True)
    for z in (24, 25):
        put(m, 0, -6, z, EMERALD, True)
    return {}


def lamp(m):
    """A miner's lamp on the brow, on a leather strap round the helmet."""
    for (x, y, z), bone in list(m.bones.items()):
        if bone == 'Head' and z == 23 and m.colors[(x, y, z)] == PLATE:
            m.recolor(x, y, z, LEATHER)
    for x in range(0, 3):
        for z in range(22, 27):
            if x == 2 and z in (22, 26):
                continue
            put(m, x, -5, z, STEEL_DARK, True)
            rim = x == 2 or z in (22, 26)
            put(m, x, -6, z, STEEL if rim else FLAME_LIGHT if x == 0 and z == 24 else FLAME, True)
            if rim:
                put(m, x, -7, z, STEEL, True)
    put(m, 0, -5, 27, STEEL_DARK, True)  # its chimney
    return {}


HELMETS = [goat, ram, bull, antlers, wings, crest, crown, lamp]


def boxes(cells):
    """[cells] as boxes that hold nothing else, the biggest first."""
    left, out = set(cells), []
    while left:
        best = []
        for x, y, z in left:
            for grow in ((0, 1, 2), (1, 2, 0), (2, 0, 1), (1, 0, 2)):
                low, high = [x, y, z], [x, y, z]
                for axis in grow:
                    while True:
                        high[axis] += 1
                        if not all((a, b, c) in left for a in range(low[0], high[0] + 1)
                                   for b in range(low[1], high[1] + 1) for c in range(low[2], high[2] + 1)):
                            high[axis] -= 1
                            break
                size = (high[0] - low[0] + 1) * (high[1] - low[1] + 1) * (high[2] - low[2] + 1)
                if not best or (size, low) > (best[0], best[1]):
                    best = [size, low, high]
        out.append((tuple(best[1]), tuple(best[2])))
        left -= {(a, b, c) for a in range(best[1][0], best[2][0] + 1) for b in range(best[1][1], best[2][1] + 1)
                 for c in range(best[1][2], best[2][2] + 1)}
    return out


def layout(helmet):
    """What [helmet] needs of a dwarf's layout in VoxelRig.gd, made "from" [DWARF, DWARF_BEARD]: to paste there."""
    # On his head, as it is drawn: what the head already fills is the head's.
    dwarf._ornaments = lambda m: None
    m = dwarf.build_dwarf()
    rig = helmet(m)
    (jx, jy, jz), (a, yaw, roll) = rig.get('joint', (3.5, 25, 0)), rig.get('turn', (0, 0, 0))
    bones = [b for b in ('LeftOrnament', 'RightOrnament', 'Crest') if b in m.bones.values()]
    places = {'LeftOrnament': (jx, jy, jz), 'RightOrnament': (-jx, jy, jz), 'Crest': (0, 25, 0)}
    turns = {'LeftOrnament': (a, yaw, roll), 'RightOrnament': (a, -yaw, -roll), 'Crest': (0, 0, 0)}
    print('\t"joints": {')
    for b in bones:
        print('\t\t&"%s": Vector3(%g, %g, %g),' % ((b,) + places[b]))
    print('\t},\n\t"regions": [')
    for b in bones:
        cells = [(x + dwarf.HALF_X, y + dwarf.FRONT, z) for (x, y, z), on in m.bones.items() if on == b]
        for low, high in boxes(cells):
            print('\t\t[&"%s", Vector3i(%d, %d, %d), Vector3i(%d, %d, %d)],' % ((b,) + low + high))
    print('\t],')
    if 'Crest' in bones:
        print('\t"extra_bones": [[&"Crest", &"Head"]],')
    if any(any(turns[b]) for b in bones):
        print('\t"turns": {')
        for b in bones:
            if any(turns[b]):
                print('\t\t&"%s": Vector3(%g, %g, %g),' % ((b,) + turns[b]))
        print('\t},')


def main():
    if sys.argv[1] == '--layout':
        layout(next(h for h in HELMETS if h.__name__ == sys.argv[2]))
        return
    folder = os.path.abspath(sys.argv[1])
    dwarf.HERE = folder
    dwarf._ornaments = lambda m: None
    for number, helmet in enumerate(HELMETS, 1):
        m = dwarf.build_dwarf()
        beards.braided(m)
        rig = helmet(m)
        for (x, y, z), color in m.colors.items():
            assert -beards.FRONT <= y and 0 <= z < 32 and m.colors.get((-x, y, z)) == color, (helmet.__name__, x, y, z)
        name = 'Helmet%d' % number
        offset = (dwarf.HALF_X, beards.FRONT, 0)
        dwarf.write_vox(m.colors, name, offset)
        with open(os.path.join(folder, name + '.json'), 'w') as f:
            json.dump({'bones': {'%d,%d,%d' % (x + offset[0], y + offset[1], z): b for (x, y, z), b in m.bones.items()},
                       'joint': rig.get('joint', (3.5, 25, 0)), 'turn': rig.get('turn', (0, 0, 0))}, f)
        own = [p for p, b in m.bones.items() if b.endswith('Ornament') or b == 'Crest']
        print('%s: %s, %d voxels, to %d across and %d tall' % (
            name, helmet.__name__, len(own), 2 * max(abs(p[0]) for p in own) + 1, max(p[2] for p in own) + 1))


if __name__ == '__main__':
    main()
