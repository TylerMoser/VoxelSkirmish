"""The Dwarven Guilds' Initiate, the simplest of the dwarves: a green wool tunic and hood, a rope belt, linen round his
forearms, beard 1 of ../Beards and the goat's horns of ../Helmets a voxel shorter. The Tunic, 1 of ../Initiates. Writes, beside this file:

    DwarfInitiate.vox   him in the T-pose the game's rig needs, in the Dwarven Guilds' palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_dwarf_initiate.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '_tools'))

import dwarves  # noqa: E402  (first: it finds the others)
import make_initiates as initiates  # noqa: E402

NAME = 'DwarfInitiate'


RIG = {'joint': (2.5, 25, 2), 'turn': (-8, 0, -20)}


def build():
    m = initiates.build(initiates.tunic)
    dwarves.corners(m, '{end}{side}Hem', 6, -4, 3, 6, initiates.dwarf.ROBE)
    return m


def layout():
    return dwarves.layout('DWARF_INITIATE', """
[code]Characters/DwarfInitiate.vox[/code]: the Dwarven Guilds' Initiate, in a tunic and hood
with a goat's short horns and a beard too short to hang ([code]MagicaVoxel/Characters/DwarfInitiate/[/code]
draws him).""", build(), RIG, [("The horns' roots, beside the top row of the cap.", ['LeftOrnament', 'RightOrnament'])])


if __name__ == '__main__':
    dwarves.finish(NAME, build(), layout)
