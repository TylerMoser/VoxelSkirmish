## What came of a battle for one side: what each of its units took, dealt
## and earned, whether they lived, and where the gold came from. The [Battle] keeps
## one for each side as it is fought and sends it as it ends, and the
## [BattleReportScreen] shows it.
##
## It is only a tally: nothing in the rules reads it, and nothing is paid through
## it.
class_name BattleReport
extends RefCounted


## One unit's battle.
class Fighter:
	var display_name := ""
	## What they look like, for their [Portrait]: the colour they are told apart by, their
	## figure and the colours it wears.
	var color := Color.WHITE
	var figure := ""
	var livery: Dictionary[int, Color] = {}
	## Whether they are someone's character, who can earn anything, and what they
	## were hired as. A unit its map places itself is nobody's.
	var is_character := false
	var type_name := ""
	## Health as the battle ended, and the most they can have.
	var health := 0
	var max_health := 0
	## Health lost to every hit, whoever's it was. Healing does not take it back
	## off, and a hit that downs them counts only the health there was to lose.
	var damage_taken := 0
	## Health taken off enemies, counted the same way; hurting their own side
	## earns nothing here.
	var damage_dealt := 0
	## Enemies downed, each counted once however often they were brought up again.
	var kills := 0
	## How near they are to dying as the battle ended ([member Combatant.dying]), and whether they are dead. One who is not,
	## with no health left, was still down.
	var dying := 0
	var killed := false
	## Whether they fell with anything equipped, which went back to the inventory.
	var left_gear := false
	## Experience the battle has earned them so far, all told.
	var experience := 0
	## Skill points that experience came to, and what is left over toward the
	## next.
	var skill_points := 0
	var toward_next := 0
	## What they had toward it as the battle began. Kept, as the character may be
	## given what they earn as they earn it.
	var _before := 0

	## Takes on [param who], who has been given [param earned] experience for this
	## battle already.
	func take_character(who: Character, earned := 0) -> void:
		if who == null:
			return
		is_character = true
		type_name = who.unit_type.display_name if who.unit_type != null else ""
		_before = posmod(who.experience - earned, Character.EXPERIENCE_TO_LEVEL)
		experience = 0
		earn(earned)

	## Notes [param amount] more experience.
	func earn(amount: int) -> void:
		experience += amount
		var total := _before + experience
		skill_points = floori(float(total) / Character.EXPERIENCE_TO_LEVEL)
		toward_next = total % Character.EXPERIENCE_TO_LEVEL

	## Whether they were still down as the battle ended.
	func is_down() -> bool:
		return health <= 0 and not killed

	func facts() -> Dictionary:
		return {
			"name": display_name, "color": color, "figure": figure, "livery": livery,
			"is_character": is_character, "type": type_name, "health": health, "max_health": max_health,
			"dying": dying, "taken": damage_taken, "dealt": damage_dealt, "kills": kills,
			"killed": killed, "left_gear": left_gear,
			"experience": experience, "skill_points": skill_points, "toward_next": toward_next,
		}

	static func told(of: Dictionary) -> Fighter:
		var fighter := Fighter.new()
		fighter.display_name = of.name
		fighter.color = of.color
		fighter.figure = of.figure
		fighter.livery.assign(of.livery)
		fighter.is_character = of.is_character
		fighter.type_name = of.type
		fighter.health = of.health
		fighter.max_health = of.max_health
		fighter.damage_taken = of.taken
		fighter.damage_dealt = of.dealt
		fighter.kills = of.kills
		fighter.dying = of.dying
		fighter.killed = of.killed
		fighter.left_gear = of.left_gear
		fighter.experience = of.experience
		fighter.skill_points = of.skill_points
		fighter.toward_next = of.toward_next
		return fighter


## Everyone who fought for the side, in its order.
var fighters: Array[Fighter] = []
var enemies := 0
var enemies_killed := 0
## The side's turns begun.
var turns := 0
## Gold from coins, those swept up by a win included, and what each was worth to whoever took it.
var coin_gold := 0
## Gold enemies downed were worth to whoever downed them ([method Combatant.kill_gold]).
var kill_gold := 0
## Gold for how it ended ([method Battle.gold_for]).
var outcome_gold := 0
## Gold the survivors' skills found.
var skill_gold := 0


## All the gold the battle brought in.
func total_gold() -> int:
	return coin_gold + kill_gold + outcome_gold + skill_gold


func survivors() -> int:
	return fighters.filter(func(fighter: Fighter) -> bool: return not fighter.killed).size()


## All of it as plain values, to send.
func facts() -> Dictionary:
	return {
		"fighters": fighters.map(func(fighter: Fighter) -> Dictionary: return fighter.facts()),
		"enemies": enemies, "enemies_killed": enemies_killed, "turns": turns, "coin_gold": coin_gold,
		"kill_gold": kill_gold, "outcome_gold": outcome_gold, "skill_gold": skill_gold,
	}


static func told(of: Dictionary) -> BattleReport:
	var report := BattleReport.new()
	for each: Dictionary in of.fighters:
		report.fighters.append(Fighter.told(each))
	report.enemies = of.enemies
	report.enemies_killed = of.enemies_killed
	report.turns = of.turns
	report.coin_gold = of.coin_gold
	report.kill_gold = of.kill_gold
	report.outcome_gold = of.outcome_gold
	report.skill_gold = of.skill_gold
	return report
