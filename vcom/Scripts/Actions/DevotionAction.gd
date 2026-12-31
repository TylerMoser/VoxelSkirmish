## Take up a Devotion: one of those the unit has learned, for the rest of the battle, once a battle and for no actions
## ([constant Combatant.DEVOTIONS]). It is one button on the bar however many there are to choose from, which goes once one is
## taken up; the choice is made in the caption over the bar, each with what it would give this unit, its own skills for it
## included ([method UnitAction.choices]).
##
##   Pick one    - Tab, or Shift+Tab to go back; LB / RB on the gamepad; or click it.
##   Take it up  - Enter or Space, the button there, a click on the one picked, or A.
class_name DevotionAction
extends UnitAction

var _unit: Unit
## Which of [method Combatant.devotions] is picked.
var _index := 0


func _init() -> void:
	display_name = "Devotion"
	icon = preload("res://UI/Icons/devotion.png")
	has_button = true


func is_granted(unit: Unit) -> bool:
	return unit.state.can_devote()


func describe(unit: Unit) -> String:
	var any := _whichever(unit.state)
	return "Take one up for the rest of the battle: only ever one, and it costs nothing." + (
		" Whichever it is: %s." % "; ".join(any) if not any.is_empty() else "")


func confirm_hint() -> String:
	return "Devote"


## Back to Move after: there is only one to take up.
func stays_up() -> bool:
	return false


func cycles_targets() -> bool:
	return true


func cycle_hint() -> String:
	return "Another Devotion"


func choices(unit: Unit) -> Array:
	return unit.state.devotions().map(func(to: StringName) -> Array:
		return [Combatant.DEVOTION_NAMES[to], "; ".join(_given_by(unit.state, to))])


func chosen() -> int:
	return _index


func choose(index: int) -> void:
	if _unit == null:
		return
	if index == _index:
		_devote()
	else:
		_pick(index)


func begin(unit: Unit) -> void:
	_unit = unit
	_index = 0


func end() -> void:
	_unit = null
	_index = 0


func handle_input(event: InputEvent) -> bool:
	if event.is_action_pressed(&"previous_target"):
		_pick(_index - 1)
	elif event.is_action_pressed(&"next_target"):
		_pick(_index + 1)
	elif event.is_action_pressed(&"confirm_action"):
		_devote()
	else:
		return false
	return true


func confirm() -> void:
	_devote()


## Nothing of it is on the map.
func pointer_changed(_devotee: Unit) -> void:
	pass


func _pick(index: int) -> void:
	_index = posmod(index, _unit.state.devotions().size())
	Sounds.play(&"select_action")
	controller.changed.emit()


func _devote() -> void:
	await controller.carry_out({"kind": "devote", "unit": _unit.id, "to": _unit.state.devotions()[_index]})
	completed.emit()


## What being devoted to [param to] would give [param state], in a few words each: the Devotion's own, then what the unit's
## other skills make of it.
static func _given_by(state: Combatant, to: StringName) -> Array[String]:
	var amount := state.ability_amount(to)
	var words: Array[String] = []
	match to:
		Abilities.DEVOTION_TO_BLOOD:
			words.append("+%d Strength" % amount)
			if state.ability_amount(Abilities.BLOOD_RITE) > 0:
				words.append("+%d Melee Accuracy" % state.ability_amount(Abilities.BLOOD_RITE))
			if state.ability_level(Abilities.SAPPING_PRESENCE) > 0:
				words.append("enemies in sight within %d tiles have no Strength" % Combatant.FACTION_REACH)
		Abilities.DEVOTION_TO_CHANGE:
			words.append("+%d tile%s on a turn's first move" % [amount, "" if amount == 1 else "s"])
			if state.ability_level(Abilities.WARPED_STRIDE) > 0:
				words.append("+1 on every move")
			if state.ability_level(Abilities.DRAGGING_PRESENCE) > 0:
				words.append("enemies in sight within %d tiles walk 1 tile less each move" % Combatant.FACTION_REACH)
		Abilities.DEVOTION_TO_SURVIVAL:
			words.append("+%d Defense" % amount)
			words.append(
				"+%d Evasion" % Combatant.UNCANNY_EVASION if state.ability_level(Abilities.UNCANNY_SURVIVAL) > 0
				else "but no Evasion at all")
			if state.ability_level(Abilities.HARDENED_SHELL) > 0:
				words.append("attacks pierce 1 less Armor")
		Abilities.DEVOTION_TO_PERFECTION:
			words.append("+%d Aim and Melee Accuracy" % (
				amount + (Combatant.BEYOND_PERFECTION if state.ability_level(Abilities.BEYOND_PERFECTION) > 0 else 0)))
			if state.ability_level(Abilities.FLAWLESS_GUARD) > 0:
				words.append("+1 Defense")
	return words


## What being devoted to any of them would give [param state].
static func _whichever(state: Combatant) -> Array[String]:
	var words: Array[String] = []
	var fear := state.ability_amount(Abilities.FEARSOME)
	if fear > 0:
		words.append("enemies in sight%s are at -%d to hit and Evasion" % [
			" within %d tiles" % state.fear_reach() if state.fear_reach() < 1000 else "", fear])
	if state.ability_level(Abilities.FED_BY_PAIN) > 0:
		words.append("+1 Strength each time an attack hurts this unit")
	if state.ability_level(Abilities.REFUSE_TO_DIE) > 0:
		words.append("this unit is left on 1 HP, once, by what would kill it")
	return words
