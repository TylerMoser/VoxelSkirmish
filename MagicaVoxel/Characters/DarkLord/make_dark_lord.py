"""The Dark Ones' Lord: the Legionnaire with more on him, and in gold, which is kept for him alone; a crown round his helm, and
his god's eye large on his chest. A man still. The Crowned Helm, 2 of ../Lords, its jewels gold as well (the user's, 2027-01-01). Writes,
beside this file:

    DarkLord.vox   him in the T-pose the game's rig needs, in the Dark Ones' palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_dark_lord.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Lords'))

import make_lords as proposals  # noqa: E402  (first: it finds the others)
import human  # noqa: E402

NAME = 'DarkLord'

GLOW = (166, 208, 90)  # his eyes, which are not the mark


def draw():
    m = proposals.crowned()
    human.recast(m, proposals.PLUM_LIGHT, proposals.GOLD)  # the jewels, in his crown and in his buckle
    human.recast(m, proposals.SICKLY, proposals.GOLD, lambda bone, x, y, z: bone == 'Hat' and z >= 28)
    human.recast(m, proposals.SICKLY, proposals.GOLD_LIGHT, lambda bone, x, y, z: bone == 'Hips')
    human.recast(m, proposals.SICKLY, GLOW, lambda bone, x, y, z: bone == 'Hat')
    for x in (-4, 4):  # two ends of the helm's trim that stuck out behind
        m.cut(x, 5, 25)
    human.dwarves.corners(m, 'Hips', 4, -2, 2, 12, human.LEATHER_DARK)
    human.dwarves.corners(m, '{end}{side}Hem', 5, -3, 3, 6, lambda x, y, z: proposals.PLUM if y < 0 else proposals.PLUM_DARK)
    return m


def layout():
    return human.layout(draw(), 'DARK_LORD', """
[code]Characters/DarkLord.vox[/code]: the Dark Ones' Lord, in dark iron and gold, his helm crowned
([code]MagicaVoxel/Characters/DarkLord/[/code] draws him).""", [
        ('The foot of his helm, and the trim on it.', ['Hat']),
        ('His cloak, from the shoulders down, and the front of his belt.', ['Chest', 'Hips']),
        ('His plates, higher and deeper than most.', ['LeftPauldron', 'RightPauldron']),
        ('The ends of his gauntlets.', ['LeftLowerArm', 'RightLowerArm'])])


if __name__ == '__main__':
    human.finish(NAME, draw(), layout, human.dwarves.palette.DARK_ONES)
