"""Eight beards for the dwarf to choose from, small to large, each on the dwarf of ../DwarfC and all else his.

    python make_beards.py <folder> [--bones]

Writes Beard1.vox ... Beard8.vox into the folder; with --bones also Beard<n>.json, which bone each voxel is drawn for.

A beard is on three bones: what is on the face (z 17 up) is the head's; below the chin it is the
Beard's, which turns with the head but hangs straight down however he bends; and from the belt down (z 9 and under) the
BeardEnd's, which a rising knee pushes out of its way. The belt's buckle (y -5, z 10-12) stays where it is, so a beard
that comes down to it passes in front of it.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'DwarfC'))

import make_dwarf_c as dwarf  # noqa: E402

HAIR = (148, 80, 42)
HAIR_SHADE = (126, 67, 36)
HAIR_LIGHT = (172, 98, 53)
STEEL = (176, 182, 190)  # beside the gold buckle, where a gold ring would run into it
GOLD = dwarf.GOLD
GOLD_LIGHT = dwarf.GOLD_LIGHT

FRONT = dwarf.FRONT  # the furthest forward any of them comes


def strands(x, y, z):
    """Hair in long strands a voxel across, the odd lighter one breaking them up."""
    if (abs(x) * 5 + z) % 11 < 2:
        return HAIR_LIGHT
    return HAIR_SHADE if abs(x) % 2 else HAIR


def hair(m, x0, x1, y0, y1, z0, z1, color=strands):
    """A box of hair, and the same mirrored; nothing already there is touched but on the face."""
    for x in range(x0, x1 + 1):
        for s in (-1, 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    if z < 17 and (s * x, y, z) in m.colors:
                        continue
                    if y == -5 and x <= 2 and 10 <= z <= 12:
                        continue  # the hole in the buckle
                    bone = 'Head' if z >= 17 else 'Beard' if z >= 10 else 'BeardEnd'
                    m.put(bone, s * x, s * x, y, y, z, z, color)


def cheeks(m):
    for x in (-2, 2):
        for z in (18, 19):
            m.recolor(x, -4, z, HAIR_SHADE)


def mouth(m):
    """The mouth a row lower, with a moustache over where it was."""
    for x in (-1, 0, 1):
        m.recolor(x, -4, 18, dwarf.SKIN)
    m.put('Head', 0, 0, -5, -5, 17, 17, dwarf.MOUTH)
    hair(m, 0, 2, -5, -5, 18, 18, HAIR_LIGHT)


def full(m):
    """What every full beard has on the face: cheeks, moustache, and the jaw out over the hood's edge."""
    cheeks(m)
    hair(m, 1, 2, -5, -5, 17, 17)
    mouth(m)
    hair(m, 1, 3, -6, -6, 17, 17)
    hair(m, 3, 3, -6, -6, 18, 18)
    hair(m, 1, 2, -6, -6, 18, 18, HAIR_LIGHT)


def trimmed(m):
    """Along the jaw only, no moustache."""
    cheeks(m)
    hair(m, 0, 2, -5, -5, 17, 17)


def goatee(m):
    """A moustache and a pointed tuft on the chin, the cheeks bare."""
    hair(m, 1, 1, -5, -5, 17, 17)
    mouth(m)
    hair(m, 0, 1, -6, -5, 15, 16)
    hair(m, 0, 0, -6, -5, 14, 14)
    hair(m, 0, 0, -6, -6, 13, 13, HAIR_LIGHT)


def rounded(m):
    """Full and rounded, to the middle of the chest."""
    full(m)
    hair(m, 0, 3, -6, -5, 15, 16)
    hair(m, 0, 2, -6, -5, 14, 14)
    hair(m, 0, 1, -6, -6, 13, 13, HAIR_LIGHT)


def bushy(m):
    """Wide and wild, past the hood on both sides, as broad as the chest."""
    full(m)
    hair(m, 3, 3, -6, -6, 19, 19)
    hair(m, 4, 4, -6, -5, 17, 18)
    hair(m, 1, 3, -7, -7, 17, 17)
    hair(m, 0, 5, -6, -5, 14, 16)
    hair(m, 0, 4, -7, -7, 14, 16)
    hair(m, 0, 4, -6, -5, 13, 13)
    hair(m, 0, 3, -7, -7, 13, 13)
    for x in (0, 2, 4):  # uneven tips
        hair(m, x, x, -6, -6, 12, 12, HAIR_LIGHT)


def forked(m):
    """Parted into two points that turn outward, a steel ring on each."""
    full(m)
    hair(m, 0, 3, -6, -5, 15, 16)
    hair(m, 1, 3, -6, -5, 14, 14)
    hair(m, 2, 4, -6, -5, 13, 13, STEEL)
    hair(m, 3, 4, -6, -5, 12, 12)
    hair(m, 3, 5, -6, -5, 11, 11)
    hair(m, 4, 5, -6, -6, 10, 10)
    hair(m, 5, 5, -6, -6, 9, 9, HAIR_LIGHT)


def pointed(m):
    """Long, narrowing all the way to a point below the belt."""
    full(m)
    hair(m, 0, 3, -6, -5, 14, 16)
    hair(m, 0, 2, -7, -7, 13, 16)
    hair(m, 0, 2, -6, -5, 12, 13)
    hair(m, 0, 1, -7, -7, 10, 12)
    hair(m, 0, 2, -6, -6, 11, 11)
    hair(m, 0, 1, -6, -6, 9, 10)
    hair(m, 0, 0, -7, -7, 9, 9)
    hair(m, 0, 0, -6, -6, 7, 8, HAIR_LIGHT)


def braided(m):
    """One thick braid down the middle bound in gold, and a thin one to either side."""
    full(m)
    hair(m, 0, 3, -6, -5, 15, 16)

    def plait(x, y, z):  # strands crossing from both sides, a light one every third row
        return HAIR_LIGHT if (z + abs(x)) % 3 == 0 else HAIR if (z + abs(x)) % 3 == 1 else HAIR_SHADE
    hair(m, 0, 1, -7, -5, 14, 14, GOLD)
    hair(m, 0, 1, -7, -6, 9, 13, plait)
    hair(m, 0, 1, -7, -6, 8, 8, GOLD)
    hair(m, 0, 1, -7, -6, 7, 7)
    hair(m, 0, 0, -6, -6, 6, 6, HAIR_LIGHT)
    hair(m, 3, 3, -6, -6, 11, 14, plait)
    hair(m, 3, 3, -6, -6, 10, 10, STEEL)
    hair(m, 3, 3, -6, -6, 9, 9, HAIR_LIGHT)


def great(m):
    """As broad as the chest and down over the belt, a drooping moustache on it and a gold clasp round its end."""
    full(m)
    hair(m, 4, 4, -6, -5, 17, 17)
    hair(m, 1, 3, -7, -7, 17, 17, HAIR_LIGHT)
    hair(m, 0, 4, -6, -5, 10, 16)
    hair(m, 0, 4, -7, -7, 13, 16)
    hair(m, 0, 3, -7, -7, 10, 12)
    hair(m, 3, 4, -7, -7, 14, 16, HAIR_LIGHT)  # the moustache's ends
    hair(m, 0, 3, -7, -6, 9, 9)
    hair(m, 0, 3, -7, -6, 8, 8, lambda x, y, z: GOLD_LIGHT if x == 0 else GOLD)
    hair(m, 0, 3, -7, -6, 7, 7)
    hair(m, 0, 2, -6, -6, 5, 6)
    hair(m, 0, 0, -6, -6, 4, 4, HAIR_LIGHT)
    hair(m, 2, 2, -6, -6, 4, 4, HAIR_LIGHT)


BEARDS = [trimmed, goatee, rounded, bushy, forked, pointed, braided, great]


def main():
    folder = os.path.abspath(sys.argv[1])
    dwarf.HERE = folder
    for number, beard in enumerate(BEARDS, 1):
        m = dwarf.build_dwarf()
        beard(m)
        for (x, y, z), color in m.colors.items():
            assert y >= -FRONT and m.colors.get((-x, y, z)) == color, (beard.__name__, x, y, z)
        name = 'Beard%d' % number
        offset = (dwarf.HALF_X, FRONT, 0)
        dwarf.write_vox(m.colors, name, offset)
        if '--bones' in sys.argv:
            with open(os.path.join(folder, name + '.json'), 'w') as f:
                json.dump({'%d,%d,%d' % (x + offset[0], y + offset[1], z): b for (x, y, z), b in m.bones.items()}, f)
        print('%s: %s, %d voxels of hair' % (name, beard.__name__, sum(c in (HAIR, HAIR_SHADE, HAIR_LIGHT) for c in m.colors.values())))


if __name__ == '__main__':
    main()
