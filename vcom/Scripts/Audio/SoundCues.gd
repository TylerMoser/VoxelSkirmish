## Every sound the game can make, by name: how loud it is, how much it varies, and how
## many of it may sound at once. Which files a name has is a matter of which there are:
## [code]Audio/<folder>/<name>.ogg[/code], or [code]<name>_1.ogg[/code],
## [code]<name>_2.ogg[/code] and on, one of them picked each time, so a variation is
## added or taken away without touching any code. The folder is also the bus, and so the
## volume slider, it plays on.
##
## The files are all levelled alike (Docs/SOUND.md, "Making a file"), so the decibels
## here are the whole mix. Those marked as waiting are for gear the game does not have
## yet: naming their family on the item ([member Weapon.sound], [member Armor.sound]) is
## all it takes to hear them.
class_name SoundCues

const FOLDER := "res://Audio"

const BUSES := {
	"Effects": SoundBuses.EFFECTS, "Interface": SoundBuses.INTERFACE,
	"Voices": SoundBuses.VOICES, "Ambience": SoundBuses.AMBIENCE,
}

## The voices a unit may have, each a [code]_hurt[/code], a [code]_death[/code] and an
## [code]_effort[/code] ([method Sounds.voice_of]).
const SPEAKERS: Array[StringName] = [&"man_1", &"woman_1", &"man_2", &"woman_2", &"man_3", &"woman_3"]

## By folder, then by name: decibels, how far its pitch strays either way (a share of
## it), the most of it at once, and the least seconds from one to the next.
const CUES := {
	"Effects": {
		# Guns. A family is <name>_shot and <name>_reload.
		&"rifle_shot": [4.0, 0.04, 4, 0.0],
		&"rifle_reload": [-6.0, 0.03, 3, 0.0],
		&"pistol_shot": [2.0, 0.04, 4, 0.0],
		&"pistol_reload": [-7.0, 0.03, 3, 0.0],
		&"shotgun_shot": [5.0, 0.04, 4, 0.0],
		&"shotgun_reload": [-6.0, 0.03, 3, 0.0],
		&"shotgun_pump": [-7.0, 0.03, 3, 0.0],
		&"sniper_shot": [5.0, 0.03, 4, 0.0],
		&"sniper_reload": [-6.0, 0.03, 3, 0.0],
		&"lmg_shot": [4.0, 0.03, 4, 0.0],
		&"lmg_reload": [-5.0, 0.03, 3, 0.0],
		&"hmg_shot": [6.0, 0.03, 4, 0.0],
		&"hmg_reload": [-4.0, 0.03, 3, 0.0],
		# Blades and the rest. A family is <name>_swing and <name>_hit.
		&"sword_light_swing": [-6.0, 0.06, 3, 0.0],
		&"sword_light_hit": [0.0, 0.05, 3, 0.0],
		&"sword_heavy_swing": [-4.0, 0.06, 3, 0.0],
		&"sword_heavy_hit": [2.0, 0.05, 3, 0.0],
		&"axe_light_swing": [-6.0, 0.06, 3, 0.0],
		&"axe_light_hit": [0.0, 0.05, 3, 0.0],
		&"axe_heavy_swing": [-4.0, 0.06, 3, 0.0],
		&"axe_heavy_hit": [2.0, 0.05, 3, 0.0],
		&"hammer_light_swing": [-6.0, 0.06, 3, 0.0],
		&"hammer_light_hit": [0.0, 0.05, 3, 0.0],
		&"hammer_heavy_swing": [-4.0, 0.06, 3, 0.0],
		&"hammer_heavy_hit": [2.0, 0.05, 3, 0.0],
		# What a hit lands on, and what is worn: <name>_hit and <name>_move.
		&"body_hit": [-2.0, 0.07, 4, 0.03],
		# Over the hit itself: a critical one, and whoever it stuns.
		&"critical": [-1.0, 0.05, 2, 0.1],
		&"stun": [-8.0, 0.04, 2, 0.1],
		# Somebody marked, over the shot that marks them too.
		&"mark": [-6.0, 0.02, 2, 0.1],
		# Somebody taking aim.
		&"aim": [-7.0, 0.03, 2, 0.1],
		# Somebody throwing everything into their attacks.
		&"all_out": [-5.0, 0.03, 2, 0.1],
		&"armor_light_hit": [-5.0, 0.06, 4, 0.03],
		&"armor_light_move": [-12.0, 0.06, 3, 0.05],
		&"armor_heavy_hit": [-3.0, 0.06, 4, 0.03],
		&"armor_heavy_move": [-11.0, 0.06, 3, 0.05],
		# Shields: the wooden ones, the bash and the breaks are waiting.
		&"shield_raise": [-9.0, 0.05, 3, 0.0],
		&"shield_wood_block": [0.0, 0.05, 3, 0.0],
		&"shield_wood_break": [1.0, 0.05, 3, 0.0],
		&"shield_metal_block": [-1.0, 0.05, 3, 0.0],
		&"shield_metal_break": [0.0, 0.05, 3, 0.0],
		&"shield_bash": [1.0, 0.05, 3, 0.0],
		&"grenade_pin": [-10.0, 0.04, 2, 0.0],
		&"grenade_throw": [-6.0, 0.06, 2, 0.0],
		&"explosion": [6.0, 0.05, 3, 0.0],
		&"medkit_open": [-9.0, 0.05, 2, 0.0],
		&"medkit_heal": [-6.0, 0.03, 2, 0.0],
		&"stabilize": [-5.0, 0.03, 2, 0.0],
		&"put_together": [-6.0, 0.05, 2, 0.0],
		# Units on the move. Only grass is walked on so far.
		&"step_grass": [-13.0, 0.1, 8, 0.03],
		&"step_dirt": [-13.0, 0.1, 8, 0.03],  # waiting
		&"step_stone": [-13.0, 0.1, 8, 0.03],  # waiting
		&"step_wood": [-12.0, 0.1, 8, 0.03],  # waiting
		&"fall": [-12.0, 0.08, 3, 0.05],
		&"land": [-5.0, 0.08, 4, 0.03],
		&"body_fall": [-6.0, 0.06, 4, 0.04],
		# The ground and what stands on it: <Destruction.sound>_hit and _break.
		&"wood_hit": [-3.0, 0.08, 4, 0.03],
		&"wood_break": [0.0, 0.08, 5, 0.05],
		&"stone_hit": [-3.0, 0.08, 4, 0.03],
		&"stone_break": [0.0, 0.08, 5, 0.05],
		&"dirt_hit": [-4.0, 0.08, 4, 0.03],
		&"dirt_break": [-2.0, 0.08, 4, 0.06],
		&"grass_hit": [-7.0, 0.08, 4, 0.03],
		&"grass_break": [-6.0, 0.08, 4, 0.05],
		&"glass_break": [-1.0, 0.07, 4, 0.05],
		&"block_land": [-2.0, 0.08, 4, 0.05],
		&"coin_appear": [-13.0, 0.05, 4, 0.05],
		&"coin_pickup": [-7.0, 0.05, 4, 0.05],
	},
	"Voices": {
		&"man_1_hurt": [-5.0, 0.05, 2, 0.05], &"man_1_death": [-4.0, 0.05, 2, 0.05], &"man_1_effort": [-10.0, 0.05, 2, 0.05],
		&"man_2_hurt": [-5.0, 0.05, 2, 0.05], &"man_2_death": [-4.0, 0.05, 2, 0.05], &"man_2_effort": [-10.0, 0.05, 2, 0.05],
		&"man_3_hurt": [-5.0, 0.05, 2, 0.05], &"man_3_death": [-4.0, 0.05, 2, 0.05], &"man_3_effort": [-10.0, 0.05, 2, 0.05],
		&"woman_1_hurt": [-5.0, 0.05, 2, 0.05], &"woman_1_death": [-4.0, 0.05, 2, 0.05], &"woman_1_effort": [-10.0, 0.05, 2, 0.05],
		&"woman_2_hurt": [-5.0, 0.05, 2, 0.05], &"woman_2_death": [-4.0, 0.05, 2, 0.05], &"woman_2_effort": [-10.0, 0.05, 2, 0.05],
		&"woman_3_hurt": [-5.0, 0.05, 2, 0.05], &"woman_3_death": [-4.0, 0.05, 2, 0.05], &"woman_3_effort": [-10.0, 0.05, 2, 0.05],
	},
	"Interface": {
		&"turn_yours": [-1.0, 0.0, 1, 0.0],
		&"turn_enemy": [-2.0, 0.0, 1, 0.0],
		&"match_start": [0.0, 0.0, 1, 0.0],
		&"select_unit": [-7.0, 0.03, 2, 0.03],
		&"select_action": [-10.0, 0.02, 2, 0.03],
		&"action_unavailable": [-9.0, 0.0, 1, 0.1],
		&"confirm": [-9.0, 0.0, 2, 0.05],
		&"cursor_move": [-20.0, 0.03, 2, 0.04],
		&"reaction_open": [-2.0, 0.0, 1, 0.2],
		&"reaction_tick": [-6.0, 0.0, 1, 0.2],
		&"timer_warning": [-5.0, 0.0, 1, 0.5],
		&"timer_tick": [-7.0, 0.0, 1, 0.2],
		&"player_joined": [0.0, 0.0, 1, 0.5],
		&"menu_move": [-15.0, 0.02, 2, 0.03],
		&"menu_hover": [-20.0, 0.03, 2, 0.03],
		&"menu_select": [-9.0, 0.02, 2, 0.03],
		&"menu_back": [-9.0, 0.02, 2, 0.03],
		&"menu_tab": [-8.0, 0.04, 2, 0.05],
		&"menu_open": [-7.0, 0.02, 1, 0.05],
		&"menu_close": [-8.0, 0.02, 1, 0.05],
		&"error": [-6.0, 0.0, 1, 0.15],
		&"buy": [-5.0, 0.04, 2, 0.05],
		&"sell": [-4.0, 0.04, 2, 0.05],
		&"equip": [-7.0, 0.04, 2, 0.05],
		&"unequip": [-7.0, 0.04, 2, 0.05],
		&"hire": [-1.0, 0.0, 2, 0.05],
		&"learn": [-1.0, 0.0, 2, 0.05],
	},
	"Ambience": {
		# Now and then over the loops ([constant Sounds.SURROUNDINGS]).
		&"day_call": [-16.0, 0.1, 1, 1.0],
		&"night_call": [-15.0, 0.06, 1, 1.0],
	},
}


## Which folder [param cue] is in, or nothing if there is no such cue.
static func folder_of(cue: StringName) -> String:
	for folder: String in CUES:
		if CUES[folder].has(cue):
			return folder
	return ""


## The files [param cue] has, in the folder [param folder].
static func files_of(folder: String, cue: StringName) -> PackedStringArray:
	var files := PackedStringArray()
	var alone := "%s/%s/%s.ogg" % [FOLDER, folder, cue]
	if ResourceLoader.exists(alone):
		files.append(alone)
	while true:
		var numbered := "%s/%s/%s_%d.ogg" % [FOLDER, folder, cue, files.size() + 1]
		if not ResourceLoader.exists(numbered):
			break
		files.append(numbered)
	return files
