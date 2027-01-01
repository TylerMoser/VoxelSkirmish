## Base for something a unit can do on its turn, shown as a button on the
## action bar. Actions are children of the ActionController, which starts and
## stops them; while one is active it receives the map input the HUD and the
## squad do not use.
##
## An action works out what the unit could do, by the same rules as the [Battle],
## and shows it; done, it is only an order ([method ActionController.carry_out]).
class_name UnitAction
extends Node

## Emitted once the action has finished playing out, so the controller can
## refresh it or put it away.
signal completed

@export var display_name := "Action"
## What stands for it on the action bar: white, which the bar tints. Set in the
## action's [code]_init()[/code] too, as [member display_name] is.
@export var icon: Texture2D
## The tag an item the unit carries must have for the unit to have this
## action at all, such as [constant Item.GUN] for Shoot. Empty for an action
## every unit has, like Move. Set in the action's [code]_init()[/code], beside
## its name.
@export var required_tag: StringName
## The ability a skill must have given the unit ([AbilityGrant]) for it to have this
## action at all. Empty for an action that takes no skill. Set in the action's
## [code]_init()[/code] too. The [Battle] must ask for it as well, of the order.
@export var required_ability: StringName
## Whether all it takes is to be confirmed, nobody and nowhere being pointed at for it, as
## to go on overwatch: the mouse then has a button for it over the bar ([ActionCaption]).
## Set in the action's [code]_init()[/code] too.
@export var has_button := false
## Whether it is made with a gun or a melee weapon the unit carries, one of
## [method weapons]: a unit with two of them has the action twice, a button each, to choose
## by. Set in the action's [code]_init()[/code]; the [ActionController] makes the second.
var by_weapon := false
## Whether it is the weapon that tells one such button from another at a glance, as for an
## attack: the button is then the weapon's icon, and otherwise only has it in a corner.
var is_attack := false
## Which of the weapons this one of the action is made with: its place in [method weapons].
var which := 0

## Set by the ActionController that owns this action.
var controller: ActionController
## Whom to line up as the action is taken up, if it can be made on them, in place of
## whoever it would start on ([method ActionController.pick]).
var first: Unit
## Whether [method point_at_target] has the hand cursor up.
var _pointing := false


## Whether [param unit] has this action at all: always, unless it needs an
## item the unit is not carrying, or a skill it has not learned. An action the unit lacks is left off the
## action bar, where one it has but cannot take right now
## ([method is_available]) is only dimmed. During a battle it changes only as
## the unit uses up what it carries: a unit that throws its last grenade has
## no Throw Grenade from then on.
func is_granted(unit: Unit) -> bool:
	if which > 0 and which >= weapons(unit).size():
		return false
	if not required_ability.is_empty() and unit.ability_level(required_ability) == 0:
		return false
	return required_tag.is_empty() or unit.carries(required_tag)


## The weapons [param _unit] could make the action with, for one with [member by_weapon].
func weapons(_unit: Unit) -> Array[Weapon]:
	return []


## Whether [param unit] has more than one weapon to make the action with, and so a button
## for each.
func has_choice(unit: Unit) -> bool:
	return by_weapon and weapons(unit).size() > 1


## What the action is called for [param unit]: with a choice of weapons, which it is made
## with, and of two alike, where that is carried.
func title(unit: Unit) -> String:
	if not has_choice(unit):
		return display_name
	var choices := weapons(unit)
	var named := "%s: %s" % [display_name, choices[which].display_name]
	return named + " (Weapon %d)" % (which + 1) if choices.count(choices[which]) > 1 else named


## What its button shows for [param unit]: its [member icon], or for an attack the unit has
## a choice of weapons for, the weapon's.
func button_icon(unit: Unit) -> Texture2D:
	if is_attack and has_choice(unit) and weapons(unit)[which].action_icon != null:
		return weapons(unit)[which].action_icon
	return icon


## What its button has in the corner of that for [param unit]: the weapon it is made with,
## for anything but an attack that the unit has a choice for; else null.
func button_mark(unit: Unit) -> Texture2D:
	return weapons(unit)[which].action_icon if has_choice(unit) and not is_attack else null


## Whether [param _unit] can take the action right now, having it at all
## ([method is_granted]).
func is_available(_unit: Unit) -> bool:
	return true


## What the action does, for the caption over the action bar ([ActionCaption]), and
## what [param _unit] pays for it: a sentence or two.
func describe(_unit: Unit) -> String:
	return ""


## Why [param _unit], which has the action, cannot take it now
## ([method is_available]), for the caption over its dimmed button.
func why_not(_unit: Unit) -> String:
	return ""


## [method why_not]'s first question, for an action costing [param cost]: what to say
## of a unit with too few actions left, or nothing of one with enough.
static func too_few_actions(unit: Unit, cost := 1) -> String:
	if unit.actions_remaining >= cost:
		return ""
	return "No actions left this turn." if unit.actions_remaining == 0 else "Needs %s." % actions_text(cost)


## The cell somebody is lined up at: that of their eye, or, down, the one they lie in.
static func eye_cell_of(unit: Unit, grid: CombatGrid) -> Vector3i:
	var tile := grid.tile_at(unit.global_position)
	return tile if unit.is_down() else LineOfSight.eye_cell(tile)


## [param count] actions, in words.
static func actions_text(count: int) -> String:
	return "%d action%s" % [count, "" if count == 1 else "s"]


## What an attack with [param weapon] costs, in words: [param cost], [param first] being what
## the first of a turn does. For a weapon whose others take more
## ([member Weapon.additional_attack_actions]) it says so, before the first and after it.
static func attack_cost_text(weapon: Weapon, cost: int, first: int) -> String:
	if weapon.additional_attack_actions == 0:
		return "Costs %s." % actions_text(cost)
	if cost > first:
		return "Costs %s after the first this turn." % actions_text(cost)
	return "Costs %s, and %d each time after the first this turn." % [
		actions_text(cost), first + weapon.additional_attack_actions]


## Called when the action becomes active for [param _unit].
func begin(_unit: Unit) -> void:
	pass


## Called when the action stops being active. Undo whatever [method begin]
## put on screen.
func end() -> void:
	pass


## Map input while active. Return true if the event was used.
func handle_input(_event: InputEvent) -> bool:
	return false


## How many more times [param _unit] can take the action, shown on its button,
## for an action limited that way, such as the medkits a unit can still use
## this battle; -1, showing nothing, for one that is not.
func uses_left(_unit: Unit) -> int:
	return -1


## Carries the action out as it stands, its button having been clicked: for one with
## [member has_button].
func confirm() -> void:
	pass


## What the gamepad's A (confirm_action) does while the action is up, for its
## prompt: "Fire", "Move here". Empty for nothing.
func confirm_hint() -> String:
	return ""


## Whether LB and RB (and Tab) cycle the action's targets while it is up,
## rather than the squad.
func cycles_targets() -> bool:
	return false


## What LB and RB go to the next of, for the gamepad's prompt, while [method cycles_targets].
func cycle_hint() -> String:
	return "Target"


## What else there is for the gamepad to do while the action is up, as rows of its prompts ([ControlHints]).
func more_hints() -> Array:
	return []


## What there is to choose between before the action is confirmed, for one with [member has_button] that is a choice of
## several things, as [code][name, what it does][/code] each: the caption over the bar has them, to be clicked
## ([ActionCaption]). Empty for one that is a single thing.
func choices(_unit: Unit) -> Array:
	return []


## Which of [method choices] is picked.
func chosen() -> int:
	return -1


## The choice [param _index] along was clicked: picks it, or carries the action out with it if it is picked already.
func choose(_index: int) -> void:
	pass


## Whoever the action has lined up, or null: nobody, or an action that lines nobody up.
func lined_up() -> Unit:
	return null


## Every enemy [param _unit] could make the action on now, with the chance it lands, as
## [code][unit, chance][/code] each: what the row of them shows ([TargetRow]). For one that is not
## rolled, a few characters to say in place of the chance. Empty for an action made on no enemy.
func odds(_unit: Unit) -> Array:
	return []


## [param _target]'s head in that row has been clicked, the action being up: lines them up,
## or makes the action if they are lined up already.
func pick(_target: Unit) -> void:
	pass


## Called as the gamepad's tile cursor moves to [param _tile] while the action
## is up, as a mouse moving over the map would be seen. An action that picks
## among units can line up the one there.
func cursor_moved(_tile: Vector3i) -> void:
	pass


## Called as the tile cursor takes over pointing at the map from the mouse, or the other
## way round ([method InputDevice.points_with_cursor]), the action being up for
## [param unit]: what it shows is what the new one points at. By default it is begun again,
## which starts from there; an action with somebody lined up keeps them.
func pointer_changed(unit: Unit) -> void:
	end()
	begin(unit)


## Whether a left click on [param _unit], a squad member, is the action's
## rather than a change of selection: one of its targets, as the allies (and
## the unit itself) a medkit is offered for are. False for every action that
## targets none of the squad, so a left click on any of them selects them.
func takes_click_on(_unit: Unit) -> bool:
	return false


## Whether [param event] puts the action away, for the first one on the bar, as Esc and B
## do.
func goes_back_on(event: InputEvent) -> bool:
	return event.is_action_pressed(&"cancel_action")


## Whether the action, once carried out, is taken up again straight away while the unit
## still can: its next target lined up, its next move previewed. The first one on the bar is
## otherwise.
func stays_up() -> bool:
	return true


## Whether [param event] is a click on the map that carries an action out,
## with either mouse button: left, as a squad member is selected, or right, as
## Move is. A left click on a squad member never gets here, unless the action
## takes it ([method takes_click_on]): it selects them (see
## [ActionController]).
static func is_click(event: InputEvent) -> bool:
	return event is InputEventMouseButton and (
		event.is_action_pressed(&"select_unit") or event.is_action_pressed(&"execute_action")
	)


## The unit [param event] clicks on, a click being as [method is_click] has it, but not with
## the right button for an action that goes back on it ([method goes_back_on]); or null for
## any other event, or a click on no unit. Over a shoulder nobody of the squad is ever
## clicked: whoever is aiming fills half of the view, and stands before those they aim at.
func clicked_unit(event: InputEvent) -> Unit:
	if not is_click(event) or goes_back_on(event):
		return null
	return controller.squad.unit_at((event as InputEventMouseButton).position, controller.is_close())


## The unit under the mouse, or null.
func hovered_unit() -> Unit:
	if InputDevice.menu_up:
		return null
	return controller.squad.unit_at(get_viewport().get_mouse_position(), controller.is_close())


func _notification(what: int) -> void:
	# The pause menu, or the battle ending, leaves no target to point at.
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		point_at_target(false)


## Shows the hand cursor over the map while [param pointing], as over a target
## a click would act on, and the arrow otherwise. Changes it only when it
## changes: setting it sends a mouse motion of its own. An action that calls it
## puts the arrow back as it ends.
func point_at_target(pointing: bool) -> void:
	# Nothing follows the mouse while the gamepad is in use, and it is hidden.
	pointing = pointing and not InputDevice.gamepad
	if pointing == _pointing:
		return
	_pointing = pointing
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if pointing else Input.CURSOR_ARROW)
