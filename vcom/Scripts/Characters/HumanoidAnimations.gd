## Authors every animation a humanoid character plays, for one rig, and the
## [AnimationNodeBlendTree] that plays them. Run by [code]BakeCharacter.gd[/code].
##
## The animations are written as poses in code rather than keyed by hand. A
## function of time places the feet, the hands and what they hold, and leans
## the body; the limbs between are worked out by inverse kinematics for this
## rig's proportions. So a model with longer legs or shorter arms gets
## animations that fit it, feet on the floor and hands on its rifle, by baking
## again. Each is sampled [constant FPS] times a second into rotation keys, and
## position keys for the root and hips. The result is an ordinary
## [AnimationLibrary] that the editor's animation panel can play and change,
## though the next bake replaces it.
##
## Units are rig voxels throughout: Godot's axes, a voxel a unit, the figure
## facing +z with its left toward +x, as [code]VoxelRig[/code] has them. A
## bone's rotation is relative to its parent, and every bone rests unrotated,
## so on any bone +x tips its +y toward +z (an upright bone leans forward, a
## hanging leg swings back), +y turns +z toward +x (the face turns to the
## figure's left), and +z tips +y toward -x (an upright bone leans to the
## figure's right).
##
## The stances share every pose but what the hands hold: one for each kind of gun
## ([constant GUNS], two-handed where it can be), [code]melee[/code] (the sword in the
## right hand) and [code]unarmed[/code]. A thrown grenade always leaves the left
## hand, so the right keeps hold of whatever it has.
extends RefCounted

const VoxelRig := preload("res://Scripts/Characters/VoxelRig.gd")

## Samples a second.
const FPS := 30.0
## The speed the run cycles are made for, in tiles a second. A character
## running faster or slower plays them faster or slower to match (see
## [code]CharacterModel[/code]), so its feet keep pace with the ground.
const RUN_SPEED := 5.0
## Tiles a stride of the run covers: one, so a cycle of two strides is two
## tiles.
const STRIDE_TILES := 1.0

## How far along its cover a character steps to lean out round the end of it,
## in voxels: most of the way to the edge of its tile, which is half a tile
## (about 7.9) from where it stood. Shifting its weight and tipping its body
## take its head the rest of the way and past: some 12 voxels out, three
## quarters of a tile, which takes the whole of a head 9 voxels wide past the
## edge, to be seen by someone straight in front of the cover.
const LEAN_STEP := 6.5

## The guns a character can hold, each a stance of its own: [member Weapon.hold] names
## one. What a gun does not say here is the rifle's. Where its grip is held is in rig
## voxels from the chest joint, so it rides the body, unless it says otherwise:
##
## - [code]scene[/code]: its prop, whose [code]Foregrip[/code] marker is where the left hand
##   holds it.
## - [code]ready[/code]: carried at the ready, as [code][grip, the way it points][/code].
## - [code]aim[/code]: where its grip is as it is aimed, straight ahead, and
##   [code]kneel_aim[/code], over low cover on overwatch.
## - [code]crouch[/code], [code]wall[/code], [code]hunker[/code]: held behind low cover, high
##   cover and hunkered down, each [code][grip, the way it points, its top][/code]; the
##   [code]hunker[/code] grip's x is out from the side of the head.
## - [code]left_pole[/code]: which way the left elbow goes.
## - [code]kick[/code]: how hard a shot kicks, the rifle's being 1, and [code]kick_for[/code]
##   for how many seconds.
## - [code]reload[/code]: how long it takes to reload, and [code]seat[/code] when it is loaded;
##   the clip itself is in [method _reload] for the rifle and [method _reload_keys] for the rest,
##   and is timed to the gun's sound ([code]Docs/SOUND.md[/code]).
const GUNS := {
	&"rifle": {
		"scene": "res://Scenes/Props/Rifle.tscn",
		"ready": [Vector3(-1.5, -0.5, 3.0), Vector3(0.55, -0.35, 0.75)],
		"aim": Vector3(0.0, 2.0, 4.3), "kneel_aim": Vector3(0.0, 2.0, 4.3),
		"crouch": [Vector3(-1.0, -0.5, 3.5), Vector3(0.45, 0.35, 0.8), Vector3.UP],
		"wall": [Vector3(-1.2, 0.2, 3.2), Vector3(0.15, 1.0, 0.25), Vector3(0, 0, 1)],
		"hunker": [Vector3(0.0, -3.0, 1.0), Vector3(0.0, 1.0, 0.05), Vector3(0, 0, 1)],
		"left_pole": Vector3(1, -1, 0),
		"kick": 1.0, "kick_for": 0.3,
		"reload": 1.2, "seat": 0.78,
	},
	# In both hands, held out at arm's length.
	&"pistol": {
		"scene": "res://Scenes/Props/Pistol.tscn",
		"ready": [Vector3(-0.8, -2.0, 4.6), Vector3(0.2, -0.75, 0.65)],
		"aim": Vector3(-0.5, 2.6, 6.2), "kneel_aim": Vector3(-0.5, 2.6, 6.2),
		"crouch": [Vector3(-0.8, -0.2, 4.8), Vector3(0.15, 0.5, 0.85), Vector3.UP],
		"wall": [Vector3(-1.0, -1.6, 4.0), Vector3(0.1, 0.8, 0.55), Vector3(0, 0.55, -0.8)],
		"kick": 1.3, "kick_for": 0.26,
		"reload": 1.25, "seat": 0.96,
	},
	&"shotgun": {
		"scene": "res://Scenes/Props/Shotgun.tscn",
		"aim": Vector3(-0.4, 1.8, 3.6), "kneel_aim": Vector3(-0.4, 1.8, 3.6),
		"hunker": [Vector3(0.0, -3.0, 1.0), Vector3(-0.3, 1.0, 0.05), Vector3(0, 0, 1)],
		"kick": 2.6, "kick_for": 0.42,
		"reload": 1.8, "seat": 1.5,
	},
	# Its barrel is long: held steeper wherever there is cover right in front.
	&"sniper": {
		"scene": "res://Scenes/Props/SniperRifle.tscn",
		"aim": Vector3(-0.3, 1.9, 3.4), "kneel_aim": Vector3(-0.3, 1.9, 3.4),
		"ready": [Vector3(-1.5, -0.5, 2.8), Vector3(0.6, -0.4, 0.68)],
		"crouch": [Vector3(-1.4, -0.8, 3.4), Vector3(0.4, 0.85, 0.35), Vector3(-0.3, 0, 1)],
		"wall": [Vector3(-1.2, 0.0, 3.4), Vector3(0.15, 1.0, 0.1), Vector3(0, 0, 1)],
		"hunker": [Vector3(0.0, -2.5, 1.0), Vector3(-0.35, 0.8, -0.6), Vector3(0, 0.6, 0.8)],
		"kick": 2.8, "kick_for": 0.5,
		"reload": 1.35, "seat": 0.97,
	},
	&"lmg": {
		"scene": "res://Scenes/Props/LightMachineGun.tscn",
		"hunker": [Vector3(0.0, -3.0, 1.0), Vector3(-0.3, 1.0, 0.05), Vector3(0, 0, 1)],
		"kick": 1.1, "kick_for": 0.16,
		"reload": 1.6, "seat": 1.02,
	},
	# Too big for the shoulder: held low beside the right hip, whatever it is doing, the
	# left hand on the belt of rounds that feeds it.
	&"hmg": {
		"scene": "res://Scenes/Props/HeavyMachineGun.tscn",
		"ready": [Vector3(-4.3, -2.8, 2.4), Vector3(0.12, -0.22, 1.0)],
		"aim": Vector3(-4.3, -1.6, 2.6), "kneel_aim": Vector3(-5.6, 1.2, 2.8),
		"crouch": [Vector3(-4.3, -1.8, 2.6), Vector3(0.1, 0.75, 0.65), Vector3(0, 0.65, -0.75)],
		"wall": [Vector3(-6.6, -1.0, 3.0), Vector3(-0.08, 1.0, 0.12), Vector3(0, 0.1, -1)],
		"hunker": [Vector3(-1.2, -3.0, 1.0), Vector3(-0.15, 0.8, -0.6), Vector3(0, 0.6, 0.8)],
		"left_pole": Vector3(1, -0.6, -0.4),
		"kick": 1.5, "kick_for": 0.18,
		"reload": 1.9, "seat": 1.4,
	},
}
## The shields a character can carry, by [member Weapon.hold], and where the middle of each
## one's back is, in rig voxels, the figure facing +z over the middle of its tile and the
## ground at 0:
##
## - [code]carry[/code] and [code]carry_low[/code]: on the left arm at its side, standing and
##   on one knee.
## - [code]guard[/code] and [code]guard_low[/code]: raised in front of it, the same.
## - [code]plant[/code]: hunkered down, stood on the ground in front of it.
##
## Each is an animation of the left arm alone, [code]carry_steel[/code] and the rest, since
## the body under it is the same whatever else the character has in hand.
const SHIELDS := {
	&"steel": {
		"carry": Vector3(7.2, 12.0, 1.8), "carry_low": Vector3(7.0, 9.6, 1.6),
		"guard": Vector3(0.9, 15.6, 6.2), "guard_low": Vector3(1.4, 13.6, 5.4),
		"plant": Vector3(1.4, 9.0, 5.8),
	},
	&"tower": {
		"carry": Vector3(7.2, 12.4, 1.8), "carry_low": Vector3(7.0, 11.6, 1.6),
		"guard": Vector3(0.9, 12.6, 6.0), "guard_low": Vector3(1.0, 11.8, 5.2),
		"plant": Vector3(0.6, 11.6, 4.2),
	},
}
## How far across and up from its middle the larger of them reaches, in voxels.
const SHIELD_REACH := Vector2(6.0, 9.0)
## How far out the mannequin's shoulder is, which those places are for ([method _shield_at]).
const SHOULDER := 3.5
const SHIELD_POSES: Array[StringName] = [&"carry", &"carry_low", &"guard", &"guard_low", &"plant"]
## The ways a melee weapon is swung, each a guard it is held in while a strike is lined up
## ([code]ready_axe[/code] and the rest), a draw from the back and a stow into that guard, and
## the blow itself, which [constant BLADES] fits to each weapon. Each is a few tables of keys, the
## time first in every one, that [method _flow] runs through without stopping: a key where a
## thing turns back is a moment it hangs at, and one it passes on its way, as the blow's landing
## is, it goes through at full speed. The first key of each is the guard, and the last that again.
##
## - [code]stance[/code]: how it is carried the rest of the time, [code]melee[/code] in the one
##   hand or [code]great[/code] in both.
## - [code]body[/code]: [code](forward, twist to the left, lean), (aside to the left, down, tilt to
##   the right), share[/code]: the last how much of the weapon's own lunge is on top of the forward.
##   A right-handed blow is wound up to the right, which is a twist less than none, and comes
##   round to the left; the hips go [constant HIPS_LEAD] seconds before the shoulders.
## - [code]feet[/code]: [code]left, right, (toes of each down, in degrees), share[/code]: where each is on
##   the ground, and how high off it. They are where they are whatever the body does over them.
## - [code]weapon[/code]: [code]its grip, the way it points, the way its striking side faces[/code]:
##   the grip in the chest's space, so that it rides the body, and the other two in the
##   figure's own, so that a blow goes where it is aimed however the body is turned.
## - [code]off_hand[/code]: the left hand, in the chest's space, for a weapon held in the right alone:
##   thrust out at whoever is to be struck, and pulled back as the blow goes in.
## - [code]impact[/code]: when the blow lands, and [code]swing[/code] when it is heard to come
##   round.
## - [code]sweep[/code]: which way the weapon is going as it lands, across the ground and up in
##   the figure's own space: the way blood is thrown and the dead are knocked.
##
## An arm is 8 voxels from the shoulder to the palm, and the head is wider than the shoulders,
## so everything a weapon does it does out by the right side of the head or in front of the
## face, with the hands of a two-handed one close together ([constant HANDS_APART]).
const SWINGS := {
	# A cut down across the body from the right shoulder, stamping into it.
	&"sword": {
		"stance": &"melee", "impact": 0.30, "swing": 0.16, "sweep": Vector3(0.75, -0.45, 0.3),
		"body": [
			[0.00, Vector3(0.0, -12.0, 6.0), Vector3(0.0, 0.0, 0.0), 0.0],
			[0.17, Vector3(-2.2, -44.0, -4.0), Vector3(-0.8, 0.8, 5.0), 0.0],
			[0.21, Vector3(-2.5, -48.0, -5.0), Vector3(-0.9, 0.9, 6.0), 0.0],
			[0.30, Vector3(0.6, 12.0, 15.0), Vector3(0.3, 1.0, -3.0), 1.0],
			[0.42, Vector3(1.4, 46.0, 23.0), Vector3(0.9, 1.9, -8.0), 1.0],
			[0.54, Vector3(1.2, 42.0, 20.0), Vector3(0.8, 1.7, -7.0), 1.0],
			[0.86, Vector3(0.0, -12.0, 6.0), Vector3(0.0, 0.0, 0.0), 0.0],
		],
		"feet": [
			[0.00, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
			[0.10, Vector3(2.4, 0.0, 2.4), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
			[0.19, Vector3(2.4, 1.9, 2.8), Vector3(-2.2, 0.0, -2.4), Vector2(-16, 0), 0.3],
			[0.27, Vector3(2.6, 0.0, 5.0), Vector3(-2.2, 0.0, -2.4), Vector2(0, 18), 1.0],
			[0.42, Vector3(2.6, 0.0, 5.0), Vector3(-2.2, 0.0, -1.8), Vector2(0, 34), 1.0],
			[0.56, Vector3(2.6, 0.0, 5.0), Vector3(-2.2, 0.0, -1.8), Vector2(0, 30), 1.0],
			[0.67, Vector3(2.5, 1.0, 3.8), Vector3(-2.2, 0.0, -2.2), Vector2(-6, 8), 0.4],
			[0.76, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
		],
		"weapon": [
			[0.00, Vector3(-5.2, 4.0, 2.5), Vector3(-0.24, 0.90, -0.37), Vector3(0.19, 0.35, 0.92)],
			[0.17, Vector3(-6.4, 5.6, 1.0), Vector3(-0.38, 0.45, -0.81), Vector3(0.10, 0.87, 0.45)],
			[0.21, Vector3(-6.6, 6.0, 0.6), Vector3(-0.35, 0.30, -0.89), Vector3(0.05, 0.95, 0.30)],
			[0.26, Vector3(-5.4, 5.0, 4.5), Vector3(-0.50, 0.82, 0.28), Vector3(0.35, -0.10, 0.93)],
			[0.30, Vector3(-1.8, 1.8, 7.0), Vector3(-0.06, 0.16, 0.98), Vector3(0.65, -0.75, 0.10)],
			[0.36, Vector3(1.6, -1.2, 6.2), Vector3(0.78, -0.35, 0.50), Vector3(0.45, -0.35, -0.80)],
			[0.44, Vector3(2.6, -2.4, 4.4), Vector3(0.90, -0.34, -0.25), Vector3(-0.20, -0.30, -0.93)],
			[0.54, Vector3(2.5, -2.2, 4.6), Vector3(0.90, -0.28, -0.16), Vector3(-0.12, -0.28, -0.95)],
			[0.68, Vector3(-2.2, 0.4, 6.2), Vector3(0.20, 0.38, 0.90), Vector3(0.45, -0.82, 0.25)],
			[0.86, Vector3(-5.2, 4.0, 2.5), Vector3(-0.24, 0.90, -0.37), Vector3(0.19, 0.35, 0.92)],
		],
		"off_hand": [
			[0.00, Vector3(3.0, -0.5, 4.5)], [0.19, Vector3(7.0, 2.2, 4.4)], [0.30, Vector3(6.0, 0.0, 2.6)],
			[0.42, Vector3(5.6, -1.4, -1.6)], [0.56, Vector3(5.6, -1.4, -1.2)], [0.86, Vector3(3.0, -0.5, 4.5)],
		],
	},
	# A flat sweep from the right side round to the left, through everyone in front, off the hips.
	&"axe": {
		"stance": &"melee", "impact": 0.34, "swing": 0.19, "sweep": Vector3(0.95, -0.1, 0.2),
		"body": [
			[0.00, Vector3(0.0, -14.0, 6.0), Vector3(0.0, 0.0, 0.0), 0.0],
			[0.19, Vector3(-1.9, -56.0, 4.0), Vector3(-1.1, 1.0, 4.0), 0.0],
			[0.24, Vector3(-2.2, -61.0, 4.0), Vector3(-1.3, 1.1, 5.0), 0.0],
			[0.34, Vector3(0.4, 6.0, 12.0), Vector3(0.3, 1.6, -2.0), 1.0],
			[0.48, Vector3(1.0, 56.0, 14.0), Vector3(1.3, 2.2, -6.0), 1.0],
			[0.60, Vector3(0.9, 52.0, 13.0), Vector3(1.2, 2.0, -5.0), 1.0],
			[0.90, Vector3(0.0, -14.0, 6.0), Vector3(0.0, 0.0, 0.0), 0.0],
		],
		"feet": [
			[0.00, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
			[0.12, Vector3(2.4, 0.0, 2.4), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
			[0.22, Vector3(2.8, 1.8, 2.8), Vector3(-2.2, 0.0, -2.4), Vector2(-14, 0), 0.3],
			[0.31, Vector3(3.4, 0.0, 4.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 16), 1.0],
			[0.48, Vector3(3.4, 0.0, 4.6), Vector3(-2.2, 0.0, -1.8), Vector2(0, 36), 1.0],
			[0.60, Vector3(3.4, 0.0, 4.6), Vector3(-2.2, 0.0, -1.8), Vector2(0, 32), 1.0],
			[0.71, Vector3(2.9, 1.0, 3.6), Vector3(-2.2, 0.0, -2.2), Vector2(-6, 8), 0.4],
			[0.80, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
		],
		"weapon": [
			[0.00, Vector3(-6.2, 1.0, 4.0), Vector3(-0.30, 0.84, 0.45), Vector3(0.50, -0.10, 0.86)],
			[0.19, Vector3(-7.0, 2.0, 2.4), Vector3(-0.78, 0.35, -0.52), Vector3(-0.50, 0.10, 0.85)],
			[0.24, Vector3(-7.2, 2.0, 2.0), Vector3(-0.64, 0.26, -0.72), Vector3(-0.72, 0.10, 0.68)],
			[0.29, Vector3(-6.0, 1.7, 5.2), Vector3(-0.94, 0.16, 0.30), Vector3(0.30, 0.00, 0.95)],
			[0.34, Vector3(-2.2, 1.6, 6.8), Vector3(-0.12, 0.12, 0.99), Vector3(1.00, 0.00, 0.12)],
			[0.41, Vector3(1.4, 1.0, 6.4), Vector3(0.84, 0.06, 0.52), Vector3(0.52, 0.00, -0.84)],
			[0.48, Vector3(2.8, 0.5, 4.8), Vector3(0.93, 0.10, -0.35), Vector3(-0.35, 0.00, -0.93)],
			[0.60, Vector3(2.7, 0.5, 5.0), Vector3(0.94, 0.16, -0.26), Vector3(-0.26, 0.00, -0.94)],
			[0.74, Vector3(-2.8, 0.0, 6.2), Vector3(0.12, 0.52, 0.84), Vector3(0.40, -0.80, 0.45)],
			[0.90, Vector3(-6.2, 1.0, 4.0), Vector3(-0.30, 0.84, 0.45), Vector3(0.50, -0.10, 0.86)],
		],
		"off_hand": [
			[0.00, Vector3(3.0, -0.5, 4.5)], [0.22, Vector3(7.2, 1.4, 4.2)], [0.34, Vector3(6.4, 0.4, 2.4)],
			[0.48, Vector3(5.8, -0.6, -2.0)], [0.60, Vector3(5.8, -0.6, -1.6)], [0.90, Vector3(3.0, -0.5, 4.5)],
		],
	},
	# Up over the shoulder on the toes, the front knee up, and straight down with a stamp.
	&"hammer": {
		"stance": &"melee", "impact": 0.40, "swing": 0.24, "sweep": Vector3(0.1, -0.75, 0.65),
		"body": [
			[0.00, Vector3(0.0, -12.0, 4.0), Vector3(0.0, 0.0, 0.0), 0.0],
			[0.10, Vector3(-0.6, -18.0, 4.0), Vector3(-0.3, 0.8, 1.0), 0.0],
			[0.23, Vector3(-2.0, -36.0, -11.0), Vector3(-0.5, -0.7, 4.0), 0.0],
			[0.28, Vector3(-2.2, -38.0, -13.0), Vector3(-0.5, -0.9, 4.0), 0.0],
			[0.40, Vector3(0.4, 8.0, 18.0), Vector3(0.1, 1.9, -1.0), 1.0],
			[0.50, Vector3(0.9, 18.0, 32.0), Vector3(0.2, 3.1, -2.0), 1.0],
			[0.58, Vector3(0.8, 17.0, 27.0), Vector3(0.2, 2.6, -2.0), 1.0],
			[0.68, Vector3(0.8, 16.0, 28.0), Vector3(0.2, 2.8, -2.0), 1.0],
			[0.98, Vector3(0.0, -12.0, 4.0), Vector3(0.0, 0.0, 0.0), 0.0],
		],
		"feet": [
			[0.00, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
			[0.12, Vector3(2.4, 0.0, 2.4), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
			[0.27, Vector3(2.4, 2.8, 3.0), Vector3(-2.2, 0.0, -2.4), Vector2(10, 12), 0.3],
			[0.37, Vector3(2.6, 0.0, 4.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 20), 1.0],
			[0.50, Vector3(2.6, 0.0, 4.6), Vector3(-2.2, 0.0, -1.8), Vector2(0, 38), 1.0],
			[0.70, Vector3(2.6, 0.0, 4.6), Vector3(-2.2, 0.0, -1.8), Vector2(0, 32), 1.0],
			[0.81, Vector3(2.5, 1.0, 3.6), Vector3(-2.2, 0.0, -2.2), Vector2(-6, 8), 0.4],
			[0.90, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
		],
		"weapon": [
			[0.00, Vector3(-6.2, 4.2, 3.2), Vector3(-0.25, 0.96, -0.14), Vector3(0.24, 0.17, 0.96)],
			[0.10, Vector3(-6.5, 3.6, 3.0), Vector3(-0.28, 0.90, -0.30), Vector3(0.20, 0.35, 0.92)],
			[0.23, Vector3(-6.8, 7.4, 1.0), Vector3(-0.22, 0.25, -0.94), Vector3(0.00, 0.96, 0.25)],
			[0.28, Vector3(-6.8, 7.8, 0.8), Vector3(-0.20, 0.06, -0.98), Vector3(0.00, 1.00, 0.06)],
			[0.35, Vector3(-6.0, 7.6, 4.6), Vector3(-0.14, 0.97, 0.15), Vector3(0.00, -0.15, 0.97)],
			[0.40, Vector3(-3.0, 4.2, 7.0), Vector3(0.00, 0.57, 0.82), Vector3(0.00, -0.82, 0.57)],
			[0.50, Vector3(-1.4, 0.2, 6.6), Vector3(0.06, -0.06, 0.99), Vector3(0.00, -0.99, -0.06)],
			[0.58, Vector3(-1.6, 0.9, 6.6), Vector3(0.06, 0.12, 0.99), Vector3(0.00, -0.99, 0.12)],
			[0.68, Vector3(-1.5, 0.6, 6.6), Vector3(0.06, 0.04, 1.00), Vector3(0.00, -1.00, 0.04)],
			[0.82, Vector3(-5.0, 1.4, 5.8), Vector3(-0.10, 0.50, 0.86), Vector3(0.00, -0.86, 0.50)],
			[0.98, Vector3(-6.2, 4.2, 3.2), Vector3(-0.25, 0.96, -0.14), Vector3(0.24, 0.17, 0.96)],
		],
		"off_hand": [
			[0.00, Vector3(3.0, -0.5, 4.5)], [0.26, Vector3(6.6, 3.0, 4.8)], [0.40, Vector3(6.2, 0.4, 2.8)],
			[0.50, Vector3(6.0, -0.6, -2.2)], [0.68, Vector3(6.0, -0.8, -1.6)], [0.98, Vector3(3.0, -0.5, 4.5)],
		],
	},
	# A great cut down from the shoulder, wound up over the back foot, the whole body behind it.
	&"greatsword": {
		"stance": &"great", "impact": 0.50, "swing": 0.32, "sweep": Vector3(0.8, -0.35, 0.35),
		"body": [
			[0.00, Vector3(0.0, -10.0, 4.0), Vector3(0.0, 0.0, 0.0), 0.0],
			[0.28, Vector3(-3.0, -50.0, -5.0), Vector3(-1.2, 1.2, 6.0), 0.0],
			[0.36, Vector3(-3.3, -56.0, -7.0), Vector3(-1.4, 1.3, 7.0), 0.0],
			[0.50, Vector3(0.2, 20.0, 15.0), Vector3(0.2, 1.4, -3.0), 1.0],
			[0.66, Vector3(1.0, 50.0, 23.0), Vector3(1.2, 2.7, -9.0), 1.0],
			[0.80, Vector3(0.9, 46.0, 21.0), Vector3(1.1, 2.4, -8.0), 1.0],
			[1.20, Vector3(0.0, -10.0, 4.0), Vector3(0.0, 0.0, 0.0), 0.0],
		],
		"feet": [
			[0.00, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
			[0.10, Vector3(2.4, 0.0, 2.6), Vector3(-2.3, 0.8, -3.2), Vector2(0, 0), 0.0],
			[0.20, Vector3(2.4, 0.0, 2.4), Vector3(-2.4, 0.0, -4.0), Vector2(0, 0), 0.0],
			[0.35, Vector3(2.5, 2.2, 2.6), Vector3(-2.4, 0.0, -4.0), Vector2(-16, 0), 0.3],
			[0.46, Vector3(2.8, 0.0, 4.8), Vector3(-2.4, 0.0, -4.0), Vector2(0, 20), 1.0],
			[0.66, Vector3(2.8, 0.0, 4.8), Vector3(-2.4, 0.0, -3.0), Vector2(0, 38), 1.0],
			[0.82, Vector3(2.8, 0.0, 4.8), Vector3(-2.4, 0.0, -3.0), Vector2(0, 32), 1.0],
			[0.95, Vector3(2.6, 1.0, 3.6), Vector3(-2.3, 0.0, -2.8), Vector2(-6, 8), 0.4],
			[1.06, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
		],
		"weapon": [
			[0.00, Vector3(-3.6, 1.8, 4.6), Vector3(-0.65, 0.76, -0.04), Vector3(0.49, 0.21, 0.84)],
			[0.28, Vector3(-4.4, 3.4, 4.0), Vector3(-0.62, 0.58, -0.53), Vector3(0.00, 0.68, 0.73)],
			[0.36, Vector3(-4.6, 3.8, 3.8), Vector3(-0.58, 0.46, -0.67), Vector3(0.00, 0.82, 0.57)],
			[0.44, Vector3(-3.8, 3.2, 5.4), Vector3(-0.66, 0.70, 0.27), Vector3(0.45, 0.05, 0.89)],
			[0.50, Vector3(-1.2, 1.4, 6.8), Vector3(-0.04, 0.24, 0.97), Vector3(0.75, -0.65, 0.15)],
			[0.57, Vector3(0.4, -0.2, 6.2), Vector3(0.70, -0.08, 0.71), Vector3(0.50, -0.45, -0.70)],
			[0.66, Vector3(1.0, -0.8, 5.2), Vector3(0.96, -0.16, -0.20), Vector3(-0.20, -0.30, -0.93)],
			[0.80, Vector3(1.0, -0.7, 5.3), Vector3(0.97, -0.12, -0.10), Vector3(-0.10, -0.30, -0.95)],
			[0.98, Vector3(-1.6, 0.4, 6.0), Vector3(0.22, 0.60, 0.77), Vector3(0.60, -0.72, 0.38)],
			[1.20, Vector3(-3.6, 1.8, 4.6), Vector3(-0.65, 0.76, -0.04), Vector3(0.49, 0.21, 0.84)],
		],
	},
	# A sweep as flat as the axe's, wider and slower, the body turning right round with it.
	&"great_axe": {
		"stance": &"great", "impact": 0.54, "swing": 0.34, "sweep": Vector3(0.97, -0.05, 0.2),
		"body": [
			[0.00, Vector3(0.0, -14.0, 6.0), Vector3(0.0, 0.0, 0.0), 0.0],
			[0.31, Vector3(-3.0, -60.0, 2.0), Vector3(-1.5, 1.4, 5.0), 0.0],
			[0.39, Vector3(-3.3, -66.0, 2.0), Vector3(-1.7, 1.5, 6.0), 0.0],
			[0.54, Vector3(-0.6, 20.0, 12.0), Vector3(0.2, 1.8, -2.0), 1.0],
			[0.70, Vector3(0.2, 58.0, 16.0), Vector3(1.5, 2.8, -8.0), 1.0],
			[0.85, Vector3(0.1, 54.0, 15.0), Vector3(1.4, 2.5, -7.0), 1.0],
			[1.26, Vector3(0.0, -14.0, 6.0), Vector3(0.0, 0.0, 0.0), 0.0],
		],
		"feet": [
			[0.00, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
			[0.11, Vector3(2.4, 0.0, 2.6), Vector3(-2.5, 0.8, -3.2), Vector2(0, 0), 0.0],
			[0.22, Vector3(2.4, 0.0, 2.4), Vector3(-2.8, 0.0, -4.0), Vector2(0, 0), 0.0],
			[0.38, Vector3(2.8, 2.0, 2.6), Vector3(-2.8, 0.0, -4.0), Vector2(-14, 0), 0.3],
			[0.50, Vector3(3.6, 0.0, 4.4), Vector3(-2.8, 0.0, -4.0), Vector2(0, 18), 1.0],
			[0.70, Vector3(3.6, 0.0, 4.4), Vector3(-2.8, 0.0, -3.0), Vector2(0, 40), 1.0],
			[0.86, Vector3(3.6, 0.0, 4.4), Vector3(-2.8, 0.0, -3.0), Vector2(0, 34), 1.0],
			[1.00, Vector3(3.0, 1.0, 3.4), Vector3(-2.4, 0.0, -2.8), Vector2(-6, 8), 0.4],
			[1.10, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
		],
		"weapon": [
			[0.00, Vector3(-4.0, 1.2, 4.6), Vector3(-0.70, 0.70, 0.14), Vector3(0.48, 0.09, 0.87)],
			[0.31, Vector3(-4.8, 1.8, 4.2), Vector3(-0.82, 0.34, -0.46), Vector3(-0.45, 0.10, 0.88)],
			[0.39, Vector3(-5.0, 1.8, 4.0), Vector3(-0.74, 0.28, -0.61), Vector3(-0.61, 0.10, 0.78)],
			[0.47, Vector3(-4.0, 1.6, 5.4), Vector3(-0.94, 0.16, 0.30), Vector3(0.30, 0.00, 0.95)],
			[0.54, Vector3(-1.4, 1.4, 6.6), Vector3(-0.14, 0.12, 0.98), Vector3(0.99, 0.00, 0.14)],
			[0.62, Vector3(0.6, 0.8, 6.0), Vector3(0.80, 0.06, 0.60), Vector3(0.60, 0.00, -0.80)],
			[0.70, Vector3(1.2, 0.4, 5.2), Vector3(0.96, 0.08, -0.28), Vector3(-0.28, 0.00, -0.96)],
			[0.85, Vector3(1.2, 0.4, 5.3), Vector3(0.97, 0.12, -0.18), Vector3(-0.18, 0.00, -0.97)],
			[1.04, Vector3(-1.6, 0.0, 6.0), Vector3(0.16, 0.62, 0.77), Vector3(0.45, -0.74, 0.50)],
			[1.26, Vector3(-4.0, 1.2, 4.6), Vector3(-0.70, 0.70, 0.14), Vector3(0.48, 0.09, 0.87)],
		],
	},
	# Loaded in the knees, heaved up past the head at full stretch and brought down on top of them.
	&"great_hammer": {
		"stance": &"great", "impact": 0.64, "swing": 0.44, "sweep": Vector3(0.05, -0.8, 0.6),
		"body": [
			[0.00, Vector3(0.0, -10.0, 4.0), Vector3(0.0, 0.0, 0.0), 0.0],
			[0.18, Vector3(-1.4, -30.0, 10.0), Vector3(-0.8, 1.7, 4.0), 0.0],
			[0.40, Vector3(-2.8, -26.0, -15.0), Vector3(-0.5, -1.0, 3.0), 0.0],
			[0.48, Vector3(-3.0, -26.0, -19.0), Vector3(-0.5, -1.2, 3.0), 0.0],
			[0.64, Vector3(-0.6, 12.0, 18.0), Vector3(0.0, 1.9, 0.0), 1.0],
			[0.76, Vector3(0.0, 20.0, 36.0), Vector3(0.0, 3.4, 0.0), 1.0],
			[0.86, Vector3(-0.1, 20.0, 30.0), Vector3(0.0, 2.8, 0.0), 1.0],
			[0.98, Vector3(0.0, 19.0, 31.0), Vector3(0.0, 3.0, 0.0), 1.0],
			[1.40, Vector3(0.0, -10.0, 4.0), Vector3(0.0, 0.0, 0.0), 0.0],
		],
		"feet": [
			[0.00, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
			[0.12, Vector3(2.4, 0.0, 2.6), Vector3(-2.4, 0.8, -3.0), Vector2(0, 0), 0.0],
			[0.22, Vector3(2.4, 0.0, 2.6), Vector3(-2.6, 0.0, -3.6), Vector2(0, 0), 0.0],
			[0.28, Vector3(2.4, 0.0, 2.4), Vector3(-2.6, 0.0, -3.6), Vector2(0, 0), 0.0],
			[0.47, Vector3(2.5, 2.8, 2.8), Vector3(-2.6, 0.0, -3.6), Vector2(10, 12), 0.3],
			[0.60, Vector3(2.8, 0.0, 4.4), Vector3(-2.6, 0.0, -3.6), Vector2(0, 18), 1.0],
			[0.76, Vector3(2.8, 0.0, 4.4), Vector3(-2.6, 0.0, -2.8), Vector2(0, 38), 1.0],
			[1.00, Vector3(2.8, 0.0, 4.4), Vector3(-2.6, 0.0, -2.8), Vector2(0, 32), 1.0],
			[1.14, Vector3(2.6, 1.0, 3.4), Vector3(-2.4, 0.0, -2.6), Vector2(-6, 8), 0.4],
			[1.24, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
		],
		"weapon": [
			[0.00, Vector3(-3.6, 1.6, 4.6), Vector3(-0.63, 0.77, 0.06), Vector3(0.42, 0.13, 0.90)],
			[0.18, Vector3(-4.2, 0.2, 5.0), Vector3(-0.84, 0.42, -0.34), Vector3(-0.10, 0.50, 0.86)],
			[0.40, Vector3(-3.8, 5.4, 5.2), Vector3(-0.50, 0.66, -0.56), Vector3(0.00, 0.64, 0.76)],
			[0.48, Vector3(-3.6, 5.8, 5.0), Vector3(-0.42, 0.56, -0.71), Vector3(0.00, 0.78, 0.62)],
			[0.57, Vector3(-2.4, 5.2, 6.2), Vector3(-0.18, 0.96, 0.20), Vector3(0.00, -0.20, 0.96)],
			[0.64, Vector3(-1.0, 3.0, 6.8), Vector3(0.00, 0.57, 0.82), Vector3(0.00, -0.82, 0.57)],
			[0.76, Vector3(-0.6, 0.0, 6.4), Vector3(0.03, 0.06, 1.00), Vector3(0.00, -1.00, 0.06)],
			[0.86, Vector3(-0.7, 0.6, 6.4), Vector3(0.03, 0.22, 0.98), Vector3(0.00, -0.98, 0.22)],
			[0.98, Vector3(-0.6, 0.3, 6.4), Vector3(0.03, 0.14, 0.99), Vector3(0.00, -0.99, 0.14)],
			[1.18, Vector3(-1.8, 0.2, 6.2), Vector3(-0.12, 0.56, 0.82), Vector3(0.00, -0.82, 0.56)],
			[1.40, Vector3(-3.6, 1.6, 4.6), Vector3(-0.63, 0.77, 0.06), Vector3(0.42, 0.13, 0.90)],
		],
	},
}
## The melee weapons a character can hold, by [member Weapon.hold], and how each is swung: in
## which of the ways of [constant SWINGS]; how much further it steps into the blow than that way
## does, in voxels, less than none for a longer weapon, or its head would come down past whoever is
## struck; and how long it takes over it, the way's own time being 1. A [code]strike_...[/code] clip is
## made for each.
const BLADES := {
	&"shortsword": {"swing": &"sword", "lunge": 2.0, "pace": 0.95},
	&"longsword": {"swing": &"sword", "lunge": 0.5, "pace": 1.1},
	&"greatsword": {"swing": &"greatsword", "lunge": 0.0, "pace": 1.0},
	&"handaxe": {"swing": &"axe", "lunge": 2.0, "pace": 0.92},
	&"battle_axe": {"swing": &"axe", "lunge": -1.5, "pace": 1.1},
	&"great_axe": {"swing": &"great_axe", "lunge": -2.0, "pace": 1.0},
	&"light_hammer": {"swing": &"hammer", "lunge": 2.0, "pace": 0.88},
	&"warhammer": {"swing": &"hammer", "lunge": -1.5, "pace": 1.05},
	&"great_hammer": {"swing": &"great_hammer", "lunge": -2.0, "pace": 1.0},
}
## How long before the shoulders the hips turn and go in a swing, in seconds.
const HIPS_LEAD := 0.03
## Samples a second of a swing and a parry, in which more happens in a tenth of a second than in
## anything else a character does.
const SWING_FPS := 60.0
## Turning a blow aside, a clip for each of the ways of [constant SWINGS]
## ([code]parry_sword[/code] and the rest), for a weapon in one hand ([code]melee[/code]) and in both
## ([code]great[/code]): keys as those of a swing are, between the guard it starts from and ends in
## ([constant PARRY_FOR] seconds in all). The weapon is brought up across in front of the face by
## [constant PARRY_UP], the back foot braced behind it, where the blow meets it at [constant PARRY_MEETS]; it
## gives with that, and beats it off to the side.
const PARRIES := {
	&"melee": {
		"body": [
			[0.14, Vector3(-0.8, -4.0, -3.0), Vector3(0.0, 1.1, 0.0), 0.0],
			[0.24, Vector3(-0.8, -4.0, -3.0), Vector3(0.0, 1.2, 0.0), 0.0],
			[0.30, Vector3(-2.0, -18.0, -11.0), Vector3(-0.5, 1.9, 3.0), 0.0],
			[0.42, Vector3(0.6, 34.0, 11.0), Vector3(0.5, 1.2, -5.0), 0.0],
			[0.50, Vector3(0.6, 32.0, 10.0), Vector3(0.5, 1.1, -5.0), 0.0],
		],
		"feet": [
			[0.07, Vector3(2.4, 0.0, 2.6), Vector3(-2.3, 0.8, -3.2), Vector2(0, 0), 0.0],
			[0.13, Vector3(2.4, 0.0, 2.6), Vector3(-2.4, 0.0, -4.0), Vector2(0, 0), 0.0],
			[0.52, Vector3(2.4, 0.0, 2.6), Vector3(-2.4, 0.0, -4.0), Vector2(0, 0), 0.0],
			[0.60, Vector3(2.4, 0.0, 2.6), Vector3(-2.3, 0.7, -3.2), Vector2(0, 0), 0.0],
			[0.68, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
		],
		"weapon": [
			[0.07, Vector3(-5.6, 4.0, 6.0), Vector3(0.25, 0.92, 0.30), Vector3(0.10, -0.25, 0.96)],
			[0.14, Vector3(-5.6, 3.2, 7.4), Vector3(0.93, 0.28, 0.24), Vector3(-0.20, -0.15, 0.97)],
			[0.24, Vector3(-5.6, 3.2, 7.4), Vector3(0.93, 0.28, 0.24), Vector3(-0.20, -0.15, 0.97)],
			[0.30, Vector3(-6.0, 3.0, 6.9), Vector3(0.90, 0.36, 0.26), Vector3(-0.20, -0.20, 0.96)],
			[0.42, Vector3(-1.6, 1.2, 7.0), Vector3(0.90, 0.16, 0.40), Vector3(0.40, 0.10, -0.90)],
			[0.50, Vector3(-1.4, 1.0, 7.0), Vector3(0.94, 0.14, 0.30), Vector3(0.30, 0.10, -0.94)],
		],
		"off_hand": [
			[0.14, Vector3(3.6, 0.5, 5.0)], [0.24, Vector3(3.6, 0.5, 5.0)], [0.30, Vector3(4.0, 0.8, 3.6)],
			[0.42, Vector3(6.0, -0.8, -0.6)], [0.50, Vector3(6.0, -0.8, -0.4)],
		],
	},
	&"great": {
		"body": [
			[0.14, Vector3(-0.8, -2.0, -3.0), Vector3(0.0, 1.1, 0.0), 0.0],
			[0.24, Vector3(-0.8, -2.0, -3.0), Vector3(0.0, 1.2, 0.0), 0.0],
			[0.30, Vector3(-2.0, -16.0, -11.0), Vector3(-0.5, 1.9, 3.0), 0.0],
			[0.42, Vector3(0.6, 32.0, 11.0), Vector3(0.5, 1.2, -5.0), 0.0],
			[0.50, Vector3(0.6, 30.0, 10.0), Vector3(0.5, 1.1, -5.0), 0.0],
		],
		"feet": [
			[0.07, Vector3(2.4, 0.0, 2.6), Vector3(-2.3, 0.8, -3.2), Vector2(0, 0), 0.0],
			[0.13, Vector3(2.4, 0.0, 2.6), Vector3(-2.4, 0.0, -4.0), Vector2(0, 0), 0.0],
			[0.52, Vector3(2.4, 0.0, 2.6), Vector3(-2.4, 0.0, -4.0), Vector2(0, 0), 0.0],
			[0.60, Vector3(2.4, 0.0, 2.6), Vector3(-2.3, 0.7, -3.2), Vector2(0, 0), 0.0],
			[0.68, Vector3(2.4, 0.0, 2.6), Vector3(-2.2, 0.0, -2.4), Vector2(0, 0), 0.0],
		],
		"weapon": [
			[0.07, Vector3(-3.0, 2.6, 6.2), Vector3(0.10, 0.92, 0.38), Vector3(0.20, -0.38, 0.90)],
			[0.14, Vector3(-2.6, 2.8, 7.0), Vector3(0.84, 0.46, 0.28), Vector3(-0.20, -0.20, 0.96)],
			[0.24, Vector3(-2.6, 2.8, 7.0), Vector3(0.84, 0.46, 0.28), Vector3(-0.20, -0.20, 0.96)],
			[0.30, Vector3(-3.0, 2.8, 6.6), Vector3(0.78, 0.54, 0.32), Vector3(-0.20, -0.25, 0.95)],
			[0.42, Vector3(-1.0, 1.2, 6.6), Vector3(0.84, 0.34, 0.42), Vector3(0.42, 0.10, -0.88)],
			[0.50, Vector3(-0.8, 1.0, 6.6), Vector3(0.89, 0.32, 0.32), Vector3(0.32, 0.10, -0.92)],
		],
	},
}
const PARRY_UP := 0.14
const PARRY_MEETS := 0.24
const PARRY_FOR := 0.75
## How far down the haft from the right hand the left one is, in voxels, on a weapon held in
## both; and how near to it that may slide up where the arms are too short for the shoulders
## between them.
const HANDS_APART := 4.0
const HANDS_LEAST := 2.5
## The stances, and the base poses (loops) every one of them has. A base pose
## is what a character holds between actions; see [method make_tree].
const STANCES: Array[StringName] = [
	&"rifle", &"pistol", &"shotgun", &"sniper", &"lmg", &"hmg", &"melee", &"great", &"unarmed",
]
const STANCE_POSES: Array[StringName] = [
	&"stand", &"crouch", &"wall", &"hunker", &"ready_throw", &"cheer",
	&"wall_lean_left", &"wall_lean_right", &"crouch_lean_left", &"crouch_lean_right",
	&"guard", &"guard_low",
]
## The leans out of cover among them, as [code][name, side][/code]: the side is
## 1 for the character's left and -1 for its right.
const LEANS := [[&"left", 1.0], [&"right", -1.0]]
## Base poses only some stances have: every gun's. Every way of swinging a melee weapon has a
## [code]ready_...[/code] of its own besides ([constant SWINGS]).
const GUN_POSES: Array[StringName] = [&"aim", &"overwatch", &"overwatch_crouch"]
## Played over the base pose, whole: [code]act[/code] in the tree, with every strike, draw and
## stow ([method acts]).
const THROWS: Array[StringName] = [
	&"throw_rifle", &"throw_melee", &"throw_great", &"throw_unarmed",
	&"throw_pistol", &"throw_shotgun", &"throw_sniper", &"throw_lmg", &"throw_hmg",
]
## Played over the arms and head alone, so the legs and body keep whatever
## pose they hold (standing, kneeling behind cover, hunkered):
## [code]upper[/code] in the tree. These key only [constant ARMS_AND_HEAD].
const UPPER_ACTS: Array[StringName] = [
	&"reload_rifle", &"reload_pistol", &"reload_shotgun", &"reload_sniper", &"reload_lmg", &"reload_hmg",
	&"change_weapon",
]
## Played over the left arm alone, so everything else keeps whatever it was
## doing, the right hand holding on to its weapon: [code]left[/code] in the
## tree. These key only [constant LEFT_ARM].
const LEFT_ACTS: Array[StringName] = [
	&"use_medkit", &"use_medkit_self", &"pump_shotgun", &"raise_shield", &"take_shield", &"stow_shield",
	&"toss_medkit", &"point_out", &"stabilize", &"devote",
]
## What somebody who is down may have hold of still, lying flat under their right hand. A clip each is enough for all the
## guns and all the melee weapons: the left hand is off them.
const DOWN_WITH: Array[StringName] = [&"gun", &"blade", &"unarmed"]
## The ways of getting there, each a clip for each of [constant DOWN_WITH]: thrown back by a hit from the front, or
## forward by one from behind, on to the knees and over; or straight over from the knees, for somebody crouched already.
const FALLS: Array[StringName] = [&"fall_back", &"fall_forward", &"fall_low"]
## Seconds from lying there to standing again, and when it is on one knee on the way.
const RISE_FOR := 1.15
const KNEELS := 0.6
## What may sink a little into the ground as somebody lies on it: cloth and beards.
const SOFT: Array[String] = ["Flap", "Hem", "Beard", "Tail"]
## How far from the middle of its tile, in cells, whatever of a figure that is down matters to where it can lie
## ([method _lies]): nothing nearer ever leaves the tile, however it is turned.
const LIES_WITHIN := 0.45
## Added to whatever the base pose is doing, as a change to it:
## [code]react[/code] in the tree. These key only the bones they move.
const REACTS: Array[StringName] = [
	&"fire_rifle", &"hit_front", &"hit_back", &"dodge", &"land",
	&"fire_pistol", &"fire_shotgun", &"fire_sniper", &"fire_lmg", &"fire_hmg", &"block",
	&"stagger", &"shove", &"rocked_left", &"rocked_right", &"rocked_down", &"sway",
]
## The bones the additive reactions move, and the bones a hop moves.
const UPPER_BODY: Array[StringName] = [&"Spine", &"Chest", &"Neck", &"Head"]
## The bones an [constant UPPER_ACTS] clip moves: both arms, the neck and the
## head, every one turned from the chest, so the clip rides the body however
## it leans.
const ARMS_AND_HEAD: Array[StringName] = [
	&"LeftUpperArm", &"LeftLowerArm", &"LeftHand", &"RightUpperArm", &"RightLowerArm", &"RightHand",
	&"Neck", &"Head",
]
## The bones a [constant LEFT_ACTS] clip moves: the left arm, turned from the
## chest, so it rides the body however it stands. The head is left to look
## where the figure is told to ([code]CharacterModel[/code]).
const LEFT_ARM: Array[StringName] = [&"LeftUpperArm", &"LeftLowerArm", &"LeftHand"]
## Where the left hand holds a medkit to the figure's own middle, in rig voxels
## from the chest joint, but for its z, which is out from the front of the
## chest: the [code]use_medkit_self[/code] clip.
const SELF_MEDKIT := Vector3(0.4, -2.6, 2.2)
## How far a palm's middle is kept from the bones a layout keeps hands clear of,
## in voxels: half a fist, and a little.
const HAND_ROOM := 1.5
## The cover a pose is taken up behind, in the level's voxels ([constant LEVEL_VOXEL]),
## ahead of the middle of the tile: the nearest face of low cover, a stone wall's or a
## fence's on the tile's edge, and its top; and of high cover, a building's wall, however
## high. A block in the next tile is further off than either.
const LOW_FACE := 6.0
const LOW_TOP := 16.0
const HIGH_FACE := 7.0
const LEVEL_VOXEL := 0.0625
## How many moments of a clip it is looked at to see how far into its cover it reaches.
const COVER_LOOKS := 5
const LEGS: Array[StringName] = [
	&"Hips", &"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot", &"RightUpperLeg", &"RightLowerLeg", &"RightFoot",
]

var rig: VoxelRig
## Godot units a voxel, from the rig.
var scale := 1.0
## Where the hand holds each prop, as the prop's origin (its grip) in the
## hand bone's own space, in rig voxels. The props stand along +z, up +y.
var rifle_grip := Transform3D.IDENTITY
var sword_grip := Transform3D.IDENTITY
var grenade_grip := Transform3D.IDENTITY
var shield_grip := Transform3D.IDENTITY
## Where the left hand holds each gun, in the gun's own space.
var foregrips := {}

## Bone -> its parent, and its joint's offset from its parent's at rest.
var _parent := {}
var _rest := {}
## The layout's own bones ([member VoxelRig.bones] past [constant VoxelRig.BONES]):
## bone -> the turn it is held at from its parent in every pose; bone ->
## [code][leg, way, least, most][/code] for one swung on with a leg (or with
## whichever of several legs swings furthest); bone -> [code][bone, share][/code]
## for one turned by a share of another's turn; bone -> the bone it hangs
## as, for one that hangs plumb; and bone -> the bone it hangs down as, for one that still
## turns with its parent. See [method _dress].
var _own: Array[StringName] = []
var _turns := {}
var _follow := {}
var _share := {}
var _plumb := {}
var _hang := {}
## Bone -> the box of its voxels in its own space, in voxels, grown by
## [constant HAND_ROOM]: what a hand is kept out of ([method _clear]). Empty
## unless the layout names its [code]keep_clear[/code] bones.
var _keep_clear := {}
## Bone -> the middles of its voxels in its own space, in voxels, worked out as they are
## first asked for ([method _into_cover]).
var _middles := {}
## Each hand's palm: the middle of its voxels, in its own space.
var _palm := {}
## The box the head's voxels fill, in its own space, in voxels: what hands and
## weapons are kept clear of, the head being wider than the shoulders and
## reaching out in front of the chest; and its middle.
var _head_box := AABB()
var _head := Vector3.ZERO


func _init(voxel_rig: VoxelRig) -> void:
	rig = voxel_rig
	scale = rig.scale
	for entry: Array in rig.bones:
		_parent[entry[0]] = entry[1]
		_rest[entry[0]] = rig.joints[entry[0]] - (rig.joints[entry[1]] if entry[1] != &"" else Vector3.ZERO)
	for entry: Array in rig.layout.get("extra_bones", []):
		_own.append(entry[0])
	var turns: Dictionary = rig.layout.get("turns", {})
	for bone: StringName in turns:
		_turns[bone] = Quaternion.from_euler((turns[bone] as Vector3) * (PI / 180.0))
	_follow = rig.layout.get("follow", {})
	_share = rig.layout.get("share", {})
	_plumb = rig.layout.get("plumb", {})
	_hang = rig.layout.get("hang", {})
	for bone: StringName in rig.layout.get("keep_clear", []):
		var box := rig.bone_box(bone)
		_keep_clear[bone] = AABB(box.position / scale, box.size / scale).grow(HAND_ROOM)
	for side: StringName in [&"Left", &"Right"]:
		var hand := StringName(side + "Hand")
		_palm[side] = rig.layout.get("palms", {}).get(hand, rig.bone_box(hand).get_center() / scale)
	var head := rig.bone_box(&"Head")
	_head_box = AABB(head.position / scale, head.size / scale)
	_head = _head_box.get_center()
	# The rifle's barrel runs on from the forearm, as a pistol's does: along the
	# right hand's length (-x), its top up the back of the hand.
	rifle_grip = Transform3D(Basis(Vector3.UP, -PI / 2.0), _palm[&"Right"])
	# The sword stands out of the fist on the thumb side (+z), its edges up and
	# down the hand.
	sword_grip = Transform3D(Basis.IDENTITY, _palm[&"Right"])
	grenade_grip = Transform3D(Basis.IDENTITY, _palm[&"Left"])
	# Strapped along the outside of the forearm, which is up with the arm held out: level
	# across the body, or ahead of it at its side, the forearm has the shield upright. Far
	# enough out for the thickest of the arm, a wide sleeve's cuff, to stay behind it. Snapped,
	# as a box's size in Godot units is a hair off a whole number of voxels.
	var thick := snappedf(maxf(rig.bone_box(&"LeftLowerArm").end.y, rig.bone_box(&"LeftUpperArm").end.y) / scale, 0.25)
	shield_grip = Transform3D(
		Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP), (_palm[&"Left"] as Vector3) + Vector3(-1.0, thick + 0.4, 0.0))


## Reads where the left hand holds each gun from its scene, its
## [code]Foregrip[/code] marker, so the animations follow the model.
func read_guns() -> void:
	for gun: StringName in GUNS:
		var prop := (load(GUNS[gun].scene) as PackedScene).instantiate()
		var marker := prop.get_node_or_null(^"Foregrip") as Node3D
		foregrips[gun] = marker.position / scale if marker != null else Vector3(0, 0, 3)
		prop.free()


## What [param gun] says of [param what] in [constant GUNS], or else the rifle.
static func _of(gun: StringName, what: String) -> Variant:
	return GUNS[gun].get(what, GUNS[&"rifle"][what])


## Every animation, by name.
func make_library() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for stance in STANCES:
		library.add_animation(StringName("stand_%s" % stance), _loop(2.4, _stand.bind(stance)))
		library.add_animation(StringName("crouch_%s" % stance), _loop(2.8, _behind(2.8, _crouch.bind(stance, false), true, false)))
		library.add_animation(StringName("wall_%s" % stance), _loop(2.6, _behind(2.6, _wall.bind(stance), false, true)))
		library.add_animation(StringName("hunker_%s" % stance), _loop(3.2, _behind(3.2, _hunker.bind(stance), true, true)))
		for lean: Array in LEANS:
			library.add_animation(StringName("wall_lean_%s_%s" % [lean[0], stance]), _lean(2.6, _behind(2.6, _wall.bind(stance, lean[1]), false, true)))
			library.add_animation(StringName("crouch_lean_%s_%s" % [lean[0], stance]), _lean(2.8, _behind(2.8, _crouch.bind(stance, false, lean[1]), true, false)))
		library.add_animation(StringName("ready_throw_%s" % stance), _loop(2.0, _throw.bind(stance, -1.0)))
		library.add_animation(StringName("cheer_%s" % stance), _loop(1.0, _cheer.bind(stance)))
		library.add_animation(StringName("guard_%s" % stance), _loop(2.4, _guard.bind(stance)))
		library.add_animation(StringName("guard_low_%s" % stance), _loop(2.8, _guard_low.bind(stance)))
		var run := _loop(_cycle(), _run.bind(stance))
		run.set_meta(&"speed", RUN_SPEED)
		library.add_animation(StringName("run_%s" % stance), run)
		var throw := _once(0.8, _throw.bind(stance, 1.0))
		throw.set_meta(&"release", 0.36)
		library.add_animation(StringName("throw_%s" % stance), throw)
	for gun: StringName in GUNS:
		library.add_animation(StringName("aim_%s" % gun), _loop(3.0, _aim.bind(gun, 0.0)))
		library.add_animation(StringName("overwatch_%s" % gun), _loop(4.0, _aim.bind(gun, 1.0)))
		library.add_animation(StringName("overwatch_crouch_%s" % gun), _loop(4.0, _behind(4.0, _crouch.bind(gun, true), true, false)))
		library.add_animation(StringName("back_%s" % gun), _loop(_cycle(), _step.bind(gun, Vector2(0, -1))))
		library.add_animation(StringName("strafe_left_%s" % gun), _loop(_cycle(), _step.bind(gun, Vector2(1, 0))))
		library.add_animation(StringName("strafe_right_%s" % gun), _loop(_cycle(), _step.bind(gun, Vector2(-1, 0))))
		var reload := _once(_of(gun, "reload"), _reload if gun == &"rifle" else _reload_gun.bind(gun), ARMS_AND_HEAD)
		reload.set_meta(&"seat", _of(gun, "seat"))
		library.add_animation(StringName("reload_%s" % gun), reload)
		var kick_for: float = _of(gun, "kick_for")
		library.add_animation(
			StringName("fire_%s" % gun), _once(kick_for, _fire.bind(float(_of(gun, "kick")), kick_for), UPPER_BODY))
	var pump := _once(0.95, _pump, LEFT_ARM)
	pump.set_meta(&"rack", 0.42)
	library.add_animation(&"pump_shotgun", pump)
	for way: StringName in SWINGS:
		library.add_animation(StringName("ready_%s" % way), _loop(2.0, _ready.bind(way)))
		var draw := _once(0.45, _draw.bind(true, way))
		draw.set_meta(&"swap", 0.17)
		library.add_animation(StringName("draw_%s" % way), draw)
		var stow := _once(0.45, _draw.bind(false, way))
		stow.set_meta(&"swap", 0.2)
		library.add_animation(StringName("stow_%s" % way), stow)
		var parry := _once(PARRY_FOR, _parry.bind(way), [], SWING_FPS)
		parry.set_meta(&"up", PARRY_UP)
		library.add_animation(StringName("parry_%s" % way), parry)
	for blade: StringName in BLADES:
		library.add_animation(StringName("strike_%s" % blade), _strike_clip(blade))
	library.add_animation(&"hop", _loop(0.5, _hop))
	library.add_animation(&"fall", _loop(0.6, _fall))
	var change := _once(0.6, _change, ARMS_AND_HEAD)
	change.set_meta(&"swap", 0.26)
	library.add_animation(&"change_weapon", change)
	for on_self in [false, true]:
		var medkit := _once(1.4, _medkit.bind(on_self), LEFT_ARM)
		medkit.set_meta(&"take", 0.24)
		medkit.set_meta(&"apply", 0.58)
		medkit.set_meta(&"stow", 1.18)
		library.add_animation(&"use_medkit_self" if on_self else &"use_medkit", medkit)
	var toss := _once(1.05, _toss_medkit, LEFT_ARM)
	toss.set_meta(&"take", 0.24)
	toss.set_meta(&"release", 0.6)
	library.add_animation(&"toss_medkit", toss)
	var point := _once(1.15, _point_out, LEFT_ARM)
	point.set_meta(&"up", 0.32)
	library.add_animation(&"point_out", point)
	var tend := _once(1.35, _stabilize, LEFT_ARM)
	tend.set_meta(&"apply", 0.86)
	library.add_animation(&"stabilize", tend)
	var vow := _once(1.75, _devote, LEFT_ARM)
	vow.set_meta(&"rises", 0.72)
	vow.set_meta(&"raised", 1.02)
	library.add_animation(&"devote", vow)
	for with in DOWN_WITH:
		_add_down(library, with)
	for shield: StringName in SHIELDS:
		for pose in SHIELD_POSES:
			library.add_animation(StringName("%s_%s" % [pose, shield]), _loop_of(2.4, _hold_shield.bind(shield, pose), LEFT_ARM))
	var raise := _once(0.42, _raise, LEFT_ARM)
	raise.set_meta(&"up", 0.18)
	library.add_animation(&"raise_shield", raise)
	var take := _once(0.56, _take_shield, LEFT_ARM)
	take.set_meta(&"swap", 0.15)
	take.set_meta(&"up", 0.34)
	library.add_animation(&"take_shield", take)
	var put_back := _once(0.5, _stow_shield, LEFT_ARM)
	put_back.set_meta(&"swap", 0.26)
	library.add_animation(&"stow_shield", put_back)
	library.add_animation(&"block", _once(0.4, _block, UPPER_BODY + LEFT_ARM))
	library.add_animation(&"hit_front", _once(0.42, _hit.bind(-1.0), UPPER_BODY))
	library.add_animation(&"hit_back", _once(0.42, _hit.bind(1.0), UPPER_BODY))
	library.add_animation(&"dodge", _once(0.4, _dodge, UPPER_BODY))
	library.add_animation(&"land", _once(0.5, _land, UPPER_BODY + LEGS))
	library.add_animation(&"stagger", _once(1.1, _stagger, UPPER_BODY + LEGS))
	library.add_animation(&"shove", _once(0.55, _shove, UPPER_BODY + LEGS))
	library.add_animation(&"rocked_left", _once(0.5, _rocked.bind(1.0), UPPER_BODY + LEGS))
	library.add_animation(&"rocked_right", _once(0.5, _rocked.bind(-1.0), UPPER_BODY + LEGS))
	library.add_animation(&"rocked_down", _once(0.5, _rocked.bind(0.0), UPPER_BODY + LEGS))
	library.add_animation(&"sway", _once(0.5, _sway, UPPER_BODY + LEGS))
	return library


## Everything of being down with [param with] still in hand ([constant DOWN_WITH]): lying there, each way of falling to
## it, which says when it is heard to land ([code]lands[/code]), and getting up. Lying there says how far it reaches
## over the ground as well ([code]lies[/code], [method _lies]), for it to be turned clear of what is next to it.
func _add_down(library: AnimationLibrary, with: StringName) -> void:
	var lying := _down(with)
	var down := _loop(3.4, _breathing.bind(lying))
	down.set_meta(&"lies", _lies(lying))
	library.add_animation(StringName("down_%s" % with), down)
	for fall in FALLS:
		var keys := _fall_keys(fall, lying)
		var clip := _once(keys[-1][0] + 0.06, func(time: float) -> Pose: return _off_the_ground(_between(keys, time)))
		clip.set_meta(&"lands", 0.3 if fall == &"fall_low" else 0.42)
		library.add_animation(StringName("%s_%s" % [fall, with]), clip)
	var rising := _rise_keys(with, lying)
	var rise := _once(RISE_FOR, func(time: float) -> Pose: return _off_the_ground(_between(rising, time)))
	rise.set_meta(&"kneels", KNEELS)
	library.add_animation(StringName("get_up_%s" % with), rise)


## The blow of the melee weapon held as [param blade], with what [code]CharacterModel[/code]
## needs to know of it: when it lands and is heard, which way it sweeps, and the guard and the
## stance it is held in the rest of the time.
func _strike_clip(blade: StringName) -> Animation:
	var way: Dictionary = SWINGS[BLADES[blade].swing]
	var pace: float = BLADES[blade].pace
	var keys: Array = way.body
	var strike := _once(float(keys[-1][0]) * pace, _strike.bind(blade), [], SWING_FPS)
	strike.set_meta(&"impact", float(way.impact) * pace)
	strike.set_meta(&"swing", float(way.swing) * pace)
	strike.set_meta(&"sweep", way.sweep)
	strike.set_meta(&"guard", BLADES[blade].swing)
	strike.set_meta(&"stance", way.stance)
	return strike


## The tree every character plays its animations through. Its parameters are
## what [code]CharacterModel[/code] sets:
##
## - [code]stance[/code]: which base pose it holds (a [AnimationNodeTransition]
##   over every base loop, by name).
## - [code]run[/code] and [code]run_scale[/code]: which run it runs, and how
##   fast; [code]run_rifle[/code] and every other gun's, which way, a blend position across
##   the ground in its own space (forward is +y), since someone with a gun stepping out
##   keeps facing their target.
## - [code]move[/code]: from the base pose (0) to running (1).
## - [code]hop[/code]: the legs tucked up, for a step up or down a level.
## - [code]air[/code]: falling.
## - [code]act[/code]: a one-shot played whole over all that, picked by
##   [code]act_pick[/code]: a strike, a throw, a parry, drawing or stowing a melee weapon.
## - [code]upper[/code]: a one-shot over the arms and head alone (filtered to
##   [constant ARMS_AND_HEAD]), picked by [code]upper_pick[/code]: a reload, a change of weapon.
## - [code]shield[/code]: from that (0) to the left arm holding a shield (1), filtered to
##   [constant LEFT_ARM], as [code]shield_pick[/code] has it: at its side, raised or planted.
## - [code]left[/code]: a one-shot over the left arm alone (filtered to
##   [constant LEFT_ARM]), picked by [code]left_pick[/code]: using a medkit, working a pump,
##   raising a shield, taking it off the back and putting it there.
## - [code]react[/code]: a one-shot added to everything else, picked by
##   [code]react_pick[/code]: firing, a flinch, landing, reeling, being knocked back.
func make_tree() -> AnimationNodeBlendTree:
	var tree := AnimationNodeBlendTree.new()

	var stance := AnimationNodeTransition.new()
	stance.xfade_time = 0.22
	var row := 0
	for pose in base_poses():
		stance.add_input(pose)
		stance.set_input_reset(row, false)
		tree.add_node(pose, _animation(pose), Vector2(0.0, row * 70.0))
		row += 1
	tree.add_node(&"stance", stance, Vector2(300.0, 0.0))
	for index in row:
		tree.connect_node(&"stance", index, base_poses()[index])

	var run := AnimationNodeTransition.new()
	run.xfade_time = 0.15
	tree.add_node(&"run", run, Vector2(300.0, row * 70.0 + 80.0))
	for index in STANCES.size():
		var stance_name := STANCES[index]
		var name := StringName("run_%s" % stance_name)
		var node: AnimationRootNode = _animation(name)
		if GUNS.has(stance_name):
			var directions := AnimationNodeBlendSpace2D.new()
			directions.sync = true
			directions.min_space = Vector2(-1.0, -1.0)
			directions.max_space = Vector2(1.0, 1.0)
			directions.add_blend_point(node, Vector2(0.0, 1.0), -1, &"forward")
			directions.add_blend_point(_animation(StringName("back_%s" % stance_name)), Vector2(0.0, -1.0), -1, &"back")
			directions.add_blend_point(
				_animation(StringName("strafe_left_%s" % stance_name)), Vector2(1.0, 0.0), -1, &"left")
			directions.add_blend_point(
				_animation(StringName("strafe_right_%s" % stance_name)), Vector2(-1.0, 0.0), -1, &"right")
			node = directions
		tree.add_node(name, node, Vector2(0.0, (row + index) * 70.0 + 40.0))
		run.add_input(name)
		tree.connect_node(&"run", index, name)
	tree.add_node(&"run_scale", AnimationNodeTimeScale.new(), Vector2(500.0, row * 70.0 + 80.0))
	tree.connect_node(&"run_scale", 0, &"run")

	var move := AnimationNodeBlend2.new()
	tree.add_node(&"move", move, Vector2(700.0, 200.0))
	tree.connect_node(&"move", 0, &"stance")
	tree.connect_node(&"move", 1, &"run_scale")

	var hop := AnimationNodeBlend2.new()
	hop.filter_enabled = true
	# The model's own bones swung on with a leg go with the legs as they tuck
	# up, and what hangs from them.
	for bone in _with_own(LEGS):
		hop.set_filter_path(NodePath("Skeleton3D:" + bone), true)
	tree.add_node(&"hop_pose", _animation(&"hop"), Vector2(700.0, 400.0))
	tree.add_node(&"hop", hop, Vector2(900.0, 200.0))
	tree.connect_node(&"hop", 0, &"move")
	tree.connect_node(&"hop", 1, &"hop_pose")

	tree.add_node(&"fall_pose", _animation(&"fall"), Vector2(900.0, 400.0))
	tree.add_node(&"air", AnimationNodeBlend2.new(), Vector2(1100.0, 200.0))
	tree.connect_node(&"air", 0, &"hop")
	tree.connect_node(&"air", 1, &"fall_pose")

	_picker(tree, &"act_pick", acts(), Vector2(1100.0, 450.0))
	var act := AnimationNodeOneShot.new()
	act.fadein_time = 0.1
	act.fadeout_time = 0.22
	tree.add_node(&"act", act, Vector2(1500.0, 200.0))
	tree.connect_node(&"act", 0, &"air")
	tree.connect_node(&"act", 1, &"act_pick")

	# Filtered, so the bones it leaves alone come straight from what is under
	# it: the tree blends deterministically, and a clip missing a bone's track
	# would otherwise pull that bone toward its rest.
	_picker(tree, &"upper_pick", UPPER_ACTS, Vector2(1500.0, 650.0))
	var upper := AnimationNodeOneShot.new()
	upper.fadein_time = 0.15
	upper.fadeout_time = 0.25
	upper.filter_enabled = true
	for bone in _with_own(ARMS_AND_HEAD):
		upper.set_filter_path(NodePath("Skeleton3D:" + bone), true)
	tree.add_node(&"upper", upper, Vector2(1700.0, 200.0))
	tree.connect_node(&"upper", 0, &"act")
	tree.connect_node(&"upper", 1, &"upper_pick")

	# The arm a shield is on, over whatever that arm would be doing.
	var held := AnimationNodeTransition.new()
	held.xfade_time = 0.14
	var holds := shield_poses()
	for index in holds.size():
		held.add_input(holds[index])
		held.set_input_reset(index, false)
		tree.add_node(StringName("%s_clip" % holds[index]), _animation(holds[index]), Vector2(1300.0, 1250.0 + index * 70.0))
	tree.add_node(&"shield_pick", held, Vector2(1500.0, 1250.0))
	for index in holds.size():
		tree.connect_node(&"shield_pick", index, StringName("%s_clip" % holds[index]))
	var shield := AnimationNodeBlend2.new()
	shield.filter_enabled = true
	for bone in LEFT_ARM:
		shield.set_filter_path(NodePath("Skeleton3D:" + bone), true)
	tree.add_node(&"shield", shield, Vector2(1800.0, 200.0))
	tree.connect_node(&"shield", 0, &"upper")
	tree.connect_node(&"shield", 1, &"shield_pick")

	# Filtered as the upper one is, to the left arm alone.
	_picker(tree, &"left_pick", LEFT_ACTS, Vector2(1700.0, 850.0))
	var left := AnimationNodeOneShot.new()
	left.fadein_time = 0.15
	left.fadeout_time = 0.25
	left.filter_enabled = true
	for bone in _with_own(LEFT_ARM):
		left.set_filter_path(NodePath("Skeleton3D:" + bone), true)
	tree.add_node(&"left", left, Vector2(1950.0, 200.0))
	tree.connect_node(&"left", 0, &"shield")
	tree.connect_node(&"left", 1, &"left_pick")

	_picker(tree, &"react_pick", REACTS, Vector2(1500.0, 450.0))
	var react := AnimationNodeOneShot.new()
	react.mix_mode = AnimationNodeOneShot.MIX_MODE_ADD
	react.fadein_time = 0.03
	react.fadeout_time = 0.12
	tree.add_node(&"react", react, Vector2(2100.0, 200.0))
	tree.connect_node(&"react", 0, &"left")
	tree.connect_node(&"react", 1, &"react_pick")

	tree.connect_node(&"output", 0, &"react")
	tree.set_node_position(&"output", Vector2(2300.0, 200.0))
	return tree


## Every base pose, as named in the tree's [code]stance[/code].
static func base_poses() -> Array[StringName]:
	var poses: Array[StringName] = []
	for stance in STANCES:
		for pose in STANCE_POSES:
			poses.append(StringName("%s_%s" % [pose, stance]))
	for gun: StringName in GUNS:
		for pose in GUN_POSES:
			poses.append(StringName("%s_%s" % [pose, gun]))
	for way: StringName in SWINGS:
		poses.append(StringName("ready_%s" % way))
	for with in DOWN_WITH:
		poses.append(StringName("down_%s" % with))
	return poses


## Every clip of the tree's [code]act[/code].
static func acts() -> Array[StringName]:
	var clips := THROWS.duplicate()
	for way: StringName in SWINGS:
		clips.append(StringName("draw_%s" % way))
		clips.append(StringName("stow_%s" % way))
		clips.append(StringName("parry_%s" % way))
	for blade: StringName in BLADES:
		clips.append(StringName("strike_%s" % blade))
	for with in DOWN_WITH:
		for fall in FALLS:
			clips.append(StringName("%s_%s" % [fall, with]))
		clips.append(StringName("get_up_%s" % with))
	return clips


## Every way a shield is held, as named in the tree's [code]shield_pick[/code].
static func shield_poses() -> Array[StringName]:
	var poses: Array[StringName] = []
	for shield: StringName in SHIELDS:
		for pose in SHIELD_POSES:
			poses.append(StringName("%s_%s" % [pose, shield]))
	return poses


## Seconds a run cycle takes at [constant RUN_SPEED]: two strides.
func _cycle() -> float:
	return 2.0 * STRIDE_TILES / RUN_SPEED


func _animation(name: StringName) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = name
	return node


## A transition named [param name] over clips of [param names], cut straight
## to whichever is asked for, to feed a one-shot: the one-shot does the fading.
func _picker(tree: AnimationNodeBlendTree, name: StringName, names: Array[StringName], at: Vector2) -> void:
	var picker := AnimationNodeTransition.new()
	picker.xfade_time = 0.0
	for index in names.size():
		picker.add_input(names[index])
		picker.set_input_reset(index, true)
		tree.add_node(StringName("%s_clip" % names[index]), _animation(names[index]), at + Vector2(0.0, index * 70.0))
	tree.add_node(name, picker, at + Vector2(200.0, 0.0))
	for index in names.size():
		tree.connect_node(name, index, StringName("%s_clip" % names[index]))


# --- Sampling ----------------------------------------------------------------

## A looping animation [param length] seconds long, sampled from
## [param pose_at], a function of the time.
func _loop(length: float, pose_at: Callable) -> Animation:
	var animation := _sample(length, pose_at, [])
	animation.loop_mode = Animation.LOOP_LINEAR
	return animation


## A looping animation of [param only] alone.
func _loop_of(length: float, pose_at: Callable, only: Array[StringName]) -> Animation:
	var animation := _sample(length, pose_at, only)
	animation.loop_mode = Animation.LOOP_LINEAR
	return animation


## A looping lean out of cover, [param length] seconds long, sampled from
## [param pose_at]. How far out of the middle of its tile the lean puts the
## middle of the head, in Godot units, goes on it as [code]reach[/code]: where
## whoever has the character in their sights is seen to aim.
func _lean(length: float, pose_at: Callable) -> Animation:
	var animation := _loop(length, pose_at)
	var head: Transform3D = (pose_at.call(0.0) as Pose).at(&"Head")
	animation.set_meta(&"reach", absf((head * _head).x) * scale)
	return animation


## An animation played once. [param only], if given, are the only bones keyed:
## an animation added to others keys just what it changes.
func _once(length: float, pose_at: Callable, only: Array[StringName] = [], fps := FPS) -> Animation:
	return _sample(length, pose_at, only, fps)


func _sample(length: float, pose_at: Callable, only: Array[StringName], fps := FPS) -> Animation:
	var animation := Animation.new()
	animation.length = length
	var bones: Array[StringName] = []
	if not only.is_empty():
		only = _with_own(only)
	for entry: Array in rig.bones:
		if only.is_empty() or entry[0] in only:
			bones.append(entry[0])
	var tracks := {}
	for bone in bones:
		var track := animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(track, NodePath("Skeleton3D:" + bone))
		tracks[bone] = track
	var moved := {}
	for bone: StringName in [&"Root", &"Hips"]:
		if bone in bones:
			var track := animation.add_track(Animation.TYPE_POSITION_3D)
			animation.track_set_path(track, NodePath("Skeleton3D:" + bone))
			moved[bone] = track
	var frames := maxi(ceili(length * fps), 1)
	var last := {}
	for frame in frames + 1:
		var time := length * frame / frames
		var pose: Pose = pose_at.call(time)
		if not pose.dressed:
			_dress(pose)
		for bone in bones:
			var turn: Quaternion = pose.rotations[bone]
			# Keep each key on the same side as the one before, so a key
			# never swings the long way round to the next.
			if last.has(bone) and (last[bone] as Quaternion).dot(turn) < 0.0:
				turn = -turn
			last[bone] = turn
			animation.rotation_track_insert_key(tracks[bone], time, turn)
		for bone: StringName in moved:
			var offset: Vector3 = pose.root if bone == &"Root" else pose.hips
			animation.position_track_insert_key(moved[bone], time, (_rest[bone] + offset) * scale)
	# Drop the keys a straight blend between their neighbours would give anyway.
	animation.optimize(0.005, 0.005)
	return animation


## Where [param keys] are at [param time]: each key is [code][time, value][/code],
## in order, and the value eases from one key to the next. Values are floats
## or vectors.
static func _keyed(keys: Array, time: float) -> Variant:
	if time <= keys[0][0]:
		return keys[0][1]
	for index in range(1, keys.size()):
		if time <= keys[index][0]:
			var from: Array = keys[index - 1]
			var to: Array = keys[index]
			var along := smoothstep(0.0, 1.0, (time - from[0]) / maxf(to[0] - from[0], 0.0001))
			return lerp(from[1], to[1], along)
	return keys[-1][1]


## Where part [param part] of [param keys] is at [param time], the keys as [method _keyed] has them but
## with several values each, and run through without stopping. [method _keyed] comes to rest at every key, which
## is right for a hand that goes somewhere and does something there, and would stop a blow in the air as it landed.
## Here only a key where a value turns back, or stays, is a rest; one it passes on its way it goes through at
## the pace of the quicker side of it. It never goes past a key it turns at. Values are floats or vectors.
static func _flow(keys: Array, part: int, time: float) -> Variant:
	var first: Variant = keys[0][part]
	var numbers := _flowing(keys.map(func(key: Array) -> float: return key[0]),
		keys.map(func(key: Array) -> PackedFloat32Array: return _numbers(key[part])), time)
	if first is Vector3:
		return Vector3(numbers[0], numbers[1], numbers[2])
	if first is Vector2:
		return Vector2(numbers[0], numbers[1])
	return numbers[0]


## The same for the way a weapon is turned: part [param part] of each key is the way it points and the one
## after it the way its striking side faces.
static func _flow_turn(keys: Array, part: int, time: float) -> Basis:
	var turns := []
	var last := Quaternion.IDENTITY
	for key: Array in keys:
		var turn := Basis.looking_at(key[part], key[part + 1], true).get_rotation_quaternion()
		# The short way round from one to the next.
		if not turns.is_empty() and last.dot(turn) < 0.0:
			turn = -turn
		turns.append(PackedFloat32Array([turn.x, turn.y, turn.z, turn.w]))
		last = turn
	var at := _flowing(keys.map(func(key: Array) -> float: return key[0]), turns, time)
	return Basis(Quaternion(at[0], at[1], at[2], at[3]).normalized())


static func _numbers(value: Variant) -> PackedFloat32Array:
	if value is Vector3:
		return PackedFloat32Array([value.x, value.y, value.z])
	if value is Vector2:
		return PackedFloat32Array([value.x, value.y])
	return PackedFloat32Array([value])


## Every number of [param values], a row of them at each of [param times], at [param time]: a cubic between
## one and the next, as fast at each as [method _pace_at] has it.
static func _flowing(times: Array, values: Array, time: float) -> PackedFloat32Array:
	if time <= times[0]:
		return values[0]
	if time >= times[-1]:
		return values[-1]
	var next := 1
	while time > times[next]:
		next += 1
	var span: float = times[next] - times[next - 1]
	var along: float = (time - times[next - 1]) / span
	var at := PackedFloat32Array()
	for index in (values[0] as PackedFloat32Array).size():
		at.append(_curve(
			values[next - 1][index], values[next][index],
			_pace_at(times, values, next - 1, index) * span, _pace_at(times, values, next, index) * span, along))
	return at


## From [param from] to [param to], [param along] of the way, leaving the one and reaching the other at the
## paces given, for the whole of the way.
static func _curve(from: float, to: float, leaving: float, reaching: float, along: float) -> float:
	var squared := along * along
	var cubed := squared * along
	return ((2.0 * cubed - 3.0 * squared + 1.0) * from + (cubed - 2.0 * squared + along) * leaving
		+ (3.0 * squared - 2.0 * cubed) * to + (cubed - squared) * reaching)


## How fast number [param index] goes through key [param key]: not at all at an end, or where it turns back
## or has been still; else as fast as the quicker side of it, but never over three times the slower,
## past which the curve would overshoot (Fritsch and Carlson's bound).
static func _pace_at(times: Array, values: Array, key: int, index: int) -> float:
	if key == 0 or key == times.size() - 1:
		return 0.0
	var before: float = (values[key][index] - values[key - 1][index]) / (times[key] - times[key - 1])
	var after: float = (values[key + 1][index] - values[key][index]) / (times[key + 1] - times[key])
	if before * after <= 0.0:
		return 0.0
	return signf(before) * minf(maxf(absf(before), absf(after)), 3.0 * minf(absf(before), absf(after)))


# --- Poses -------------------------------------------------------------------

## A pose being built: every bone's rotation from its parent, and how far the
## root and the hips are moved from where they rest.
class Pose:
	var rotations := {}
	var root := Vector3.ZERO
	var hips := Vector3.ZERO
	## Whether the layout's own bones are in place already ([method _dress]).
	var dressed := false
	var _parent: Dictionary
	var _rest: Dictionary
	var _globals := {}

	func _init(parents: Dictionary, rests: Dictionary) -> void:
		_parent = parents
		_rest = rests
		for bone: StringName in parents:
			rotations[bone] = Quaternion.IDENTITY

	## Sets [param bone]'s rotation from its parent, in degrees about x, y, z
	## (yaw first, then pitch, then roll, as [method Basis.from_euler] has it).
	func turn(bone: StringName, degrees: Vector3) -> Pose:
		rotations[bone] = Quaternion.from_euler(degrees * (PI / 180.0))
		_globals.clear()
		return self

	## Sets [param bone]'s rotation from its parent to [param rotation].
	func hold(bone: StringName, rotation: Quaternion) -> void:
		rotations[bone] = rotation
		_globals.clear()

	func move(root_offset: Vector3, hips_offset: Vector3) -> Pose:
		root = root_offset
		hips = hips_offset
		_globals.clear()
		return self

	## Where [param bone] is, and how it is turned, in the model's space.
	func at(bone: StringName) -> Transform3D:
		if _globals.has(bone):
			return _globals[bone]
		var offset: Vector3 = _rest[bone]
		if bone == &"Root":
			offset += root
		elif bone == &"Hips":
			offset += hips
		var local := Transform3D(Basis(rotations[bone]), offset)
		var parent: StringName = _parent[bone]
		var global := local if parent == &"" else at(parent) * local
		_globals[bone] = global
		return global

	## Turns [param bone] so it ends up turned [param basis] in the model's space.
	func face(bone: StringName, basis: Basis) -> void:
		var parent := at(_parent[bone]).basis
		rotations[bone] = (parent.inverse() * basis).orthonormalized().get_rotation_quaternion()
		_globals.clear()

	## Bends the limb from [param upper] through [param lower] to [param end] so
	## that [param effector], a point in [param end]'s own space, lands on
	## [param target], with the middle joint pointing toward [param pole]. If
	## [param end_basis] is given, the end bone is turned that way in the
	## model's space; otherwise it carries straight on from [param lower]. A
	## target out of reach leaves the limb straight toward it.
	func reach(upper: StringName, lower: StringName, end: StringName, target: Vector3, pole: Vector3,
			hinge_at_rest: Vector3, effector := Vector3.ZERO, end_basis: Variant = null) -> void:
		var base := at(_parent[upper])
		var start: Vector3 = base * (_rest[upper] as Vector3)
		var upper_dir: Vector3 = (_rest[lower] as Vector3).normalized()
		var length_1: float = (_rest[lower] as Vector3).length()
		var lower_span: Vector3 = _rest[end]
		var goal := target
		if end_basis != null:
			goal = target - (end_basis as Basis) * effector
		else:
			lower_span += effector
		var length_2 := lower_span.length()
		var lower_dir := lower_span.normalized()

		var to_goal := goal - start
		var distance := clampf(to_goal.length(), absf(length_1 - length_2) + 0.001, length_1 + length_2 - 0.001)
		var toward := to_goal.normalized() if not to_goal.is_zero_approx() else Vector3.DOWN
		var along := (length_1 * length_1 - length_2 * length_2 + distance * distance) / (2.0 * distance)
		var out := sqrt(maxf(length_1 * length_1 - along * along, 0.0))
		var side := pole - toward * toward.dot(pole)
		if side.is_zero_approx():
			side = toward.cross(Vector3.RIGHT if absf(toward.x) < 0.9 else Vector3.UP)
		side = side.normalized()
		var middle := start + toward * along + side * out
		var finish := start + toward * distance
		var hinge := (middle - start).cross(finish - middle)
		if hinge.length_squared() < 1e-6:
			hinge = side.cross(toward)
		hinge = hinge.normalized()

		var upper_basis := _frame(middle - start, hinge) * _frame(upper_dir, hinge_at_rest).inverse()
		var lower_basis := _frame(finish - middle, hinge) * _frame(lower_dir, hinge_at_rest).inverse()
		rotations[upper] = (base.basis.inverse() * upper_basis).orthonormalized().get_rotation_quaternion()
		rotations[lower] = (upper_basis.inverse() * lower_basis).orthonormalized().get_rotation_quaternion()
		if end_basis != null:
			rotations[end] = (lower_basis.inverse() * (end_basis as Basis)).orthonormalized().get_rotation_quaternion()
		else:
			rotations[end] = Quaternion.IDENTITY
		_globals.clear()

	## An orthonormal basis whose x is [param along] and whose y is as near
	## [param hinge] as it can be.
	static func _frame(along: Vector3, hinge: Vector3) -> Basis:
		var x := along.normalized()
		var y := (hinge - x * x.dot(hinge)).normalized()
		return Basis(x, y, x.cross(y))


func _pose() -> Pose:
	return Pose.new(_parent, _rest)


## Turns the layout's own bones in [param pose], once everything else in it is
## placed. Each is held at its turn from its parent. One that hangs (a beard) is turned
## to either side as its parent is, but straight down as the bone it hangs down as stands.
## One swung on with a leg is swung forward (or back) about its joint by a share of how far forward (or
## back) the thigh has swung from hanging under the bone's parent, as a flap of
## cloth in front of the knee is pushed out of its way: the share runs from the
## follow's least, the thigh hanging, to its most, the thigh level, by the
## square of the swing. One swung on with either leg goes with whichever has
## swung further. Its turn is in its own frame and the swing after it, so a
## flap turned outward stays turned outward as it swings. One turned by a share
## of another bone's turn from its parent (an arm's, for the plate over the
## shoulder) is turned that share of the way, as a slerp, and by less of it, down
## to a third number, the further up the other points. Last, one that hangs
## plumb is turned as the bone it hangs as is, whatever its parent is doing. A
## model with none of its own bones is left as it is.
func _dress(pose: Pose) -> void:
	for bone: StringName in _turns:
		pose.hold(bone, _turns[bone])
	for bone: StringName in _hang:
		var parent := pose.at(_parent[bone]).basis.orthonormalized()
		var up := pose.at(_hang[bone]).basis.orthonormalized().y
		var level := Basis(Quaternion(parent.y, up)) * parent
		var hangs := (parent.inverse() * level).orthonormalized()
		# One behind its head hangs off that, or lies on it as it bows, but never goes into it.
		if rig.joints[bone].z < rig.joints[_parent[bone]].z and hangs.y.z < 0.0:
			hangs = Basis(Quaternion(hangs.y, Vector3(hangs.y.x, hangs.y.y, 0.0).normalized())) * hangs
		pose.hold(bone, hangs.get_rotation_quaternion())
	for bone: StringName in _follow:
		var follow: Array = _follow[bone]
		# Measured in the frame the parent will hang in, if it is plumbed
		# below, as a beard's or a cape's lower half would be, hung from an upper
		# one that hangs as the hips do.
		var parent := pose.at(_plumb.get(_parent[bone], _parent[bone])).basis
		var legs: Array = follow[0] if follow[0] is Array else [follow[0]]
		var way: float = follow[1]
		var swing := 0.0
		for leg: StringName in legs:
			# The thigh's way in the parent's frame: forward is +z, hanging -y.
			var along := (parent.inverse() * pose.at(leg).basis) * Vector3.DOWN
			swing = maxf(atan2(along.z, -along.y) * way, swing)
		var share := lerpf(follow[2], follow[3], minf(swing / (PI / 2.0), 1.0) ** 2)
		# A hanging bone swings forward about -x.
		pose.hold(bone, Quaternion(Vector3.RIGHT, -swing * share * way) * _turns.get(bone, Quaternion.IDENTITY))
	for bone: StringName in _share:
		var by: Array = _share[bone]
		var parent := pose.at(_parent[bone]).basis
		var turned := (parent.inverse() * pose.at(by[0]).basis).orthonormalized().get_rotation_quaternion()
		var share: float = by[1]
		if by.size() > 2:
			# Less of it the further up from level the other points, which at rest is out to its side.
			var out := turned * Vector3(signf(rig.joints[by[0]].x), 0, 0)
			share = lerpf(share, by[2], maxf(asin(clampf(out.y, -1.0, 1.0)), 0.0) / (PI / 2.0))
		pose.hold(bone, Quaternion.IDENTITY.slerp(turned, share) * _turns.get(bone, Quaternion.IDENTITY))
	for bone: StringName in _plumb:
		var parent := pose.at(_parent[bone]).basis
		var hang := pose.at(_plumb[bone]).basis
		pose.hold(bone, (parent.inverse() * hang).orthonormalized().get_rotation_quaternion())


## [param at], a point a hand is put at (or what it holds is gripped at), moved
## out of the bones the layout keeps hands clear of: out of each box it is in,
## the shortest way out through a side, the front or the back, never up or
## down. The clips were written for the mannequin, whose narrow body leaves
## room at its hips and in front of its chest; a broader body is in the way
## there. A point already clear is not moved, so moving one twice moves it
## once, and a rifle moved as a whole keeps the left hand on it.
func _clear(pose: Pose, at: Vector3) -> Vector3:
	for bone: StringName in _keep_clear:
		var box: AABB = _keep_clear[bone]
		var frame := pose.at(bone)
		var local := frame.affine_inverse() * at
		if not box.has_point(local):
			continue
		var out := Vector3(box.end.x - local.x, 0, 0)
		for way: Vector3 in [Vector3(box.position.x - local.x, 0, 0),
				Vector3(0, 0, box.end.z - local.z), Vector3(0, 0, box.position.z - local.z)]:
			if way.length() < out.length():
				out = way
		at = frame * (local + out)
	return at


## [param pose_at], a pose of a clip [param length] seconds long taken up behind [param low]
## cover, [param high] cover or either, drawn back from it by as far as the body would be in it
## at any moment, for a layout that [code]stands_back[/code]. The poses were written for the
## mannequin, whose thin body and short arms stop at the cover's face; a deep body does not, and
## its hands are pushed further forward still ([method _clear]). The whole figure goes back
## together, so nothing else about the pose changes. What it holds is not counted: a gun's
## barrel lies over its cover, the mannequin's too.
func _behind(length: float, pose_at: Callable, low: bool, high: bool) -> Callable:
	if not rig.layout.get("stands_back", false):
		return pose_at
	var back := 0.0
	for look in COVER_LOOKS:
		var pose: Pose = pose_at.call(length * look / (COVER_LOOKS - 1))
		_dress(pose)
		back = maxf(back, _into_cover(pose, low, high))
	return _drawn_back.bind(pose_at, back)


func _drawn_back(time: float, pose_at: Callable, back: float) -> Pose:
	var pose: Pose = pose_at.call(time)
	return pose.move(pose.root - Vector3(0, 0, back), pose.hips)


## How far [param pose]'s voxels reach into the cover ahead of them, in the rig's voxels; 0 or
## less short of it. Past the ends of the tile, where one leans out, there is no cover.
func _into_cover(pose: Pose, low: bool, high: bool) -> float:
	var grown := LEVEL_VOXEL / scale
	var into := -INF
	for bone: StringName in rig.cells:
		var places := pose.at(bone) * _middles_of(bone)
		for at in places:
			if absf(at.x) > 8.0 * grown:
				continue
			if low and at.y < LOW_TOP * grown:
				into = maxf(into, at.z + 0.5 - LOW_FACE * grown)
			if high:
				into = maxf(into, at.z + 0.5 - HIGH_FACE * grown)
	return into


## [param bones], and the model's own bones that move with them: one swung or
## turned by one of them, or hanging from one, or from one of its own bones
## that does. A clip that keys only some bones keys these too, and a blend
## filtered to some bones takes these with them, so a flap goes with the leg
## that swings it, and a plate with the arm that turns it.
func _with_own(bones: Array[StringName]) -> Array[StringName]:
	var all := bones.duplicate()
	for bone in _own:
		var by: Array = [_parent[bone]]
		if _follow.has(bone):
			var legs: Variant = _follow[bone][0]
			by.append_array(legs if legs is Array else [legs])
		if _share.has(bone):
			by.append(_share[bone][0])
		for other: StringName in by:
			if other in all:
				all.append(bone)
				break
	return all


## The way each limb's middle joint bends at rest: an elbow brings the forearm
## forward, a knee the shin back. See [method Pose.reach].
const ELBOW_LEFT := Vector3.DOWN
const ELBOW_RIGHT := Vector3.UP
const KNEE := Vector3.RIGHT


## Stands [param side]'s foot with its ankle at [param ankle], turned
## [param yaw] degrees out and pitched [param pitch] degrees toes down, the
## knee over the toes, or toward [param knee] if given (down, to kneel).
func _foot(pose: Pose, side: StringName, ankle: Vector3, yaw := 0.0, pitch := 0.0, knee := Vector3.ZERO) -> void:
	var turn := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0))
	if knee.is_zero_approx():
		knee = Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3.BACK + Vector3.UP * 0.2
	pose.reach(StringName(side + "UpperLeg"), StringName(side + "LowerLeg"), StringName(side + "Foot"),
		ankle, knee, KNEE, Vector3.ZERO, turn)


## The ankle over a point on the floor, for a flat foot.
func _ankle(on_floor: Vector3) -> Vector3:
	return on_floor + Vector3.UP * rig.joints[&"LeftFoot"].y


## Puts [param side]'s palm on [param palm] with the elbow toward [param pole],
## the hand turned [param basis] in the model's space if given, else carrying
## straight on from the forearm.
func _hand(pose: Pose, side: StringName, palm: Vector3, pole: Vector3, basis: Variant = null) -> void:
	palm = _clear(pose, palm)
	pose.reach(StringName(side + "UpperArm"), StringName(side + "LowerArm"), StringName(side + "Hand"),
		palm, pole, ELBOW_LEFT if side == &"Left" else ELBOW_RIGHT, _palm[side], basis)


## Puts a prop held by [param side]'s hand at [param item] (its grip, turned as
## it stands) in the model's space, through [param grip].
func _hold(pose: Pose, side: StringName, item: Transform3D, grip: Transform3D, pole: Vector3) -> void:
	item.origin = _clear(pose, item.origin)
	var hand := item * grip.affine_inverse()
	pose.reach(StringName(side + "UpperArm"), StringName(side + "LowerArm"), StringName(side + "Hand"),
		hand.origin, pole, ELBOW_LEFT if side == &"Left" else ELBOW_RIGHT, Vector3.ZERO, hand.basis)


## A prop's stance: its grip at [param grip], pointing [param forward] with its
## top toward [param up].
static func _item(grip: Vector3, forward: Vector3, up := Vector3.UP) -> Transform3D:
	return Transform3D(Basis.looking_at(forward, up, true), grip)


## [param gun] in both hands at [param in_chest], a stance relative to the
## chest, so it rides the body.
func _gun(pose: Pose, gun: StringName, in_chest: Transform3D, right_pole := Vector3(-1, -1, -0.3)) -> void:
	var held := pose.at(&"Chest") * in_chest
	# Out of the body's way as a whole, both hands with it.
	held.origin = _clear(pose, held.origin)
	_hold(pose, &"Right", held, rifle_grip, right_pole)
	_hand(pose, &"Left", held * (foregrips[gun] as Vector3), _of(gun, "left_pole"))


## Where [param gun] is held in the pose [param what] of [constant GUNS].
func _held(gun: StringName, what: String) -> Transform3D:
	var held: Array = _of(gun, what)
	return _item(held[0], held[1], held[2] if held.size() > 2 else Vector3.UP)


## Carried at the ready: across the body, muzzle down and to the left.
func _low_ready(gun: StringName) -> Transform3D:
	return _held(gun, "ready")


## At the shoulder, aimed straight ahead, the stock tucked under the chin; or however else
## [param gun] is aimed. [param kneeling] over low cover.
func _shouldered(gun: StringName, kneeling := false) -> Transform3D:
	return _item(_of(gun, "kneel_aim" if kneeling else "aim"), Vector3(0, 0, 1))


## A weapon held in both hands at [param in_chest], a stance relative to the chest: the right
## hand on its grip, the left [constant HANDS_APART] below that. With [param one_handed] the left
## is free for something else.
func _great(pose: Pose, in_chest: Transform3D, one_handed := false) -> void:
	var held := pose.at(&"Chest") * in_chest
	# Out of the body's way as a whole, both hands with it.
	held.origin = _clear(pose, held.origin)
	_hold(pose, &"Right", held, sword_grip, Vector3(-1, -0.6, -0.4))
	if not one_handed:
		_hand(pose, &"Left", held * Vector3(0, 0, -HANDS_APART), Vector3(1, -1, -0.2))


## A weapon for both hands as it is carried: sloped over the right shoulder, up past the side
## of the head; in the right hand alone, further out.
func _sloped(sway: float, one_handed := false) -> Transform3D:
	if one_handed:
		return _item(Vector3(-6.2, -0.6 + sway * 0.2, 3.4), Vector3(-0.2, 0.8, -0.5), Vector3(0, 0.5, 0.8))
	return _item(Vector3(-3.2, 1.2 + sway * 0.2, 4.2), Vector3(-0.6, 0.72, -0.35), Vector3(0.1, 0.4, 0.9))


## The torso and head: [param lean] degrees forward, [param turn] degrees to
## the left, [param tilt] to the right, shared out between the spine and chest,
## with the head turned back by [param steady] of it so it looks where it was.
func _torso(pose: Pose, lean: float, turn := 0.0, tilt := 0.0, steady := 0.6) -> void:
	pose.turn(&"Spine", Vector3(lean * 0.45, turn * 0.4, tilt * 0.5))
	pose.turn(&"Chest", Vector3(lean * 0.55, turn * 0.6, tilt * 0.5))
	pose.turn(&"Neck", Vector3(-lean * steady * 0.4, -turn * steady * 0.5, -tilt * steady * 0.5))
	pose.turn(&"Head", Vector3(-lean * steady * 0.6, -turn * steady * 0.5, -tilt * steady * 0.5))


## What the right hand (and the left, when free) does with [param stance]'s
## weapon while standing about: the rifle carried at the ready, the sword low
## at the side, or empty hands hanging.
func _carry(pose: Pose, stance: StringName, sway: float, left_free := false) -> void:
	match stance:
		_ when GUNS.has(stance):
			if left_free:
				# One hand, hanging at the side, muzzle down.
				var hip := pose.at(&"Hips")
				var rifle := hip * _item(Vector3(-4.6, 2.5 + sway * 0.2, 2.0), Vector3(-0.1, -0.5, 0.86))
				_hold(pose, &"Right", rifle, rifle_grip, Vector3(-0.6, 0, -1))
			else:
				_gun(pose, stance, _low_ready(stance).rotated_local(Vector3.RIGHT, deg_to_rad(sway * 2.0)))
		&"melee":
			var hip := pose.at(&"Hips")
			var sword := hip * _item(Vector3(-4.8, 2.0 + sway * 0.2, 2.0), Vector3(0.15, -0.45, 0.88), Vector3(0, -0.6, -0.2))
			_hold(pose, &"Right", sword, sword_grip, Vector3(-0.5, 0, -1))
			if not left_free:
				_hand(pose, &"Left", hip * Vector3(4.6, 1.5 + sway * 0.2, 0.8), Vector3(0.3, 0, -1))
		&"great":
			_great(pose, _sloped(sway, left_free), left_free)
		_:
			var hip := pose.at(&"Hips")
			_hand(pose, &"Right", hip * Vector3(-4.6, 1.8 + sway * 0.2, 1.0), Vector3(-0.3, 0, -1))
			if not left_free:
				_hand(pose, &"Left", hip * Vector3(4.6, 1.8 + sway * 0.2, 1.0), Vector3(0.3, 0, -1))


## Standing about, breathing.
func _stand(time: float, stance: StringName) -> Pose:
	var pose := _pose()
	var breath := sin(TAU * time / 2.4)
	var drift := sin(TAU * time / 4.8)
	pose.move(Vector3.ZERO, Vector3(0.2 * drift, -0.5 + 0.15 * breath, 0.0))
	pose.turn(&"Hips", Vector3(0, -8.0 + drift * 2.0, 0))
	_torso(pose, 4.0 + breath * 1.2, 8.0 - drift * 2.0, 0.0, 0.5)
	pose.turn(&"Head", Vector3(-2.0, drift * 6.0, 0))
	_foot(pose, &"Left", _ankle(Vector3(2.0, 0, 1.2)), 8.0)
	_foot(pose, &"Right", _ankle(Vector3(-2.0, 0, -0.8)), -14.0)
	_carry(pose, stance, breath)
	return pose


## Down on one knee behind low cover: the right knee on the floor, the left foot
## planted ahead. On overwatch, [param aiming], the rifle is shouldered over it.
##
## With [param side] it is leaning out round the end of that cover instead, to
## its left (1) or its right (-1), as a character does for as long as someone
## has a shot lined up at it that sees it there: shuffled [constant LEAN_STEP]
## along the cover on its knee, its weight over that side and its head and
## shoulders tipped out past the edge, looking round it.
func _crouch(time: float, stance: StringName, aiming: bool, side := 0.0) -> Pose:
	var pose := _pose()
	var breath := sin(TAU * time / 2.8)
	var hips_y: float = 5.0 - rig.joints[&"Hips"].y
	# How far along the cover the knee and the planted foot have shuffled. The
	# hips sit a little toward the kneeling knee, or over the side leaned to.
	var out := side * LEAN_STEP
	pose.move(Vector3.ZERO, Vector3(out + side * 1.2 - 0.4 * (1.0 - absf(side)), hips_y + 0.12 * breath, -1.2))
	pose.turn(&"Hips", Vector3(0, -6.0 + side * 6.0, side * -5.0))
	# The kneeling shin lies along the floor, the foot behind it toes down.
	_foot(pose, &"Right", _ankle(Vector3(out - 2.2, 0.4, -6.2)), -4.0, 55.0, Vector3(0, -1, 0.7))
	_foot(pose, &"Left", _ankle(Vector3(out + 2.0, 0, 2.6)), 6.0)
	if aiming:
		var scan := sin(TAU * time / 4.0)
		_torso(pose, 8.0, scan * 10.0, 0.0, 0.2)
		_gun(pose, stance, _shouldered(stance, true).rotated_local(Vector3.RIGHT, deg_to_rad(5.0)))
		pose.turn(&"Head", Vector3(-6.0, scan * 6.0, 0))
	else:
		_torso(pose, 10.0 + breath, 6.0 + side * 8.0, side * -18.0, 0.5)
		if side != 0.0:
			# Round the edge, not at the cover in front.
			pose.turn(&"Head", Vector3(-4.0, side * 16.0, side * 4.0))
		match stance:
			_ when GUNS.has(stance):
				_gun(pose, stance, _held(stance, "crouch").rotated_local(Vector3.RIGHT, deg_to_rad(breath)))
			&"melee":
				var hip := pose.at(&"Hips")
				var sword := hip * _item(Vector3(-3.5, 3.0, 4.0), Vector3(0.1, 0.9, 0.35), Vector3(0, 0, 1))
				_hold(pose, &"Right", sword, sword_grip, Vector3(-1, -0.5, -0.5))
				_hand(pose, &"Left", _ankle(Vector3(out + 2.0, 4.6, 3.2)) + Vector3(0, 0.4 * breath, 0), Vector3(1, 0, -0.2))
			&"great":
				_great(pose, _item(Vector3(-3.4, 1.0 + 0.2 * breath, 4.2), Vector3(-0.5, 0.82, -0.25), Vector3(0, 0.3, 1)))
			_:
				_hand(pose, &"Right", _ankle(Vector3(out + 0.0, 4.4, 3.6)), Vector3(-1, 0, -0.5))
				_hand(pose, &"Left", _ankle(Vector3(out + 2.2, 4.6, 3.0)), Vector3(1, 0, -0.5))
	return pose


## Up close behind high cover, leaning into it, the weapon held upright ready to
## lean out with.
##
## With [param side] it has leaned out with it, round the end of the cover to
## its left (1) or its right (-1), as a character does for as long as someone
## has a shot lined up at it that sees it there: a step of
## [constant LEAN_STEP] along the wall to its edge, the weight over the outside
## foot, and the head and shoulders tipped out past the edge, looking round it.
func _wall(time: float, stance: StringName, side := 0.0) -> Pose:
	var pose := _pose()
	var breath := sin(TAU * time / 2.6)
	# How far along the wall the feet have gone, and how far down the lean
	# takes the hips.
	var out := side * LEAN_STEP
	var sink := absf(side) * 0.6
	pose.move(Vector3.ZERO, Vector3(out + side * 1.8, -1.0 - sink + 0.12 * breath, 0.6))
	pose.turn(&"Hips", Vector3(0, -4.0 + side * 8.0, side * -5.0))
	_torso(pose, 9.0 + breath, 4.0 + side * 8.0, side * -18.0, 0.6)
	pose.turn(&"Head", Vector3(-6.0, side * 16.0, side * 4.0))
	_foot(pose, &"Left", _ankle(Vector3(out + 2.2 + side * 0.6, 0, 0.6)), 6.0 + maxf(side, 0.0) * 12.0)
	_foot(pose, &"Right", _ankle(Vector3(out - 2.2 + side * 0.6, 0, -1.4)), -10.0 + minf(side, 0.0) * 12.0)
	match stance:
		_ when GUNS.has(stance):
			_gun(pose, stance, _held(stance, "wall"), Vector3(-1, -1, 0))
		&"melee":
			# Upright out by the right shoulder, beside the head: in front of the
			# face, which reaches out ahead of the chest, there is no room for a
			# blade between it and the wall. The left hand braces in front.
			var chest := pose.at(&"Chest")
			var sword := chest * _item(Vector3(-_head_box.end.x - 1.0, 0.0, 2.0), Vector3(0.0, 1.0, 0.05), Vector3(0, 0, 1))
			_hold(pose, &"Right", sword, sword_grip, Vector3(-1, -1, 0))
			_hand(pose, &"Left", chest * Vector3(1.4, 1.8 + 0.2 * breath, 3.6), Vector3(1, -1, 0))
		&"great":
			_great(pose, _item(Vector3(-3.8, 1.4 + 0.2 * breath, 3.8), Vector3(-0.45, 0.88, -0.1), Vector3(-0.8, -0.4, 0.2)))
		_:
			var chest := pose.at(&"Chest")
			_hand(pose, &"Right", chest * Vector3(-1.4, 1.8 + 0.2 * breath, 3.6), Vector3(-1, -1, 0))
			_hand(pose, &"Left", chest * Vector3(1.4, 1.8 + 0.2 * breath, 3.6), Vector3(1, -1, 0))
	return pose


## Hunkered down behind cover of either height: on one knee as behind low
## cover, but lower, bent over with the head bowed, and drawn back to the back
## of its tile. A head bowed forward swings its top out ahead of it nearly as
## far as it is tall, and this one is nearly as deep as it is wide, so bent
## over in the middle of the tile it would reach into the cover; drawn back, it stays
## behind the cover's face. The weapon is held upright at the right side, clear
## of the bowed head, the free hand on the raised knee; with nothing in hand, a
## hand on each knee: arms this short cannot reach round a head this wide to
## the back of it.
func _hunker(time: float, stance: StringName) -> Pose:
	var pose := _pose()
	var breath := sin(TAU * time / 3.2)
	var hips_y: float = 3.2 - rig.joints[&"Hips"].y
	pose.move(Vector3.ZERO, Vector3(-0.4, hips_y + 0.1 * breath, -5.4))
	pose.turn(&"Hips", Vector3(0, -6.0, 0))
	# The kneeling knee on the floor ahead of the hips, its shin back along the
	# floor under them, its foot at the back edge of the tile; the other foot
	# planted ahead.
	_foot(pose, &"Right", _ankle(Vector3(-2.2, 0.4, -6.4)), -4.0, 55.0, Vector3(0, -1, 0.7))
	_foot(pose, &"Left", _ankle(Vector3(2.0, 0, -1.2)), 6.0)
	_torso(pose, 24.0 + breath * 1.5, 4.0, 0.0, 0.0)
	pose.turn(&"Neck", Vector3(12.0, 0, 0))
	pose.turn(&"Head", Vector3(20.0, 0, 0))
	var chest := pose.at(&"Chest")
	# The raised knee, as the leg has been bent to it.
	var knee := pose.at(&"LeftLowerLeg").origin
	var out := _head_box.end.x + 1.0
	match stance:
		_ when GUNS.has(stance):
			var rifle := chest * _held(stance, "hunker").translated(Vector3(-out, 0.0, 0.0))
			_hold(pose, &"Right", rifle, rifle_grip, Vector3(-1, -0.5, -0.5))
			_hand(pose, &"Left", knee + Vector3(0.4, 1.8, 0.4), Vector3(1, 0, -0.5))
		&"melee", &"great":
			var upright := Vector3(0.0, 1.0, 0.1) if stance == &"melee" else Vector3(-0.12, 0.9, -0.42)
			var sword := chest * _item(Vector3(-out, -2.0, 1.0), upright, Vector3(0, 0, 1))
			_hold(pose, &"Right", sword, sword_grip, Vector3(-1, -0.5, -0.5))
			_hand(pose, &"Left", knee + Vector3(0.4, 1.8, 0.4), Vector3(1, 0, -0.5))
		_:
			_hand(pose, &"Left", knee + Vector3(0.4, 1.8, 0.4), Vector3(1, 0, -0.5))
			_hand(pose, &"Right", pose.at(&"RightLowerLeg").origin + Vector3(-0.4, 1.8, 0.4), Vector3(-1, 0, -0.5))
	return pose


## Shouldering [param gun] and looking down its sights. On overwatch
## ([param watch] 1) it is lowered a touch and swept slowly from side to side.
func _aim(time: float, gun: StringName, watch: float) -> Pose:
	var pose := _pose()
	var breath := sin(TAU * time / 3.0)
	var scan := sin(TAU * time / 4.0) * watch
	pose.move(Vector3.ZERO, Vector3(0.0, -1.2 + 0.1 * breath, -0.3))
	pose.turn(&"Hips", Vector3(0, -12.0 + scan * 4.0, 0))
	_torso(pose, 6.0 + watch * 6.0 + breath * 0.5, 12.0 + scan * 14.0, 0.0, 0.0)
	pose.turn(&"Neck", Vector3(-2.0, -4.0, 0))
	pose.turn(&"Head", Vector3(-4.0 - watch * 4.0, -6.0 + scan * 6.0, 0))
	_foot(pose, &"Left", _ankle(Vector3(2.2, 0, 2.6)), 4.0)
	_foot(pose, &"Right", _ankle(Vector3(-2.2, 0, -2.6)), -22.0)
	_gun(pose, gun, _shouldered(gun).rotated_local(Vector3.RIGHT, deg_to_rad(watch * 6.0)), Vector3(-1.2, -1, 0))
	return pose


## Where a foot is through a run cycle, [param phase] 0 to 1 from the moment it
## touches down, in the model's space: planted and swept back under the body
## as the ground goes by, then kicked up behind and swung forward again.
## Returns [code][ankle, pitch][/code].
func _stride(phase: float, x: float) -> Array:
	var stance := 0.27
	# The ground goes by at the run's speed, so a planted foot sweeps back the
	# share of a cycle's ground that its stance lasts.
	var reach := _cycle() * RUN_SPEED / scale * stance * 0.5
	if phase < stance:
		var along := phase / stance
		var lift := smoothstep(0.65, 1.0, along) * 1.2
		return [_ankle(Vector3(x, lift, lerpf(reach, -reach, along))), smoothstep(0.6, 1.0, along) * 35.0]
	var swing := (phase - stance) / (1.0 - stance)
	var forward := lerpf(-reach, reach * 1.1, smoothstep(0.1, 0.85, swing))
	var height := sin(PI * swing) * 4.2 + sin(PI * minf(swing * 2.0, 1.0)) * 1.2
	return [_ankle(Vector3(x, height, forward)), lerpf(35.0, -15.0, smoothstep(0.0, 0.8, swing))]


## Running, at [constant RUN_SPEED]: a stride a tile, leaning into it.
func _run(time: float, stance: StringName) -> Pose:
	var pose := _pose()
	var phase := fposmod(time / _cycle(), 1.0)
	var bob := -cos(TAU * 2.0 * (phase - 0.135))
	pose.move(Vector3.ZERO, Vector3(0, -1.4 + 0.55 * bob, 0.6))
	var swing := sin(TAU * phase)
	pose.turn(&"Hips", Vector3(4.0, swing * 9.0, 0))
	_torso(pose, 10.0 + bob * 1.5, -swing * 16.0, 0.0, 0.8)
	var right: Array = _stride(phase, -1.6)
	var left: Array = _stride(fposmod(phase + 0.5, 1.0), 1.6)
	_foot(pose, &"Right", right[0], -4.0, right[1])
	_foot(pose, &"Left", left[0], 4.0, left[1])
	var pump := -swing
	match stance:
		_ when GUNS.has(stance):
			_gun(pose, stance, _low_ready(stance).rotated_local(Vector3.RIGHT, deg_to_rad(bob * 2.0)))
		&"melee":
			var hip := pose.at(&"Hips")
			var sword := hip * _item(Vector3(-4.8, 3.0 + pump * 0.6, -1.0 + pump * 1.5), Vector3(0.1, -0.35, -0.93), Vector3(0, 1, 0))
			_hold(pose, &"Right", sword, sword_grip, Vector3(-0.5, -0.3, -1))
			var chest := pose.at(&"Chest")
			_hand(pose, &"Left", chest * Vector3(3.6, -2.0 - pump * 0.8, 3.0 * pump), Vector3(0.6, -0.2, -1))
		&"great":
			_great(pose, _sloped(bob).rotated_local(Vector3.RIGHT, deg_to_rad(bob * 2.0)))
		_:
			var chest := pose.at(&"Chest")
			_hand(pose, &"Right", chest * Vector3(-3.8, -2.0 + pump * 0.8, -3.0 * pump), Vector3(-0.6, -0.2, -1))
			_hand(pose, &"Left", chest * Vector3(3.8, -2.0 - pump * 0.8, 3.0 * pump), Vector3(0.6, -0.2, -1))
	return pose


## Stepping out or back with [param gun] up, still facing the target: shuffled
## steps that never cross, [param way] across the ground in the figure's own
## space (+y forward, +x to its left).
func _step(time: float, gun: StringName, way: Vector2) -> Pose:
	var pose := _pose()
	var phase := fposmod(time / _cycle(), 1.0)
	var hop := absf(sin(TAU * phase))
	pose.move(Vector3.ZERO, Vector3(0, -1.6 + 0.5 * hop, -0.3))
	pose.turn(&"Hips", Vector3(0, -12.0, 0))
	_torso(pose, 8.0, 12.0, way.x * -4.0, 0.0)
	for index in 2:
		var side: StringName = [&"Left", &"Right"][index]
		var x: float = [2.4, -2.4][index]
		var z: float = [2.0, -2.0][index]
		var foot_phase := fposmod(phase + index * 0.5, 1.0)
		var shift := sin(TAU * foot_phase) * 2.6
		var lift := maxf(sin(TAU * foot_phase), 0.0) * 2.2
		var ankle := _ankle(Vector3(x + shift * way.x, lift, z + shift * way.y))
		_foot(pose, side, ankle, [4.0, -18.0][index])
	_gun(pose, gun, _shouldered(gun), Vector3(-1.2, -1, 0))
	return pose


## The legs tucked up for a hop on to or off a ledge.
func _hop(time: float) -> Pose:
	var pose := _pose()
	var flutter := sin(TAU * time / 0.5)
	pose.move(Vector3.ZERO, Vector3(0, 0.5, 0))
	pose.turn(&"Hips", Vector3(-6.0, 0, 0))
	_torso(pose, 14.0, 0.0, 0.0, 0.6)
	_foot(pose, &"Left", Vector3(1.8, 5.0 + flutter * 0.3, 3.0), 0.0, -10.0)
	_foot(pose, &"Right", Vector3(-1.8, 4.0 - flutter * 0.3, -2.5), 0.0, 30.0)
	_carry(pose, &"unarmed", 0.0)
	return pose


## Dropping through a floor that gave way: arms flung up, legs kicking.
func _fall(time: float) -> Pose:
	var pose := _pose()
	var kick := sin(TAU * time / 0.6)
	pose.move(Vector3.ZERO, Vector3(0, 0, 0))
	pose.turn(&"Hips", Vector3(-10.0, 0, kick * 4.0))
	_torso(pose, -12.0, kick * 8.0, 0.0, 0.0)
	pose.turn(&"Head", Vector3(-10.0, 0, 0))
	_foot(pose, &"Left", Vector3(2.4, 2.6 + kick * 1.5, 2.0 + kick * 1.5), 10.0, -20.0)
	_foot(pose, &"Right", Vector3(-2.4, 2.6 - kick * 1.5, 2.0 - kick * 1.5), -10.0, -20.0)
	var chest := pose.at(&"Chest")
	# Flung up clear of the sides of the head, as the cheer's fists are.
	var out := _head_box.end.x + 3.0
	_hand(pose, &"Right", chest * Vector3(-out, 7.0 + kick, 1.0), Vector3(-1, -0.5, -0.5))
	_hand(pose, &"Left", chest * Vector3(out, 7.0 - kick, 1.0), Vector3(1, -0.5, -0.5))
	return pose


## Victory: the weapon thrust overhead, bouncing on the toes.
func _cheer(time: float, stance: StringName) -> Pose:
	var pose := _pose()
	var beat := sin(TAU * time)
	var bounce := maxf(beat, 0.0)
	pose.move(Vector3.ZERO, Vector3(0, -0.8 + bounce * 1.2, 0))
	_torso(pose, 2.0, 6.0 * beat, 0.0, 0.0)
	pose.turn(&"Head", Vector3(-8.0, 0, 0))
	_foot(pose, &"Left", _ankle(Vector3(2.4, bounce * 0.8, 0.8)), 10.0, bounce * 20.0)
	_foot(pose, &"Right", _ankle(Vector3(-2.4, bounce * 0.8, -0.4)), -12.0, bounce * 20.0)
	var chest := pose.at(&"Chest")
	var pump := 0.5 + 0.5 * beat
	# The fists go up clear of the head, which is wider than the shoulders.
	var out := _head_box.end.x + 3.0
	match stance:
		_ when GUNS.has(stance):
			var rifle := chest * _item(Vector3(-out, 8.0 + pump * 1.5, 1.0), Vector3(0.35, 0.8, 0.45), Vector3(-0.5, 0, 1))
			_hold(pose, &"Right", rifle, rifle_grip, Vector3(-1, 0, -0.3))
		&"melee":
			var sword := chest * _item(Vector3(-out, 8.0 + pump * 1.5, 1.0), Vector3(0.25, 0.9, 0.35), Vector3(0, 0, 1))
			_hold(pose, &"Right", sword, sword_grip, Vector3(-1, 0, -0.3))
		&"great":
			_great(pose, _item(Vector3(-out, 7.5 + pump * 1.5, 1.0), Vector3(-0.2, 0.95, -0.1), Vector3(0, 0, 1)), true)
		_:
			_hand(pose, &"Right", chest * Vector3(-out, 8.0 + pump * 1.5, 1.5), Vector3(-1, 0, -0.3))
	_hand(pose, &"Left", chest * Vector3(out, 7.0 + (1.0 - pump) * 2.0, 1.5), Vector3(1, 0, -0.3))
	return pose


## A thrown grenade, from the left hand. [param progress] below zero is the
## ready pose held while the throw is lined up: the grenade held up by the
## shoulder. Otherwise it is the throw, [param time] into it: wound back, the
## arm whips over the head to let go, and the body follows through.
func _throw(time: float, stance: StringName, progress: float) -> Pose:
	var pose := _pose()
	var ready := progress < 0.0
	var breath := sin(TAU * time / 2.0) if ready else 0.0
	# Wound back and let go out by the side of the head, which is wider than
	# the shoulders, so the grenade in hand passes it by.
	var out := _head_box.end.x
	# [time, twist (left shoulder back is +), weight forward, lean, hand x, y, z in the chest's space]
	var keys := [
		[0.00, Vector3(10.0, -0.3, 2.0), Vector3(3.2, 1.5, 3.4)],
		[0.22, Vector3(42.0, -1.6, -6.0), Vector3(out + 1.5, 7.5, -4.2)],
		[0.36, Vector3(-18.0, 1.2, 12.0), Vector3(out + 2.0, 9.0, 3.5)],
		[0.50, Vector3(-30.0, 1.8, 18.0), Vector3(-0.5, -1.5, 6.0)],
		[0.80, Vector3(10.0, -0.3, 2.0), Vector3(3.2, 1.5, 3.4)],
	]
	var body: Vector3 = keys[0][1] if ready else _keyed(keys.map(func(key: Array) -> Array: return [key[0], key[1]]), time)
	var hand: Vector3 = keys[0][2] if ready else _keyed(keys.map(func(key: Array) -> Array: return [key[0], key[2]]), time)
	pose.move(Vector3.ZERO, Vector3(0.0, -1.0 + 0.1 * breath - absf(body.y) * 0.3, body.y))
	pose.turn(&"Hips", Vector3(0, body.x * 0.4, 0))
	_torso(pose, body.z + breath, body.x * 0.6, 0.0, 0.5)
	pose.turn(&"Head", Vector3(-4.0, -body.x * 0.3, 0))
	_foot(pose, &"Right", _ankle(Vector3(-2.2, 0, 2.6)), -6.0)
	_foot(pose, &"Left", _ankle(Vector3(2.4, 0, -2.4)), 18.0)
	_carry(pose, stance, breath, true)
	var chest := pose.at(&"Chest")
	_hand(pose, &"Left", chest * (hand + Vector3(0, breath * 0.2, 0)), Vector3(1, -1, -0.6))
	return pose


## The guard a melee weapon is held in while a strike is lined up, for the way it is swung
## ([constant SWINGS]): up on the balls of its feet, its weight never quite still.
func _ready(time: float, way: StringName) -> Pose:
	var swing: Dictionary = SWINGS[way]
	return _swinging(swing.stance, _moment_of(swing, 0.0, 0.0), sin(TAU * time / 2.0), sin(TAU * time))


## The blow of the melee weapon held as [param blade], [param time] into it: drawn back, brought
## round or down with the body behind it, and recovered to the guard.
func _strike(time: float, blade: StringName) -> Pose:
	var swing: Dictionary = SWINGS[BLADES[blade].swing]
	return _swinging(swing.stance, _moment_of(swing, time / float(BLADES[blade].pace), BLADES[blade].lunge))


## Turning a blow aside with a melee weapon swung in [param way], [param time] into it
## ([constant PARRIES]).
func _parry(time: float, way: StringName) -> Pose:
	var swing: Dictionary = SWINGS[way]
	var turned := {}
	for table: String in PARRIES[swing.stance]:
		var guard: Array = swing[table][0].slice(1)
		turned[table] = [[0.0] + guard] + PARRIES[swing.stance][table] + [[PARRY_FOR] + guard]
	return _swinging(swing.stance, _moment_of(turned, time, 0.0))


## Where everything in a swing is at one moment of it ([method _moment_of]), in rig voxels and
## degrees.
class Moment:
	## Forward, twist and lean; aside, down and tilt; and the hips' own of both, ahead of them.
	var body := Vector3.ZERO
	var weight := Vector3.ZERO
	var hips_body := Vector3.ZERO
	var hips_weight := Vector3.ZERO
	## The feet on the ground, and how far the toes of each are down.
	var left := Vector3.ZERO
	var right := Vector3.ZERO
	var toes := Vector2.ZERO
	## The weapon: its grip in the chest's space, turned as it is in the figure's.
	var grip := Vector3.ZERO
	var turned := Basis.IDENTITY
	var off_hand := Vector3.ZERO


## [param tables], those of a swing or a parry, at [param time], with [param lunge] voxels more of a step
## than they have. However far the body goes and the feet are set apart is for legs 8 voxels long, and
## as much less for shorter ones.
func _moment_of(tables: Dictionary, time: float, lunge: float) -> Moment:
	var moment := Moment.new()
	var stride := clampf(_leg() / 8.0, 0.75, 1.1)
	moment.body = _flow(tables.body, 1, time)
	moment.weight = _flow(tables.body, 2, time)
	moment.hips_body = _flow(tables.body, 1, time + HIPS_LEAD)
	moment.hips_weight = _flow(tables.body, 2, time + HIPS_LEAD)
	moment.hips_body.x = (moment.hips_body.x + lunge * float(_flow(tables.body, 3, time + HIPS_LEAD))) * stride
	moment.hips_weight.y *= stride
	var step: float = _flow(tables.feet, 4, time)
	# The feet of the guard are set as far apart as ever, and only what they move from there is more or less.
	var guard: Array = tables.feet[0]
	moment.left = guard[1] + (_flow(tables.feet, 1, time) + Vector3(0, 0, lunge * step) - guard[1]) * stride
	moment.right = guard[2] + (_flow(tables.feet, 2, time) - guard[2]) * stride
	moment.toes = _flow(tables.feet, 3, time)
	moment.grip = _flow(tables.weapon, 1, time)
	moment.turned = _flow_turn(tables.weapon, 2, time)
	if tables.has("off_hand"):
		moment.off_hand = _flow(tables.off_hand, 1, time)
	return moment


## The body and a melee weapon at a moment of a swing, in a guard that breathes ([param breath])
## and shifts on its feet ([param bounce]), each from -1 to 1.
func _swinging(stance: StringName, moment: Moment, breath := 0.0, bounce := 0.0) -> Pose:
	var pose := _pose()
	var hips := moment.hips_body
	var twist := hips.y * 0.4
	pose.move(Vector3(0, 0, hips.x), Vector3(
		moment.hips_weight.x + 0.25 * breath, -1.6 + 0.15 * bounce - moment.hips_weight.y, 0.0))
	pose.turn(&"Hips", Vector3(hips.z * 0.15, twist, moment.hips_weight.z * 0.3))
	var left := _planted(&"Left", moment.left, 8.0, moment.toes.x)
	# The back foot pivots on its ball as the hips come round over it.
	var right_yaw := -24.0 + maxf(twist, 0.0) * 1.2
	var right := _planted(&"Right", moment.right, right_yaw, moment.toes.y)
	_sink(pose, left, right)
	# The torso makes up whatever of the twist the hips have not.
	var turn := moment.body.y - twist
	var lean := moment.body.z * 0.85 + breath
	pose.turn(&"Spine", Vector3(lean * 0.45, turn * 0.4, moment.weight.z * 0.35))
	pose.turn(&"Chest", Vector3(lean * 0.55, turn * 0.6, moment.weight.z * 0.35))
	# The head stays on whoever is to be struck, as far as a neck goes.
	var aside := clampf(moment.body.y, -70.0, 70.0)
	pose.turn(&"Neck", Vector3(-lean * 0.25, -aside * 0.35, -moment.weight.z * 0.3))
	pose.turn(&"Head", Vector3(-4.0 - lean * 0.35, -aside * 0.5, -moment.weight.z * 0.3))
	_foot(pose, &"Left", left, 8.0, moment.toes.x)
	_foot(pose, &"Right", right, right_yaw, moment.toes.y)
	var chest := pose.at(&"Chest")
	var held := Transform3D(moment.turned, moment.grip + Vector3(0, 0.3 * breath + 0.12 * bounce, 0))
	# What is done in the one hand out by the shoulder is done as far out as broader shoulders are.
	var broader := absf((_rest[&"RightUpperArm"] as Vector3).x) - 3.5
	if stance == &"great":
		held.origin = chest * held.origin
		_swung_in_both(pose, _within_reach(pose, held))
		return pose
	held.origin.x -= broader * 0.5 * smoothstep(2.0, 6.0, -held.origin.x)
	held.origin = _in_front(pose, chest * held.origin)
	_swing_arm(pose, &"Right", held * sword_grip.affine_inverse())
	_swing_hand(pose, _in_front(pose, chest * (moment.off_hand + Vector3(broader, 0.2 * breath, 0))))
	return pose


## How far a leg reaches, from the hip to the ankle.
func _leg() -> float:
	return (_rest[&"LeftLowerLeg"] as Vector3).length() + (_rest[&"LeftFoot"] as Vector3).length()


## Where the ankle of [param side]'s foot is, stood at [param on_ground] (its height how far it is off it) and
## turned [param yaw] degrees out, with its toes [param down] degrees down and still where they were: the heel
## comes up over them. Toes up, it is the heel that stays.
func _planted(side: StringName, on_ground: Vector3, yaw: float, down: float) -> Vector3:
	var flat := Basis(Vector3.UP, deg_to_rad(yaw))
	var tipped := Basis.from_euler(Vector3(deg_to_rad(down), deg_to_rad(yaw), 0.0))
	var foot := rig.bone_box(StringName(side + "Foot"))
	var sole := Vector3(0, foot.position.y, foot.end.z if down > 0.0 else foot.position.z) / scale
	return _ankle(on_ground) + flat * sole - tipped * sole


## Lets the hips of [param pose] down as far as it takes for both legs to reach the ankles at [param left]
## and [param right], so that a long step is a low one and no foot hangs off the ground.
func _sink(pose: Pose, left: Vector3, right: Vector3) -> void:
	var longest := _leg() - 0.05
	var drop := 0.0
	for side: Array in [[&"Left", left], [&"Right", right]]:
		var hip: Vector3 = pose.at(&"Hips") * (_rest[StringName(side[0] + "UpperLeg")] as Vector3)
		var to: Vector3 = side[1] - hip
		var most := sqrt(maxf(longest * longest - to.x * to.x - to.z * to.z, 1.0))
		drop = maxf(drop, -to.y - most)
	pose.move(pose.root, pose.hips + Vector3.DOWN * drop)


## [param at], where a hand in a swing would be in the model's space, brought out in front of the body if it
## would be in it. [method _clear] takes a hand out by the nearest side, which is another side from one
## moment to the next as it crosses the body, and a hand in a swing would leap from one to the other.
func _in_front(pose: Pose, at: Vector3) -> Vector3:
	for bone: StringName in [&"Hips", &"Spine", &"Chest"]:
		if not _keep_clear.has(bone):
			continue
		# A palm on the body is a hand out in front of it.
		var box: AABB = (_keep_clear[bone] as AABB).grow(0.5 - HAND_ROOM)
		var frame := pose.at(bone)
		var local := frame.affine_inverse() * at
		if not box.has_point(local):
			continue
		var in_from_side := minf(local.x - box.position.x, box.end.x - local.x)
		var in_from_end := minf(local.y - box.position.y, box.end.y - local.y)
		at = frame * (local + Vector3(0, 0, minf(box.end.z - local.z, 2.0 * minf(in_from_side, in_from_end))))
	return at


## [param side]'s arm in a swing, its hand (the bone) at [param hand] in the model's space. Its elbow is
## carried round with the arm, from where it is with the hand held out in front: toward any one
## point, as elsewhere, it would flip over as the hand went past the point.
func _swing_arm(pose: Pose, side: StringName, hand: Transform3D) -> void:
	pose.reach(StringName(side + "UpperArm"), StringName(side + "LowerArm"), StringName(side + "Hand"),
		hand.origin, _elbow(pose, side, hand.origin), ELBOW_LEFT if side == &"Left" else ELBOW_RIGHT,
		Vector3.ZERO, hand.basis)


## The left palm in a swing at [param palm], the hand carrying on from the forearm.
func _swing_hand(pose: Pose, palm: Vector3) -> void:
	pose.reach(&"LeftUpperArm", &"LeftLowerArm", &"LeftHand", palm, _elbow(pose, &"Left", palm),
		ELBOW_LEFT, _palm[&"Left"])


## Which way [param side]'s elbow points in a swing with its hand at [param to].
func _elbow(pose: Pose, side: StringName, to: Vector3) -> Vector3:
	var out := 1.0 if side == &"Left" else -1.0
	var chest := pose.at(&"Chest")
	var ahead := Vector3(0.25 * out, -0.35, 0.9).normalized()
	var toward := (chest.affine_inverse() * to - (_rest[StringName(side + "UpperArm")] as Vector3)).normalized()
	if toward.dot(ahead) < -0.999:
		return chest.basis * Vector3(out, 0, 0)
	return chest.basis * (Quaternion(ahead, toward) * Vector3(out, -0.7, -0.3))


## A weapon swung in both hands, at [param held] in the model's space and within reach already
## ([method _within_reach]): the left hand slides up the haft where its arm is too short.
func _swung_in_both(pose: Pose, held: Transform3D) -> void:
	_swing_arm(pose, &"Right", held * sword_grip.affine_inverse())
	_swing_hand(pose, held * Vector3(0, 0, -_apart(held, pose.at(&"Chest") * (_rest[&"LeftUpperArm"] as Vector3))))


## [param held], where a weapon in both hands would be in the model's space, brought in as far as it
## takes for both arms to reach it: with broad shoulders the left is a long way from a grip by the right one.
func _within_reach(pose: Pose, held: Transform3D) -> Transform3D:
	var chest := pose.at(&"Chest")
	var right := chest * (_rest[&"RightUpperArm"] as Vector3)
	var left := chest * (_rest[&"LeftUpperArm"] as Vector3)
	var right_arm := (_rest[&"RightLowerArm"] as Vector3).length() + (_rest[&"RightHand"] as Vector3).length() - 0.05
	var wrist := sword_grip.affine_inverse().origin
	for turn in 12:
		# Out in front as far as it can be; but on the haft before that.
		if turn < 3:
			held.origin = _in_front(pose, held.origin)
			var on_haft := held * Vector3(0, 0, -_apart(held, left))
			held.origin += _in_front(pose, on_haft) - on_haft
		var to_right := held * wrist - right
		held.origin -= to_right.normalized() * maxf(to_right.length() - right_arm, 0.0)
		var to_left := held * Vector3(0, 0, -_apart(held, left)) - left
		held.origin -= to_left.normalized() * maxf(to_left.length() - _left_arm(), 0.0)
	return held


## How far the left palm reaches from its shoulder.
func _left_arm() -> float:
	return ((_rest[&"LeftLowerArm"] as Vector3).length()
		+ ((_rest[&"LeftHand"] as Vector3) + (_palm[&"Left"] as Vector3)).length() - 0.05)


## How far below the right hand on a weapon in both, [param held], the left one takes it:
## [constant HANDS_APART], or as little less as lets its arm reach it from the shoulder at [param from],
## and no nearer than [constant HANDS_LEAST].
func _apart(held: Transform3D, from: Vector3) -> float:
	var apart := HANDS_APART
	while apart > HANDS_LEAST and (held * Vector3(0, 0, -apart)).distance_to(from) > _left_arm():
		apart -= 0.1
	return maxf(apart, HANDS_LEAST)


## Drawing a melee weapon from the back into the guard of [param way] ([param drawing]), or
## putting it away: the right hand goes up over the right shoulder, the swap happens there (see
## the [code]swap[/code] metadata), and the hand comes down with the other weapon.
func _draw(time: float, drawing: bool, way: StringName) -> Pose:
	var from := _ready(0.0, way) if not drawing else _stand(0.0, &"rifle")
	var to := _stand(0.0, &"rifle") if not drawing else _ready(0.0, way)
	var pose := _pose()
	var up := sin(PI * clampf(time / 0.38, 0.0, 1.0))
	var along := smoothstep(0.0, 1.0, time / 0.45)
	for bone: StringName in pose.rotations:
		pose.rotations[bone] = (from.rotations[bone] as Quaternion).slerp(to.rotations[bone], along)
	pose.move(from.root.lerp(to.root, along), from.hips.lerp(to.hips, along))
	# Reach over the right shoulder for the hilt, out by the side of the head,
	# where the slung weapon's is (BakeCharacter's SwordSlot and GreatSlot).
	var chest := pose.at(&"Chest")
	var back: float = rig.bone_box(&"Chest").position.z / scale
	var hilt := chest * Vector3(-_head_box.end.x - 1.0, 5.2, back - 1.2)
	var hand := pose.at(&"RightHand")
	_hand(pose, &"Right", (hand * _palm[&"Right"]).lerp(hilt, up), Vector3(-1, -0.4, -0.3), hand.basis)
	return pose


## Changing the weapon in hand for one on the back, whatever the two are: over the arms and
## head alone, placed from the chest, so it is the same standing, kneeling or hunkered. The
## right hand takes the one over the shoulder, muzzle up, and brings the other down (the
## [code]swap[/code] metadata, 0.26 s, is when they change places); the left lets go and waits
## in front. It starts and ends about where every gun is carried, and the tree fades it in and
## out of how each one is.
func _change(time: float) -> Pose:
	var pose := _pose()
	pose.move(Vector3.ZERO, Vector3(0.0, -0.5, 0.0))
	var up := smoothstep(0.0, 0.24, time) * (1.0 - smoothstep(0.3, 0.58, time))
	_torso(pose, 2.0, -6.0 * up, 0.0, 0.5)
	var chest := pose.at(&"Chest")
	var back: float = rig.bone_box(&"Chest").position.z / scale
	var ready := _low_ready(&"rifle")
	# Out past the side of the head, the gun standing up behind the shoulder.
	var over := _item(Vector3(-_head_box.end.x - 1.4, 4.2, back - 0.6), Vector3(-0.15, 1.0, -0.35), Vector3(0, 0.35, 1))
	_hold(pose, &"Right", chest * ready.interpolate_with(over, up), rifle_grip, Vector3(-1, -0.4, -0.3))
	var fore: Vector3 = foregrips[&"rifle"]
	_hand(pose, &"Left", chest * (ready * fore).lerp(Vector3(2.4, -1.6, 4.2), up), Vector3(1, -1, 0))
	pose.turn(&"Head", Vector3(4.0 * up, -14.0 * up, 0.0))
	return pose


## Loading a fresh magazine into the rifle, over the arms and head alone, everything placed
## from the chest so it rides whatever pose the body holds: the rifle comes up
## across the chest, rolled to show its underside to the left hand, which pulls
## the spent magazine from under the receiver, drops it by the hip, takes a
## fresh one from the belt and slaps it home (the [code]seat[/code] metadata,
## 0.78 s, when the gun is loaded), then goes back to the fore-end as the rifle
## returns to the ready. The head looks down at the work. The rifle model has
## no magazine of its own, so the hand mimes one just ahead of the grip.
func _reload(time: float) -> Pose:
	var pose := _pose()
	pose.move(Vector3.ZERO, Vector3(0.0, -0.5, 0.0))
	_torso(pose, 4.0, 8.0, 0.0, 0.5)
	var chest := pose.at(&"Chest")

	# The rifle, chest-relative: from the ready up to the reload hold, a jolt as
	# the magazine is slapped home, and back down.
	var ready := _low_ready(&"rifle")
	var rifle_foregrip: Vector3 = foregrips[&"rifle"]
	var hold := _item(Vector3(-2.4, -0.4, 3.8), Vector3(0.62, 0.48, 0.62), Vector3(-0.6, 0.6, -0.5))
	var up := smoothstep(0.0, 0.22, time) * (1.0 - smoothstep(0.88, 1.15, time))
	var rifle_in_chest := ready.interpolate_with(hold, up)
	var slap := smoothstep(0.74, 0.78, time) * (1.0 - smoothstep(0.78, 0.9, time))
	rifle_in_chest.origin += Vector3(0.0, 0.5, 0.0) * slap
	var rifle := chest * rifle_in_chest
	_hold(pose, &"Right", rifle, rifle_grip, Vector3(-1, -1, -0.3))

	# The left hand: each key a point in the rifle's space (true) or the
	# chest's (false), turned into the chest's as the rifle stands now.
	var well := Vector3(0.0, -1.4, 1.5)
	var keys := [
		[0.00, true, rifle_foregrip],
		[0.24, true, well],
		[0.40, false, Vector3(5.0, -5.0, 2.5)],
		[0.56, false, Vector3(3.6, -6.2, 1.2)],
		[0.72, true, well + Vector3(0.0, -1.8, 0.0)],
		[0.78, true, well + Vector3(0.0, 0.3, 0.0)],
		[0.98, true, rifle_foregrip],
		[1.20, true, rifle_foregrip],
	]
	var in_chest := keys.map(func(key: Array) -> Array:
		return [key[0], rifle_in_chest * (key[2] as Vector3) if key[1] else key[2]])
	_hand(pose, &"Left", chest * (_keyed(in_chest, time) as Vector3), Vector3(1, -1, 0))

	var look := smoothstep(0.1, 0.3, time) * (1.0 - smoothstep(0.85, 1.1, time))
	pose.turn(&"Neck", Vector3(6.0 * look, -4.0 * look, 0))
	pose.turn(&"Head", Vector3(14.0 * look, -10.0 * look, 0))
	return pose


## Loading any gun but the rifle, as [method _reload] loads that: over the arms and head,
## placed from the chest. The gun is brought up to be worked on, jolts as each thing goes
## home, and goes back to the ready; the left hand does the work ([method _reload_keys]).
func _reload_gun(time: float, gun: StringName) -> Pose:
	var pose := _pose()
	pose.move(Vector3.ZERO, Vector3(0.0, -0.5, 0.0))
	_torso(pose, 4.0, 8.0, 0.0, 0.5)
	var chest := pose.at(&"Chest")
	var length: float = _of(gun, "reload")
	var work := _reload_keys(gun)

	var up := smoothstep(0.0, 0.2, time) * (1.0 - smoothstep(length - 0.28, length - 0.03, time))
	var in_chest := _low_ready(gun).interpolate_with(work.hold, up)
	for jolt: Array in work.jolts:
		var at: float = jolt[0]
		in_chest.origin += (jolt[1] as Vector3) * smoothstep(at - 0.04, at, time) * (1.0 - smoothstep(at, at + 0.12, time))
	_hold(pose, &"Right", chest * in_chest, rifle_grip, Vector3(-1, -1, -0.3))

	var points: Array = (work.left as Array).map(func(key: Array) -> Array:
		return [key[0], in_chest * (key[2] as Vector3) if key[1] else key[2]])
	_hand(pose, &"Left", chest * (_keyed(points, time) as Vector3), _of(gun, "left_pole"))

	var look := smoothstep(0.1, 0.3, time) * (1.0 - smoothstep(length - 0.35, length - 0.1, time))
	pose.turn(&"Neck", Vector3(6.0 * look, -4.0 * look, 0))
	pose.turn(&"Head", Vector3(14.0 * look, -10.0 * look, 0))
	return pose


## How [param gun] is reloaded: [code]hold[/code], where it is held for it;
## [code]left[/code], what the left hand goes to, each a time, whether the point is in the
## gun's space or the chest's, and the point; and [code]jolts[/code], when the gun is knocked
## and which way. The hand mimes what the models have no moving parts for. The times are the
## clicks of the gun's own reload sound.
func _reload_keys(gun: StringName) -> Dictionary:
	var fore: Vector3 = foregrips[gun]
	var belt := Vector3(4.6, -5.6, 2.0)
	match gun:
		&"pistol":
			# The magazine up into the grip from under it, then the slide pulled back.
			return {
				"hold": _item(Vector3(-1.4, 0.4, 4.4), Vector3(0.35, 0.5, 0.8), Vector3(-0.45, 0.8, -0.3)),
				"left": [
					[0.00, true, fore], [0.14, true, Vector3(0.0, -2.2, 0.0)], [0.32, false, belt],
					[0.48, true, Vector3(0.0, -3.4, 0.0)], [0.56, true, Vector3(0.0, -1.6, 0.0)],
					[0.78, true, Vector3(0.6, 3.0, 2.6)], [0.88, true, Vector3(0.6, 3.0, 2.6)],
					[0.96, true, Vector3(0.6, 3.0, 0.2)], [1.10, true, fore], [1.25, true, fore],
				],
				"jolts": [[0.56, Vector3(0, 0.6, 0)], [0.96, Vector3(0, 0, -0.5)]],
			}
		&"shotgun":
			# Two shells into its underside, from the belt, then the pump racked.
			var port := Vector3(0.0, -0.8, 2.2)
			return {
				"hold": _item(Vector3(-2.2, -0.4, 3.4), Vector3(0.55, 0.4, 0.74), Vector3(-0.6, 0.6, -0.5)),
				"left": [
					[0.00, true, fore], [0.24, false, belt], [0.42, true, port + Vector3(0, -1.2, 0)],
					[0.54, true, port], [0.76, false, belt], [0.92, true, port + Vector3(0, -1.2, 0)],
					[1.02, true, port], [1.22, true, fore], [1.29, true, fore], [1.38, true, fore - Vector3(0, 0, 2.0)],
					[1.50, true, fore], [1.80, true, fore],
				],
				"jolts": [[0.54, Vector3(0, 0.3, 0)], [1.02, Vector3(0, 0.3, 0)], [1.38, Vector3(0, 0, -0.6)],
					[1.50, Vector3(0, 0, 0.5)]],
			}
		&"sniper":
			# The magazine from ahead of the trigger, then a slap on its bolt.
			var well := Vector3(0.0, -1.2, 1.4)
			return {
				"hold": _item(Vector3(-2.4, -0.4, 3.0), Vector3(0.6, 0.5, 0.6), Vector3(-0.6, 0.6, -0.5)),
				"left": [
					[0.00, true, fore], [0.11, true, well], [0.34, false, belt], [0.55, false, belt + Vector3(-0.8, 0.6, 0.6)],
					[0.86, true, well + Vector3(0, -1.8, 0)], [0.97, true, well + Vector3(0, 0.3, 0)],
					[1.07, true, Vector3(0.9, 2.6, 0.8)], [1.22, true, fore], [1.35, true, fore],
				],
				"jolts": [[0.97, Vector3(0, 0.6, 0)], [1.07, Vector3(-0.3, 0, 0)]],
			}
		&"lmg":
			# The magazine off its left side and a fresh one on, then the handle pulled back.
			var side := Vector3(2.6, 2.6, 4.0)
			return {
				"hold": _item(Vector3(-2.0, -0.8, 3.2), Vector3(0.35, 0.25, 0.9), Vector3(0.35, 0.9, -0.2)),
				"left": [
					[0.00, true, fore], [0.16, true, side], [0.30, true, side + Vector3(2.0, 0.6, -0.6)],
					[0.50, false, belt], [0.66, false, belt], [0.82, true, side + Vector3(1.8, 0.4, 0)],
					[1.02, true, side], [1.16, true, Vector3(0.4, 3.0, 2.0)], [1.20, true, Vector3(0.4, 3.0, 2.0)],
					[1.28, true, Vector3(0.4, 3.0, -0.4)], [1.46, true, fore], [1.60, true, fore],
				],
				"jolts": [[0.24, Vector3(0.3, 0, 0)], [1.02, Vector3(-0.6, 0, 0)], [1.28, Vector3(0, 0, -0.6)]],
			}
		_:
			# Its cover up, the old belt away and a new one laid in, the cover slammed.
			var lid := Vector3(1.0, 3.2, 1.6)
			var box := fore
			return {
				"hold": _item(Vector3(-4.3, -2.4, 2.6), Vector3(0.12, 0.12, 1.0), Vector3(0.25, 1.0, 0)),
				"left": [
					[0.00, true, fore], [0.17, true, lid], [0.32, true, lid + Vector3(0.6, 1.8, -0.8)],
					[0.52, true, box], [0.70, true, box + Vector3(1.6, -0.8, 1.0)], [0.88, false, belt], [0.98, false, belt],
					[1.18, true, box], [1.30, true, lid + Vector3(0.4, 1.4, -0.4)], [1.40, true, lid],
					[1.49, true, lid], [1.70, true, fore], [1.90, true, fore],
				],
				"jolts": [[0.70, Vector3(0.3, 0, 0)], [1.18, Vector3(-0.4, 0, 0)], [1.40, Vector3(0, -0.7, 0)]],
			}


## Working the shotgun's pump after a shot, over the left arm alone, from the aim it is
## fired from: the hand stays put through the kick, then hauls the fore-end back and shoves
## it home, starting at the [code]rack[/code] metadata.
func _pump(time: float) -> Pose:
	var pose := _aim(0.0, &"shotgun", 0.0)
	var fore: Vector3 = foregrips[&"shotgun"]
	var keys := [[0.42, fore], [0.53, fore - Vector3(0, 0, 2.2)], [0.58, fore - Vector3(0, 0, 2.2)], [0.68, fore]]
	_hand(pose, &"Left", pose.at(&"Chest") * _shouldered(&"shotgun") * (_keyed(keys, time) as Vector3), _of(&"shotgun", "left_pole"))
	return pose


## Using a medkit, over the left arm alone, placed from the chest so it rides
## whatever pose the body holds: the left hand reaches back to the belt for the
## medkit (taken in hand at the [code]take[/code] metadata, 0.24 s), brings it
## round and holds it out at arm's length toward the ally in front, who mends
## as it gets there ([code]apply[/code], 0.58 s), holds it there a moment, then
## hooks it back on the belt ([code]stow[/code], 1.18 s) and lets the arm hang.
## The right hand keeps whatever it held, which is why only the left arm is
## keyed. [param on_self] ([code]use_medkit_self[/code]) brings it to the
## figure's own front instead, pressed to its middle and pressed again, at the
## same moments.
func _medkit(time: float, on_self: bool) -> Pose:
	var pose := _pose()
	pose.move(Vector3.ZERO, Vector3(0.0, -0.5, 0.0))
	_torso(pose, 4.0, 8.0, 0.0, 0.5)
	var chest := pose.at(&"Chest")
	# The belt is at the back of the hips, the middle pressed is the front of
	# the chest: both as far out as the body is deep.
	var belt := Vector3(4.2, -6.6, rig.bone_box(&"Hips").position.z / scale - 0.2)
	var front: float = rig.bone_box(&"Chest").end.z / scale
	# Held out at arm's length, low enough to pass under a head bowed hunkering.
	var out := SELF_MEDKIT + Vector3(0.0, 0.0, front) if on_self else Vector3(1.6, 0.0, 7.2)
	# Held out, it is pushed a little toward the ally; on itself, pressed in.
	var press := Vector3(0.0, -0.3, -0.5) if on_self else Vector3(0.0, -0.4, 0.3)
	var keys := [
		[0.00, Vector3(4.6, -5.6, 1.0)],
		[0.24, belt],
		[0.42, Vector3(3.6, -3.0, 4.0) if on_self else Vector3(3.4, -1.5, 5.0)],
		[0.58, out],
		[0.80, out + press],
		[0.98, out],
		[1.18, belt],
		[1.40, Vector3(4.6, -5.6, 1.0)],
	]
	_hand(pose, &"Left", chest * (_keyed(keys, time) as Vector3), Vector3(1, -1, -0.4))
	return pose


## Tossing a medkit to an ally out of reach, over the left arm alone, placed as [method _medkit] is: the
## hand takes it off the belt at the [code]take[/code] metadata (0.24 s), swings it down past the hip and up
## in front, underhand, and lets go of it at arm's length ([code]release[/code], 0.6 s), the arm following
## it up before it hangs again.
func _toss_medkit(time: float) -> Pose:
	var pose := _pose()
	pose.move(Vector3.ZERO, Vector3(0.0, -0.5, 0.0))
	_torso(pose, 4.0, 8.0, 0.0, 0.5)
	var hip := Vector3(4.2, -6.6, rig.bone_box(&"Hips").position.z / scale - 0.2)
	var keys := [
		[0.00, Vector3(4.6, -5.6, 1.0)],
		[0.24, hip],
		[0.36, hip + Vector3(0.6, 0.2, -1.2)],
		[0.48, Vector3(3.8, -5.8, 3.4)],
		[0.60, Vector3(2.4, -0.6, 7.4)],
		[0.72, Vector3(2.2, 1.6, 6.6)],
		[0.84, Vector3(2.4, 1.0, 6.4)],
		[1.05, Vector3(4.6, -5.6, 1.0)],
	]
	_hand(pose, &"Left", pose.at(&"Chest") * (_keyed(keys, time) as Vector3), Vector3(1, -1, -0.4))
	return pose


## Pointing an enemy out to the rest of the squad, over the left arm alone: the arm is flung out straight at
## them from the shoulder, there at the [code]up[/code] metadata (0.32 s), jabs once more to say that one,
## and drops. The right hand keeps whatever it held.
func _point_out(time: float) -> Pose:
	var pose := _pose()
	pose.move(Vector3.ZERO, Vector3(0.0, -0.5, 0.0))
	_torso(pose, 4.0, 8.0, 0.0, 0.5)
	var out := Vector3(2.4, 4.2, 7.8)
	var keys := [
		[0.00, Vector3(4.6, -5.6, 1.0)],
		[0.16, Vector3(4.4, -1.6, 2.6)],
		[0.32, out],
		[0.46, out + Vector3(0.1, 0.5, -1.6)],
		[0.58, out],
		[0.86, out + Vector3(0.0, -0.2, 0.0)],
		[1.15, Vector3(4.6, -5.6, 1.0)],
	]
	_hand(pose, &"Left", pose.at(&"Chest") * (_keyed(keys, time) as Vector3), Vector3(1, -1, -0.4))
	return pose


## Stabilizing somebody who is down, over the left arm alone, on one knee beside them: the hand goes down on to the
## wound and presses, and again, harder, which has them come round ([code]apply[/code], 0.86 s), then lets go.
func _stabilize(time: float) -> Pose:
	var pose := _pose()
	pose.move(Vector3.ZERO, Vector3(0.0, -0.5, 0.0))
	_torso(pose, 4.0, 8.0, 0.0, 0.5)
	var on := Vector3(0.8, -4.6, 7.4)
	var keys := [
		[0.00, Vector3(4.6, -5.6, 1.0)],
		[0.26, on + Vector3(0.4, 2.6, -0.4)],
		[0.40, on],
		[0.58, on + Vector3(0.0, 0.9, 0.0)],
		[0.74, on + Vector3(0.0, -0.5, 0.2)],
		[0.94, on + Vector3(0.0, -0.5, 0.2)],
		[1.35, Vector3(4.6, -5.6, 1.0)],
	]
	_hand(pose, &"Left", pose.at(&"Chest") * (_keyed(keys, time) as Vector3), Vector3(1, -1, -0.4))
	return pose


## Giving itself over to something, over the left arm alone: the hand is laid on the heart and pressed
## there, the head bowed over it ([code]CharacterModel[/code] has that), then goes up and out past the head
## ([code]rises[/code], 0.72 s) to be held open to the sky ([code]raised[/code], 1.02 s), reaching a little
## further yet, and drops. The right hand keeps whatever it held.
func _devote(time: float) -> Pose:
	var pose := _pose()
	pose.move(Vector3.ZERO, Vector3(0.0, -0.5, 0.0))
	_torso(pose, 4.0, 8.0, 0.0, 0.5)
	var heart := Vector3(1.0, 0.4, rig.bone_box(&"Chest").end.z / scale + 1.7)
	# Clear of the head, which is wider than the shoulders, on its way and there.
	var out := _head_box.end.x + 3.0
	var keys := [
		[0.00, Vector3(4.6, -5.6, 1.0)],
		[0.34, heart],
		[0.50, heart + Vector3(0.0, -0.1, -0.5)],
		[0.72, heart + Vector3(0.0, -0.1, -0.5)],
		[0.86, Vector3(out + 1.0, 5.0, 6.4)],
		[1.02, Vector3(out + 1.5, 12.0, 2.2)],
		[1.38, Vector3(out + 1.2, 13.0, 1.2)],
		[1.75, Vector3(4.6, -5.6, 1.0)],
	]
	_hand(pose, &"Left", pose.at(&"Chest") * (_keyed(keys, time) as Vector3), Vector3(1, -1, -0.4))
	return pose


# --- Down --------------------------------------------------------------------

## Down and out of the fight: slumped forward on the knees, turned half to its left, folded over as far as it takes for
## the head to come down on the ground, one arm trailing back and the other flung out ahead with whatever it has,
## [param with], lying flat under the hand. Worked out from the figure's own joints and voxels, so it fits any of them,
## and over the middle of the tile, which nobody 28 voxels tall would lie flat inside.
func _down(with: StringName) -> Pose:
	var pose := _pose()
	var ahead := _way(38.0)
	var left := _way(38.0 + 90.0)
	var least := 0.4
	var most := 1.5
	for turn in 14:
		var fold := (least + most) * 0.5
		_fold_over(pose, ahead, left, fold)
		_legs_under(pose, ahead, left)
		if _extent(pose, [&"Head", &"Hat", &"LeftOrnament", &"RightOrnament"]).position.y > 0.0:
			least = fold
		else:
			most = fold
	var chest := pose.at(&"Chest").origin
	var wide: float = rig.joints[&"LeftUpperArm"].x + 4.0
	_hand(pose, &"Left", _on_ground(chest + left * wide - ahead * 4.5), Vector3.UP + left * 0.6)
	var at := _on_ground(chest - left * wide + ahead * 3.0)
	var forward := ahead + left * 0.25
	var pole := Vector3.UP - left
	if with == &"unarmed":
		_hand(pose, &"Right", at, pole)
	else:
		_hold(pose, &"Right", _item(at, forward, Vector3.UP.cross(forward)), rifle_grip if with == &"gun" else sword_grip, pole)
	_dress(pose)
	# What hangs lies along the chest rather than plumb, as on somebody upright; what hangs behind the head, along that.
	for bone: StringName in _hang:
		if rig.joints[bone].z < rig.joints[_parent[bone]].z:
			pose.hold(bone, Quaternion.IDENTITY)
			continue
		var along := (pose.at(_parent[bone]).basis.inverse() * pose.at(&"Chest").basis).orthonormalized()
		pose.hold(bone, Quaternion.IDENTITY.slerp(along.get_rotation_quaternion(), 0.8))
	pose.dressed = true
	var middle := _extent(pose, [], ["Arm", "Hand"]).get_center()
	return pose.move(pose.root - Vector3(middle.x, 0, middle.z), pose.hips)


## The body leaning over [param ahead], more of it the further up, [param fold] of the way to lying on its own knees, the
## face turned out from under it.
func _fold_over(pose: Pose, ahead: Vector3, left: Vector3, fold: float) -> void:
	pose.move(Vector3.ZERO, Vector3.ZERO)
	for bend: Array in [[&"Hips", 42.0, 0.04], [&"Spine", 62.0, 0.1], [&"Chest", 80.0, 0.16], [&"Neck", 96.0, 0.16]]:
		var lean := deg_to_rad(float(bend[1]) * fold)
		var up: Vector3 = Vector3.UP * cos(lean) + ahead * sin(lean) + left * float(bend[2])
		_point(pose, bend[0], up, ahead * cos(lean) - Vector3.UP * sin(lean))
	var bow := deg_to_rad(108.0 * fold)
	_point(pose, &"Head", Vector3.UP * cos(bow) + ahead * sin(bow) + left * 0.3,
		left * 0.75 + ahead * cos(bow) - Vector3.UP * sin(bow))


## On its knees, sitting back over its heels, the lowest of its legs on the ground.
func _legs_under(pose: Pose, ahead: Vector3, left: Vector3) -> void:
	for side: Array in [[&"Left", 1.0], [&"Right", -1.0]]:
		var out: Vector3 = left * float(side[1])
		var thigh: Vector3 = ahead + out * 0.28 - Vector3.UP * 0.45
		var shin: Vector3 = -ahead - out * 0.12 - Vector3.UP * 0.02
		var front := thigh.normalized() - shin.normalized()
		_point(pose, StringName(side[0] + "UpperLeg"), -thigh, front)
		_point(pose, StringName(side[0] + "LowerLeg"), -shin, front)
		_point(pose, StringName(side[0] + "Foot"), Vector3.UP, -ahead)
	var low := _extent(pose, [&"LeftLowerLeg", &"RightLowerLeg", &"LeftUpperLeg", &"RightUpperLeg"], SOFT).position.y
	pose.move(pose.root - Vector3.UP * low, pose.hips)


## [param lying], breathing: hardly, but it does.
func _breathing(time: float, lying: Pose) -> Pose:
	var pose := _between([[0.0, lying, 1.0]], 0.0)
	var breath := 0.5 - 0.5 * cos(TAU * time / 3.4)
	pose.hold(&"Chest", (pose.rotations[&"Chest"] as Quaternion) * Quaternion(Vector3.RIGHT, deg_to_rad(-1.8) * breath))
	pose.hold(&"Neck", (pose.rotations[&"Neck"] as Quaternion) * Quaternion(Vector3.RIGHT, deg_to_rad(1.4) * breath))
	return pose


## How far [param pose] reaches over the ground from the middle of its tile, in Godot units: a point for every voxel's
## width of it further out than [constant LIES_WITHIN], seen from above. Its arms are not counted.
func _lies(pose: Pose) -> PackedVector2Array:
	var found := {}
	for bone: StringName in rig.cells:
		if String(bone).contains("Arm") or String(bone).contains("Hand"):
			continue
		for at in pose.at(bone) * _middles_of(bone):
			if Vector2(at.x, at.z).length() * scale > LIES_WITHIN:
				found[Vector2i(roundi(at.x), roundi(at.z))] = true
	var points := PackedVector2Array()
	for at: Vector2i in found:
		points.append(Vector2(at) * scale)
	return points


## The poses [param fall] goes through on its way to [param lying], each [code][when, pose, how it is come to][/code]: over 1
## speeding up, as something falling does, under 1 slowing down, and 0 easing in and out. A one-shot's fade brings it
## there from whatever it was doing.
func _fall_keys(fall: StringName, lying: Pose) -> Array:
	var over := _on_knees(0.25)
	if fall == &"fall_low":
		return [
			[0.0, _on_knees(-0.12), 1.0], [0.12, _on_knees(-0.42), 0.6], [0.4, over, 1.2],
			[0.72, lying, 2.0], [0.8, _between([[0.0, over, 1.0], [1.0, lying, 1.0]], 0.94), 0.6], [0.92, lying, 1.6],
		]
	var hard := 0.7 if fall == &"fall_back" else -0.7
	return [
		[0.0, _struck(hard * 0.4), 1.0], [0.13, _struck(hard), 0.6], [0.42, _on_knees(-0.35 if hard > 0.0 else 0.1), 1.7],
		[0.72, over, 1.0], [1.05, lying, 2.0], [1.13, _between([[0.0, over, 1.0], [1.0, lying, 1.0]], 0.94), 0.6],
		[1.24, lying, 1.6],
	]


## The way back up from [param lying], on to one knee and then its feet, as [method _fall_keys] has it.
func _rise_keys(with: StringName, lying: Pose) -> Array:
	var stance := &"rifle" if with == &"gun" else &"melee" if with == &"blade" else &"unarmed"
	var knee := _crouch(0.0, stance, false)
	knee.move(knee.root + Vector3(0, 0, 2.0), knee.hips)
	_dress(knee)
	var up := _stand(0.0, stance)
	_dress(up)
	return [[0.0, lying, 1.0], [KNEELS, knee, 0.0], [RISE_FOR, up, 0.0]]


## Where [param keys] are at [param time], as [method _fall_keys] gives them: a pose of its own, between two of theirs.
func _between(keys: Array, time: float) -> Pose:
	var from: Array = keys[-1]
	var to: Array = keys[-1]
	var share := 1.0
	for index in range(1, keys.size()):
		if time <= keys[index][0]:
			from = keys[index - 1]
			to = keys[index]
			var along := clampf((time - float(from[0])) / (float(to[0]) - float(from[0])), 0.0, 1.0)
			var how: float = to[2]
			if how == 0.0:
				share = smoothstep(0.0, 1.0, along)
			elif how >= 1.0:
				share = pow(along, how)
			else:
				share = 1.0 - pow(1.0 - along, 1.0 / how)
			break
	var one: Pose = from[1]
	var other: Pose = to[1]
	var pose := _pose()
	for bone: StringName in _parent:
		pose.rotations[bone] = (one.rotations[bone] as Quaternion).slerp(other.rotations[bone], share).normalized()
	pose.dressed = true
	return pose.move(one.root.lerp(other.root, share), one.hips.lerp(other.hips, share))


## [param pose], lifted if any of the body has gone into the ground on its way between two poses.
func _off_the_ground(pose: Pose) -> Pose:
	var low := minf(_extent(pose, [], SOFT).position.y + 0.3, 0.0)
	return pose.move(pose.root - Vector3.UP * low, pose.hips)


## Struck hard enough to go down, by a hit from the front, or from behind for less than none of [param hard]: the chest
## and the head thrown the way it went, the arms left behind, the knees going.
func _struck(hard: float) -> Pose:
	var pose := _pose()
	var much := absf(hard)
	pose.move(Vector3(0, 0, -1.2 * hard), Vector3(0, -1.4 * much, -1.0 * hard))
	_point(pose, &"Hips", Vector3(0.05, 1, -0.12 * hard), Vector3(0.1, 0, 1))
	_point(pose, &"Spine", Vector3(0.1, 1, -0.32 * hard), Vector3(0.2, 0, 1))
	_point(pose, &"Chest", Vector3(0.16, 1, -0.5 * hard), Vector3(0.34 * much, 0, 1))
	_point(pose, &"Neck", Vector3(0.1, 1, -0.4 * hard), Vector3(0.3 * much, 0, 1))
	_point(pose, &"Head", Vector3(0.2, 1, -0.75 * hard), Vector3(0.4 * much, 0.2, 1))
	_foot(pose, &"Left", _ankle(Vector3(2.2, 0, 1.6)), 8.0, -12.0 * maxf(hard, 0.0))
	_foot(pose, &"Right", _ankle(Vector3(-2.2, 0, -2.6)), -16.0)
	_arms_out(pose, 3.5, 1.0, 4.5 if hard > 0.0 else -3.0)
	_dress(pose)
	return pose


## Dropped to its knees, the body upright for a moment and swaying [param ahead].
func _on_knees(ahead: float) -> Pose:
	var pose := _pose()
	var front := _way(38.0 if ahead > 0.0 else 24.0)
	var left := Vector3.UP.cross(front)
	_point(pose, &"Hips", Vector3.UP + front * ahead * 0.3, front)
	_point(pose, &"Spine", Vector3.UP + front * ahead * 0.8 + left * 0.1, front)
	_point(pose, &"Chest", Vector3.UP + front * ahead * 1.3 + left * 0.16, front)
	_point(pose, &"Neck", Vector3.UP + front * ahead * 1.6 + left * 0.2, front)
	_point(pose, &"Head", Vector3.UP + front * ahead * 2.4 + left * 0.35, front)
	_legs_under(pose, front, left)
	_arms_out(pose, 1.5, -7.0, 1.0 + ahead * 6.0, front)
	_dress(pose)
	return pose


## Both hands [param out] past the shoulders to either side, [param up] and [param ahead] of the chest.
func _arms_out(pose: Pose, out: float, up: float, ahead: float, front := Vector3.BACK) -> void:
	var chest := pose.at(&"Chest").origin
	var left := Vector3.UP.cross(front)
	for side: Array in [[&"Left", 1.0], [&"Right", -1.0]]:
		_hand(pose, side[0],
			chest + left * float(side[1]) * (rig.joints[&"LeftUpperArm"].x + out) + Vector3.UP * up + front * ahead,
			left * float(side[1]) - Vector3.UP * 0.6 - front * 0.4)


## The way [param degrees] round to the left from straight ahead, over the ground.
static func _way(degrees: float) -> Vector3:
	return Vector3(sin(deg_to_rad(degrees)), 0, cos(deg_to_rad(degrees)))


## A palm's place on the ground at [param at].
static func _on_ground(at: Vector3) -> Vector3:
	return Vector3(at.x, 1.1, at.z)


## Turns [param bone] so its top points [param up] and its front as near [param front] as it can.
func _point(pose: Pose, bone: StringName, up: Vector3, front: Vector3) -> void:
	var y := up.normalized()
	var z := (front - y * y.dot(front)).normalized()
	pose.face(bone, Basis(y.cross(z), y, z))


## The box the voxels of [param of] fill in [param pose], in the rig's voxels: of every bone with none given, but those
## with any of [param without] in their names.
func _extent(pose: Pose, of: Array, without: Array = []) -> AABB:
	var low := Vector3.INF
	var high := -Vector3.INF
	for bone: StringName in rig.cells:
		if (not of.is_empty() and not bone in of) \
				or without.any(func(part: String) -> bool: return String(bone).contains(part)):
			continue
		var middles := _middles_of(bone)
		if middles.is_empty():
			continue
		var frame := pose.at(bone)
		var half := (frame.basis.x.abs() + frame.basis.y.abs() + frame.basis.z.abs()) * 0.5
		for at in frame * middles:
			low = low.min(at - half)
			high = high.max(at + half)
	return AABB(low, high - low)


# --- Shields -----------------------------------------------------------------

## Braced behind a raised shield: sunk at the knees, its left side to the front, and what
## it has in its right hand kept behind that, a gun standing up at its side. The shield itself is
## another animation, of the left arm alone ([constant SHIELDS]).
func _guard(time: float, stance: StringName) -> Pose:
	var pose := _pose()
	var breath := sin(TAU * time / 2.4)
	pose.move(Vector3.ZERO, Vector3(0.0, -1.7 + 0.12 * breath, -1.6))
	pose.turn(&"Hips", Vector3(0, -14.0, 0))
	_torso(pose, 10.0 + breath * 0.8, -10.0, 0.0, 0.9)
	pose.turn(&"Head", Vector3(0.0, 12.0, 0))
	_foot(pose, &"Left", _ankle(Vector3(2.0, 0, 2.0)), 2.0)
	_foot(pose, &"Right", _ankle(Vector3(-2.4, 0, -4.4)), -26.0)
	if GUNS.has(stance):
		_gun_at_side(pose, stance)
	else:
		_carry(pose, stance, breath, true)
	return pose


## [param gun] stood up at the right side in the one hand, clear of the head.
func _gun_at_side(pose: Pose, gun: StringName) -> void:
	var held := _held(gun, "hunker").translated(Vector3(-_head_box.end.x - 1.0, 0.0, 0.0))
	_hold(pose, &"Right", pose.at(&"Chest") * held, rifle_grip, Vector3(-1, -0.5, -0.5))


## The same on one knee, as behind low cover.
func _guard_low(time: float, stance: StringName) -> Pose:
	var pose := _pose()
	var breath := sin(TAU * time / 2.8)
	var hips_y: float = 5.0 - rig.joints[&"Hips"].y
	pose.move(Vector3.ZERO, Vector3(-0.4, hips_y + 0.12 * breath, -2.4))
	pose.turn(&"Hips", Vector3(0, -10.0, 0))
	_foot(pose, &"Right", _ankle(Vector3(-2.2, 0.4, -7.0)), -4.0, 55.0, Vector3(0, -1, 0.7))
	_foot(pose, &"Left", _ankle(Vector3(2.0, 0, 0.8)), 6.0)
	_torso(pose, 10.0 + breath, -6.0, 0.0, 0.9)
	var chest := pose.at(&"Chest")
	match stance:
		_ when GUNS.has(stance):
			_gun_at_side(pose, stance)
		&"melee":
			var out := _head_box.end.x + 1.0
			var sword := chest * _item(Vector3(-out, -2.0, 1.5), Vector3(0.1, 0.9, 0.35), Vector3(0, 0, 1))
			_hold(pose, &"Right", sword, sword_grip, Vector3(-1, -0.5, -0.5))
		&"great":
			_great(pose, _sloped(breath, true), true)
		_:
			_hand(pose, &"Right", pose.at(&"RightLowerLeg").origin + Vector3(-0.4, 1.8, 0.4), Vector3(-1, 0, -0.5))
	return pose


## [param shield] held as [param what] of [constant SHIELDS] has it, over the left arm alone.
func _hold_shield(time: float, shield: StringName, what: StringName) -> Pose:
	var pose := _under_shield(what)
	var lift := Vector3(0, 0.15 * sin(TAU * time / 2.4), 0)
	var at := _shield_at((SHIELDS[shield][what] as Vector3) + lift, what)
	_dress(pose)
	at.origin += at.basis.z * _into_shield(pose, at)
	_shield(pose, at)
	return pose


## How far what the model has of its own on its head, its horns and beard, comes through the back
## of a shield held at [param at], in the rig's voxels: how much further out it has to be held.
## The mannequin has nothing there.
func _into_shield(pose: Pose, at: Transform3D) -> float:
	var into := 0.0
	var back := at.affine_inverse()
	for bone in _own:
		var on: StringName = _parent[bone]
		while on != &"" and on != &"Head":
			on = _parent[on]
		if on != &"Head":
			continue
		for place in (back * pose.at(bone)) * _middles_of(bone):
			if absf(place.x) < SHIELD_REACH.x and absf(place.y) < SHIELD_REACH.y:
				into = maxf(into, place.z + 0.5)
	return into


## The middle of each of [param bone]'s voxels, in its own space, in the rig's voxels.
func _middles_of(bone: StringName) -> PackedVector3Array:
	if not _middles.has(bone):
		var middles := PackedVector3Array()
		for cell: Vector3i in rig.cells.get(bone, []):
			middles.append(rig.voxel_corner(cell) / scale + Vector3.ONE * 0.5 - rig.joints[bone])
		_middles[bone] = middles
	return _middles[bone]


## The body a shield is held by, for each way of holding it.
func _under_shield(what: StringName) -> Pose:
	match what:
		&"carry_low":
			return _crouch(0.0, &"unarmed", false)
		&"guard":
			return _guard(0.0, &"unarmed")
		&"guard_low":
			return _guard_low(0.0, &"unarmed")
		&"plant":
			return _hunker(0.0, &"unarmed")
	return _stand(0.0, &"unarmed")


## A shield with the middle of its back at [param middle], turned as it is held for
## [param what]: out to the left at the side, a little to the front, or straight ahead.
func _shield_at(middle: Vector3, what: StringName) -> Transform3D:
	if String(what).begins_with("carry"):
		# As much further out as its shoulders are wider than the mannequin's.
		middle.x += maxf(rig.joints[&"LeftUpperArm"].x - SHOULDER, 0.0)
		return _item(middle, Vector3(0.94, 0.05, 0.34))
	return _item(middle, Vector3(0.05, 0.03, 1.0))


## Puts the shield on the left arm at [param at] in the model's space, the elbow out and
## down behind it.
func _shield(pose: Pose, at: Transform3D) -> void:
	_hold(pose, &"Left", at, shield_grip, Vector3(1.0, -0.8, -0.3))


## Raising the shield it carries on its arm, over the left arm alone: swung round in front
## from its side, punched out to meet what is coming (up at the [code]up[/code] metadata,
## 0.18 s) and drawn in to the guard it is then held in.
func _raise(time: float) -> Pose:
	var pose := _under_shield(&"guard")
	var from := _shield_at(SHIELDS[&"steel"].carry, &"carry")
	var guard: Vector3 = SHIELDS[&"steel"].guard
	var out := _shield_at(guard + Vector3(0.0, 0.8, 1.6), &"guard")
	var to := _shield_at(guard, &"guard")
	var at := from.interpolate_with(out, smoothstep(0.0, 0.18, time))
	_shield(pose, at.interpolate_with(to, smoothstep(0.24, 0.42, time)))
	return pose


## Taking the shield off its back, over the left arm alone, the hand on its gun letting go of
## that: up over the left shoulder for it (it changes places at the [code]swap[/code] metadata,
## 0.15 s), and round in front ([code]up[/code], 0.34 s).
func _take_shield(time: float) -> Pose:
	return _shield_off_back(smoothstep(0.0, 0.15, time), smoothstep(0.15, 0.34, time), time - 0.34)


## Putting it back there: the same the other way round.
func _stow_shield(time: float) -> Pose:
	return _shield_off_back(1.0 - smoothstep(0.28, 0.5, time), 1.0 - smoothstep(0.0, 0.26, time), -1.0)


## The left arm [param back] of the way from the front of the body to the shield on the back,
## then [param round] of the way from there to the guard; [param since] seconds after it is up,
## the push it is put up with.
func _shield_off_back(back: float, round: float, since: float) -> Pose:
	var pose := _under_shield(&"guard")
	var chest := pose.at(&"Chest")
	var push := maxf(1.0 - absf(since) / 0.12, 0.0)
	var to := _shield_at((SHIELDS[&"steel"].guard as Vector3) + Vector3(0, 0.6, 1.4) * push, &"guard")
	if round > 0.0:
		# Out round the side of the head, which is wider than the shoulders.
		var over := _item(chest * Vector3(_head_box.end.x + 2.0, 3.0, -2.5), Vector3(0.8, 0.0, -0.6))
		var side := _item(chest * Vector3(_head_box.end.x + 3.0, 2.0, 3.0), Vector3(0.94, 0.0, 0.34))
		var at := over.interpolate_with(side, minf(round * 2.0, 1.0))
		_shield(pose, at.interpolate_with(to, smoothstep(0.4, 1.0, round)))
		return pose
	var hand := (chest * Vector3(2.4, -1.6, 4.2)).lerp(chest * Vector3(_head_box.end.x + 1.4, 3.6, -3.2), back)
	_hand(pose, &"Left", hand, Vector3(1.0, 0.2, -0.4))
	return pose


## Taking a hit on a raised shield, added to whatever the body is doing: the arm is driven
## in and the shoulders give, less than a hit on the body throws it, and both push back.
func _block(time: float) -> Pose:
	var pose := _pose()
	var jolt := (1.0 - smoothstep(0.05, 0.4, time)) * smoothstep(0.0, 0.04, time)
	pose.turn(&"Spine", Vector3(-7.0 * jolt, 0, 0))
	pose.turn(&"Chest", Vector3(-9.0 * jolt, 7.0 * jolt, 0))
	pose.turn(&"Neck", Vector3(6.0 * jolt, 0, 0))
	pose.turn(&"Head", Vector3(9.0 * jolt, -5.0 * jolt, 0))
	pose.turn(&"LeftUpperArm", Vector3(0, 10.0 * jolt, 6.0 * jolt))
	pose.turn(&"LeftLowerArm", Vector3(0, -8.0 * jolt, 0))
	return pose


## The kick of a shot, added to the aim: the chest jolts back, [param hard] times as far as
## the rifle's, and settles in [param length] seconds. A burst plays it over from the start
## for every round, so a machine gun's shakes.
func _fire(time: float, hard: float, length: float) -> Pose:
	var pose := _pose()
	var kick := (1.0 - smoothstep(0.03, length - 0.02, time)) * smoothstep(0.0, 0.03, time) * hard
	pose.turn(&"Spine", Vector3(-2.5 * kick, 0, 0))
	pose.turn(&"Chest", Vector3(-7.0 * kick, 1.5 * kick, 0))
	pose.turn(&"Neck", Vector3(-2.0 * kick, 0, 0))
	pose.turn(&"Head", Vector3(-3.0 * kick, 0, 0))
	return pose


## Flinching from a hit, added to whatever the body is doing: thrown back by a
## hit from in front ([param way] -1), forward by one from behind (+1).
func _hit(time: float, way: float) -> Pose:
	var pose := _pose()
	var jolt := (1.0 - smoothstep(0.05, 0.42, time)) * smoothstep(0.0, 0.05, time)
	pose.turn(&"Spine", Vector3(16.0 * way * jolt, 0, 6.0 * jolt))
	pose.turn(&"Chest", Vector3(22.0 * way * jolt, 9.0 * jolt, 0))
	pose.turn(&"Neck", Vector3(12.0 * way * jolt, 0, 0))
	pose.turn(&"Head", Vector3(24.0 * way * jolt, -12.0 * jolt, 9.0 * jolt))
	return pose


## Ducking a round that went wide, added to whatever the body is doing.
func _dodge(time: float) -> Pose:
	var pose := _pose()
	var duck := (1.0 - smoothstep(0.1, 0.4, time)) * smoothstep(0.0, 0.08, time)
	pose.turn(&"Spine", Vector3(10.0 * duck, 0, -10.0 * duck))
	pose.turn(&"Chest", Vector3(10.0 * duck, -6.0 * duck, -6.0 * duck))
	pose.turn(&"Neck", Vector3(6.0 * duck, 0, 0))
	pose.turn(&"Head", Vector3(10.0 * duck, 10.0 * duck, -8.0 * duck))
	return pose


## Landing from a fall, added to the stance it lands in: the knees buckle and
## the body comes back up.
func _land(time: float) -> Pose:
	var pose := _pose()
	var squash := (1.0 - smoothstep(0.08, 0.5, time)) * smoothstep(0.0, 0.06, time)
	pose.move(Vector3.ZERO, Vector3(0, -3.6 * squash, -0.8 * squash))
	pose.turn(&"Hips", Vector3(10.0 * squash, 0, 0))
	pose.turn(&"Spine", Vector3(12.0 * squash, 0, 0))
	pose.turn(&"Chest", Vector3(8.0 * squash, 0, 0))
	pose.turn(&"Head", Vector3(-10.0 * squash, 0, 0))
	pose.turn(&"LeftUpperLeg", Vector3(-48.0 * squash, 0, 0))
	pose.turn(&"RightUpperLeg", Vector3(-48.0 * squash, 0, 0))
	pose.turn(&"LeftLowerLeg", Vector3(80.0 * squash, 0, 0))
	pose.turn(&"RightLowerLeg", Vector3(80.0 * squash, 0, 0))
	pose.turn(&"LeftFoot", Vector3(-38.0 * squash, 0, 0))
	pose.turn(&"RightFoot", Vector3(-38.0 * squash, 0, 0))
	return pose


## Reeling, stunned, added to whatever the body is doing: the knees go, the body rolls round
## over them once and the head after it, and it comes back up.
func _stagger(time: float) -> Pose:
	var pose := _pose()
	var reel := smoothstep(0.0, 0.12, time) * (1.0 - smoothstep(0.55, 1.1, time))
	var round := TAU * time / 0.8
	pose.move(Vector3.ZERO, Vector3(1.3 * sin(round) * reel, -1.6 * reel, -0.6 * reel))
	pose.turn(&"Hips", Vector3(5.0 * reel, 0, -5.0 * sin(round) * reel))
	pose.turn(&"Spine", Vector3((7.0 + 5.0 * cos(round)) * reel, 0, 9.0 * sin(round) * reel))
	pose.turn(&"Chest", Vector3((5.0 + 5.0 * cos(round)) * reel, -8.0 * reel, 8.0 * sin(round) * reel))
	pose.turn(&"Neck", Vector3(8.0 * reel, 0, 0))
	pose.turn(&"Head", Vector3((12.0 + 10.0 * cos(round + 0.6)) * reel, 0, 18.0 * sin(round + 0.6) * reel))
	_buckle(pose, 20.0 * reel, 8.0 * sin(round) * reel)
	return pose


## Rocked by a blow from a melee weapon, added to whatever the body is doing, harder than a round
## rocks it: thrown over to its left ([param way] 1) or its right (-1), the way the blade went, the
## head whipping after the shoulders; or beaten down on to its knees' bend (0) by one from above.
func _rocked(time: float, way: float) -> Pose:
	var pose := _pose()
	var knock := smoothstep(0.0, 0.05, time) * (1.0 - smoothstep(0.1, 0.5, time))
	# The head a moment behind, and past it.
	var whip := smoothstep(0.02, 0.1, time) * (1.0 - smoothstep(0.16, 0.5, time))
	if is_zero_approx(way):
		pose.move(Vector3.ZERO, Vector3(0, -2.2 * knock, -2.4 * knock))
		pose.turn(&"Hips", Vector3(6.0 * knock, 0, 0))
		pose.turn(&"Spine", Vector3(11.0 * knock, 0, 0))
		pose.turn(&"Chest", Vector3(10.0 * knock, 0, 0))
		pose.turn(&"Neck", Vector3(7.0 * whip, 0, 0))
		pose.turn(&"Head", Vector3(16.0 * whip, 0, 5.0 * whip))
		_buckle(pose, 24.0 * knock, 0.0)
		return pose
	pose.move(Vector3.ZERO, Vector3(1.6 * way * knock, -1.0 * knock, -1.2 * knock))
	pose.turn(&"Hips", Vector3(-3.0 * knock, 8.0 * way * knock, -5.0 * way * knock))
	pose.turn(&"Spine", Vector3(-6.0 * knock, 11.0 * way * knock, -9.0 * way * knock))
	pose.turn(&"Chest", Vector3(-6.0 * knock, 13.0 * way * knock, -9.0 * way * knock))
	pose.turn(&"Neck", Vector3(0, 8.0 * way * whip, -6.0 * way * whip))
	pose.turn(&"Head", Vector3(-8.0 * whip, 15.0 * way * whip, -13.0 * way * whip))
	_buckle(pose, 12.0 * knock, 8.0 * way * knock)
	return pose


## Swaying back out of the way of a melee weapon that goes by, added to whatever the body is doing:
## the hips and shoulders back, the chin in, the knees giving.
func _sway(time: float) -> Pose:
	var pose := _pose()
	var back := smoothstep(0.0, 0.09, time) * (1.0 - smoothstep(0.17, 0.5, time))
	pose.move(Vector3.ZERO, Vector3(-0.8 * back, -1.0 * back, -2.4 * back))
	pose.turn(&"Hips", Vector3(-4.0 * back, -6.0 * back, 0))
	pose.turn(&"Spine", Vector3(-13.0 * back, -6.0 * back, 5.0 * back))
	pose.turn(&"Chest", Vector3(-13.0 * back, -6.0 * back, 5.0 * back))
	pose.turn(&"Neck", Vector3(6.0 * back, 4.0 * back, 0))
	pose.turn(&"Head", Vector3(12.0 * back, 6.0 * back, -6.0 * back))
	_buckle(pose, 15.0 * back, -5.0 * back)
	return pose


## Knocked back off its feet's hold, added to whatever the body is doing as it slides: folded
## over the blow, the hips driven back, the legs trailing.
func _shove(time: float) -> Pose:
	var pose := _pose()
	var knock := smoothstep(0.0, 0.06, time) * (1.0 - smoothstep(0.26, 0.55, time))
	pose.move(Vector3.ZERO, Vector3(0, -1.8 * knock, -2.4 * knock))
	pose.turn(&"Hips", Vector3(8.0 * knock, 0, 0))
	pose.turn(&"Spine", Vector3(14.0 * knock, 0, 0))
	pose.turn(&"Chest", Vector3(12.0 * knock, 6.0 * knock, 0))
	pose.turn(&"Neck", Vector3(6.0 * knock, 0, 0))
	pose.turn(&"Head", Vector3(14.0 * knock, 0, 0))
	_buckle(pose, 26.0 * knock, 0.0)
	return pose


## The knees bent [param bend] degrees with the feet kept flat, one more than the other by
## [param apart], for a reaction that is added to a stance.
func _buckle(pose: Pose, bend: float, apart: float) -> void:
	for side: Array in [[&"Left", 1.0], [&"Right", -1.0]]:
		var by: float = bend + apart * side[1]
		pose.turn(StringName(side[0] + "UpperLeg"), Vector3(-by, 0, 0))
		pose.turn(StringName(side[0] + "LowerLeg"), Vector3(by * 1.8, 0, 0))
		pose.turn(StringName(side[0] + "Foot"), Vector3(-by * 0.8, 0, 0))
