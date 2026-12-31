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
const SHIELD_POSES: Array[StringName] = [&"carry", &"carry_low", &"guard", &"guard_low", &"plant"]
## The ways a melee weapon is swung, each a guard it is held in while a strike is lined up
## ([code]ready_axe[/code] and the rest), a draw from the back and a stow into that guard, and
## the blow itself, which [constant BLADES] fits to each weapon:
##
## - [code]stance[/code]: how it is carried the rest of the time, [code]melee[/code] in the one
##   hand or [code]great[/code] in both.
## - [code]body[/code]: the body through the blow, a key each of [code][time, (forward, twist to
##   the left, lean)][/code]; forward is a share of the weapon's own lunge.
## - [code]weapon[/code]: the weapon, a key each of [code][time, its grip, the way it points, the
##   way its striking side faces][/code], in the chest's space. The first is the guard, and
##   the last is that again.
## - [code]impact[/code]: when the blow lands, and [code]swing[/code] when it is heard to come
##   round.
## - [code]sweep[/code]: which way the weapon is going as it lands, across the ground and up in
##   the figure's own space: the way blood is thrown and the dead are knocked.
##
## An arm is 8 voxels from the shoulder to the palm, and the head is wider than the shoulders,
## so everything a weapon does it does out by the right side of the head or in front of the
## face, with the hands of a two-handed one close together ([constant HANDS_APART]).
const SWINGS := {
	# A cut down across the body from the right shoulder, stepping into it.
	&"sword": {
		"stance": &"melee", "impact": 0.27, "swing": 0.13, "sweep": Vector3(0.75, -0.45, 0.3),
		"body": [
			[0.00, Vector3(0.0, 12.0, 6.0)], [0.14, Vector3(-0.3, 30.0, 0.0)], [0.27, Vector3(1.0, -28.0, 20.0)],
			[0.42, Vector3(1.1, -38.0, 24.0)], [0.75, Vector3(0.0, 12.0, 6.0)],
		],
		"weapon": [
			[0.00, Vector3(-5.2, 4.0, 2.5), Vector3(-0.15, 0.85, -0.5), Vector3(0, 0.5, 1)],
			[0.14, Vector3(-6.5, 7.0, -1.5), Vector3(0.1, 0.4, -0.91), Vector3(0, 1, 0.4)],
			[0.27, Vector3(0.0, -0.5, 6.0), Vector3(0.55, -0.45, 0.7), Vector3(0.5, -0.8, -0.1)],
			[0.42, Vector3(1.0, -2.5, 3.5), Vector3(0.75, -0.6, 0.25), Vector3(0.3, -0.6, -0.7)],
			[0.58, Vector3(-6.0, 1.0, 4.5), Vector3(-0.2, 0.3, 0.93), Vector3(0, 1, -0.3)],
			[0.75, Vector3(-5.2, 4.0, 2.5), Vector3(-0.15, 0.85, -0.5), Vector3(0, 0.5, 1)],
		],
	},
	# A flat sweep from the right side round to the left, through everyone in front.
	&"axe": {
		"stance": &"melee", "impact": 0.32, "swing": 0.17, "sweep": Vector3(0.95, -0.1, 0.2),
		"body": [
			[0.00, Vector3(0.0, 16.0, 6.0)], [0.18, Vector3(-0.3, 42.0, 2.0)], [0.32, Vector3(1.0, -16.0, 14.0)],
			[0.45, Vector3(1.1, -44.0, 16.0)], [0.82, Vector3(0.0, 16.0, 6.0)],
		],
		"weapon": [
			[0.00, Vector3(-6.2, 1.0, 4.0), Vector3(-0.4, 0.85, 0.25), Vector3(0.25, 0.0, 1)],
			[0.18, Vector3(-8.0, 2.5, -1.0), Vector3(-0.8, 0.25, -0.5), Vector3(-0.55, 0.1, 0.85)],
			[0.25, Vector3(-6.0, 1.4, 5.0), Vector3(-0.65, 0.05, 0.75), Vector3(0.75, 0, 0.65)],
			[0.32, Vector3(-1.0, 1.6, 6.8), Vector3(0.25, 0.2, 0.95), Vector3(1, 0, -0.25)],
			[0.45, Vector3(1.6, 0.6, 5.0), Vector3(0.97, 0.08, 0.1), Vector3(0.1, 0, -1)],
			[0.64, Vector3(-4.5, -0.5, 5.8), Vector3(-0.1, 0.45, 0.88), Vector3(0.1, -0.9, 0.4)],
			[0.82, Vector3(-6.2, 1.0, 4.0), Vector3(-0.4, 0.85, 0.25), Vector3(0.25, 0.0, 1)],
		],
	},
	# Up over the shoulder and straight down.
	&"hammer": {
		"stance": &"melee", "impact": 0.38, "swing": 0.22, "sweep": Vector3(0.1, -0.75, 0.65),
		"body": [
			[0.00, Vector3(0.0, 14.0, 4.0)], [0.22, Vector3(-0.4, 24.0, -10.0)], [0.38, Vector3(1.0, -14.0, 24.0)],
			[0.52, Vector3(1.0, -18.0, 28.0)], [0.9, Vector3(0.0, 14.0, 4.0)],
		],
		"weapon": [
			[0.00, Vector3(-6.2, 4.2, 3.2), Vector3(-0.2, 0.9, -0.25), Vector3(0, 0.25, 1)],
			[0.22, Vector3(-6.8, 8.0, -1.2), Vector3(-0.1, 0.3, -0.95), Vector3(0, 1, 0.3)],
			[0.31, Vector3(-6.0, 7.0, 4.2), Vector3(0.0, 0.95, 0.3), Vector3(0, -0.3, 1)],
			[0.38, Vector3(-2.4, 2.2, 6.8), Vector3(0.12, 0.45, 0.9), Vector3(0, -0.9, 0.45)],
			[0.52, Vector3(-1.6, -1.6, 6.2), Vector3(0.15, -0.05, 0.98), Vector3(0, -1, -0.05)],
			[0.72, Vector3(-6.0, 0.6, 5.0), Vector3(-0.1, 0.45, 0.88), Vector3(0, -0.88, 0.45)],
			[0.90, Vector3(-6.2, 4.2, 3.2), Vector3(-0.2, 0.9, -0.25), Vector3(0, 0.25, 1)],
		],
	},
	# A great cut down from the shoulder with the whole body behind it.
	&"greatsword": {
		"stance": &"great", "impact": 0.46, "swing": 0.28, "sweep": Vector3(0.8, -0.35, 0.35),
		"body": [
			[0.00, Vector3(0.0, 14.0, 4.0)], [0.26, Vector3(-0.4, 40.0, -6.0)], [0.46, Vector3(1.0, -18.0, 18.0)],
			[0.62, Vector3(1.1, -46.0, 20.0)], [1.15, Vector3(0.0, 14.0, 4.0)],
		],
		"weapon": [
			[0.00, Vector3(-3.6, 1.8, 4.6), Vector3(-0.62, 0.74, -0.25), Vector3(0.3, 0.3, 1)],
			[0.26, Vector3(-4.6, 2.8, 3.6), Vector3(-0.8, 0.45, -0.4), Vector3(0, 0.8, 0.6)],
			[0.37, Vector3(-3.6, 2.4, 5.4), Vector3(-0.55, 0.6, 0.6), Vector3(0.6, -0.4, 0.8)],
			[0.46, Vector3(-0.8, 0.8, 6.8), Vector3(0.3, 0.12, 0.95), Vector3(0.75, -0.65, -0.2)],
			[0.62, Vector3(0.8, -1.0, 5.0), Vector3(0.93, -0.08, 0.3), Vector3(0.2, -0.4, -0.9)],
			[0.88, Vector3(-2.0, 0.0, 6.0), Vector3(-0.1, 0.65, 0.75), Vector3(0.1, -0.75, 0.65)],
			[1.15, Vector3(-3.6, 1.8, 4.6), Vector3(-0.62, 0.74, -0.25), Vector3(0.3, 0.3, 1)],
		],
	},
	# A sweep as flat as the axe's, wider and slower, the body turning right round with it.
	&"great_axe": {
		"stance": &"great", "impact": 0.5, "swing": 0.3, "sweep": Vector3(0.97, -0.05, 0.2),
		"body": [
			[0.00, Vector3(0.0, 18.0, 6.0)], [0.30, Vector3(-0.5, 58.0, 2.0)], [0.50, Vector3(1.0, -6.0, 14.0)],
			[0.66, Vector3(1.0, -54.0, 16.0)], [1.2, Vector3(0.0, 18.0, 6.0)],
		],
		"weapon": [
			[0.00, Vector3(-4.0, 1.2, 4.6), Vector3(-0.7, 0.68, -0.15), Vector3(0.2, 0.2, 1)],
			[0.30, Vector3(-5.2, 1.4, 4.4), Vector3(-0.9, 0.12, -0.35), Vector3(-0.35, 0, 0.9)],
			[0.40, Vector3(-4.0, 1.0, 5.8), Vector3(-0.75, 0.05, 0.65), Vector3(0.65, 0, 0.75)],
			[0.50, Vector3(-0.8, 1.2, 6.8), Vector3(0.12, 0.16, 0.98), Vector3(1, 0, -0.12)],
			[0.66, Vector3(0.9, 0.4, 5.2), Vector3(0.96, 0.08, 0.22), Vector3(0.2, 0, -1)],
			[0.92, Vector3(-1.8, -0.4, 6.0), Vector3(-0.1, 0.6, 0.8), Vector3(0.1, -0.8, 0.6)],
			[1.20, Vector3(-4.0, 1.2, 4.6), Vector3(-0.7, 0.68, -0.15), Vector3(0.2, 0.2, 1)],
		],
	},
	# Heaved up past the head and brought down on top of them.
	&"great_hammer": {
		"stance": &"great", "impact": 0.6, "swing": 0.4, "sweep": Vector3(0.05, -0.8, 0.6),
		"body": [
			[0.00, Vector3(0.0, 14.0, 4.0)], [0.36, Vector3(-0.6, 26.0, -16.0)], [0.60, Vector3(1.0, -6.0, 28.0)],
			[0.80, Vector3(1.0, -8.0, 34.0)], [1.35, Vector3(0.0, 14.0, 4.0)],
		],
		"weapon": [
			[0.00, Vector3(-3.6, 1.6, 4.6), Vector3(-0.62, 0.76, -0.15), Vector3(0.2, 0.2, 1)],
			[0.36, Vector3(-4.6, 5.4, 5.0), Vector3(-0.72, 0.5, -0.48), Vector3(-0.1, 0.8, 0.6)],
			[0.49, Vector3(-2.6, 4.4, 6.6), Vector3(-0.3, 0.9, 0.3), Vector3(0.1, -0.3, 0.95)],
			[0.60, Vector3(-0.9, 1.8, 6.8), Vector3(0.05, 0.5, 0.87), Vector3(0, -0.87, 0.5)],
			[0.80, Vector3(-0.6, -0.8, 6.4), Vector3(0.08, 0.05, 1.0), Vector3(0, -1, 0.05)],
			[1.06, Vector3(-1.8, -0.4, 6.2), Vector3(-0.1, 0.55, 0.83), Vector3(0, -0.83, 0.55)],
			[1.35, Vector3(-3.6, 1.6, 4.6), Vector3(-0.62, 0.76, -0.15), Vector3(0.2, 0.2, 1)],
		],
	},
}
## The melee weapons a character can hold, by [member Weapon.hold], and how each is swung: in
## which of the ways of [constant SWINGS]; how far it steps into the blow, in voxels, less the
## longer the weapon, or its head would come down past whoever is struck; and how long it takes
## over it, the way's own time being 1. A [code]strike_...[/code] clip is made for each.
const BLADES := {
	&"shortsword": {"swing": &"sword", "lunge": 5.0, "pace": 1.0},
	&"longsword": {"swing": &"sword", "lunge": 1.0, "pace": 1.2},
	&"greatsword": {"swing": &"greatsword", "lunge": -2.0, "pace": 1.0},
	&"handaxe": {"swing": &"axe", "lunge": 3.5, "pace": 0.95},
	&"battle_axe": {"swing": &"axe", "lunge": -0.5, "pace": 1.15},
	&"great_axe": {"swing": &"great_axe", "lunge": -2.0, "pace": 1.0},
	&"light_hammer": {"swing": &"hammer", "lunge": 3.5, "pace": 0.9},
	&"warhammer": {"swing": &"hammer", "lunge": -2.0, "pace": 1.1},
	&"great_hammer": {"swing": &"great_hammer", "lunge": -2.0, "pace": 1.0},
}
## Turning a blow aside, a clip for each of the ways of [constant SWINGS]
## ([code]parry_sword[/code] and the rest), for a weapon in one hand ([code]melee[/code]) and in both
## ([code]great[/code]): keys as those of a swing are, between the guard it starts from and ends in
## ([constant PARRY_FOR] seconds in all). The weapon is brought up across in front of the face by
## [constant PARRY_UP], where the blow meets it at [constant PARRY_MEETS]; it gives with that, and throws it
## off to the side.
const PARRIES := {
	&"melee": {
		"body": [
			[0.14, Vector3(-0.8, 16.0, -5.0)], [0.24, Vector3(-0.8, 16.0, -5.0)], [0.31, Vector3(-1.4, 26.0, -9.0)],
			[0.46, Vector3(-0.4, -6.0, 4.0)],
		],
		"weapon": [
			[0.14, Vector3(-5.6, 3.4, 6.6), Vector3(0.95, 0.3, 0.15), Vector3(0, -0.3, 1)],
			[0.24, Vector3(-5.6, 3.4, 6.6), Vector3(0.95, 0.3, 0.15), Vector3(0, -0.3, 1)],
			[0.31, Vector3(-6.2, 4.2, 5.2), Vector3(0.88, 0.5, -0.05), Vector3(0, -0.3, 1)],
			[0.46, Vector3(-3.6, 1.0, 7.0), Vector3(0.6, 0.35, 0.72), Vector3(0.7, 0.2, -0.6)],
		],
	},
	&"great": {
		"body": [
			[0.14, Vector3(-0.8, 14.0, -5.0)], [0.24, Vector3(-0.8, 14.0, -5.0)], [0.31, Vector3(-1.4, 24.0, -9.0)],
			[0.46, Vector3(-0.4, -4.0, 4.0)],
		],
		"weapon": [
			[0.14, Vector3(-2.6, 3.2, 6.6), Vector3(0.86, 0.5, 0.1), Vector3(0, -0.2, 1)],
			[0.24, Vector3(-2.6, 3.2, 6.6), Vector3(0.86, 0.5, 0.1), Vector3(0, -0.2, 1)],
			[0.31, Vector3(-3.0, 3.8, 5.4), Vector3(0.78, 0.62, -0.05), Vector3(0, -0.2, 1)],
			[0.46, Vector3(-1.6, 1.4, 6.6), Vector3(0.35, 0.6, 0.72), Vector3(0.7, 0.2, -0.6)],
		],
	},
}
const PARRY_UP := 0.14
const PARRY_MEETS := 0.24
const PARRY_FOR := 0.75
## How far down the haft from the right hand the left one is, in voxels, on a weapon held in
## both.
const HANDS_APART := 4.0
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
	&"toss_medkit", &"point_out",
]
## Added to whatever the base pose is doing, as a change to it:
## [code]react[/code] in the tree. These key only the bones they move.
const REACTS: Array[StringName] = [
	&"fire_rifle", &"hit_front", &"hit_back", &"dodge", &"land",
	&"fire_pistol", &"fire_shotgun", &"fire_sniper", &"fire_lmg", &"fire_hmg", &"block",
	&"stagger", &"shove",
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
	for entry: Array in VoxelRig.BONES:
		_parent[entry[0]] = entry[1]
		_rest[entry[0]] = rig.joints[entry[0]] - (rig.joints[entry[1]] if entry[1] != &"" else Vector3.ZERO)
	for side: StringName in [&"Left", &"Right"]:
		var hand := StringName(side + "Hand")
		_palm[side] = rig.bone_box(hand).get_center() / scale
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
	# across the body, or ahead of it at its side, the forearm has the shield upright.
	shield_grip = Transform3D(
		Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP), (_palm[&"Left"] as Vector3) + Vector3(-1.0, 1.4, 0.0))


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
		library.add_animation(StringName("crouch_%s" % stance), _loop(2.8, _crouch.bind(stance, false)))
		library.add_animation(StringName("wall_%s" % stance), _loop(2.6, _wall.bind(stance)))
		library.add_animation(StringName("hunker_%s" % stance), _loop(3.2, _hunker.bind(stance)))
		for lean: Array in LEANS:
			library.add_animation(StringName("wall_lean_%s_%s" % [lean[0], stance]), _lean(2.6, _wall.bind(stance, lean[1])))
			library.add_animation(StringName("crouch_lean_%s_%s" % [lean[0], stance]), _lean(2.8, _crouch.bind(stance, false, lean[1])))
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
		library.add_animation(StringName("overwatch_crouch_%s" % gun), _loop(4.0, _crouch.bind(gun, true)))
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
		var parry := _once(PARRY_FOR, _parry.bind(way))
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
	return library


## The blow of the melee weapon held as [param blade], with what [code]CharacterModel[/code]
## needs to know of it: when it lands and is heard, which way it sweeps, and the guard and the
## stance it is held in the rest of the time.
func _strike_clip(blade: StringName) -> Animation:
	var way: Dictionary = SWINGS[BLADES[blade].swing]
	var pace: float = BLADES[blade].pace
	var keys: Array = way.body
	var strike := _once(float(keys[-1][0]) * pace, _strike.bind(blade))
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
	for bone in LEGS:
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
	for bone in ARMS_AND_HEAD:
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
	for bone in LEFT_ARM:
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
func _once(length: float, pose_at: Callable, only: Array[StringName] = []) -> Animation:
	return _sample(length, pose_at, only)


func _sample(length: float, pose_at: Callable, only: Array[StringName]) -> Animation:
	var animation := Animation.new()
	animation.length = length
	var bones: Array[StringName] = []
	for entry: Array in VoxelRig.BONES:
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
	var frames := maxi(ceili(length * FPS), 1)
	var last := {}
	for frame in frames + 1:
		var time := length * frame / frames
		var pose: Pose = pose_at.call(time)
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


# --- Poses -------------------------------------------------------------------

## A pose being built: every bone's rotation from its parent, and how far the
## root and the hips are moved from where they rest.
class Pose:
	var rotations := {}
	var root := Vector3.ZERO
	var hips := Vector3.ZERO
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
	pose.reach(StringName(side + "UpperArm"), StringName(side + "LowerArm"), StringName(side + "Hand"),
		palm, pole, ELBOW_LEFT if side == &"Left" else ELBOW_RIGHT, _palm[side], basis)


## Puts a prop held by [param side]'s hand at [param item] (its grip, turned as
## it stands) in the model's space, through [param grip].
func _hold(pose: Pose, side: StringName, item: Transform3D, grip: Transform3D, pole: Vector3) -> void:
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
## ([constant SWINGS]).
func _ready(time: float, way: StringName) -> Pose:
	var swing: Dictionary = SWINGS[way]
	return _swinging(swing, swing.body[0][1], swing.weapon[0].slice(1), sin(TAU * time / 2.0))


## The blow of the melee weapon held as [param blade], [param time] into it: drawn back, brought
## round or down with the body behind it, and recovered to the guard.
func _strike(time: float, blade: StringName) -> Pose:
	var swing: Dictionary = SWINGS[BLADES[blade].swing]
	var at: float = time / float(BLADES[blade].pace)
	var body: Vector3 = _keyed(swing.body, at)
	body.x *= absf(BLADES[blade].lunge) if body.x < 0.0 else float(BLADES[blade].lunge)
	var held: Array = []
	for part in [1, 2, 3]:
		held.append(_keyed(swing.weapon.map(func(key: Array) -> Array: return [key[0], key[part]]), at))
	return _swinging(swing, body, held, 0.0)


## Turning a blow aside with a melee weapon swung in [param way], [param time] into it
## ([constant PARRIES]).
func _parry(time: float, way: StringName) -> Pose:
	var swing: Dictionary = SWINGS[way]
	var turned: Dictionary = PARRIES[swing.stance]
	var guard: Array = swing.weapon[0].slice(1)
	var body: Array = [[0.0, swing.body[0][1]]] + turned.body + [[PARRY_FOR, swing.body[0][1]]]
	var weapon: Array = [[0.0] + guard] + turned.weapon + [[PARRY_FOR] + guard]
	var held: Array = []
	for part in [1, 2, 3]:
		held.append(_keyed(weapon.map(func(key: Array) -> Array: return [key[0], key[part]]), time))
	return _swinging(swing, _keyed(body, time), held, 0.0)


## The body and a melee weapon at a moment of a swing: [param body] as a key of
## [constant SWINGS] has it, but its lunge in voxels, and [param held] the weapon's grip, the way
## it points and the way its striking side faces.
func _swinging(swing: Dictionary, body: Vector3, held: Array, breath: float) -> Pose:
	var pose := _pose()
	var root := Vector3(0, 0, body.x)
	pose.move(root, Vector3(0.0, -1.6 + 0.12 * breath - maxf(body.x, 0.0) * 0.15, 0.0))
	pose.turn(&"Hips", Vector3(0, body.y * 0.35, 0))
	_torso(pose, body.z + breath, body.y * 0.65, 0.0, 0.5)
	pose.turn(&"Head", Vector3(-4.0, -body.y * 0.25, 0))
	# The feet stay where they were planted while the root lunges over them,
	# but for the front foot, which steps into the blow.
	var step := clampf(body.x, 0.0, 5.0)
	_foot(pose, &"Left", _ankle(Vector3(2.4, 0, 2.6 + step * 0.4)) - root, 8.0)
	_foot(pose, &"Right", _ankle(Vector3(-2.2, 0, -2.4)) - root, -24.0)
	var item := _item(held[0] + Vector3(0, breath * 0.3, 0), (held[1] as Vector3).normalized(), held[2])
	if swing.stance == &"great":
		_great(pose, item)
		return pose
	var chest := pose.at(&"Chest")
	_hold(pose, &"Right", chest * item, sword_grip, Vector3(-1, -0.6, -0.4))
	_hand(pose, &"Left", chest * Vector3(3.0, -0.5 + breath * 0.2, 4.5 - body.y * 0.05), Vector3(1, -1, -0.2))
	return pose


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
	_shield(pose, _shield_at((SHIELDS[shield][what] as Vector3) + lift, what))
	return pose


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
