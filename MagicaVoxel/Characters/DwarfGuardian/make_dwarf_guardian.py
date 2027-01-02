"""The Dwarven Guilds' Guardian: the dwarf of ../DwarfC with the braided beard of ../Beards and the ram's horns
of ../Helmets in place of his drums. Writes, beside this file:

    DwarfGuardian.vox    him in the T-pose the game's rig needs (vcom/Scripts/Characters/VoxelRig.gd, its
                         DWARF_GUARDIAN layout), 29 voxels tall, in the Dwarven Guilds' palette
                         (../_tools/palette.py)
    Preview.png          him from four sides, as drawn

    python make_dwarf_guardian.py [--bones <out.json>]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the
layout's regions against. ../_tools/build.py runs all of this and puts him in the game.

To change what is his alone, change it here; what every dwarf shares is in ../DwarfC/make_dwarf_c.py.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '_tools'))

import dwarves  # noqa: E402  (first: it finds the others)
import make_helmets as helmets  # noqa: E402

beards, dwarf = helmets.beards, helmets.dwarf
NAME = 'DwarfGuardian'

# The ram's horns of ../Helmets, front to the left, a row shorter: their curls end a voxel further up, clear
# of the pauldrons and fists that went into them in every throw, cheer and draw.
HORN = """
...####...
..######..
..#######.
..##..###.
#.....###.
##...###..
########..
.######...
"""


def build():
    dwarf._ornaments = lambda m: None  # no drums
    m = dwarf.build_dwarf()
    beards.braided(m)
    helmets.RAM = HORN
    helmets.ram(m)
    touches(m)
    return m


def touches(m):
    """What the user changed in him by hand (2027-01-01): bare hands, the gold trim of his shoulder plates carried
    on at the front and the back, and the corners of his mail filled in."""
    for (x, y, z), bone in m.bones.items():
        if 'Hand' in bone and (abs(x), y, z) != (16, 0, 15):  # all but the one inside, which nothing shows
            m.recolor(x, y, z, dwarf.SKIN)
    for x in (-7, 7):
        for y in (-3, 2):
            m.recolor(x, y, 19, dwarf.GOLD_LIGHT)
    dwarves.corners(m, '{end}{side}Hem', 6, -4, 3, 6, dwarf.SCALE_LIGHT)


def check(m):
    for (x, y, z), color in m.colors.items():
        assert abs(x) <= dwarf.HALF_X and y >= -dwarf.FRONT and 0 <= z < 32, (x, y, z)
        assert m.colors.get((-x, y, z)) == color, ('not symmetric at', (x, y, z))
        ours, theirs = m.bones[(x, y, z)], m.bones[(-x, y, z)]
        assert ours.replace('Left', 'Right') == theirs.replace('Left', 'Right'), ('bones not mirrored', (x, y, z))


if __name__ == '__main__':
    guardian = build()
    check(guardian)
    dwarves.finish(NAME, guardian)
