"""The Breaker the user chose, the Smith (2 of make_breakers.py), with the horns of the Berserker (1) in his own dark horn, and
twelve beards to choose from: the eight of ../Beards, and four of a smith's own.

    python make_smiths.py <folder>
    python make_smiths.py --layout <letter>

The first writes SmithA.vox ... SmithL.vox into the folder, and beside each a Smith<letter>.json: which bone every voxel is
drawn for. The second prints the layout one needs in VoxelRig.gd, to paste there.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import make_breakers as breakers  # noqa: E402

gunners, wear, beards, dwarf, coats = breakers.gunners, breakers.wear, breakers.beards, breakers.dwarf, breakers.coats
hair = beards.hair
IRON, IRON_LIGHT = breakers.IRON, breakers.IRON_LIGHT


def plait(x, y, z):
    """Strands crossing, a light one every third row."""
    return (beards.HAIR_LIGHT, beards.HAIR, beards.HAIR_SHADE)[(z + abs(x)) % 3]


def twin(m):
    """Two thick braids, side by side, bound in steel."""
    beards.full(m)
    hair(m, 0, 3, -6, -5, 15, 16)
    hair(m, 1, 3, -7, -5, 14, 14, IRON_LIGHT)
    hair(m, 1, 3, -7, -6, 9, 13, plait)
    hair(m, 1, 3, -7, -6, 8, 8, IRON_LIGHT)
    hair(m, 1, 2, -6, -6, 7, 7)
    hair(m, 2, 2, -6, -6, 6, 6, beards.HAIR_LIGHT)


def banded(m):
    """Cut square, and held in two bands of iron."""
    beards.full(m)
    hair(m, 0, 3, -7, -5, 8, 16)
    for z in (14, 10):
        for x in range(-3, 4):
            for y in (-7, -6):
                m.put('Beard', x, x, y, y, z, z, IRON_LIGHT if x in (-2, 2) and y == -7 else IRON)
            if (x, -5, z) in m.colors and abs(x) == 3 and m.bones[(x, -5, z)] == 'Beard':
                m.recolor(x, -5, z, IRON)


def tied(m):
    """Tied up short, out of the fire's way: a green cord, and what is left under it sticking out."""
    beards.full(m)
    hair(m, 0, 3, -6, -5, 16, 16)
    hair(m, 0, 2, -6, -5, 15, 15)
    hair(m, 0, 1, -7, -5, 14, 14, lambda x, y, z: breakers.GREEN if x else breakers.GREEN_LIGHT)
    hair(m, 0, 2, -7, -5, 13, 13)
    hair(m, 0, 1, -7, -6, 12, 12)
    for x in (0, 2):
        hair(m, x, x, -7, -7, 12, 12, beards.HAIR_LIGHT)


def chops(m):
    """Great whiskers down both cheeks into a moustache, the chin bare."""
    beards.cheeks(m)
    m.put('Head', 0, 0, -5, -5, 17, 17, dwarf.SKIN)
    hair(m, 1, 1, -5, -5, 17, 17, dwarf.SKIN)
    hair(m, 2, 3, -5, -5, 17, 17)
    for x in (-1, 0, 1):
        m.recolor(x, -4, 18, dwarf.MOUTH if x == 0 else dwarf.SKIN)
    hair(m, 0, 3, -5, -5, 18, 18, beards.HAIR_LIGHT)
    hair(m, 1, 3, -6, -6, 18, 18, beards.HAIR_LIGHT)
    hair(m, 3, 4, -6, -5, 17, 17)
    hair(m, 3, 4, -5, -4, 18, 20)
    hair(m, 2, 4, -6, -5, 15, 16)
    hair(m, 3, 3, -6, -6, 14, 14, beards.HAIR_LIGHT)


BEARDS = [beards.forked, beards.trimmed, beards.goatee, beards.rounded, beards.bushy, beards.pointed, beards.braided,
          beards.great, twin, banded, tied, chops]
LETTERS = 'ABCDEFGHIJKL'


def build(letter):
    beards.HAIR, beards.HAIR_SHADE, beards.HAIR_LIGHT = breakers.AUBURN
    m = wear.bare(None)
    rig = breakers.smith(m, BEARDS[LETTERS.index(letter)], coats.great_ram)
    for x, y, z in m.colors:
        assert abs(x) <= dwarf.HALF_X and y >= -dwarf.FRONT and 0 <= z < 32, (letter, x, y, z)
    return m, rig


def main():
    if sys.argv[1] == '--layout':
        print(gunners.layout(*build(sys.argv[2])))
        return
    folder = os.path.abspath(sys.argv[1])
    dwarf.HERE = folder
    for letter, beard in zip(LETTERS, BEARDS):
        m, _ = build(letter)
        name = 'Smith' + letter
        size, count, _ = dwarf.write_vox(m.colors, name, (dwarf.HALF_X, dwarf.FRONT, 0))
        with open(os.path.join(folder, name + '.json'), 'w') as f:
            json.dump({'%d,%d,%d' % (x + dwarf.HALF_X, y + dwarf.FRONT, z): b for (x, y, z), b in m.bones.items()}, f)
        print('%s, %s: %d voxels, %d colours, %dx%dx%d' % ((name, beard.__name__, len(m.colors), count) + size))


if __name__ == '__main__':
    main()
