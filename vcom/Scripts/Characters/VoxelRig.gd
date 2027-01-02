## How a voxel character model becomes a rigged one: the humanoid skeleton every
## character shares, where its joints sit in one particular model, and which
## bone each of the model's voxels moves with.
##
## Every voxel follows exactly one bone, all the way, so a limb moves as a solid
## block and never bends or stretches: the action-figure look of segmented
## voxel characters. Each bone is meshed on its own, keeping the faces where it
## meets another bone, so a joint that bends shows the ends of the blocks it
## joins rather than a hole. The mesh is coloured as every voxel model is, by
## the voxel shader from a texture of the figure's voxels ([VoxelModel]), so a
## unit paints it in its colour and blood recolours it voxel by voxel.
##
## A model's [i]layout[/i] says, for each bone, the joint it turns about and the
## voxels that are its. Joints are in rig voxels: Godot's axes, one unit a
## voxel, x across (the figure's left is +x), y up from the floor, z forward,
## with the origin under the middle of the figure. Regions are boxes in the
## model's own voxel coordinates, as MagicaVoxel counts them; the first bone
## whose box holds a voxel takes it. Bone names are Godot's
## [SkeletonProfileHumanoid] names, so the rig retargets like any humanoid.
##
## The rest pose is the model as drawn (a T-pose), and every bone rests
## unrotated, lined up with the model's axes, so an animation's rotations mean
## the same thing on every bone.
extends RefCounted

const VoxImporter := preload("res://addons/MagicaVoxel_Importer_with_Extensions/VoxImporter/vox-importer-common.gd")

## Every bone, parent before child, as [code][name, parent][/code].
const BONES := [
	[&"Root", &""],
	[&"Hips", &"Root"],
	[&"Spine", &"Hips"],
	[&"Chest", &"Spine"],
	[&"Neck", &"Chest"],
	[&"Head", &"Neck"],
	[&"LeftUpperArm", &"Chest"],
	[&"LeftLowerArm", &"LeftUpperArm"],
	[&"LeftHand", &"LeftLowerArm"],
	[&"RightUpperArm", &"Chest"],
	[&"RightLowerArm", &"RightUpperArm"],
	[&"RightHand", &"RightLowerArm"],
	[&"LeftUpperLeg", &"Hips"],
	[&"LeftLowerLeg", &"LeftUpperLeg"],
	[&"LeftFoot", &"LeftLowerLeg"],
	[&"RightUpperLeg", &"Hips"],
	[&"RightLowerLeg", &"RightUpperLeg"],
	[&"RightFoot", &"RightLowerLeg"],
]

## [code]Characters/Character_Bigger.vox[/code]: the grey mannequin every unit
## wears for now, 25 voxels across its outstretched arms and 28 tall: a head of
## 9x8x8 voxels on a body whose torso, arms and legs are 3 voxels deep, feet 5
## long. It replaced the first mannequin, [code]BaseCharacter.vox[/code] (a
## 7x7x6 head on limbs 2 deep, 27 tall), on 2026-11-04, so that units stand out
## in a busy battle; that model is in [code]MagicaVoxel/CharacterInspiration/[/code] and
## git, its layout this one's but every joint at z 0.
const CHARACTER_BIGGER := {
	## Godot units a voxel: what the plain import of the model used, so the
	## figure stands 1.76 cells tall.
	"scale": 0.063,
	## Half a voxel behind the middle of the model's box, z -0.5, where the
	## middle of the 3-deep torso and limbs is: the head is centred on the box,
	## the body a voxel deeper at the back than in front of it.
	"joints": {
		&"Root": Vector3(0, 0, 0),
		&"Hips": Vector3(0, 9, -0.5),
		&"Spine": Vector3(0, 12, -0.5),
		&"Chest": Vector3(0, 15, -0.5),
		&"Neck": Vector3(0, 19, -0.5),
		&"Head": Vector3(0, 20, -0.5),
		# A voxel in from where the arm meets the body, so that a lowered arm
		# hangs flush beside it instead of sinking into it.
		&"LeftUpperArm": Vector3(3.5, 18, -0.5),
		&"LeftLowerArm": Vector3(7.5, 18, -0.5),
		&"LeftHand": Vector3(10.5, 18, -0.5),
		&"RightUpperArm": Vector3(-3.5, 18, -0.5),
		&"RightLowerArm": Vector3(-7.5, 18, -0.5),
		&"RightHand": Vector3(-10.5, 18, -0.5),
		&"LeftUpperLeg": Vector3(1.5, 9, -0.5),
		&"LeftLowerLeg": Vector3(1.5, 5, -0.5),
		&"LeftFoot": Vector3(1.5, 1, -0.5),
		&"RightUpperLeg": Vector3(-1.5, 9, -0.5),
		&"RightLowerLeg": Vector3(-1.5, 5, -0.5),
		&"RightFoot": Vector3(-1.5, 1, -0.5),
	},
	## [code][bone, lowest corner, highest corner][/code], inclusive, in the
	## model's voxel coordinates (z up, the face toward -y).
	"regions": [
		[&"Head", Vector3i(0, 0, 20), Vector3i(255, 255, 255)],
		[&"Neck", Vector3i(0, 0, 19), Vector3i(255, 255, 19)],
		[&"RightHand", Vector3i(0, 0, 17), Vector3i(5, 255, 18)],
		[&"RightLowerArm", Vector3i(6, 0, 17), Vector3i(8, 255, 18)],
		[&"RightUpperArm", Vector3i(9, 0, 17), Vector3i(13, 255, 18)],
		[&"LeftHand", Vector3i(27, 0, 17), Vector3i(255, 255, 18)],
		[&"LeftLowerArm", Vector3i(24, 0, 17), Vector3i(26, 255, 18)],
		[&"LeftUpperArm", Vector3i(19, 0, 17), Vector3i(23, 255, 18)],
		[&"Chest", Vector3i(0, 0, 15), Vector3i(255, 255, 18)],
		[&"Spine", Vector3i(0, 0, 12), Vector3i(255, 255, 14)],
		[&"Hips", Vector3i(0, 0, 9), Vector3i(255, 255, 11)],
		[&"RightUpperLeg", Vector3i(0, 0, 5), Vector3i(16, 255, 8)],
		[&"LeftUpperLeg", Vector3i(17, 0, 5), Vector3i(255, 255, 8)],
		[&"RightLowerLeg", Vector3i(0, 0, 1), Vector3i(16, 255, 4)],
		[&"LeftLowerLeg", Vector3i(17, 0, 1), Vector3i(255, 255, 4)],
		[&"RightFoot", Vector3i(0, 0, 0), Vector3i(16, 255, 0)],
		[&"LeftFoot", Vector3i(17, 0, 0), Vector3i(255, 255, 0)],
	],
}

## The dwarves': a stout dwarf in gold-trimmed white plate over a green robe, made from a
## reference picture of a painted miniature. [code]Characters/DwarfC.vox[/code] is him as he
## is here, bare-faced and with two drums on his helmet, whom no unit wears; each dwarf a unit
## wears is him with a beard, a helmet and gear of its own, in a layout made [code]"from"[/code]
## this one ([method whole]). His legs are two voxels shorter than the mannequin's (the hips'
## joint at 7, thigh and shin 3 each), which the clips still fit to within a voxel; he is
## stout by his width (a belly 13 across, arms 35 from fist to fist) and
## short-legged by his robe, which hangs to his boots. Hands and what they hold keep out of his
## body ([code]keep_clear[/code]). Every voxel is drawn on the grid; the picture's
## slants are made by turning straight pieces, bones of his own: what stands on the
## helmet, the pauldrons over the shoulders, and the robe in four flaps, each with its
## hem of scale mail.
const DWARF := {
	## A voxel the level's, so its 30 stand nearly the unit's two cells.
	"scale": 0.0625,
	## What is put over the middle of the tile, across and front to back in the model's
	## voxels: the middle of the body, whatever a beard or horns stick out of it.
	"middle": Vector2(17.5, 7.0),
	## Down the middle of the legs, 3 deep, and nearly of the torso, 8 deep:
	## at z -0.5, as the mannequin's.
	"joints": {
		&"Root": Vector3(0, 0, 0),
		&"Hips": Vector3(0, 7, -0.5),
		&"Spine": Vector3(0, 10, -0.5),
		&"Chest": Vector3(0, 14, -0.5),
		&"Neck": Vector3(0, 16, -0.5),
		&"Head": Vector3(0, 17, -0.5),
		# A voxel in from where the arm meets the body, as the mannequin's; the
		# elbow at the end of the sleeve's bell, the wrist where the fist begins.
		&"LeftUpperArm": Vector3(6.5, 15.5, -0.5),
		&"LeftLowerArm": Vector3(11.5, 15.5, -0.5),
		&"LeftHand": Vector3(15.5, 15.5, -0.5),
		&"RightUpperArm": Vector3(-6.5, 15.5, -0.5),
		&"RightLowerArm": Vector3(-11.5, 15.5, -0.5),
		&"RightHand": Vector3(-15.5, 15.5, -0.5),
		# The legs a thigh and a shin of 3, two voxels shorter than the
		# mannequin's, so it reads as a dwarf; the clips, written for the
		# mannequin's, still fit (MagicaVoxel/Characters/RIG.md, "The dwarf").
		&"LeftUpperLeg": Vector3(2.5, 7, -0.5),
		&"LeftLowerLeg": Vector3(2.5, 4, -0.5),
		&"LeftFoot": Vector3(2.5, 1, -0.5),
		&"RightUpperLeg": Vector3(-2.5, 7, -0.5),
		&"RightLowerLeg": Vector3(-2.5, 4, -0.5),
		&"RightFoot": Vector3(-2.5, 1, -0.5),
		# Each drum tilts about the inner edge of its base, on the crown, so its
		# outer edge dips beside the helmet rather than lifting off it.
		&"LeftOrnament": Vector3(1.5, 26, 0.5),
		&"RightOrnament": Vector3(-1.5, 26, 0.5),
		# Each pauldron turns about its inner edge, where its lower lame lies on
		# the top of the chest, so it slants down over the arm and never lifts
		# off the shoulder's top.
		&"LeftPauldron": Vector3(3.5, 17, 0),
		&"RightPauldron": Vector3(-3.5, 17, 0),
		# Each flap turns about its top inner corner, under the belt, so as it
		# turns outward its outer corner rises behind the belt rather than its
		# inner one dropping below it. Its hem hangs from the middle of its
		# bottom edge.
		&"FrontLeftFlap": Vector3(0.5, 10, 3.5),
		&"FrontLeftHem": Vector3(3.5, 7, 3.5),
		&"FrontRightFlap": Vector3(-0.5, 10, 3.5),
		&"FrontRightHem": Vector3(-3.5, 7, 3.5),
		&"BackLeftFlap": Vector3(0.5, 10, -3.5),
		&"BackLeftHem": Vector3(3.5, 7, -3.5),
		&"BackRightFlap": Vector3(-0.5, 10, -3.5),
		&"BackRightHem": Vector3(-3.5, 7, -3.5),
	},
	## In model voxels (x 0-34, the middle column 17; y 2-11, the body's front 3 and
	## the legs' middle 7, with room for a beard ahead of them), as
	## [code]make_dwarf_c.py[/code] draws it, which [code]MagicaVoxel/Characters/_tools/build.py[/code]
	## checks every voxel's bone against.
	"regions": [
		# The drums, everything from z 26 up.
		[&"RightOrnament", Vector3i(0, 0, 26), Vector3i(16, 255, 255)],
		[&"LeftOrnament", Vector3i(18, 0, 26), Vector3i(255, 255, 255)],
		# The pauldrons: their two lames (z 17-19), the lower one's upper half over
		# the sleeve's bell, and its front and back edges turned down beside the
		# arm (z 16, y 3 and 10).
		[&"RightPauldron", Vector3i(8, 0, 17), Vector3i(13, 255, 17)],
		[&"RightPauldron", Vector3i(7, 0, 18), Vector3i(13, 255, 19)],
		[&"RightPauldron", Vector3i(8, 3, 16), Vector3i(11, 3, 16)],
		[&"RightPauldron", Vector3i(8, 10, 16), Vector3i(11, 10, 16)],
		[&"LeftPauldron", Vector3i(21, 0, 17), Vector3i(26, 255, 17)],
		[&"LeftPauldron", Vector3i(21, 0, 18), Vector3i(27, 255, 19)],
		[&"LeftPauldron", Vector3i(23, 3, 16), Vector3i(26, 3, 16)],
		[&"LeftPauldron", Vector3i(23, 10, 16), Vector3i(26, 10, 16)],
		# The arms: the fist, the gauntlet, the sleeve's bell (z 13-17) and the
		# sleeve (z 14-16).
		[&"RightHand", Vector3i(0, 0, 13), Vector3i(1, 255, 17)],
		[&"RightLowerArm", Vector3i(2, 0, 13), Vector3i(5, 255, 17)],
		[&"RightUpperArm", Vector3i(6, 0, 13), Vector3i(7, 255, 17)],
		[&"RightUpperArm", Vector3i(8, 0, 14), Vector3i(11, 255, 16)],
		[&"LeftUpperArm", Vector3i(23, 0, 14), Vector3i(26, 255, 16)],
		[&"LeftUpperArm", Vector3i(27, 0, 13), Vector3i(28, 255, 17)],
		[&"LeftLowerArm", Vector3i(29, 0, 13), Vector3i(32, 255, 17)],
		[&"LeftHand", Vector3i(33, 0, 13), Vector3i(255, 255, 17)],
		[&"Head", Vector3i(0, 0, 17), Vector3i(255, 255, 25)],
		# The hood's fold inside the gorget.
		[&"Neck", Vector3i(14, 4, 16), Vector3i(20, 8, 16)],
		[&"Chest", Vector3i(0, 0, 14), Vector3i(255, 255, 16)],
		[&"Spine", Vector3i(0, 0, 10), Vector3i(255, 255, 13)],
		# The robe's flaps (z 7-9): front (y 3) or back (y 10), and that half of
		# the side (x 11 or 23).
		[&"FrontRightFlap", Vector3i(12, 3, 7), Vector3i(16, 3, 9)],
		[&"FrontRightFlap", Vector3i(11, 4, 7), Vector3i(11, 6, 9)],
		[&"FrontLeftFlap", Vector3i(18, 3, 7), Vector3i(22, 3, 9)],
		[&"FrontLeftFlap", Vector3i(23, 4, 7), Vector3i(23, 6, 9)],
		[&"BackRightFlap", Vector3i(12, 10, 7), Vector3i(16, 10, 9)],
		[&"BackRightFlap", Vector3i(11, 7, 7), Vector3i(11, 9, 9)],
		[&"BackLeftFlap", Vector3i(18, 10, 7), Vector3i(22, 10, 9)],
		[&"BackLeftFlap", Vector3i(23, 7, 7), Vector3i(23, 9, 9)],
		# Their hems of scale mail (z 3-6), a voxel wider and further out, and a voxel inside each of their corners.
		[&"FrontRightHem", Vector3i(11, 2, 3), Vector3i(16, 2, 6)],
		[&"FrontRightHem", Vector3i(10, 3, 3), Vector3i(11, 6, 6)],
		[&"FrontLeftHem", Vector3i(18, 2, 3), Vector3i(23, 2, 6)],
		[&"FrontLeftHem", Vector3i(23, 3, 3), Vector3i(24, 6, 6)],
		[&"BackRightHem", Vector3i(11, 11, 3), Vector3i(16, 11, 6)],
		[&"BackRightHem", Vector3i(10, 7, 3), Vector3i(11, 10, 6)],
		[&"BackLeftHem", Vector3i(18, 11, 3), Vector3i(23, 11, 6)],
		[&"BackLeftHem", Vector3i(23, 7, 3), Vector3i(24, 10, 6)],
		# The hips, and the skirt's middle columns on them, front and back,
		# where the flaps part.
		[&"Hips", Vector3i(0, 0, 7), Vector3i(255, 255, 9)],
		[&"Hips", Vector3i(17, 0, 3), Vector3i(17, 255, 6)],
		# And the mail behind the front one, a voxel to either side.
		[&"Hips", Vector3i(16, 3, 3), Vector3i(18, 3, 6)],
		[&"RightUpperLeg", Vector3i(0, 0, 4), Vector3i(16, 255, 6)],
		[&"LeftUpperLeg", Vector3i(18, 0, 4), Vector3i(255, 255, 6)],
		# The soles, and the boots' toe caps over them.
		[&"RightFoot", Vector3i(0, 0, 0), Vector3i(16, 255, 0)],
		[&"RightFoot", Vector3i(0, 2, 1), Vector3i(16, 5, 1)],
		[&"LeftFoot", Vector3i(18, 0, 0), Vector3i(255, 255, 0)],
		[&"LeftFoot", Vector3i(18, 2, 1), Vector3i(255, 5, 1)],
		[&"RightLowerLeg", Vector3i(0, 0, 1), Vector3i(16, 255, 3)],
		[&"LeftLowerLeg", Vector3i(18, 0, 1), Vector3i(255, 255, 3)],
	],
	## Its own bones, parent before child: what is on either side of the helmet on the
	## head, the pauldrons on the chest, and the robe's four
	## flaps on the hips, each with its hem.
	"extra_bones": [
		[&"LeftOrnament", &"Head"],
		[&"RightOrnament", &"Head"],
		[&"LeftPauldron", &"Chest"],
		[&"RightPauldron", &"Chest"],
		[&"FrontLeftFlap", &"Hips"],
		[&"FrontLeftHem", &"FrontLeftFlap"],
		[&"FrontRightFlap", &"Hips"],
		[&"FrontRightHem", &"FrontRightFlap"],
		[&"BackLeftFlap", &"Hips"],
		[&"BackLeftHem", &"BackLeftFlap"],
		[&"BackRightFlap", &"Hips"],
		[&"BackRightHem", &"BackRightFlap"],
	],
	## Held in every pose, in degrees about x, y and z. Each drum tilts 40
	## degrees outward, as the picture's. Each flap turns 8 degrees outward
	## and 4 out from the body, front or back, so the robe flares to its hem.
	"turns": {
		&"LeftOrnament": Vector3(0, 0, -40),
		&"RightOrnament": Vector3(0, 0, 40),
		&"FrontLeftFlap": Vector3(-4, 0, 8),
		&"FrontRightFlap": Vector3(-4, 0, -8),
		&"BackLeftFlap": Vector3(4, 0, 8),
		&"BackRightFlap": Vector3(4, 0, -8),
	},
	## Swung on with a leg, as [code][leg, way, least, most][/code]: as the
	## thigh swings forward (way 1) or back (-1) from hanging under the hips, the
	## bone swings the same way by a share of it, so a knee coming up pushes the
	## flap in front of it out of its way rather than through it, and a leg
	## kicked back the flap behind it. The share rises from [code]least[/code]
	## with the thigh hanging to [code]most[/code] with it level, by the square
	## of its swing. The robe hangs three voxels ahead of the legs, so a step
	## clears it with a little of that, but over a level thigh, kneeling, the
	## flap's hem has to clear the knee: half. Behind, the robe is a voxel off
	## the legs, and has to go nearly all the way with them. Given several legs, it goes
	## with whichever comes up further.
	"follow": {
		&"FrontLeftFlap": [&"LeftUpperLeg", 1.0, 0.1, 0.5],
		&"FrontRightFlap": [&"RightUpperLeg", 1.0, 0.1, 0.5],
		&"BackLeftFlap": [&"LeftUpperLeg", -1.0, 0.4, 0.9],
		&"BackRightFlap": [&"RightUpperLeg", -1.0, 0.4, 0.9],
	},
	## Turned by a share of another bone's turn from its parent, as
	## [code][bone, share][/code]: each pauldron half its arm's, so as the arm
	## hangs it slants down over the shoulder, and as the arm rises it lifts
	## half as far. A third number is the share it comes down to as the arm goes
	## on up past the shoulder to point straight up, so the pauldron does not go
	## on into the head and what is on it.
	"share": {
		&"LeftPauldron": [&"LeftUpperArm", 0.5, 0.15],
		&"RightPauldron": [&"RightUpperArm", 0.5, 0.15],
	},
	## The hems hang as the hips do, whatever their flaps are doing.
	"plumb": {
		&"FrontLeftHem": &"Hips",
		&"FrontRightHem": &"Hips",
		&"BackLeftHem": &"Hips",
		&"BackRightHem": &"Hips",
	},
	## The bones whose voxels a hand, or what it holds, is kept out of
	## ([code]HumanoidAnimations._clear()[/code]): the clips put hands where
	## the mannequin's narrow body leaves room, at its hips and in front of its
	## chest, which are inside this one's belly and robe.
	"keep_clear": [
		&"Hips", &"Spine", &"Chest",
		&"FrontLeftFlap", &"FrontRightFlap", &"BackLeftFlap", &"BackRightFlap",
		&"FrontLeftHem", &"FrontRightHem", &"BackLeftHem", &"BackRightHem",
	],
	## Behind cover it stands back by as far as it would otherwise reach into it
	## ([code]HumanoidAnimations._behind()[/code]).
	"stands_back": true,
	## Seen as it was painted, not in its unit's colour ([member CharacterModel.own_colors]).
	"own_colors": true,
}

## What a dwarf's beard adds to him, any of those in [code]MagicaVoxel/Characters/Beards/[/code]: a layout
## to make his from, after [constant DWARF].
const DWARF_BEARD := {
	"joints": {
		# It hangs from under the chin, and its end from the belt.
		&"Beard": Vector3(0, 17, 4),
		&"BeardEnd": Vector3(0, 10, 4),
	},
	"regions": [
		# On the face it is the head's, down to the belt its own, past the buckle either side,
		# and below the belt its end's.
		[&"Head", Vector3i(0, 0, 17), Vector3i(255, 2, 25)],
		[&"Beard", Vector3i(0, 0, 10), Vector3i(255, 1, 16)],
		[&"Beard", Vector3i(0, 2, 13), Vector3i(255, 2, 16)],
		[&"Beard", Vector3i(0, 2, 10), Vector3i(14, 2, 12)],
		[&"Beard", Vector3i(20, 2, 10), Vector3i(255, 2, 12)],
		[&"BeardEnd", Vector3i(0, 0, 2), Vector3i(255, 1, 9)],
	],
	"extra_bones": [
		[&"Beard", &"Head"],
		[&"BeardEnd", &"Beard"],
	],
	## A knee coming up pushes its end out of its way.
	"follow": {
		&"BeardEnd": [[&"LeftUpperLeg", &"RightUpperLeg"], 1.0, 0.05, 0.5],
	},
	## Turned to either side as the head is, but hanging straight down as the hips stand however
	## the body bends; and while the game runs, however the head turns to look, clear of the
	## chest and swaying a little ([code]HangModifier.gd[/code]).
	"hang": {&"Beard": &"Hips"},
	"keep_clear": [&"Beard", &"BeardEnd"],
}

## [code]Characters/DwarfGuardian.vox[/code]: the Dwarven Guilds' Guardian, the dwarf with a
## long braided beard, and a ram's horns on his helmet ([code]MagicaVoxel/Characters/DwarfGuardian/[/code]
## draws him).
const DWARF_GUARDIAN := {
	"from": [DWARF, DWARF_BEARD],
	"joints": {
		# Each horn turns about its root, at the helmet's side.
		&"LeftOrnament": Vector3(3.5, 26, 1),
		&"RightOrnament": Vector3(-3.5, 26, 1),
	},
	"regions": [
		# The horns: beside the head, and their roots on the helmet's top.
		[&"RightOrnament", Vector3i(0, 3, 20), Vector3i(13, 255, 255)],
		[&"RightOrnament", Vector3i(14, 3, 25), Vector3i(14, 255, 25)],
		[&"LeftOrnament", Vector3i(21, 3, 20), Vector3i(255, 255, 255)],
		[&"LeftOrnament", Vector3i(20, 3, 25), Vector3i(20, 255, 25)],
	],
	## Their curls open a little to the front.
	"turns": {
		&"LeftOrnament": Vector3(0, 14, 0),
		&"RightOrnament": Vector3(0, -14, 0),
	},
}

## [code]Characters/DwarfInitiate.vox[/code]: the Dwarven Guilds' Initiate, in a tunic and hood
## with a goat's short horns and a beard too short to hang ([code]MagicaVoxel/Characters/DwarfInitiate/[/code]
## draws him).
const DWARF_INITIATE := {
	"from": [DWARF],
	"joints": {
		# Each horn turns about its root, at the helmet's side.
		&"LeftOrnament": Vector3(2.5, 25, 2),
		&"RightOrnament": Vector3(-2.5, 25, 2),
	},
	"regions": [
		# The horns' roots, beside the top row of the cap.
		[&"LeftOrnament", Vector3i(20, 0, 25), Vector3i(255, 255, 255)],
		[&"LeftOrnament", Vector3i(19, 0, 25), Vector3i(255, 4, 255)],
		[&"RightOrnament", Vector3i(0, 0, 25), Vector3i(14, 255, 255)],
		[&"RightOrnament", Vector3i(0, 0, 25), Vector3i(15, 4, 255)],
	],
	"turns": {
		&"LeftOrnament": Vector3(-8, 0, -20),
		&"RightOrnament": Vector3(-8, 0, 20),
	},
}

## [code]Characters/DwarfGuildgunner.vox[/code]: the Dwarven Guilds' Guildgunner, in a coat and
## cape with a round beard, goggles on his cap and a young ram's horns
## ([code]MagicaVoxel/Characters/DwarfGuildgunner/[/code] draws him).
const DWARF_GUILDGUNNER := {
	"from": [DWARF, DWARF_BEARD],
	## What is on his helmet and is no horn: no hand is kept clear of it.
	"extra_bones": [[&"Crest", &"Head"]],
	"joints": {
		# Each horn turns about its root, at the helmet's side.
		&"LeftOrnament": Vector3(3.5, 26, 1),
		&"RightOrnament": Vector3(-3.5, 26, 1),
		&"Crest": Vector3(0, 25, 0),
	},
	"regions": [
		# The goggles.
		[&"Crest", Vector3i(15, 0, 20), Vector3i(19, 2, 255)],
		[&"Crest", Vector3i(0, 0, 23), Vector3i(255, 2, 255)],
		# The cape's collar, and the cartridge belt over his chest.
		[&"Chest", Vector3i(14, 10, 14), Vector3i(20, 255, 255)],
		[&"Chest", Vector3i(16, 2, 14), Vector3i(18, 255, 14)],
		[&"Chest", Vector3i(18, 2, 15), Vector3i(255, 4, 15)],
		[&"Chest", Vector3i(20, 2, 7), Vector3i(255, 2, 17)],
		[&"Spine", Vector3i(0, 2, 7), Vector3i(255, 2, 13)],
		# The horns, beside the head and over it.
		[&"LeftOrnament", Vector3i(21, 0, 19), Vector3i(255, 255, 255)],
		[&"LeftOrnament", Vector3i(20, 0, 25), Vector3i(255, 255, 255)],
		[&"LeftOrnament", Vector3i(19, 3, 25), Vector3i(255, 4, 255)],
		[&"LeftOrnament", Vector3i(19, 8, 25), Vector3i(255, 255, 255)],
		[&"RightOrnament", Vector3i(0, 0, 19), Vector3i(13, 255, 255)],
		[&"RightOrnament", Vector3i(0, 0, 25), Vector3i(14, 255, 255)],
		[&"RightOrnament", Vector3i(0, 3, 25), Vector3i(15, 4, 255)],
		[&"RightOrnament", Vector3i(0, 8, 25), Vector3i(15, 255, 255)],
	],
	"turns": {
		&"LeftOrnament": Vector3(0, 14, 0),
		&"RightOrnament": Vector3(0, -14, 0),
	},
}

## [code]Characters/DwarfBreaker.vox[/code]: the Dwarven Guilds' Breaker, a smith with bare
## shoulders, a forked beard and an old ram's great horns ([code]MagicaVoxel/Characters/DwarfBreaker/[/code]
## draws him).
const DWARF_BREAKER := {
	"from": [DWARF, DWARF_BEARD],
	"joints": {
		# Each horn turns about its root, at the helmet's side.
		&"LeftOrnament": Vector3(2.5, 25, 1),
		&"RightOrnament": Vector3(-2.5, 25, 1),
	},
	"regions": [
		# His bare shoulders, thicker than a sleeve.
		[&"LeftUpperArm", Vector3i(24, 0, 7), Vector3i(28, 255, 19)],
		[&"RightUpperArm", Vector3i(6, 0, 7), Vector3i(10, 255, 19)],
		# The apron's bib, and the hammer behind.
		[&"Chest", Vector3i(0, 2, 14), Vector3i(255, 4, 15)],
		[&"Spine", Vector3i(0, 2, 12), Vector3i(255, 5, 13)],
		[&"Spine", Vector3i(0, 11, 7), Vector3i(255, 255, 13)],
		# The horns, beside the head and over it.
		[&"LeftOrnament", Vector3i(21, 0, 18), Vector3i(255, 255, 255)],
		[&"LeftOrnament", Vector3i(20, 0, 25), Vector3i(255, 255, 255)],
		[&"LeftOrnament", Vector3i(19, 0, 25), Vector3i(255, 4, 255)],
		[&"LeftOrnament", Vector3i(20, 0, 24), Vector3i(255, 4, 255)],
		[&"RightOrnament", Vector3i(0, 0, 18), Vector3i(13, 255, 255)],
		[&"RightOrnament", Vector3i(0, 0, 25), Vector3i(14, 255, 255)],
		[&"RightOrnament", Vector3i(0, 0, 24), Vector3i(14, 4, 255)],
		[&"RightOrnament", Vector3i(0, 0, 25), Vector3i(15, 4, 255)],
	],
	"turns": {
		&"LeftOrnament": Vector3(0, 0, 0),
		&"RightOrnament": Vector3(0, 0, 0),
	},
}

## What every person's layout is made from who is drawn on the body of [code]MagicaVoxel/Characters/Human/human.py[/code], the
## Freemen and the Dark Ones: four voxels taller to the eyes than a dwarf, narrower and shallower, his legs to be
## seen. What he wears that moves by itself is in the three after it, for those with any of it.
const HUMAN := {
	"scale": 0.0625,
	## The middle of his body, whatever a hat or a pack sticks out of it, as a dwarf's.
	"middle": Vector2(17.5, 7.0),
	## Down the middle of the limbs, 3 deep: at z -0.5, as the mannequin's.
	"joints": {
		&"Root": Vector3(0, 0, 0),
		&"Hips": Vector3(0, 10, -0.5),
		&"Spine": Vector3(0, 13, -0.5),
		&"Chest": Vector3(0, 16, -0.5),
		&"Neck": Vector3(0, 20, -0.5),
		&"Head": Vector3(0, 21, -0.5),
		# A voxel into the arm from the body, so a lowered arm hangs beside it.
		&"LeftUpperArm": Vector3(5.5, 18.5, -0.5),
		&"LeftLowerArm": Vector3(9.5, 18.5, -0.5),
		&"LeftHand": Vector3(13.5, 18.5, -0.5),
		&"RightUpperArm": Vector3(-5.5, 18.5, -0.5),
		&"RightLowerArm": Vector3(-9.5, 18.5, -0.5),
		&"RightHand": Vector3(-13.5, 18.5, -0.5),
		&"LeftUpperLeg": Vector3(2.5, 10, -0.5),
		&"LeftLowerLeg": Vector3(2.5, 5, -0.5),
		&"LeftFoot": Vector3(2.5, 1, -0.5),
		&"RightUpperLeg": Vector3(-2.5, 10, -0.5),
		&"RightLowerLeg": Vector3(-2.5, 5, -0.5),
		&"RightFoot": Vector3(-2.5, 1, -0.5),
	},
	"regions": [
		[&"Head", Vector3i(0, 0, 21), Vector3i(255, 255, 255)],
		[&"RightHand", Vector3i(0, 0, 16), Vector3i(3, 255, 20)],
		[&"RightLowerArm", Vector3i(4, 0, 16), Vector3i(7, 255, 20)],
		[&"RightUpperArm", Vector3i(8, 0, 16), Vector3i(12, 255, 20)],
		[&"LeftUpperArm", Vector3i(22, 0, 16), Vector3i(26, 255, 20)],
		[&"LeftLowerArm", Vector3i(27, 0, 16), Vector3i(30, 255, 20)],
		[&"LeftHand", Vector3i(31, 0, 16), Vector3i(255, 255, 20)],
		[&"Neck", Vector3i(15, 5, 20), Vector3i(19, 9, 20)],
		[&"Chest", Vector3i(0, 0, 16), Vector3i(255, 255, 20)],
		[&"Spine", Vector3i(0, 0, 13), Vector3i(255, 255, 15)],
		[&"Hips", Vector3i(0, 0, 10), Vector3i(255, 255, 12)],
		[&"RightUpperLeg", Vector3i(0, 0, 5), Vector3i(16, 255, 9)],
		[&"LeftUpperLeg", Vector3i(18, 0, 5), Vector3i(255, 255, 9)],
		[&"RightFoot", Vector3i(0, 0, 0), Vector3i(16, 255, 0)],
		[&"RightFoot", Vector3i(0, 0, 1), Vector3i(16, 5, 1)],
		[&"LeftFoot", Vector3i(18, 0, 0), Vector3i(255, 255, 0)],
		[&"LeftFoot", Vector3i(18, 0, 1), Vector3i(255, 5, 1)],
		[&"RightLowerLeg", Vector3i(0, 0, 1), Vector3i(16, 255, 4)],
		[&"LeftLowerLeg", Vector3i(18, 0, 1), Vector3i(255, 255, 4)],
	],
	"keep_clear": [&"Hips", &"Spine", &"Chest"],
	"stands_back": true,
	"own_colors": true,
}

## What is on his head but is not his head, hair and hats: no hand or gun is kept clear of it, as each is
## of the head, so none is pushed aside by a brim.
const HUMAN_HAT := {
	"joints": {&"Hat": Vector3(0, 26, -0.5)},
	"extra_bones": [[&"Hat", &"Head"]],
	"regions": [
		# Over his head, beside it, behind it, and before his brow.
		[&"Hat", Vector3i(0, 0, 28), Vector3i(255, 255, 255)],
		[&"Hat", Vector3i(0, 0, 21), Vector3i(13, 255, 255)],
		[&"Hat", Vector3i(21, 0, 21), Vector3i(255, 255, 255)],
		[&"Hat", Vector3i(0, 11, 21), Vector3i(255, 255, 255)],
		[&"Hat", Vector3i(0, 0, 24), Vector3i(255, 3, 255)],
		# Where his head's corners are off.
		[&"Hat", Vector3i(0, 10, 21), Vector3i(14, 255, 255)],
		[&"Hat", Vector3i(20, 10, 21), Vector3i(255, 255, 255)],
		[&"Hat", Vector3i(0, 0, 27), Vector3i(14, 4, 255)],
		[&"Hat", Vector3i(20, 0, 27), Vector3i(255, 4, 255)],
	],
}

## What lies over the tops of his arms, plates or epaulettes: each goes some of the way with its arm, as a
## dwarf's plates do.
const HUMAN_SHOULDERS := {
	"joints": {
		&"LeftPauldron": Vector3(3.5, 20, -0.5),
		&"RightPauldron": Vector3(-3.5, 20, -0.5),
	},
	"extra_bones": [[&"LeftPauldron", &"Chest"], [&"RightPauldron", &"Chest"]],
	"share": {
		&"LeftPauldron": [&"LeftUpperArm", 0.6, 0.15],
		&"RightPauldron": [&"RightUpperArm", 0.6, 0.15],
	},
	"regions": [
		# Over an arm, and down before and behind it.
		[&"LeftPauldron", Vector3i(21, 0, 20), Vector3i(255, 255, 20)],
		[&"LeftPauldron", Vector3i(21, 5, 18), Vector3i(255, 5, 20)],
		[&"LeftPauldron", Vector3i(21, 9, 18), Vector3i(255, 9, 20)],
		[&"RightPauldron", Vector3i(0, 0, 20), Vector3i(13, 255, 20)],
		[&"RightPauldron", Vector3i(0, 5, 18), Vector3i(13, 5, 20)],
		[&"RightPauldron", Vector3i(0, 9, 18), Vector3i(13, 9, 20)],
	],
}

## The skirt of a coat, a jacket or a surcoat, in four flaps, each with a hem if it goes below the thigh: as
## a dwarf's robe, but only a voxel off his legs in front as behind, so they go nearly all the way with them.
const HUMAN_SKIRT := {
	"joints": {
		&"FrontLeftFlap": Vector3(0.5, 12, 2.5), &"FrontLeftHem": Vector3(3, 7, 2.5),
		&"FrontRightFlap": Vector3(-0.5, 12, 2.5), &"FrontRightHem": Vector3(-3, 7, 2.5),
		&"BackLeftFlap": Vector3(0.5, 12, -3.5), &"BackLeftHem": Vector3(3, 7, -3.5),
		&"BackRightFlap": Vector3(-0.5, 12, -3.5), &"BackRightHem": Vector3(-3, 7, -3.5),
	},
	"extra_bones": [
		[&"FrontLeftFlap", &"Hips"], [&"FrontLeftHem", &"FrontLeftFlap"],
		[&"FrontRightFlap", &"Hips"], [&"FrontRightHem", &"FrontRightFlap"],
		[&"BackLeftFlap", &"Hips"], [&"BackLeftHem", &"BackLeftFlap"],
		[&"BackRightFlap", &"Hips"], [&"BackRightHem", &"BackRightFlap"],
	],
	"turns": {
		&"FrontLeftFlap": Vector3(-4, 0, 5), &"FrontRightFlap": Vector3(-4, 0, -5),
		&"BackLeftFlap": Vector3(4, 0, 5), &"BackRightFlap": Vector3(4, 0, -5),
	},
	"follow": {
		&"FrontLeftFlap": [&"LeftUpperLeg", 1.0, 0.45, 0.85], &"FrontRightFlap": [&"RightUpperLeg", 1.0, 0.45, 0.85],
		&"BackLeftFlap": [&"LeftUpperLeg", -1.0, 0.45, 0.9], &"BackRightFlap": [&"RightUpperLeg", -1.0, 0.45, 0.9],
	},
	"plumb": {&"FrontLeftHem": &"Hips", &"FrontRightHem": &"Hips", &"BackLeftHem": &"Hips", &"BackRightHem": &"Hips"},
	"keep_clear": [&"FrontLeftFlap", &"FrontRightFlap", &"BackLeftFlap", &"BackRightFlap"],
	"regions": [
		# Round his legs: its four corners, the flaps to the thigh and the hems under them.
		[&"FrontLeftFlap", Vector3i(18, 0, 7), Vector3i(255, 4, 11)],
		[&"FrontLeftFlap", Vector3i(22, 0, 7), Vector3i(255, 6, 11)],
		[&"BackLeftFlap", Vector3i(18, 10, 7), Vector3i(255, 255, 11)],
		[&"BackLeftFlap", Vector3i(22, 7, 7), Vector3i(255, 255, 11)],
		[&"FrontRightFlap", Vector3i(0, 0, 7), Vector3i(16, 4, 11)],
		[&"FrontRightFlap", Vector3i(0, 0, 7), Vector3i(12, 6, 11)],
		[&"BackRightFlap", Vector3i(0, 10, 7), Vector3i(16, 255, 11)],
		[&"BackRightFlap", Vector3i(0, 7, 7), Vector3i(12, 255, 11)],
		[&"FrontLeftHem", Vector3i(18, 0, 2), Vector3i(255, 5, 6)],
		[&"FrontLeftHem", Vector3i(22, 0, 2), Vector3i(255, 6, 6)],
		[&"BackLeftHem", Vector3i(18, 9, 2), Vector3i(255, 255, 6)],
		[&"BackLeftHem", Vector3i(22, 7, 2), Vector3i(255, 255, 6)],
		[&"FrontRightHem", Vector3i(0, 0, 2), Vector3i(16, 5, 6)],
		[&"FrontRightHem", Vector3i(0, 0, 2), Vector3i(12, 6, 6)],
		[&"BackRightHem", Vector3i(0, 9, 2), Vector3i(16, 255, 6)],
		[&"BackRightHem", Vector3i(0, 7, 2), Vector3i(12, 255, 6)],
		# What joins them in the middle.
		[&"Hips", Vector3i(17, 0, 2), Vector3i(17, 255, 9)],
		[&"Hips", Vector3i(16, 5, 7), Vector3i(18, 5, 9)],
	],
}

## A horse's tail down the back of a helmet, from its crown: it hangs, as a
## dwarf's beard does, but behind his head and so never into that ([code]HangModifier.gd[/code]). The Freemen's Raider
## had one until the user took it off him, and nobody in the game has now, but
## [code]MagicaVoxel/Characters/Raiders/[/code] draws others who do.
const HUMAN_TAIL := {
	"joints": {&"Tail": Vector3(0, 31, -5)},
	"extra_bones": [[&"Tail", &"Head"]],
	"hang": {&"Tail": &"Hips"},
	"regions": [
		[&"Tail", Vector3i(16, 12, 18), Vector3i(18, 255, 255)],
	],
}

## [code]Characters/FreemanInfantry.vox[/code]: the Freemen's Infantry, in a quilted coat and a kettle hat
## ([code]MagicaVoxel/Characters/FreemanInfantry/[/code] draws him).
const FREEMAN_INFANTRY := {
	"from": [HUMAN, HUMAN_HAT, HUMAN_SKIRT],
	"regions": [
		# The pouch on his belt.
		[&"Hips", Vector3i(20, 0, 11), Vector3i(255, 4, 21)],
	],
}

## [code]Characters/FreemanMarksman.vox[/code]: the Freemen's Marksman, a gamekeeper in tweed with a deerstalker,
## a pipe and a game bag ([code]MagicaVoxel/Characters/FreemanMarksman/[/code] draws him).
const FREEMAN_MARKSMAN := {
	"from": [HUMAN, HUMAN_HAT, HUMAN_SHOULDERS, HUMAN_SKIRT],
	"regions": [
		# His white collar, over the shoulder with no leather on it.
		[&"Chest", Vector3i(20, 0, 20), Vector3i(255, 255, 20)],
		# The game bag at his hip.
		[&"Hips", Vector3i(0, 0, 7), Vector3i(12, 255, 16)],
		[&"Hips", Vector3i(0, 0, 2), Vector3i(255, 5, 7)],
		# His breeches, full at the knee.
		[&"LeftUpperLeg", Vector3i(17, 0, 5), Vector3i(255, 255, 7)],
		[&"RightUpperLeg", Vector3i(0, 5, 5), Vector3i(17, 255, 6)],
	],
}

## [code]Characters/FreemanRaider.vox[/code]: the Freemen's Raider, a cuirassier in a breastplate and a crested
## helmet ([code]MagicaVoxel/Characters/FreemanRaider/[/code] draws him).
const FREEMAN_RAIDER := {
	"from": [HUMAN, HUMAN_HAT, HUMAN_SHOULDERS, HUMAN_SKIRT],
	"regions": [
		# The ends of his epaulettes.
		[&"LeftPauldron", Vector3i(26, 7, 18), Vector3i(26, 7, 255)],
		[&"RightPauldron", Vector3i(8, 7, 18), Vector3i(8, 7, 255)],
		# His boots, over the knee.
		[&"LeftUpperLeg", Vector3i(17, 0, 5), Vector3i(255, 255, 8)],
		[&"RightUpperLeg", Vector3i(0, 0, 5), Vector3i(17, 255, 8)],
	],
}

## [code]Characters/Freeknight.vox[/code]: the Freemen's Freeknight, in mail, a long surcoat and a great helm
## ([code]MagicaVoxel/Characters/Freeknight/[/code] draws him).
const FREEKNIGHT := {
	"from": [HUMAN, HUMAN_HAT, HUMAN_SHOULDERS, HUMAN_SKIRT],
	"regions": [
		# The foot of his helm, and the cross on it.
		[&"Hat", Vector3i(0, 0, 19), Vector3i(255, 3, 255)],
	],
}

## [code]Characters/DarkCultist.vox[/code]: the Dark Ones' Cultist, in a torn robe with a rope round it
## ([code]MagicaVoxel/Characters/DarkCultist/[/code] draws him).
const DARK_CULTIST := {
	"from": [HUMAN, HUMAN_HAT, HUMAN_SKIRT],
	"regions": [
		# The rope round him, and its ends.
		[&"Hips", Vector3i(0, 0, 7), Vector3i(255, 3, 22)],
	],
}

## [code]Characters/DarkLegionnaire.vox[/code]: the Dark Ones' Legionnaire, in dark iron, a torn surcoat and a
## helm ([code]MagicaVoxel/Characters/DarkLegionnaire/[/code] draws him).
const DARK_LEGIONNAIRE := {
	"from": [HUMAN, HUMAN_HAT, HUMAN_SHOULDERS, HUMAN_SKIRT],
	"regions": [
		# The foot of his helm, and the trim on it.
		[&"Hat", Vector3i(0, 0, 13), Vector3i(255, 3, 255)],
	],
}

## [code]Characters/DarkChosen.vox[/code]: the Dark Ones' Chosen, a Legionnaire with a crab's claw, half a reef
## and a tentacle on him, and an eye in his chest ([code]MagicaVoxel/Characters/DarkChosen/[/code] draws him). The stalk, the
## ends of the tentacle and his claw stir by themselves ([code]StirModifier.gd[/code]).
const DARK_CHOSEN := {
	"from": [HUMAN, HUMAN_HAT, HUMAN_SHOULDERS, HUMAN_SKIRT],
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
	"regions": [
		# What stirs.
		[&"Stalk", Vector3i(19, 0, 29), Vector3i(255, 3, 255)],
		[&"CurlOver", Vector3i(0, 0, 20), Vector3i(3, 255, 255)],
		[&"CurlFront", Vector3i(0, 0, 0), Vector3i(3, 5, 255)],
		[&"CurlBack", Vector3i(0, 5, 0), Vector3i(3, 255, 16)],
		[&"Claw", Vector3i(32, 0, 18), Vector3i(255, 255, 255)],
		[&"Jaw", Vector3i(31, 0, 0), Vector3i(255, 255, 18)],
		# The foot of his helm, and the trim on it.
		[&"Hat", Vector3i(0, 0, 20), Vector3i(255, 3, 28)],
		# The eye, all of it on the one bone, or its pupil would bend where he does.
		[&"Chest", Vector3i(0, 0, 13), Vector3i(255, 3, 15)],
		# The shell over his shoulder, and the claw.
		[&"LeftPauldron", Vector3i(22, 0, 20), Vector3i(26, 255, 24)],
		[&"LeftPauldron", Vector3i(22, 0, 7), Vector3i(255, 4, 24)],
		[&"LeftPauldron", Vector3i(22, 10, 7), Vector3i(255, 255, 24)],
		[&"LeftPauldron", Vector3i(21, 0, 20), Vector3i(26, 255, 21)],
		[&"LeftLowerArm", Vector3i(27, 0, 0), Vector3i(30, 255, 255)],
		[&"LeftHand", Vector3i(31, 0, 17), Vector3i(31, 255, 255)],
		# The reef over the other, and down that arm.
		[&"RightPauldron", Vector3i(4, 0, 22), Vector3i(12, 255, 24)],
		[&"RightPauldron", Vector3i(9, 0, 20), Vector3i(11, 255, 255)],
		[&"RightPauldron", Vector3i(8, 7, 19), Vector3i(8, 7, 20)],
		[&"RightPauldron", Vector3i(9, 0, 20), Vector3i(12, 255, 24)],
		[&"RightUpperArm", Vector3i(8, 8, 0), Vector3i(8, 255, 255)],
		[&"RightUpperArm", Vector3i(8, 0, 0), Vector3i(8, 6, 22)],
		[&"RightUpperArm", Vector3i(8, 7, 21), Vector3i(12, 7, 21)],
		[&"RightLowerArm", Vector3i(4, 0, 0), Vector3i(7, 255, 21)],
	],
}

## [code]Characters/DarkLord.vox[/code]: the Dark Ones' Lord, in dark iron and gold, his helm crowned
## ([code]MagicaVoxel/Characters/DarkLord/[/code] draws him).
const DARK_LORD := {
	"from": [HUMAN, HUMAN_HAT, HUMAN_SHOULDERS, HUMAN_SKIRT],
	"regions": [
		# The foot of his helm, and the trim on it.
		[&"Hat", Vector3i(0, 0, 13), Vector3i(255, 3, 255)],
		# His cloak, from the shoulders down, and the front of his belt.
		[&"Chest", Vector3i(13, 10, 16), Vector3i(21, 255, 20)],
		[&"Hips", Vector3i(0, 0, 11), Vector3i(255, 9, 12)],
		# His plates, higher and deeper than most.
		[&"LeftPauldron", Vector3i(22, 0, 21), Vector3i(255, 255, 24)],
		[&"LeftPauldron", Vector3i(22, 0, 7), Vector3i(255, 4, 24)],
		[&"LeftPauldron", Vector3i(22, 10, 7), Vector3i(255, 255, 24)],
		[&"RightPauldron", Vector3i(0, 0, 21), Vector3i(12, 255, 24)],
		[&"RightPauldron", Vector3i(0, 0, 7), Vector3i(12, 4, 24)],
		[&"RightPauldron", Vector3i(0, 10, 7), Vector3i(12, 255, 24)],
		# The ends of his gauntlets.
		[&"LeftLowerArm", Vector3i(27, 0, 0), Vector3i(30, 255, 255)],
		[&"RightLowerArm", Vector3i(4, 0, 0), Vector3i(7, 255, 255)],
	],
}

## The layout of every model that has one, by the model's path: what
## [code]BakeCharacter.gd[/code] bakes it with, and what a figure reads its
## voxels by while the game runs ([FigureVoxels]).
const LAYOUTS := {
	"res://Characters/Character_Bigger.vox": CHARACTER_BIGGER,
	"res://Characters/DwarfC.vox": DWARF,
	"res://Characters/DwarfInitiate.vox": DWARF_INITIATE,
	"res://Characters/DwarfGuildgunner.vox": DWARF_GUILDGUNNER,
	"res://Characters/DwarfBreaker.vox": DWARF_BREAKER,
	"res://Characters/DwarfGuardian.vox": DWARF_GUARDIAN,
	"res://Characters/FreemanInfantry.vox": FREEMAN_INFANTRY,
	"res://Characters/FreemanMarksman.vox": FREEMAN_MARKSMAN,
	"res://Characters/FreemanRaider.vox": FREEMAN_RAIDER,
	"res://Characters/Freeknight.vox": FREEKNIGHT,
	"res://Characters/DarkCultist.vox": DARK_CULTIST,
	"res://Characters/DarkLegionnaire.vox": DARK_LEGIONNAIRE,
	"res://Characters/DarkChosen.vox": DARK_CHOSEN,
	"res://Characters/DarkLord.vox": DARK_LORD,
}

## The layout this rig was made from.
var layout: Dictionary
## Every bone, parent before child, as [code][name, parent][/code]: those of
## [constant BONES], which every animation moves, then any the layout adds of
## its own ([code]"extra_bones"[/code]: a skirt's flaps, a lock of hair), which
## its [code]"turns"[/code], [code]"follow"[/code] and [code]"plumb"[/code] hold
## as the animations go.
var bones: Array = []
## Godot units a voxel.
var scale := 1.0
## Bone name -> rig cell (Vector3i) -> the place of its colour in
## [member colors]: the voxels that move with it.
var cells := {}
## The model's palette, each colour at the place its voxels hold, as a
## [VoxelShape] keeps one, and each colour's flags: a colour MagicaVoxel draws
## as glass is glass ([constant VoxelShape.FLAG_GLASS]), a visor.
var colors := PackedColorArray()
var flags := PackedByteArray()
## The least and most rig cells of any voxel.
var least := Vector3i.ZERO
var most := Vector3i.ZERO
## Bone name -> where its joint is, in rig voxels.
var joints := {}

## Rig cells are the model's voxels turned onto Godot's axes: (x, z, -y). This
## is where a cell's lowest corner lands, in rig voxels, less the cell itself:
## it puts the middle of the figure over the origin and its feet on the floor.
var _corner := Vector3.ZERO


## Reads the model at [param vox_path] and shares its voxels out between the
## bones of [param rig_layout]. Returns false if the file cannot be read. A
## voxel no region takes goes to the bone whose joint is nearest, with a
## warning, so a layout that misses a voxel still moves it with something.
func load_vox(vox_path: String, rig_layout: Dictionary) -> bool:
	var read: Dictionary = VoxImporter.new().read_vox_data(vox_path)
	if read["error"] != OK:
		push_error("VoxelRig: cannot read '%s' (%s)." % [vox_path, error_string(read["error"])])
		return false
	var vox = read["vox"]
	if vox.models.is_empty() or vox.models[0].voxels.is_empty():
		push_error("VoxelRig: '%s' has no voxels." % vox_path)
		return false
	# Each voxel's place, as VoxelShape counts them: its colour's in the file,
	# one up, 0 being none.
	var voxels := {}
	for at: Vector3 in vox.models[0].voxels:
		voxels[Vector3i(at)] = int(vox.models[0].voxels[at]) + 1
	colors.resize(256)
	for index in mini(vox.colors.size(), 255):
		colors[index + 1] = vox.colors[index]
	flags.resize(256)
	flags[VoxelShape.BLOOD] = VoxelShape.FLAG_WET
	for place in range(1, VoxelShape.BLOOD):
		var material: Variant = vox.materials.get(place - 1)
		if material == null:
			continue
		if material.is_glass():
			flags[place] = VoxelShape.glass_flags(material.transparency)
		elif material.type == "_emit" and material.emission > 0.0:
			# A glowing colour glows on the figure too, at dusk and at night.
			flags[place] = VoxelShape.glow_flags(material.emission)

	layout = whole(rig_layout)
	scale = layout["scale"]
	joints = layout["joints"]
	bones = BONES + layout.get("extra_bones", [])
	_share_out(voxels)
	return true


## [param given] with all that the layouts it is made [code]"from"[/code] say as well, if it is
## made from any (one, or a list), so that a model like another says only what differs. What
## several say is all of theirs together, a later one's winning and its own last: a joint or a
## turn for the same bone, and its regions, which are looked through before theirs.
static func whole(given: Dictionary) -> Dictionary:
	if not given.has("from"):
		return given
	var from: Variant = given["from"]
	var all := {}
	for layout: Dictionary in (from if from is Array else [from]):
		all = _joined(all, whole(layout))
	var own := given.duplicate()
	own.erase("from")
	return _joined(all, own)


static func _joined(under: Dictionary, over: Dictionary) -> Dictionary:
	var all := under.duplicate()
	for key: String in over:
		var own: Variant = over[key]
		if own is Dictionary:
			all[key] = (all.get(key, {}) as Dictionary).merged(own, true)
		elif own is Array:
			var others: Array = all.get(key, [])
			all[key] = own + others if key == "regions" else others + own
		else:
			all[key] = own
	return all


## Where [param bone]'s joint is, in Godot units in the model's space.
func joint(bone: StringName) -> Vector3:
	return joints[bone] * scale


## Where the least corner of the rig cell [param cell] is, in Godot units in
## the model's space: where its voxel is drawn from.
func voxel_corner(cell: Vector3i) -> Vector3:
	return (Vector3(cell) + _corner) * scale


## A [Skeleton3D] with every bone of [member bones], each resting unrotated at
## its joint: a bone a layout holds turned is turned in every pose, never at
## rest, since a figure's voxels are placed by its posed bones from where they
## rest unrotated ([FigureVoxels]).
func make_skeleton() -> Skeleton3D:
	var skeleton := Skeleton3D.new()
	skeleton.name = &"Skeleton3D"
	for entry: Array in bones:
		var index := skeleton.add_bone(entry[0])
		var at := joint(entry[0])
		if entry[1] != &"":
			var parent := skeleton.find_bone(entry[1])
			skeleton.set_bone_parent(index, parent)
			at -= joint(entry[1])
		skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, at))
	skeleton.reset_bone_poses()
	return skeleton


## The figure as drawn, standing, as one voxel model ([VoxelShape]): its rig
## cells from the least, each holding the place of its colour, in the
## figure's space shrunk to a block's voxels ([member VoxelShape.scale]). What
## its body is coloured from, as it is baked ([method make_mesh]) and while the
## game runs ([FigureVoxels]).
func make_shape() -> VoxelShape:
	var shape := VoxelShape.new(most - least + Vector3i.ONE, (Vector3(least) + _corner) * VoxelShape.SCALE)
	shape.scale = scale / VoxelShape.SCALE
	shape.colors = colors.duplicate()
	if not flags.is_empty():
		shape.flags = flags.duplicate()
	for bone: StringName in cells:
		var bone_cells: Dictionary = cells[bone]
		for cell: Vector3i in bone_cells:
			shape.voxels[shape.index_of(cell - least)] = bone_cells[cell]
			shape.count += 1
	shape.reserve_blood()
	shape.rows = shape.rows_of(shape.voxels)
	shape.find_glass()
	return shape


## The model as one mesh skinned to [param skeleton], every vertex weighted
## wholly to the bone its voxel belongs to. Each bone is meshed on its own, as
## a level's chunk is ([ChunkMesher]): faces between voxels of the same bone
## left out and the rest merged by shape alone, faces between two bones kept,
## since a joint that bends opens them up. It is coloured by the voxel shader
## from the figure's voxels ([method make_shape]): each corner carries its
## voxel ([method ChunkMesher.arrays]), so the figure is coloured however it is
## posed. A unit draws it in its own colours ([VoxelModel]); its surface's
## material, which only the editor shows, is the model's commonest colour,
## flat, as no texture can be saved from a bake run headless, where the
## textures it made never reach a GPU to be read back. Its glass, if it has any
## (a visor), is a second surface, named [constant VoxelModel.GLASS_SURFACE],
## each bone's faces of glass showing only against nothing ([method
## ChunkMesher.faces]); a model with none bakes to the one surface it always
## did.
func make_mesh(skeleton: Skeleton3D) -> ArrayMesh:
	var shape := make_shape()
	var parts := []
	for bone: StringName in cells:
		parts.append(bone_faces(bone, skeleton.find_bone(bone), shape))
	var mesh := join(parts)
	var counts := PackedInt32Array()
	counts.resize(256)
	for held in shape.voxels:
		counts[held] += 1
	var commonest := 1
	for place in range(1, 256):
		if counts[place] > counts[commonest]:
			commonest = place
	var flat := StandardMaterial3D.new()
	flat.albedo_color = shape.colors[commonest]
	flat.roughness = 1.0
	for surface in mesh.get_surface_count():
		if mesh.surface_get_name(surface) == VoxelModel.GLASS_SURFACE:
			# The editor's glass: see-through, a pale blue.
			var clear := StandardMaterial3D.new()
			clear.albedo_color = Color(0.85, 0.93, 0.97, 0.3)
			clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			clear.roughness = 0.05
			mesh.surface_set_material(surface, clear)
		else:
			mesh.surface_set_material(surface, flat)
	return mesh


## The faces of [param bone]'s voxels, for [method join] to make a mesh of with the others': the arrays of those not glass and of
## those of glass, each empty without any. [param index] is the bone's place in the skeleton and [param shape] the figure's
## ([method make_shape]). Whatever [param without] has the place of in [param shape] is left out, a hole in it.
func bone_faces(bone: StringName, index: int, shape: VoxelShape, without := {}) -> Array:
	var made_of := [[], []]
	var own := PackedByteArray()
	own.resize(shape.length)
	var glassy := PackedByteArray()
	if shape.has_glass():
		glassy.resize(shape.length)
	var any := false
	for cell: Vector3i in cells[bone]:
		var at := shape.index_of(cell - least)
		if without.has(at):
			continue
		any = true
		own[at] = 1
		if not glassy.is_empty() and shape.glass[at] != 0:
			glassy[at] = 1
	if not any:
		return made_of
	var own_glass := shape.rows_of(glassy) if not glassy.is_empty() else PackedInt64Array()
	var found := VoxelModel.faces_of(shape, shape.rows_of(own), own_glass)
	var offset := (Vector3(least) + _corner) * scale
	for part in 2:
		if found[part].is_empty():
			continue
		var made := ChunkMesher.arrays(found[part], Vector3i.ZERO, 0, scale, offset)
		var bones_of := PackedInt32Array()
		var weights := PackedFloat32Array()
		var corners: int = (made[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		bones_of.resize(corners * 4)
		weights.resize(corners * 4)
		for corner in corners:
			bones_of[corner * 4] = index
			weights[corner * 4] = 1.0
		made_of[part] = [
			made[Mesh.ARRAY_VERTEX], made[Mesh.ARRAY_NORMAL], made[Mesh.ARRAY_CUSTOM0], made[Mesh.ARRAY_CUSTOM1],
			bones_of, weights,
		]
	return made_of


## One mesh, with nothing to color it by yet, of every bone's [param parts] ([method bone_faces]): a surface of what is
## not glass, and one of the glass if there is any.
static func join(parts: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for part in 2:
		# Typed, so that appending to one appends to it and not to a copy.
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var places := PackedFloat32Array()
		var extents := PackedFloat32Array()
		var bones_of := PackedInt32Array()
		var weights := PackedFloat32Array()
		for faces: Array in parts:
			if faces[part].is_empty():
				continue
			vertices.append_array(faces[part][0])
			normals.append_array(faces[part][1])
			places.append_array(faces[part][2])
			extents.append_array(faces[part][3])
			bones_of.append_array(faces[part][4])
			weights.append_array(faces[part][5])
		if vertices.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_CUSTOM0] = places
		arrays[Mesh.ARRAY_CUSTOM1] = extents
		arrays[Mesh.ARRAY_BONES] = bones_of
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		@warning_ignore("integer_division")
		arrays[Mesh.ARRAY_INDEX] = ChunkMesher.index_array(vertices.size() / 4)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, ChunkMesher.format())
		if part == 1:
			mesh.surface_set_name(mesh.get_surface_count() - 1, VoxelModel.GLASS_SURFACE)
	return mesh


## The box, in Godot units in [param bone]'s own space at rest (its joint at the
## origin), that the bone's voxels fill. Empty for a bone with none.
func bone_box(bone: StringName) -> AABB:
	var box := AABB()
	var first := true
	for cell: Vector3i in cells.get(bone, {}):
		var voxel := AABB((Vector3(cell) + _corner) * scale, Vector3.ONE * scale)
		box = voxel if first else box.merge(voxel)
		first = false
	if first:
		return AABB()
	box.position -= joint(bone)
	return box


## How many voxels move with [param bone].
func voxel_count(bone: StringName) -> int:
	return cells.get(bone, {}).size()


## Gives every voxel to its bone, and works out where the rig's cells sit.
func _share_out(voxels: Dictionary) -> void:
	var low := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var high := -low
	for at: Vector3i in voxels:
		low = low.min(at)
		high = high.max(at)
	# Centred across (x) and front to back (y), standing on its lowest voxel.
	var center_x := (low.x + high.x + 1) * 0.5
	var center_y := (low.y + high.y + 1) * 0.5
	# Or where the layout says the middle of its body is, for one with something sticking out.
	if layout.has("middle"):
		center_x = layout["middle"].x
		center_y = layout["middle"].y
	# Model voxel (x, y, z) spans x..x+1, and so on; as a rig cell (x, z, -y) it
	# spans -y-1..-y along z once turned, which the -1 here accounts for.
	_corner = Vector3(-center_x, -low.z, center_y - 1.0)
	least = Vector3i(low.x, low.z, -high.y)
	most = Vector3i(high.x, high.z, -low.y)

	for entry: Array in bones:
		cells[entry[0]] = {}
	var missed := 0
	for at: Vector3i in voxels:
		var bone := _region_of(at)
		if bone == &"":
			bone = _nearest_joint(Vector3(at.x, at.z, -at.y) + _corner + Vector3.ONE * 0.5)
			missed += 1
		cells[bone][Vector3i(at.x, at.z, -at.y)] = voxels[at]
	if missed > 0:
		push_warning("VoxelRig: %d voxels are in no region; each went to the bone with the nearest joint." % missed)


## The bone whose region holds the model voxel [param at], or an empty name.
func _region_of(at: Vector3i) -> StringName:
	for region: Array in layout["regions"]:
		var low: Vector3i = region[1]
		var high: Vector3i = region[2]
		if at.x >= low.x and at.y >= low.y and at.z >= low.z and at.x <= high.x and at.y <= high.y and at.z <= high.z:
			return region[0]
	return &""


func _nearest_joint(point: Vector3) -> StringName:
	var best := &"Root"
	var best_distance := INF
	for bone: StringName in joints:
		var distance := point.distance_squared_to(joints[bone])
		if distance < best_distance:
			best = bone
			best_distance = distance
	return best
