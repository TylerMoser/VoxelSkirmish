## Throw a grenade the unit carries at a tile, for one action point. Only a
## unit with a grenade equipped has it. It throws the first one it carries, Item 1 before Item 2, that it has a throw
## of left: each is good for one a battle, or more with the skill for it ([method Combatant.grenade_uses]), and is
## there again for the next. The button counts the throws left, and with none it is dimmed.
##
## While the action is up, every tile the unit can throw to is tinted faintly:
## those within [method Combatant.throw_range] tiles whose arc nothing blocks. The
## tile under the cursor shows the throw there: its arc, the ground its blast
## covers, and a bracket on everyone it would catch with the damage each would
## take, gold on the squad, whom it hurts as much as anyone, the thrower
## included. An arc that runs into something is drawn red up to where it is
## stopped, with a cross there, and cannot be thrown.
##
##   Throw - click a tile, with either mouse button, or Enter / Space to throw
##           at the tile under the cursor. A left click on a squad member
##           still selects them, as it does whatever action is up. With the
##           gamepad it aims at the tile cursor, which the left stick moves,
##           and A throws there.
##
## Nothing is rolled: a grenade goes off where it is thrown. Which way it can
## go and whom its blast catches is [Throwing]'s business, and the throw is played
## by [Playback]. While the action is up the unit holds the
## grenade ready, turned to the tile under the cursor.
class_name ThrowGrenadeAction
extends UnitAction

## Action points a throw costs: what a shot does.
const COST := Battle.THROW_COST
const RANGE_LAYER := &"throw_range"
const BLAST_LAYER := &"throw_blast"
## Faint, borders and all (the colour's alpha dims both), so the terrain still
## reads through a field of tiles in reach and the blast stands out on it.
const RANGE_COLOR := Color(1.0, 0.6, 0.3, 0.5)
const RANGE_FILL := 0.25
const BLAST_COLOR := Color(1.0, 0.2, 0.1)
const BLAST_FILL := 0.7

@export var overlay_path: NodePath = ^"../../HUD/ShotOverlay"

var _unit: Unit
var _throwing: Throwing
## Tile -> [Throwing.Throw], for every throw the unit can make.
var _throws := {}
## The tile under the cursor, or null while it is on no tile.
var _aimed: Variant = null
## The throw at [member _aimed], clear or blocked. Null while the cursor is on
## no tile in range.
var _throw: Throwing.Throw
var _overlay: ShotOverlay


func _init() -> void:
	display_name = "Throw Grenade"
	icon = preload("res://UI/Icons/throw_grenade.png")
	required_tag = Item.GRENADE


func _ready() -> void:
	set_process(false)
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	if _overlay == null:
		push_error("ThrowGrenadeAction: no ShotOverlay at '%s'." % overlay_path)


# Follow the cursor every frame, not only when the mouse moves, so the throw
# stays right while the camera pans or turns under a still cursor.
func _process(_delta: float) -> void:
	_aim(controller.pointed_tile())


func confirm_hint() -> String:
	return "Throw here"


func is_available(unit: Unit) -> bool:
	return unit.actions_remaining >= COST and unit.grenade != null


## The throws the unit has left of all its grenades.
func uses_left(unit: Unit) -> int:
	return unit.state.throws_left()


func describe(unit: Unit) -> String:
	var carried := unit.state.grenades()
	if carried.is_empty():
		return ""
	var grenade: Grenade = unit.grenade if unit.grenade != null else carried[0]
	return "Hits everyone in %d by %d tiles, friend or foe, for %s damage, and breaks cover. Costs %s." % [
		grenade.blast_size, grenade.blast_size, Blow.words(Blow.of_blast(grenade, unit.state).span()),
		actions_text(COST)]


func why_not(unit: Unit) -> String:
	if unit.grenade != null:
		return too_few_actions(unit, COST)
	return "Every grenade has been thrown this battle." if unit.state.grenades().size() > 1 or unit.state.grenade_uses() > 1 else (
		"The grenade has been thrown this battle.")


func begin(unit: Unit) -> void:
	_unit = unit
	_throwing = Throwing.new(controller.grid.board)
	_throws = _throwing.throws_for(unit.state)
	var tiles := {}
	for tile: Vector3i in _throws:
		tiles[tile] = RANGE_COLOR
	controller.highlights.set_layer(RANGE_LAYER, tiles, RANGE_FILL)
	_aimed = null
	unit.ready_throw()
	set_process(true)


func end() -> void:
	set_process(false)
	if _unit != null:
		_unit.stand_easy()
	_clear_aim()
	controller.highlights.clear_layer(RANGE_LAYER)
	_unit = null
	_throwing = null
	_throws.clear()
	_aimed = null


func handle_input(event: InputEvent) -> bool:
	if is_click(event):
		_aim(controller.tile_under_cursor((event as InputEventMouseButton).position))
		_throw_lined_up()
		return true
	if event.is_action_pressed(&"confirm_action"):
		_throw_lined_up()
		return true
	return false


## Lines up the throw at [param tile], the tile under the cursor, or puts the
## throw away while it is on no tile in range.
func _aim(tile: Variant) -> void:
	if tile == _aimed:
		return
	_aimed = tile
	var from := controller.grid.tile_at(_unit.global_position)
	if tile == null or not Throwing.is_in_range(from, tile, _unit.state.throw_range()):
		_clear_aim()
		return
	_throw = _throws[tile] if _throws.has(tile) else _throwing.plan(from, tile)
	_unit.ready_throw(_throw.end)
	_show_throw()


## Throws the throw lined up, if the unit can make it.
func _throw_lined_up() -> void:
	if _throw == null or not _throw.is_clear():
		return
	# Still, while the battle answers: the throw is what was lined up.
	set_process(false)
	await controller.carry_out({"kind": "throw", "unit": _unit.id, "tile": _throw.target}, _put_aim_away)
	completed.emit()


## Drops the aim as the grenade is thrown: the blast is about to change the ground
## it was worked out on.
func _put_aim_away() -> void:
	_clear_aim()
	controller.highlights.clear_layer(RANGE_LAYER)


func _show_throw() -> void:
	var caught := []
	if _throw.is_clear():
		var grenade := _unit.grenade
		var tiles := {}
		for tile in _throwing.blast_tiles(_throw.target, grenade.blast_size):
			tiles[tile] = BLAST_COLOR
		controller.highlights.set_layer(BLAST_LAYER, tiles, BLAST_FILL)
		var grid := controller.grid
		for unit in _throwing.caught(_throw.target, grenade.blast_size):
			# Someone in the fog of war is caught all the same, but nobody knows it yet.
			if not grid.shows(Unit.of(unit)):
				continue
			caught.append([
				grid.cell_center(LineOfSight.eye_cell(grid.tile_at(unit.position))),
				Blow.words(unit.damage_range(Blow.of_blast(grenade, _unit.state))),
				unit.side == _unit.state.side,
			])
	else:
		controller.highlights.clear_layer(BLAST_LAYER)
	if _overlay != null:
		_overlay.show_throw(_throw.points, not _throw.is_clear(), caught)


func _clear_aim() -> void:
	_throw = null
	controller.highlights.clear_layer(BLAST_LAYER)
	if _overlay != null:
		_overlay.clear()
