## What a unit shoots or strikes with.
##
## Damage, to units ([member damage], [member spread]) and to terrain, how much armor it goes through ([member armor_piercing])
## and how often a hit is a critical one ([member crit_chance]). For a gun its magazine: how many
## shots it holds ([member magazine]) and how many actions it takes to load a
## fresh one ([member reload]), how many a shot takes ([member shoot]) and how many
## rounds go in one ([member rounds]), and what distance takes off its aim and its
## damage ([member aim_drop], [member damage_drop]). For a melee weapon how easily it
## hits, what a strike takes, and the rules of its own it strikes by (Docs/MELEE.md). So
## what an attack does is a property of the weapon rather than of the action that makes it.
##
## An [Item], so the party's weapons are listed in the inventory with its name
## and description. A weapon resource is shared between units, so it stays
## stateless: the shots a unit has left are the unit's
## ([member Unit.rounds]), not the weapon's.
class_name Weapon
extends Item

## Tiles between each step of what distance takes off a shot, its aim and its
## damage alike.
const DISTANCE_STEP := 4

## What a hit does, of a gun each round of it, before the target's armor and defense: the
## middle of what it may do ([member spread]).
@export var damage := 4
## Spread: how far off [member damage] a hit may come out, to either side. Every number from
## that much less to that much more is as likely, rolled as the hit lands ([method Blow.rolled]).
@export_range(0, 20, 1) var spread := 1
## How hard a round that strikes terrain hits it, on XCOM 2's scale: its
## conventional rifle does 5, its magnetic and beam rifles 10.
@export var environment_damage := 5
## The chance that a hit with it is a critical one, rolled once it has hit, for each round
## of a gun's: it does half as much damage again ([member Blow.critical]), and a melee
## weapon's stuns as well ([member Combatant.stunned]).
@export_range(0, 100, 1, "suffix:%") var crit_chance := 10
## Armor Piercing (AP): the points of a target's Armor a hit goes through, as if they were
## not there. It does nothing about Defense, a skill's or a raised shield's.
@export_range(0, 20, 1) var armor_piercing := 0

## The family its sounds are in ([SoundCues]): a gun's are this and [code]_shot[/code]
## or [code]_reload[/code], a melee weapon's this and [code]_swing[/code] or
## [code]_hit[/code]. None, and it is silent.
@export var sound := &""
## How a figure holds it, stands and attacks with it: one of the [code]GUNS[/code] in
## [code]HumanoidAnimations.gd[/code], or for a melee weapon one of its [code]BLADES[/code].
## Only for show.
@export var hold := &"rifle"
## What stands for it on the action bar, for a unit with a choice of weapons to attack with
## ([method UnitAction.button_icon]): white, which the bar tints. Without one its button is
## the action's own.
@export var action_icon: Texture2D

## Actions every attack with it after the first of a turn takes, on top of what the first
## did: 0, and they all cost the same. A unit's attacks are counted for each weapon it
## carries, and reactions are no part of its turn ([member Combatant.fired],
## [member Combatant.struck]).
@export_range(0, 3, 1) var additional_attack_actions := 0
## Whether it takes both hands: nobody carries two that do without the skill for it
## ([method Character.two_hander_barring]).
## Anything else goes beside one, a shield too. How a figure holds it is [member hold]'s to
## say, not this.
@export var two_handed := false

@export_group("Shooting")
## Actions a shot takes ([ShootAction]), before [member additional_attack_actions], and the
## fewest that must be left to go on overwatch with it.
@export_range(1, 3, 1) var shoot := 1
## Rounds a shot fires, one after another at the same target, each rolled on its own:
## 1, or 5 for a machine gun, whose later rounds are ever less likely to land
## ([constant HitChance.BURST]).
@export_range(1, 5, 1) var rounds := 1
## Seconds between one round of a shot and the next, as they are seen: what its sound was
## recorded at. Only for show.
@export_range(0.02, 0.5, 0.005, "suffix:s") var pace := 0.1
## Percentage points of hit chance lost for every whole [constant DISTANCE_STEP]
## tiles to the target.
@export_range(0, 100, 1) var aim_drop := 5
## Damage lost for every whole [constant DISTANCE_STEP] tiles to the target. 0 for a
## gun that hits as hard at any distance. One that loses any is out of range where
## there is none left ([method reach]).
@export_range(0, 99, 1) var damage_drop := 0

@export_group("Striking")
## Actions a strike takes ([StrikeAction]), before [member additional_attack_actions].
@export_range(1, 3, 1) var strike := 1
## Percentage points a strike with it is likelier to hit by than its wielder's Melee
## Accuracy alone, or less likely.
@export_range(-100, 100, 1, "suffix:%") var strike_bonus := 0
## Graze: a strike that misses does half its damage all the same ([method Blow.of_graze]).
@export var graze := false
## Puncture: damage added to a hit on a target in armor that [member armor_piercing] goes
## right through ([method Blow.puncture_on]).
@export_range(0, 20, 1) var puncture := 0
## Cleave: a hit does half its damage to every other enemy next to both the target and the
## wielder ([method Striking.cleaved]).
@export var cleave := false
## Shred: points of Armor a hit takes off its target for the rest of the battle
## ([member Combatant.shredded]).
@export_range(0, 20, 1) var shred := 0
## Push: a hit sends its target back a tile, or does [constant Battle.SLAM_DAMAGE] more if
## there is nowhere for them to go ([method Striking.pushed_to]).
@export var push := false
## Blunt: damage added to a hit on a target with no armor on who does not raise a shield
## against it ([method Blow.blunt_on]).
@export_range(0, 20, 1) var blunt := 0

@export_group("Magazine")
## Shots a full magazine holds, each one fired spending one, a reaction shot
## too. Only a gun ([constant Item.GUN]) has one; 0 is a gun that never runs
## dry, with nothing to reload.
@export_range(0, 99, 1) var magazine := 5
## Actions it takes to load a fresh magazine ([ReloadAction]).
@export_range(1, 3, 1) var reload := 1


## The damage a hit at a target [param distance] tiles off does, before its [member spread]
## and the target's armor and defense.
func damage_at(distance: float) -> int:
	return maxi(damage - floori(distance / DISTANCE_STEP) * damage_drop, 0)


## How far off a target is out of range, in tiles: at this distance and beyond the
## drop leaves a hit no damage to do, and there is no shot. Infinite without a drop.
func reach() -> float:
	return ceili(float(damage) / damage_drop) * float(DISTANCE_STEP) if damage_drop > 0 else INF


## Each rule of its own it strikes by, as [code][name, number, words][/code]: "Shred", 2 and
## what that does; 0 for a rule with no number to it. In the order they are to be read.
func rules() -> Array:
	var found := []
	if graze:
		found.append(["Graze", 0, "Half damage on a miss."])
	if puncture > 0:
		found.append([
			"Puncture", puncture, "+%d damage to a target in armor, if their Armor is %d or less." % [
				puncture, armor_piercing]])
	if cleave:
		found.append(["Cleave", 0, "A hit does half damage to every other enemy next to both you and the target."])
	if shred > 0:
		found.append(["Shred", shred, "A hit takes %d off the target's Armor for the rest of the battle." % shred])
	if push:
		found.append([
			"Push", 0, "A hit knocks the target back a tile, or does +%d damage if they cannot be moved." % [
				Battle.SLAM_DAMAGE]])
	if blunt > 0:
		found.append(["Blunt", blunt, "+%d damage to a target wearing no armor, unless they raise a shield." % blunt])
	return found


## The names of its [method rules], with their numbers: "Graze, Puncture 2".
func rule_names() -> String:
	return ", ".join(rules().map(func(rule: Array) -> String:
		return rule[0] if rule[1] == 0 else "%s %d" % [rule[0], rule[1]]))


## What its magazine is counted in, in words: rounds, or for a gun that fires several a
## shot, the bursts it has of them.
func shots_name() -> String:
	return "bursts" if rounds > 1 else "rounds"


## Whether a unit shooting this counts its rounds: a gun with a magazine.
func has_magazine() -> bool:
	return has_tag(Item.GUN) and magazine > 0
