"""The Freemen's Infantry, their basic soldier: a townsman in a quilted blue coat, a kettle hat and a moustache, a pouch on his
belt. The Militiaman, 1 of ../Infantry. Writes, beside this file:

    FreemanInfantry.vox   him in the T-pose the game's rig needs, in the Freemen's palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_freeman_infantry.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Infantry'))

import make_infantry as proposals  # noqa: E402  (first: it finds the others)
import human  # noqa: E402

NAME = 'FreemanInfantry'


def draw():
    m = proposals.militiaman()
    human.recast(m, human.BLACK, human.LEATHER_DARK)  # the belt, seen through its buckle
    human.dwarves.corners(m, 'Hips', 4, -2, 2, 12, human.LEATHER_DARK)  # and round its corners
    return m


def layout():
    return human.layout(draw(), 'FREEMAN_INFANTRY', """
[code]Characters/FreemanInfantry.vox[/code]: the Freemen's Infantry, in a quilted coat and a kettle hat
([code]MagicaVoxel/Characters/FreemanInfantry/[/code] draws him).""", [
        ('The pouch on his belt.', ['Hips'])])


if __name__ == '__main__':
    human.finish(NAME, draw(), layout)
