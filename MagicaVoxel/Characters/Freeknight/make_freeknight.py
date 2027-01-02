"""The Freemen's Freeknight, their elite: a knight in mail and a long blue surcoat with a broken link of chain on it, his face
behind a great helm with a brass cross. The Great Helm, 2 of ../Freeknights. Writes, beside this file:

    Freeknight.vox   him in the T-pose the game's rig needs, in the Freemen's palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_freeknight.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Freeknights'))

import make_freeknights as proposals  # noqa: E402  (first: it finds the others)
import human  # noqa: E402

NAME = 'Freeknight'

SHADOW = (56, 60, 70)  # what is dark behind his visor


def draw():
    m = proposals.great_helm()
    human.recast(m, human.BLACK, SHADOW, lambda bone, x, y, z: bone == 'Hat')
    human.recast(m, human.BLACK, human.LEATHER)  # the belt, seen through its buckle
    for x in (-4, 4):  # two ends of the helm's trim that stuck out behind
        m.cut(x, 5, 25)
    human.dwarves.corners(m, '{end}{side}Hem', 5, -3, 3, 6, human.BLUE)
    return m


def layout():
    return human.layout(draw(), 'FREEKNIGHT', """
[code]Characters/Freeknight.vox[/code]: the Freemen's Freeknight, in mail, a long surcoat and a great helm
([code]MagicaVoxel/Characters/Freeknight/[/code] draws him).""", [
        ('The foot of his helm, and the cross on it.', ['Hat'])])


if __name__ == '__main__':
    human.finish(NAME, draw(), layout)
