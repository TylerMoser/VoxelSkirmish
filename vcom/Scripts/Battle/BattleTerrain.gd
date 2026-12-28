## Breaks and wears a [Battle]'s own copy of the level, as rounds and grenades
## strike it, and says what broke ([Toll]) for every player's game to show. It is
## the deciding half of what [TerrainDestruction] plays out on a map, in the same
## order, so the voxels left are the same.
##
## It keeps the coins too: rolls for one from each block that breaks
## ([member Destruction.coin_chance]), knows which tile each lies on, and drops
## them with the ground under them.
class_name BattleTerrain
extends RefCounted

var board: Board
## The tile each coin on the map lies on, by the coin's number.
var coins := {}
## Every piece broken or fallen so far, for a player who joins again.
var gone := PackedInt32Array()

var _rng: RandomNumberGenerator
var _next_coin := 1


func _init(on: Board, rng: RandomNumberGenerator) -> void:
	board = on
	_rng = rng


## A round flown along [param path], doing [param damage] to what it strikes.
func shoot(path: Ballistics.Path, damage: int) -> Toll:
	var toll := _new_toll()
	toll.panes = board.wear.glass_along(path.from, path.to)
	board.wear.shatter(toll.panes)
	var hit := path.struck
	if hit != null and hit.piece >= 0:
		var broken := PackedInt32Array([hit.piece])
		if board.wears_away(hit.piece):
			broken = board.wear.chip(hit, damage, toll.seed).broken
		_break_all(toll, board.top_down(broken))
	return _settled(toll)


## A blast at [param origin] reaching [param cells], doing [param damage] to what
## is in them, off a grenade thrown along [param arc].
func blast(arc: PackedVector3Array, origin: Vector3, cells: Array[Vector3i], damage: int) -> Toll:
	var toll := _new_toll()
	for at in range(1, arc.size()):
		var panes := board.wear.glass_along(arc[at - 1], arc[at])
		board.wear.shatter(panes)
		toll.panes.append_array(panes)
	var broken := board.wear.crater(origin, cells, damage, toll.seed).broken
	broken.append_array(board.breakable_in(cells))
	_break_all(toll, board.top_down(broken))
	board.wear.shatter(board.wear.glass_near(origin, VoxelWear.GLASS_BLAST_REACH))
	return _settled(toll)


## A unit steps from tile [param from] to tile [param to], through any window
## between them.
func pass_through(from: Vector3i, to: Vector3i) -> void:
	board.wear.shatter(board.wear.glass_passing(from, to))
	board.volume.settle()


## Takes every coin on [param tile], and returns how many there were.
func take_coins(tile: Vector3i) -> int:
	var taken := 0
	for coin: int in coins.keys():
		if coins[coin] == tile:
			coins.erase(coin)
			taken += 1
	return taken


## The coins on the map, each as [code][id, tile][/code], to send.
func coin_list() -> Array:
	var list := []
	for coin: int in coins:
		list.append([coin, coins[coin]])
	return list


func _new_toll() -> Toll:
	var toll := Toll.new(_rng.randi())
	toll.settled = true
	return toll


## Breaks each of [param pieces] still standing, in order, as
## [TerrainDestruction] does: out of the rules, its voxels gone and the hole it
## leaves worn ragged, then everything it held up gone with it, to fall.
func _break_all(toll: Toll, pieces: PackedInt32Array) -> void:
	var landing := []
	for piece in pieces:
		var destruction := board.destruction_of(piece)
		if destruction == null or not board.rules.is_standing(piece):
			continue
		var slot := board.data.slot_at(piece)
		toll.broke.append(piece)
		gone.append(piece)
		board.rules.remove(piece, slot)
		board.wear.take_piece(piece)
		if destruction is VoxelDestruction:
			board.wear.roughen_hole(slot, toll.seed_for(piece))
		_roll_coin(toll, landing, piece, LevelData.cell_of(slot))
		for fell in board.bring_down(slot):
			gone.append(fell)
			board.wear.take_piece(fell)
			_roll_coin(toll, landing, fell, LevelData.cell_of(board.data.slot_at(fell)))
	# Where each coin ends up is known only once everything has gone.
	for coin: Array in landing:
		var tile: Variant = board.landing_under(coin[1])
		var at: Vector3i = tile if tile != null else coin[1]
		coins[coin[0]] = at
		toll.coins.append([coin[0], at, coin[2]])


func _roll_coin(_toll: Toll, landing: Array, piece: int, cell: Vector3i) -> void:
	if _rng.randf() < board.destruction_of(piece).coin_chance:
		landing.append([_next_coin, cell, piece])
		_next_coin += 1


## Drops the coins whose ground has gone, and lets the volume forget what only
## something drawing it would want.
func _settled(toll: Toll) -> Toll:
	for coin: int in coins:
		var tile: Variant = board.landing_under(coins[coin])
		if tile != null:
			coins[coin] = tile
	board.volume.settle()
	return toll
