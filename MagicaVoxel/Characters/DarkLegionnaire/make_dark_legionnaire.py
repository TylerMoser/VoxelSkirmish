"""The Dark Ones' Legionnaire, as good as a Freeknight: a man still, in dark iron and mail under a torn plum surcoat with his god's eye
on it, before and behind, his face behind a helm trimmed in silver. The Dark Templar, 3B of ../Legionnaires. Writes, beside this file:

    DarkLegionnaire.vox   him in the T-pose the game's rig needs, in the Dark Ones' palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_dark_legionnaire.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Legionnaires'))

import make_legionnaires as proposals  # noqa: E402  (first: it finds the others)
import human  # noqa: E402

NAME = 'DarkLegionnaire'

def draw():
    m = proposals.dark_templar(trim=human.STEEL_LIGHT)
    human.recast(m, human.BLACK, human.LEATHER_DARK, lambda bone, x, y, z: bone == 'Hips')  # the belt, seen through its buckle
    for x in (-4, 4):  # two ends of the helm's trim that stuck out behind
        m.cut(x, 5, 25)
    human.dwarves.corners(m, 'Hips', 4, -2, 2, 12, human.LEATHER_DARK)
    human.dwarves.corners(m, '{end}{side}Hem', 5, -3, 3, 6, lambda x, y, z: proposals.PLUM_DEEP if x > 0 > y else proposals.PLUM)
    return m


def layout():
    return human.layout(draw(), 'DARK_LEGIONNAIRE', """
[code]Characters/DarkLegionnaire.vox[/code]: the Dark Ones' Legionnaire, in dark iron, a torn surcoat and a
helm ([code]MagicaVoxel/Characters/DarkLegionnaire/[/code] draws him).""", [
        ('The foot of his helm, and the trim on it.', ['Hat'])])


if __name__ == '__main__':
    human.finish(NAME, draw(), layout, human.dwarves.palette.DARK_ONES)
