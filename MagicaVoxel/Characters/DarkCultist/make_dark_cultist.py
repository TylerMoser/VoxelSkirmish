"""The Dark Ones' Cultist, the lowest of them: a young man, sallow and hollow-eyed, barefoot in a torn plum robe with a rope round it,
and nothing else on him. The Acolyte without his pendant, 21B of ../Cultists. Writes, beside this file:

    DarkCultist.vox   him in the T-pose the game's rig needs, in the Dark Ones' palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_dark_cultist.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Cultists'))

import make_torn_cultists as proposals  # noqa: E402  (first: it finds the others)
import human  # noqa: E402

NAME = 'DarkCultist'

EYE = (42, 36, 44)  # his own: the mark's pupil, drawn in the same dark, is another thing


def draw():
    m = proposals.acolyte(pendant=False)
    human.recast(m, proposals.PUPIL, EYE)
    for x in (-3, 3):  # two ends of his collar that stuck out behind
        m.cut(x, 4, 20)
    human.dwarves.corners(m, 'Hips', 4, -2, 2, 12, proposals.PLUM)  # his robe, round the corners of the rope
    return m


def layout():
    return human.layout(draw(), 'DARK_CULTIST', """
[code]Characters/DarkCultist.vox[/code]: the Dark Ones' Cultist, in a torn robe with a rope round it
([code]MagicaVoxel/Characters/DarkCultist/[/code] draws him).""", [
        ('The rope round him, and its ends.', ['Hips'])])


if __name__ == '__main__':
    human.finish(NAME, draw(), layout, human.dwarves.palette.DARK_ONES)
