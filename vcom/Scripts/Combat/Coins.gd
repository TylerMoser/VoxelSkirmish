## The coins lying about the battlefield, for the squad to pick up, as they are seen.
##
## A block may leave a coin as it breaks ([member Destruction.coin_chance]). The
## [Battle] rolls for it, says which tile it ends up on ([member Toll.coins]) and
## pays whoever walks over it ([member Battle.Team.purse]); this
## shows it: the coin appears as its block is seen to break
## ([signal TerrainDestruction.block_broken]), floating at the top of the cell it
## broke in, where it stood or where it landed after a fall. Several on one tile
## stack up, each [constant STACK_STEP] over the one below. When the ground
## under a tile goes, its coins drop to the tile below, as a unit there would.
##
## A unit takes every coin on each tile it passes through, however it
## gets there: along a move's path, stepping out to shoot, or dropping as the
## ground gives way. What the squad picks up is called over the member's head.
## Another player's units take coins as well, and the computer's pass them by.
##
## Once the battle is won the [TurnManager] calls [method sweep], which takes up
## every coin left on the map, and any coin a block still falling leaves after.
##
## Nothing waits for a coin or reads one. As each turn begins, the map is made to
## show just the coins the battle says are on it ([method lay_out]).
class_name Coins
extends Node3D

## How far apart, in cells, the coins stacked on one tile float: more than a
## coin's height (0.567, nine voxels) and its bob up and down, so they never
## touch.
const STACK_STEP := 0.7

@export_group("Nodes")
@export var grid_path: NodePath = ^"../CombatGrid"
@export var destruction_path: NodePath = ^"../TerrainDestruction"
@export var overlay_path: NodePath = ^"../HUD/ShotOverlay"
@export var squad_path: NodePath = ^"../PlayerSquad"

var _grid: CombatGrid
var _overlay: ShotOverlay
var _squad: PlayerSquad
## Tile -> the coins on it, bottom first.
var _piles := {}
## Set once the battle is won and every coin on the map taken up: a coin left
## after that is taken the moment it appears.
var _swept := false


func _ready() -> void:
	_grid = get_node_or_null(grid_path) as CombatGrid
	var destruction := get_node_or_null(destruction_path) as TerrainDestruction
	if _grid == null or destruction == null:
		push_error("Coins: missing CombatGrid or TerrainDestruction, so no coins.")
		set_process(false)
		return
	# Only to call what a pickup came to, so a scene without one still shows them.
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	if _overlay == null:
		push_error("Coins: no ShotOverlay at '%s'." % overlay_path)
	_squad = get_node_or_null(squad_path) as PlayerSquad
	destruction.block_broken.connect(_on_block_broken)
	# Those lying about already, on a map opened again part way through a battle.
	if _squad != null and _squad.client != null:
		lay_out(_squad.client.start.coins)


# Every frame, not now and then: a unit crosses a tile in a fifth of a
# second, and a coin it passed over must not be left behind it.
func _process(_delta: float) -> void:
	if _piles.is_empty():
		return
	_drop_stranded()
	for node in get_tree().get_nodes_in_group(Unit.GROUP):
		var unit := node as Unit
		if unit == null or unit.health <= 0 or not _takes_coins(unit):
			continue
		var tile := _grid.tile_at(unit.global_position)
		if _piles.has(tile):
			_take(tile, _grid.cell_center(LineOfSight.eye_cell(tile)), _is_ours(unit), unit.state.coin_gold())


## How many coins are seen lying on the map.
func count() -> int:
	var coins := 0
	for pile: Array in _piles.values():
		coins += pile.size()
	return coins


## Every coin on the map, each as [code][id, tile][/code], those of blocks not yet
## seen to break among them.
func list() -> Array:
	var coins: Array = _grid.coins_due.values().duplicate()
	for tile: Vector3i in _piles:
		for coin: Coin in _piles[tile]:
			coins.append([coin.id, tile])
	return coins


## Makes the coins seen on the map those of [param coins], each as
## [code][id, tile][/code]: whatever had strayed. One still to come out of a block
## is left to.
func lay_out(coins: Array) -> void:
	var wanted := {}
	for entry: Array in coins:
		wanted[entry[0]] = entry[1]
	for tile: Vector3i in _piles.keys():
		var staying := []
		for coin: Coin in _piles[tile]:
			if wanted.get(coin.id) == tile:
				staying.append(coin)
				wanted.erase(coin.id)
			else:
				coin.take()
		if staying.is_empty():
			_piles.erase(tile)
		else:
			_piles[tile] = staying
	for entry: Array in _grid.coins_due.values():
		wanted.erase(entry[0])
	for id: int in wanted:
		_put(id, wanted[id])


## Takes up every coin left on the map, calling what each tile's came
## to over it, as the battle is won. From then on a coin is taken up as it
## appears.
func sweep() -> void:
	_swept = true
	for tile: Vector3i in _piles.keys():
		_take(tile, _rest_point(tile, 0), true)


func _is_ours(unit: Unit) -> bool:
	return unit.is_in_group(BattleMap.PLAYERS)


## Whether a player has [param unit]: the computer's leave coins be.
func _takes_coins(unit: Unit) -> bool:
	if _is_ours(unit):
		return true
	var client := _squad.client if _squad != null else null
	return client != null and not client.start.sides[unit.state.side].ai


func _on_block_broken(cell: Vector3i, piece: int) -> void:
	if not _grid.coins_due.has(piece):
		return
	var due: Array = _grid.coins_due[piece]
	_grid.coins_due.erase(piece)
	_put(due[0], cell)
	Sounds.play_at(&"coin_appear", _rest_point(cell, 0))
	if _swept:
		_take(cell, _rest_point(cell, 0), true)


## Shows the coin the battle calls [param id] on [param tile], over any there.
func _put(id: int, tile: Vector3i) -> void:
	var pile: Array = _piles.get_or_add(tile, [])
	var coin := Coin.new()
	coin.id = id
	coin.tile = tile
	add_child(coin)
	coin.global_position = _rest_point(tile, pile.size())
	pile.append(coin)


## Drops the coins on any tile whose ground has gone to the tile below, on top
## of any already there. Coins with no ground anywhere below stay where they
## are.
func _drop_stranded() -> void:
	for tile: Vector3i in _piles.keys():
		if _grid.is_solid(tile + Vector3i.DOWN):
			continue
		var landing: Variant = _grid.tile_under(tile)
		if landing == null:
			continue
		var below: Array = _piles.get_or_add(landing, [])
		for coin: Coin in _piles[tile]:
			coin.tile = landing
			coin.drop_to(_rest_point(landing, below.size()))
			below.append(coin)
		_piles.erase(tile)


## Has every coin on [param tile] picked up, calling what they came to at
## [param over] if it was [param ours], each worth [param each] to whoever walked on to them
## ([method Combatant.coin_gold]).
func _take(tile: Vector3i, over: Vector3, ours: bool, each := Battle.COIN_GOLD) -> void:
	var pile: Array = _piles[tile]
	_piles.erase(tile)
	for coin: Coin in pile:
		coin.take()
	if ours:
		Sounds.play_at(&"coin_pickup", over)
	if ours and _overlay != null:
		_overlay.flash_pickup(over, "+%d Gold" % (pile.size() * each))


## Where the coin [param index] up the pile on [param tile] rests: the first at
## the top of the tile's cell, each after it [constant STACK_STEP] higher.
func _rest_point(tile: Vector3i, index: int) -> Vector3:
	var middle := _grid.cell_center(tile)
	var top := middle + (middle - _grid.tile_position(tile))
	return top + Vector3.UP * STACK_STEP * index
