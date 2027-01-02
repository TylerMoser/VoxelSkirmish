"""The Freemen's Marksman, their gun specialist: a gamekeeper in tweed, with blue socks and waistcoat, a deerstalker, a pipe under a
grey moustache, a leather patch on his shooting shoulder and a game bag. The Gamekeeper, 9 of ../Marksmen. Writes, beside this file:

    FreemanMarksman.vox   him in the T-pose the game's rig needs, in the Freemen's palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_freeman_marksman.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Marksmen'))

import make_marksmen as proposals  # noqa: E402  (first: it finds the others)
import human  # noqa: E402

NAME = 'FreemanMarksman'

CHECK = (156, 114, 48)  # the tweed's own ochre: the Raider's facings are another thing


def draw():
    m = proposals.gamekeeper()
    human.recast(m, human.OCHRE_DARK, CHECK)
    human.recast(m, human.LEATHER_DARK, human.BOOT, lambda bone, x, y, z: 'Leg' in bone or 'Foot' in bone)
    human.dwarves.corners(m, 'Hips', 4, -2, 2, 11, human.BROWN_LIGHT)  # under his belt, and under the crown of his hat
    human.dwarves.corners(m, 'Hat', 3, -3, 3, 27, human.BROWN_LIGHT)
    return m


def layout():
    return human.layout(draw(), 'FREEMAN_MARKSMAN', """
[code]Characters/FreemanMarksman.vox[/code]: the Freemen's Marksman, a gamekeeper in tweed with a deerstalker,
a pipe and a game bag ([code]MagicaVoxel/Characters/FreemanMarksman/[/code] draws him).""", [
        ('His white collar, over the shoulder with no leather on it.', ['Chest']),
        ('The game bag at his hip.', ['Hips']),
        ('His breeches, full at the knee.', ['LeftUpperLeg', 'RightUpperLeg'])])


if __name__ == '__main__':
    human.finish(NAME, draw(), layout)
