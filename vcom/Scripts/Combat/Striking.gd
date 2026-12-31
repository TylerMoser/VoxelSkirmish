## What a melee strike does to more than the health of whoever it is made on: who else an
## axe cleaves through, and where a hammer pushes them. The [Battle] settles a strike by
## it, and what a player is shown of one being lined up is worked out by it too.
class_name Striking
extends RefCounted

var _board: Board


func _init(board: Board) -> void:
	_board = board


## Everyone else [param striker] hits with a weapon that cleaves ([member Weapon.cleave])
## as it lands on [param target]: every living enemy next to them both, corner to corner
## included, whom the striker could have struck instead, being revealed to its side.
func cleaved(striker: Combatant, target: Combatant) -> Array[Combatant]:
	var caught: Array[Combatant] = []
	var line_of_sight := LineOfSight.new(_board)
	var from := _board.tile_at(striker.position)
	var at := _board.tile_at(target.position)
	for other in _board.combatants:
		if other == target or other.side == striker.side or not other.is_alive():
			continue
		var tile := _board.tile_at(other.position)
		if (
			Tactics.is_next_to(from, tile) and Tactics.is_next_to(at, tile)
			and line_of_sight.is_revealed(other, striker.side)
		):
			caught.append(other)
	return caught


## The tile a weapon that pushes ([member Weapon.push]) sends [param target] to, struck by
## [param striker] beside them: the next one straight on from the two of them, or the ground
## under it if that is lower. Null if they cannot be pushed ([method Board.shove]).
## [param taken] is the tiles somebody stands on, a set.
func pushed_to(striker: Combatant, target: Combatant, taken: Dictionary) -> Variant:
	var from := _board.tile_at(striker.position)
	var at := _board.tile_at(target.position)
	return _board.shove(at, Vector2i(signi(at.x - from.x), signi(at.z - from.z)), taken)
