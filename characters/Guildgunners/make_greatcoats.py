"""The Guildgunner the user chose, the Greatcoat (4 of make_guildgunners.py), with twelve pairs of horns to choose from: seven
a ram's, five a goat's, all in the same dark horn, and all else his.

    python make_greatcoats.py <folder>
    python make_greatcoats.py --layout <letter>

The first writes GreatcoatA.vox ... GreatcoatL.vox into the folder, and beside each a Greatcoat<letter>.json: which bone every
voxel is drawn for. The second prints the layout one needs in VoxelRig.gd, to paste there.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import make_guildgunners as gunners  # noqa: E402

wear, helmets, beards, dwarf = gunners.wear, gunners.helmets, gunners.beards, gunners.dwarf
HORN, RIDGE, TIP = gunners.DARK_HORN


def through(points):
    """A smooth line through every one of the points (Catmull and Rom's), at an even share of it to each."""
    ends = [points[0]] + points + [points[-1]]

    def at(t):
        k = min(int(t * (len(points) - 1)), len(points) - 2)
        u = t * (len(points) - 1) - k
        a, b, c, d = ends[k:k + 4]
        return tuple(0.5 * (2 * q + (r - p) * u + (2 * p - 5 * q + 4 * r - s) * u * u + (3 * q - p - 3 * r + s) * u ** 3)
                     for p, q, r, s in zip(a, b, c, d))
    return at


def horn(m, points, thick, thin, ridges, turn=(0, 0, 0)):
    """A pair along these points, his left's given, from [thick] to [thin] voxels from the middle to the side, with so many
    ridges. The goggles stay in front of them."""
    kept = {at: m.colors[at] for at, bone in m.bones.items() if bone == 'Crest'}
    helmets.tube(m, through(points), lambda t: thick + (thin - thick) * t,
                 lambda t: TIP if t > 0.92 else RIDGE if int(t * ridges * 2) % 2 else HORN)
    for (x, y, z), color in kept.items():
        gunners.on(m, x, y, z, color)
    return {'joint': (2.5, 25, 1), 'turn': turn}


# --- A ram's ---

def ram(m):
    """As he was chosen: a full curl, the Guardian's shape."""
    return gunners.ram(m, gunners.OLD, HORN, RIDGE, TIP)


def small_ram(m):
    """A young ram's: the same curl, tight to the helmet."""
    return gunners.ram(m, gunners.YOUNG, HORN, RIDGE, TIP)


def great_ram(m):
    """An old ram's: thicker, and more than once round, the tips out past his cheeks."""
    return horn(m, [(2.5, -2, 24.5), (3.8, -1.2, 27.6), (4.8, 1.8, 29), (5.6, 5, 27.3), (6.2, 6, 23.6), (6.8, 3.6, 20.8),
                    (7.4, 0.2, 20.3), (8, -2.8, 21.8), (8.6, -4, 24.4), (9, -2.8, 26.4)], 1.95, 0.6, 9)


def half_curl(m):
    """Up off the brow, back, and down behind his ears, where they stop."""
    return horn(m, [(2.5, -1.8, 24.5), (3.8, -0.6, 27.4), (4.8, 2.4, 28.4), (5.4, 5.4, 26.2), (5.6, 6, 22.8), (5.4, 4.4, 20.2)],
                1.7, 0.55, 7)


def wide_ram(m):
    """Out to either side in an open spiral, the tips turned up and away."""
    return horn(m, [(2.5, -1, 24.5), (4.6, 0, 27.4), (7.2, 1.8, 28), (9.2, 2.6, 25.8), (9.6, 1.2, 22.8), (9.8, -1.6, 21.8),
                    (10.8, -3, 23.6), (12.6, -2.6, 25.4)], 1.6, 0.55, 8)


def forward_ram(m):
    """Down the sides of the helmet and forward, the tips turned up beside his cheeks."""
    return horn(m, [(2.4, 0.5, 25.4), (4.4, 1, 25.6), (5.6, 0.8, 23), (6, -1.2, 20.9), (6.4, -3.8, 20.8), (6.8, -5.2, 22.8),
                    (7, -5, 24.8)], 1.75, 0.55, 7)


def broken_ram(m):
    """As he was chosen, but his right one snapped off short and capped in brass."""
    rig = ram(m)
    for (x, y, z), bone in list(m.bones.items()):
        if bone == 'RightOrnament':
            if y > 1 or z < 25:
                m.cut(x, y, z)
            elif y == 1:
                m.recolor(x, y, z, gunners.BRASS_LIGHT if z >= 27 else gunners.BRASS)
    return rig


# --- A goat's ---

def short_goat(m):
    """The Initiate's."""
    kept = wear.helmets.GOAT, wear.helmets.GOAT_RING
    wear.helmets.GOAT, wear.helmets.GOAT_RING = HORN, RIDGE
    rig = gunners.goat(m)
    wear.helmets.GOAT, wear.helmets.GOAT_RING = kept
    return rig


def long_goat(m):
    """An ibex's: tall, and sweeping right back over his head."""
    return horn(m, [(2.6, -2, 24.5), (2.8, -1.8, 27.8), (3, -0.2, 29.9), (3.1, 2.8, 30.3), (3.2, 5.8, 28.8), (3.3, 7.6, 26.2)],
                1.45, 0.8, 9, (0, 0, -16))


def corkscrew(m):
    """A markhor's: straight up and apart, a ridge winding round them."""
    round_it = [(5, -1), (5, 0), (4, 1), (3, 1), (2, 0), (2, -1), (3, -2), (4, -2)]
    for z in range(24, 32):
        slim = z >= 30
        for x, y in ((3, -1),) if z == 31 else ((3, -1), (3, 0)) if slim else ((3, -1), (4, -1), (3, 0), (4, 0)):
            helmets.put(m, x, y, z, TIP if z == 31 else HORN)
        if not slim and z > 24:
            for k in range(3):  # a quarter of the way round to each row
                helmets.put(m, *round_it[(2 * z + k) % 8], z, RIDGE)
    return {'joint': (2.5, 25, 1), 'turn': (0, 0, -26)}


def swept_back(m):
    """Low along the sides of the helmet, straight back, the tips turned up behind it."""
    return horn(m, [(2.6, -2.4, 24.4), (3.8, -1.2, 25.8), (4.3, 2, 26.2), (4.5, 5.4, 26), (4.6, 7.8, 27.4), (4.7, 9, 29.6)],
                1.6, 0.8, 8, (0, -6, 0))


def spread_goat(m):
    """Out wide and then up, like a lyre."""
    return horn(m, [(2.5, -1, 24.4), (4.8, -0.8, 25.2), (7.2, -0.2, 26), (8.8, 0.6, 28), (8.6, 1.4, 30.2)], 1.6, 0.8, 7)


HORNS = [ram, small_ram, great_ram, half_curl, wide_ram, forward_ram, broken_ram,
         short_goat, long_goat, corkscrew, swept_back, spread_goat]
LETTERS = 'ABCDEFGHIJKL'


def build(letter):
    beards.HAIR, beards.HAIR_SHADE, beards.HAIR_LIGHT = gunners.BROWN
    m = wear.bare(None)
    rig = gunners.greatcoat(m, HORNS[LETTERS.index(letter)])
    for x, y, z in m.colors:
        assert abs(x) <= dwarf.HALF_X and y >= -dwarf.FRONT and 0 <= z < 32, (letter, x, y, z)
    return m, rig


def main():
    if sys.argv[1] == '--layout':
        print(gunners.layout(*build(sys.argv[2])))
        return
    folder = os.path.abspath(sys.argv[1])
    dwarf.HERE = folder
    for letter, kind in zip(LETTERS, HORNS):
        m, _ = build(letter)
        name = 'Greatcoat' + letter
        size, count, _ = dwarf.write_vox(m.colors, name, (dwarf.HALF_X, dwarf.FRONT, 0))
        with open(os.path.join(folder, name + '.json'), 'w') as f:
            json.dump({'%d,%d,%d' % (x + dwarf.HALF_X, y + dwarf.FRONT, z): b for (x, y, z), b in m.bones.items()}, f)
        own = [p for p, b in m.bones.items() if b.endswith('Ornament')]
        print('%s, %s: %d voxels of horn, %d across, %d tall' % (
            name, kind.__name__, len(own), 2 * max(abs(p[0]) for p in own) + 1, size[2]))


if __name__ == '__main__':
    main()
