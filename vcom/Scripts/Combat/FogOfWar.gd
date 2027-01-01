## The fog of war over a battle, as its player sees it: which of the enemy's units are
## shown, which ground is lit, and what is dim or dark because nobody in the squad sees
## it. Who can see whom is [LineOfSight]'s to say, by the same rules the battle settles
## every shot by; this asks it, for the player's own side, and shows the answer.
##
## Only for show. The battle tells a player's game about every unit there is, seen or
## not ([Battle]), so an enemy nobody sees is on the map all the same, moved and changed
## as the battle says, and only not drawn and not to be clicked on
## ([method Unit.set_fogged]): the moment somebody sees it, it is there as it now is.
##
## [b]Enemies[/b] are looked for the moment anyone goes from one tile to another, dies
## or has something solid shot away in front of them, walking or not. [b]Ground[/b] is
## the same question asked of a thousand tiles, so what each squad member sees of it is
## worked out over a few frames ([class Look], [constant LOOK_SHARE]) and lit once it is
## done, a step behind their feet; [FogCells] draws it. An enemy that is shown always
## stands on lit ground, though the squad may only see it lean out from there.
##
## Whoever has a part in an attack is shown while it plays out ([method bring_out]),
## from wherever in the fog, and is gone back into it once it is over
## ([method let_back]). Once the battle is decided the fog clears ([method lift]).
##
## A map with none of these is always fought without fog ([method PlayerSquad._ready]).
## Docs/FOG.md has the whole of it.
class_name FogOfWar
extends Node

## The squad has seen ground it never had before. [param ground] is all it ever has, for
## whoever has the battle to keep and give back to [method begin].
signal seen_more(ground: PackedByteArray)

## The global shader uniforms the fog is drawn by (FogOfWar.gdshaderinc).
const GLOBAL_THICKNESS := &"fog_of_war"
const GLOBAL_CELLS := &"fog_cells"
const GLOBAL_CORNER := &"fog_corner"
const GLOBAL_SIZE := &"fog_size"
## Seen by a camera, in [member Camera3D.cull_mask], has it see no fog: one that looks at a figure in
## a menu, in a world of its own ([method FigurePreview.make_camera]).
const FREE_LAYER := 1 << 20
## The most of a frame's time given to working out what the squad sees of the ground,
## so it keeps up with a walk however long a frame is, and how many tiles are looked at
## between glances at the clock.
const LOOK_SHARE := 0.2
const TILES_AT_ONCE := 16
## How far round someone shown for an attack the ground is lit, in tiles.
const LIT_ROUND := 2.5
## Seconds the fog takes to clear once the battle is over.
const LIFT_SECONDS := 1.5

@export var grid_path: NodePath = ^"../CombatGrid"
@export var coins_path: NodePath = ^"../Coins"

var _grid: CombatGrid
## The map's [Coins]. No more is said of what it is: they name the autoloads, and the
## grid, which names this, has to do without for a script run on its own to use it.
var _coins: Node
var _sight: LineOfSight
var _cells: FogCells
## Whose eyes it is seen through, and whether there is any fog here at all.
var _side := 0
var _on := false
## How thick the fog is, 1 until the battle is over, and whether it is clearing.
var _thickness := 1.0
var _lifting := false
## The ground the squad had seen before the map was opened, and what they looked with on the
## way to where they are that no map has shown ([method begin]).
var _remembered := PackedByteArray()
var _looked := []
## Where everyone stood when enemies were last looked for, by their place on the board.
var _stood: Array[Vector3i] = []
## The enemies the squad sees, as a set of [Combatant]s, and whoever is shown for the
## sake of an attack, each with the tile it was last on: it may not live to the end.
var _seen := {}
var _brought_out := {}
## What each of the squad sees of the ground, by [Combatant]: what is lit for them now,
## and, until it is done, what is being worked out to take its place.
var _looks := {}
var _coming := {}
## Looks nobody has any more, but had: from the tiles of a walk quicker than they could be
## worked out, or that was never shown. What was seen with them is only remembered.
var _late: Array[Look] = []
## Every look worked out on the ground as it is, by the tiles it is from: squad members
## go back and forth.
var _known := {}
## Every tile on the map, for looks to go through.
var _tiles: Array[Vector3i] = []
## Whether anything has left the rules since enemies were last looked for, and the cells
## something solid has gone from.
var _ground_changed := false
var _opened: Array[Vector3i] = []
## Whether what is lit has to be put together again.
var _stale := false


## What is seen of the ground with one pair of [LineOfSight.Eyes], worked out a part at
## a time.
class Look:
	var eyes: LineOfSight.Eyes
	## The tiles seen, by index ([method Board.index_of]).
	var tiles := PackedInt32Array()
	var _next := 0
	var _through: Array[Vector3i]

	func _init(with: LineOfSight.Eyes, through: Array[Vector3i]) -> void:
		eyes = with
		_through = through

	func is_done() -> bool:
		return _next >= _through.size()

	## Looks at a few more tiles.
	func go_on(sight: LineOfSight, board: Board) -> void:
		var stop := mini(_next + TILES_AT_ONCE, _through.size())
		while _next < stop:
			var tile := _through[_next]
			_next += 1
			if tile == eyes.tile or sight.sees_tile(eyes, tile):
				tiles.append(board.index_of(tile))


## Has the battle seen through [param side]'s eyes, in the fog if it is [param on].
## Before it is ready, as the squad is put on the map ([PlayerSquad]). In a battle the
## player is back in, [param remembered] is the ground the squad had seen
## ([signal seen_more]) and [param looked] what it has looked with since
## ([member Battle.Team.looked]); nothing, in one just begun.
func begin(side: int, on: bool, remembered: PackedByteArray, looked: Array) -> void:
	_side = side
	_on = on
	_remembered = remembered
	_looked = looked


func _ready() -> void:
	_grid = get_node_or_null(grid_path) as CombatGrid
	if _grid == null or _grid.board == null:
		push_error("FogOfWar: no CombatGrid at '%s', so no fog." % grid_path)
		_on = false
	if not _on:
		RenderingServer.global_shader_parameter_set(GLOBAL_THICKNESS, 0.0)
		set_process(false)
		return
	_grid.fog = self
	_sight = LineOfSight.new(_grid.board)
	_grid.level.rules.removed.connect(_on_piece_removed)
	_coins = get_node_or_null(coins_path)
	if _coins == null:
		push_error("FogOfWar: no Coins at '%s': coins nobody sees stay in view." % coins_path)
	else:
		_coins.child_entered_tree.connect(_on_coin_added)
	_cells = FogCells.new(_grid.board)
	_cells.remember(_remembered)
	RenderingServer.global_shader_parameter_set(GLOBAL_CELLS, _cells.texture)
	var corner := Vector3(_grid.board.sight_corner())
	var size := Vector3(_grid.board.sight_size())
	RenderingServer.global_shader_parameter_set(GLOBAL_CORNER, _grid.board.frame * corner)
	RenderingServer.global_shader_parameter_set(GLOBAL_SIZE, size)
	RenderingServer.global_shader_parameter_set(GLOBAL_THICKNESS, 1.0)
	_tiles = _grid.board.tiles()
	for each: Array in _looked:
		_late.append(Look.new(LineOfSight.Eyes.told(each), _tiles))
	# All of it at once this first time, so nothing is seen to appear.
	_look_for_enemies()
	_look_on(INF)
	_cells.fade(INF)
	# Whether or not any of it is new: with the line down, whoever keeps it may have missed
	# some.
	seen_more.emit(_cells.memory())


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(GLOBAL_THICKNESS, 0.0)


func _process(delta: float) -> void:
	if _lifting:
		_thickness = move_toward(_thickness, 0.0, delta / LIFT_SECONDS)
		RenderingServer.global_shader_parameter_set(GLOBAL_THICKNESS, _thickness)
		if _thickness == 0.0:
			set_process(false)
		return
	if _has_anyone_moved() or _ground_changed:
		_look_for_enemies()
	_look_on(delta * LOOK_SHARE)
	if _cells.has_grown():
		seen_more.emit(_cells.memory())
	_cells.fade(delta)


## Whether the player is shown [param unit]: their own, an enemy one of the squad sees,
## or anyone taking part in an attack.
func shows(unit: Unit) -> bool:
	return not is_fogged() or unit.state.side == _side or _seen.has(unit.state) or _brought_out.has(unit.state)


## Whether the squad would see [param unit] if it stood on [param tile], as it does on
## its way along a path.
func would_show(unit: Unit, tile: Vector3i) -> bool:
	if not is_fogged() or unit.state.side == _side or _brought_out.has(unit.state):
		return true
	var pinned: Variant = unit.state.pinned
	unit.state.pinned = _grid.tile_position(tile)
	var seen := _sight.is_revealed(unit.state, _side)
	unit.state.pinned = pinned
	return seen


## Whether anything can be hidden here: false with no fog of war, or once it has lifted.
func is_fogged() -> bool:
	return _on and not _lifting


## Shows [param units], wherever in the fog they are, and the ground round them, until
## [method let_back]: everyone with a part in an attack about to play out.
func bring_out(units: Array[Unit]) -> void:
	if not is_fogged():
		return
	for unit in units:
		_brought_out[unit.state] = _grid.board.tile_at(unit.state.position)
	_show_enemies()
	_stale = true


## Whether anyone is only shown for the sake of an attack: nobody in the squad sees them.
func has_brought_out() -> bool:
	return is_fogged() and _brought_out.keys().any(
		func(unit: Combatant) -> bool: return unit.side != _side and not _seen.has(unit))


## Lets whoever was brought out for an attack go back into the fog, but those the squad
## sees.
func let_back() -> void:
	if _brought_out.is_empty():
		return
	_brought_out.clear()
	_show_enemies()
	_stale = true


## Clears the fog, as the battle is over: everyone is shown, and all the ground.
func lift() -> void:
	if not is_fogged():
		return
	_lifting = true
	# The report on a battle given up is over it at once, and the game paused behind that.
	process_mode = PROCESS_MODE_ALWAYS
	_show_enemies()
	for coin in _coins.get_children() if _coins != null else []:
		(coin as Coin).set_fogged(false)


# --- Looking ---------------------------------------------------------------


## Whether anyone is on another tile than when this was last asked, or has fallen or got up.
func _has_anyone_moved() -> bool:
	var stand: Array[Vector3i] = []
	for each in _grid.board.combatants:
		stand.append(_grid.board.tile_at(each.position) if not each.is_dead() else Vector3i.MIN)
		stand.append(Vector3i.ZERO if each.is_up() else Vector3i.MIN)
	if stand == _stood:
		return false
	_stood = stand
	return true


## Finds the enemies the squad sees from where everyone now stands, those who lie there among them, and has what it sees
## of the ground worked out from there. With nobody left in the squad to look, what was
## seen last stays as it was: the battle is about to be over.
func _look_for_enemies() -> void:
	var board := _grid.board
	if _ground_changed:
		_ground_changed = false
		_known.clear()
		_find_new_tiles()
	var squad := board.combatants.filter(func(each: Combatant) -> bool: return each.side == _side and each.is_up())
	if squad.is_empty():
		return
	_seen.clear()
	for each in board.combatants:
		if each.side != _side and not each.is_dead() and _sight.is_revealed(each, _side):
			_seen[each] = true
	_show_enemies()
	var unfinished := _coming.values()
	_coming.clear()
	for unit: Combatant in _looks.keys():
		if not unit in squad:
			_looks.erase(unit)
	for unit: Combatant in squad:
		var eyes := _sight.eyes_of(unit)
		var from := eyes.facts()
		if not _known.has(from):
			_known[from] = Look.new(eyes, _tiles)
		if _looks.get(unit) != _known[from]:
			_coming[unit] = _known[from]
	for look: Look in unfinished:
		if not look in _coming.values():
			_late.append(look)
	_stale = true


## Brings the tiles there are up to date with whatever has gone: looking for all of them
## again would hold up the very frame something is seen to break in.
func _find_new_tiles() -> void:
	# Looks not done yet go on through the ones there were.
	_tiles = _tiles.duplicate()
	for cell in _opened:
		_cells.open_up(cell)
		# The one on top of it has gone, and there may be one where it was, or under it
		# with the room for somebody's head.
		for up in range(1 - Board.UNIT_HEIGHT, 2):
			var tile := cell + Vector3i.UP * up
			_tiles.erase(tile)
			if _grid.board.is_tile(tile):
				_tiles.append(tile)
	_opened.clear()


## Goes on working out what the squad sees of the ground, for up to [param seconds], and
## lights whatever has changed. With that done, what it saw on the way there.
func _look_on(seconds: float) -> void:
	var until := Time.get_ticks_usec() + seconds * 1e6
	for unit: Combatant in _coming.keys():
		if not _finish(_coming[unit], until):
			break
		_looks[unit] = _coming[unit]
		_coming.erase(unit)
		_stale = true
	if _stale:
		_stale = false
		_light()
	while _coming.is_empty() and not _late.is_empty() and _finish(_late[0], until):
		_cells.recall(_late.pop_front().tiles)


## Goes on with [param look] until it is done, or it is [param until], by the clock in
## microseconds. Whether it is done.
func _finish(look: Look, until: float) -> bool:
	while not look.is_done():
		look.go_on(_sight, _grid.board)
		if Time.get_ticks_usec() >= until:
			break
	return look.is_done()


## Lights what the squad sees, with the ground under every enemy shown and round anyone
## shown only for an attack.
func _light() -> void:
	var board := _grid.board
	var tiles := {}
	for look: Look in _looks.values():
		for tile in look.tiles:
			tiles[tile] = true
	for unit: Combatant in _seen:
		tiles[board.index_of(board.tile_at(unit.position))] = true
	for unit: Combatant in _brought_out:
		if not unit.is_dead():
			_brought_out[unit] = board.tile_at(unit.position)
		if not _seen.has(unit) and unit.side != _side:
			_light_round(_brought_out[unit], tiles)
	tiles.erase(-1)
	_cells.light(tiles)
	if _coins != null:
		for coin in _coins.get_children():
			_hide_coin(coin as Coin)


func _light_round(tile: Vector3i, tiles: Dictionary) -> void:
	var board := _grid.board
	var reach := ceili(LIT_ROUND)
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			if Vector2(x, z).length() > LIT_ROUND:
				continue
			for y in range(-Board.MAX_DROP, Board.MAX_CLIMB + 1):
				var other := tile + Vector3i(x, y, z)
				if board.is_tile(other) and board.is_line_clear(LineOfSight.eye_cell(tile), LineOfSight.eye_cell(other)):
					tiles[board.index_of(other)] = true


# --- Hiding ----------------------------------------------------------------


func _show_enemies() -> void:
	for each in _grid.board.combatants:
		var unit := Unit.of(each)
		if unit != null:
			unit.set_fogged(not shows(unit))


func _on_piece_removed(_piece: int, slot: Vector3i) -> void:
	_ground_changed = true
	if LevelData.is_centre(slot):
		_opened.append(LevelData.cell_of(slot))


func _on_coin_added(node: Node) -> void:
	# Once it has been put where it goes.
	_hide_coin.call_deferred(node as Coin)


## A coin on a tile nobody sees is not shown: whether it is still there, only being
## there to see tells.
func _hide_coin(coin: Coin) -> void:
	if coin == null or not is_instance_valid(coin) or not coin.is_inside_tree() or not is_fogged():
		return
	coin.set_fogged(not _cells.is_lit(_grid.board.index_of(coin.tile)))
