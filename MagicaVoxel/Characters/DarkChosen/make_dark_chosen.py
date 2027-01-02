"""The Dark Ones' Chosen, a Legionnaire once, whom his god has changed: a crab's claw for his left arm and one eye on a stalk, coral over
the other side of his helm and down that arm, a tentacle for its hand, and a great eye open in his chest. The Bare Eye, B in
../Chosen/Mixed.png. Writes, beside this file:

    DarkChosen.vox   him in the T-pose the game's rig needs, in the Dark Ones' palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_dark_chosen.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'Chosen'))

import make_mixed as proposals  # noqa: E402  (first: it finds the others)
import human  # noqa: E402

NAME = 'DarkChosen'

CORAL = {was: tuple(c + 2 for c in was) for was in proposals.CARAPACE}  # drawn in the shell's colours, and no shell
GLOW = (166, 208, 90)

# What of him moves by itself, in the layout's own words: what writhes, by how many degrees about each axis but its own length,
# and how each half of the claw is turned as it opens.
OWN = """
	"joints": {
		&"Stalk": Vector3(2, 29, 4.0),
		# Each end of his right hand, where it leaves it.
		&"CurlOver": Vector3(-17, 20, -0.5), &"CurlFront": Vector3(-17, 18, 1), &"CurlBack": Vector3(-17, 17, -1.5),
		&"Claw": Vector3(14.5, 20, -0.5), &"Jaw": Vector3(13.5, 17, -0.5),
	},
	"extra_bones": [
		[&"Stalk", &"Hat"], [&"Claw", &"LeftHand"], [&"Jaw", &"LeftHand"],
		[&"CurlOver", &"RightHand"], [&"CurlFront", &"RightHand"], [&"CurlBack", &"RightHand"],
	],
	"writhes": {
		&"Stalk": Vector3(24, 0, 24), &"CurlOver": Vector3(22, 0, 20), &"CurlFront": Vector3(24, 24, 0),
		&"CurlBack": Vector3(22, 0, 22),
	},
	"snaps": {&"Claw": Vector3(0, 0, 30), &"Jaw": Vector3(0, 0, -28)},
	# He holds things in the middle of his claw, not at its root, which is all of it that is on the hand.
	"palms": {&"LeftHand": Vector3(2, 3.5, 0)},
"""


def own_bone(bone, x, y, z):
    """The bone of his own that a voxel drawn on [bone] is on, or that one."""
    if bone == 'Hat' and x == 2 and y <= -4 and z >= 29:
        return 'Stalk'
    if bone == 'LeftHand':
        return 'Jaw' if z <= 17 else 'Claw' if x >= 15 else bone
    if bone == 'RightHand':
        return 'CurlOver' if z >= 20 else 'CurlFront' if y <= -2 else 'CurlBack' if y >= 2 or y == 1 and z <= 16 else bone
    return bone


def draw():
    m = proposals.MIXED[1][1]()
    for at, bone in list(m.bones.items()):
        m.bones[at] = own_bone(bone, *at)
    shell = lambda bone: bone.startswith('Left') or bone in ('Stalk', 'Claw', 'Jaw')
    for was, now in CORAL.items():
        human.recast(m, was, now, lambda bone, x, y, z: not shell(bone))
    human.recast(m, human.BLACK, human.LEATHER_DARK, lambda bone, x, y, z: bone == 'Hips')  # the belt, seen through its buckle
    m.cut(4, 5, 25)  # an end of the helm's trim that stuck out behind
    human.dwarves.corners(m, 'Hips', 4, -2, 2, 12, human.LEATHER_DARK)
    human.dwarves.corners(m, '{end}{side}Hem', 5, -3, 3, 6, proposals.PLUM)
    human.recast(m, proposals.SICKLY, GLOW, lambda bone, x, y, z: bone in ('Hat', 'Stalk'))
    return m


def layout():
    return human.layout(draw(), 'DARK_CHOSEN', """
[code]Characters/DarkChosen.vox[/code]: the Dark Ones' Chosen, a Legionnaire with a crab's claw, half a reef
and a tentacle on him, and an eye in his chest ([code]MagicaVoxel/Characters/DarkChosen/[/code] draws him). The stalk, the
ends of the tentacle and his claw stir by themselves ([code]StirModifier.gd[/code]).""", [
        ('What stirs.', ['Stalk', 'CurlOver', 'CurlFront', 'CurlBack', 'Claw', 'Jaw']),
        ('The foot of his helm, and the trim on it.', ['Hat']),
        ('The eye, all of it on the one bone, or its pupil would bend where he does.', ['Chest']),
        ('The shell over his shoulder, and the claw.', ['LeftPauldron', 'LeftLowerArm', 'LeftHand']),
        ('The reef over the other, and down that arm.', ['RightPauldron', 'RightUpperArm', 'RightLowerArm'])], own=OWN.strip('\n').splitlines())


if __name__ == '__main__':
    human.finish(NAME, draw(), layout, human.dwarves.palette.DARK_ONES)
