## The units on the map: it puts there what the [Battle] says is on it as the map
## opens, and keeps the ones the player controls, the squad, and which of them is
## selected.
##
## The battle is the match being played, or, on a map opened with none, one against
## the computer made for it on the spot ([method Campaign.battle_on]). Either way
## its first message says who is where ([member MatchClient.start]): this puts a
## [member unit_scene] on the map for each unit spawned for the battle, gives the
## units the map places itself ([BattleMap]) what they are, and takes off any that
## are not in it. The player's own join [constant BattleMap.PLAYERS], everyone else
## [constant BattleMap.ENEMIES], with what they are seen to be doing over them
## ([EnemyStance]). On a map opened again part way through a battle it breaks what
## had been broken first ([method _bring_up_to_date]).
##
## It says whose side the map's [FogOfWar] is seen from, if the battle is fought in the
## fog. A map without one has nothing to show it by, so a battle made on the spot there
## is fought with none.
##
## What happens to a unit happens to its character, by what the battle says of it
## ([method Campaign._record]), not by what is seen here.
##
##   Select - Tab / Shift+Tab to cycle, or left-click a unit on the map.
class_name PlayerSquad
extends Node

signal selection_changed(unit: Unit)

## What each spawned unit is: a [Unit] scene.
@export var unit_scene: PackedScene
## Where spawned units go in the tree.
@export var units_path: NodePath = ^"../Units"
@export var grid_path: NodePath = ^"../CombatGrid"
@export var fog_path: NodePath = ^"../FogOfWar"

## This player's end of the match the battle belongs to. Null with no battle.
var client: MatchClient
## The player's own units that are not dead, in the battle's order: those down keep their places, and cannot be selected.
var members: Array[Unit] = []
var selected: Unit
## While true, the selection cannot change. Set while an action plays out.
var locked := false


func _ready() -> void:
	var grid := get_node_or_null(grid_path) as CombatGrid
	if grid == null or grid.level == null or grid.board == null:
		push_error("PlayerSquad: no CombatGrid at '%s', or no level to fight on." % grid_path)
		return
	var map := owner if owner != null else get_parent()
	var fog := get_node_or_null(fog_path) as FogOfWar
	client = Campaign.battle_on(map, grid.level, fog != null)
	if client == null:
		push_error("PlayerSquad: no battle could be made of this map.")
		return
	grid.board.fog = client.start.fog
	if fog != null:
		fog.begin(client.side, client.start.fog, client.remembered, client.start.looked)
		fog.seen_more.connect(client.remember)
	elif client.start.fog:
		push_error("PlayerSquad: no FogOfWar at '%s' to show the fog the battle is fought in." % fog_path)
	_bring_up_to_date(grid)
	_place_units(map, grid)
	select(_next_up(0))


func _unhandled_input(event: InputEvent) -> void:
	if locked:
		return
	# Shift+Tab also matches the plain Tab action, so check it first.
	if event.is_action_pressed(&"select_previous_unit"):
		cycle(-1)
	elif event.is_action_pressed(&"select_next_unit"):
		cycle(1)
	elif event.is_action_pressed(&"select_unit") and event is InputEventMouseButton:
		var unit := unit_at((event as InputEventMouseButton).position)
		# A click on anything else is left for other handlers.
		if unit not in members:
			return
		select(unit)
	else:
		return
	get_viewport().set_input_as_handled()


## Makes [param unit] the selected unit. Units outside the squad are ignored, and members who are down.
func select(unit: Unit) -> void:
	if locked or unit == selected or unit not in members or not unit.is_up():
		return
	# Not the one the battle opens on, whom nobody has picked.
	if selected != null:
		Sounds.play(&"select_unit")
	selected = unit
	selection_changed.emit(selected)


## Lets go of a fallen member, and if it was the one selected, hands the selection to
## whoever took its place in the line-up.
func _on_member_died(unit: Unit) -> void:
	var index := members.find(unit)
	if index < 0:
		return
	members.remove_at(index)
	if selected == unit:
		_hand_selection_to(_next_up(index))


## A member has gone down: they keep their place, but the selection goes on to the next who is up.
func _on_member_downed(unit: Unit) -> void:
	if selected == unit:
		_hand_selection_to(_next_up(members.find(unit)))


## A member is up again, to be selected if nobody was left who could be.
func _on_member_got_up(unit: Unit) -> void:
	if selected == null:
		_hand_selection_to(unit)


# The lock stops the player switching units mid-action, and this is not
# the player switching: the selection has nowhere to stay.
func _hand_selection_to(unit: Unit) -> void:
	selected = unit
	selection_changed.emit(selected)


## The first member who is up from place [param from] in the line-up on, going [param step] at a time and round from its end, or null.
func _next_up(from: int, step := 1) -> Unit:
	for off in members.size():
		var member := members[posmod(from + off * step, members.size())]
		if member.is_up():
			return member
	return null


## Takes out of the level what the battle has broken and worn away already, before
## anyone stands on it: nothing for a battle just begun.
func _bring_up_to_date(grid: CombatGrid) -> void:
	for piece: int in client.start.gone:
		if grid.level.rules.is_standing(piece):
			grid.level.rules.remove(piece, grid.level.data.slot_at(piece))
	if not (client.start.remains as Dictionary).is_empty():
		grid.level.volume.wear_to(client.start.remains)


## Puts every unit the battle has on the map, and tells each what it is.
func _place_units(map: Node, grid: CombatGrid) -> void:
	var units := get_node_or_null(units_path) as Node3D
	var placed := {}
	for facts: Dictionary in client.start.units:
		var unit: Unit
		if facts.node != "":
			unit = map.get_node_or_null(NodePath(facts.node)) as Unit
			if unit != null:
				unit.take_facts(facts)
				placed[unit] = true
		elif units != null and unit_scene != null:
			unit = unit_scene.instantiate() as Unit
			if unit != null:
				_enlist(unit, facts)
				units.add_child(unit, true)
				placed[unit] = true
		if unit == null:
			push_error("PlayerSquad: no unit to be '%s'." % facts.name)
			continue
		grid.board.take_on(unit.state)
		if facts.side == client.side:
			members.append(unit)
			unit.died.connect(_on_member_died.bind(unit))
			unit.downed.connect(_on_member_downed.bind(unit))
			unit.got_up.connect(_on_member_got_up.bind(unit))
		elif not client.start.sides[facts.side].ai or (unit.model != null and unit.model.own_colors):
			unit.add_child(EnemyStance.new())
	# Whoever the map places that is not in this battle, or has fallen in it.
	for node in get_tree().get_nodes_in_group(Unit.GROUP):
		if not placed.has(node):
			for group in node.get_groups():
				node.remove_from_group(group)
			(node as Unit).hide()
			node.queue_free()


## Makes [param unit], not yet on the map, who [param facts] says: on the player's
## side or not, and named after them, for the sake of the tree.
func _enlist(unit: Unit, facts: Dictionary) -> void:
	unit.remove_from_group(BattleMap.PLAYERS)
	unit.add_to_group(BattleMap.PLAYERS if facts.side == client.side else BattleMap.ENEMIES)
	unit.arriving = facts
	unit.wear(facts.figure)
	if facts.side == client.side:
		unit.character = Campaign.roster.find(facts.character)
	else:
		# Another player's, to look at: a copy, on no roster here.
		var sheets := SquadWire.read([facts.sheet], 1)
		unit.character = sheets[0] if not sheets.is_empty() else null
	var name_from := (facts.name as String).validate_node_name()
	unit.name = name_from if not name_from.is_empty() else "SquadMember"


## Moves the selection [param step] places through the squad, wrapping around and passing by those who are down.
func cycle(step: int) -> void:
	if members.is_empty():
		return
	select(_next_up(members.find(selected) + step, signi(step)))


## The unit whose pick body is under [param screen_position], if any; with
## [param past_squad], the first there that is not in the squad, as from over the shoulder of
## somebody who is.
func unit_at(screen_position: Vector2, past_squad := false) -> Unit:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null

	var from := camera.project_ray_origin(screen_position)
	var to := from + camera.project_ray_normal(screen_position) * camera.far
	var query := PhysicsRayQueryParameters3D.create(from, to, Unit.PICK_LAYER)
	var space := get_viewport().find_world_3d().direct_space_state
	var passed: Array[RID] = []
	var hit := space.intersect_ray(query)
	while not hit.is_empty():
		var unit := (hit.collider as Node).get_parent() as Unit
		if not past_squad or unit not in members:
			return unit
		passed.append(hit.rid)
		query.exclude = passed
		hit = space.intersect_ray(query)
	return null
