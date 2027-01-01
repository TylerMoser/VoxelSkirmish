"""The Freemen's Raider, their shock troop: a cuirassier on foot, in a bright breastplate over a blue coat, riding boots to over the
knee, and a crested helmet with a horse's tail down its back. The Cuirassier, 6 of ../Raiders. Writes, beside this file:

    FreemanRaider.vox   him in the T-pose the game's rig needs, in the Freemen's palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_freeman_raider.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Raiders'))

import make_raiders as proposals  # noqa: E402  (first: it finds the others)
import human  # noqa: E402

NAME = 'FreemanRaider'

BRIGHT = (228, 228, 224)  # where the steel shines, which was drawn in the white of his breeches


def draw():
    m = proposals.cuirassier()
    human.recast(m, proposals.WHITE, BRIGHT, lambda bone, x, y, z: bone in ('Chest', 'Spine') or bone == 'Hat' and x != -5)
    for at in [at for at, bone in m.bones.items() if bone == 'Hat' and at[1] >= 5]:
        m.bones[at] = 'Tail'  # the horsehair, which hangs and swings
    return m


def layout():
    return human.layout(draw(), 'FREEMAN_RAIDER', """
[code]Characters/FreemanRaider.vox[/code]: the Freemen's Raider, a cuirassier in a breastplate and a crested
helmet with a horse's tail ([code]MagicaVoxel/Characters/FreemanRaider/[/code] draws him).""", [
        ('The ends of his epaulettes.', ['LeftPauldron', 'RightPauldron']),
        ('His boots, over the knee.', ['LeftUpperLeg', 'RightUpperLeg'])])


if __name__ == '__main__':
    human.finish(NAME, draw(), layout)
