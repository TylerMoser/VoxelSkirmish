## Hold the unit's reactions for a shot at an enemy it sees move, for every
## action it has left. Only a unit carrying a gun has it, one with two guns once for each.
##
## While the action is up, the ground the unit would cover is marked on the
## map. Confirming spends the rest of the unit's turn and puts it on
## overwatch. Nothing fires by itself: when an enemy moves into view,
## [Reactions] slows the action down and the player chooses whether, and
## when, to take the shot. It is a reaction, so it costs
## [constant HitChance.REACTION_PENALTY] aim, less with the skill for that near it
## ([method HitChance.reaction_penalty]), and cannot be taken if the unit
## has fewer actions left than its gun's shot takes ([member Weapon.shoot]),
## has no reaction left, or has no round left to fire
## ([method Unit.can_fire]). A unit with two reactions may fire twice. One with the skill for it may also
## fire at an enemy it sees who is about to shoot, or do more than that ([FirstFire]).
##
##   Go on overwatch - Enter or Space, its button over the action bar, or A on the gamepad.
class_name OverwatchAction
extends UnitAction

const HIGHLIGHT_LAYER := &"overwatch"
## The gold of the reaction pip, so the ground reads as what the reaction is
## held for.
const HIGHLIGHT_COLOR := Color(1.0, 0.78, 0.2)
## Faint, so the terrain still reads through a field of watched tiles.
const HIGHLIGHT_FILL := 0.3
## What it is said to be for beside walks, by the kind of message that tells of each ([constant Combatant.TRIGGERS]).
const DEEDS := {"shot": "shoot", "throw": "throw a grenade", "heal": "use a medkit", "strike": "strike"}

var _unit: Unit


func _init() -> void:
	display_name = "Overwatch"
	icon = preload("res://UI/Icons/overwatch.png")
	required_tag = Item.GUN
	has_button = true
	by_weapon = true


func confirm_hint() -> String:
	return "Go on overwatch"


func weapons(unit: Unit) -> Array[Weapon]:
	return unit.guns


func is_available(unit: Unit) -> bool:
	return (
		unit.actions_remaining >= unit.overwatch_cost(which) and unit.reactions > 0
		and not unit.overwatching and unit.can_fire(which))


func describe(unit: Unit) -> String:
	var line_of_sight := LineOfSight.new(controller.grid.board)
	var penalty := HitChance.reaction_penalty(line_of_sight, unit.state)
	var terms := ["at %s to hit" % ("-%d" % penalty if penalty > 0 else "no penalty")]
	var more := line_of_sight.help_near(unit.state, Abilities.CROSSFIRE)
	if more > 0:
		terms.append("+%d damage" % more)
	var deeds := Combatant.TRIGGERS.filter(unit.state.reacts_to).map(func(deed: String) -> String: return DEEDS[deed])
	var also := ""
	if not deeds.is_empty():
		also = ", or before one in sight can %s" % (
			deeds[0] if deeds.size() == 1 else "%s or %s" % [", ".join(deeds.slice(0, -1)), deeds[-1]])
	return "Watch the ground marked, and choose whether to fire%s as an enemy moves across it%s, %s. " % [
		"" if unit.reactions == 1 else ", up to %d times," % unit.reactions, also, " and ".join(terms),
	] + ("Costs every action left." if unit.overwatch_cost(which) == 1 else
		"Costs every action left, at least %d." % unit.overwatch_cost(which))


func why_not(unit: Unit) -> String:
	if unit.overwatching:
		return "Already on overwatch."
	var tired := too_few_actions(unit, unit.overwatch_cost(which))
	if not tired.is_empty():
		return tired
	return "Out of rounds: reload first." if not unit.can_fire(which) else "Already reacted: ready again next turn."


func begin(unit: Unit) -> void:
	_unit = unit
	var tiles := {}
	for tile: Vector3i in LineOfSight.new(controller.grid.board).watched_tiles(unit.state, which):
		tiles[tile] = HIGHLIGHT_COLOR
	controller.highlights.set_layer(HIGHLIGHT_LAYER, tiles, HIGHLIGHT_FILL)


func end() -> void:
	_unit = null
	controller.highlights.clear_layer(HIGHLIGHT_LAYER)


func handle_input(event: InputEvent) -> bool:
	if not event.is_action_pressed(&"confirm_action"):
		return false
	_go_on_overwatch()
	return true


func confirm() -> void:
	_go_on_overwatch()


func _go_on_overwatch() -> void:
	await controller.carry_out({"kind": "overwatch", "unit": _unit.id, "gun": which})
	completed.emit()
