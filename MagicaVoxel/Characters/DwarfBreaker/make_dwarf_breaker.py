"""The Dwarven Guilds' Breaker, their melee specialist: a smith in a scorched apron over bare shoulders, long gauntlets, a
hammer through his belt behind, a forked red beard and an old ram's great dark horns. The Smith, 2 of ../Breakers, with the
horns of 1 and beard A. Writes, beside this file:

    DwarfBreaker.vox   him in the T-pose the game's rig needs, in the Dwarven Guilds' palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_dwarf_breaker.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '_tools'))

import dwarves  # noqa: E402  (first: it finds the others)
import make_smiths as smiths  # noqa: E402

NAME = 'DwarfBreaker'


def build():
    m, rig = smiths.build('A')
    for x in range(-2, 3):  # what is left of a hood he has not got, under his beard
        m.recolor(x, -4, 17, smiths.dwarf.SKIN)
    dwarves.corners(m, '{end}{side}Hem', 6, -4, 3, 6, smiths.dwarf.ROBE)
    return m, rig


def layout():
    return dwarves.layout('DWARF_BREAKER', """
[code]Characters/DwarfBreaker.vox[/code]: the Dwarven Guilds' Breaker, a smith with bare
shoulders, a forked beard and an old ram's great horns ([code]MagicaVoxel/Characters/DwarfBreaker/[/code]
draws him).""", *build(), [
        ('His bare shoulders, thicker than a sleeve.', ['LeftUpperArm', 'RightUpperArm']),
        ("The apron's bib, and the hammer behind.", ['Chest', 'Spine']),
        ('The horns, beside the head and over it.', ['LeftOrnament', 'RightOrnament'])])


if __name__ == '__main__':
    dwarves.finish(NAME, build()[0], layout)
