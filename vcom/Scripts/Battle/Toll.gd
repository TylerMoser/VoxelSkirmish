## What one strike or blast did to the level: the pieces it broke and the seed
## everything it wore was worn by. The [Battle] works it out on its own copy of the
## level and sends it, so every player's game breaks exactly the same pieces, and
## wears the same voxels, where the round is seen to land.
##
## What the broken pieces held up is not in it: that comes down by rule
## ([method Board.bring_down]), the same everywhere once the same pieces break.
class_name Toll
extends RefCounted

## What decides the shape of the bite or crater, and through
## [method seed_for] of the hole each broken piece leaves.
var seed := 0
## The pieces broken, in the order they broke.
var broke := PackedInt32Array()
## The pieces whose glass shattered as the round, or the grenade, flew by.
var panes := PackedInt32Array()
## The coins they left, each as [code][id, tile, piece][/code]: the coin's own
## number, the tile it lies on and the piece it came out of, which for one that
## fell first is seen to break only where it lands.
var coins: Array = []
## Whether [member broke] is the battle's word. False for one made up on the spot,
## by a probe with no battle behind it, whose pieces the terrain works out itself.
var settled := false


func _init(from: int) -> void:
	seed = from


## The seed for the rim of the hole piece [param piece] leaves.
func seed_for(piece: int) -> int:
	return hash([seed, piece])


func facts() -> Dictionary:
	return {"seed": seed, "broke": broke, "panes": panes, "coins": coins}


## One that did nothing at all.
static func none() -> Toll:
	var toll := Toll.new(0)
	toll.settled = true
	return toll


static func told(facts_of: Dictionary) -> Toll:
	var toll := Toll.new(facts_of.seed)
	toll.broke = facts_of.broke
	toll.panes = facts_of.panes
	toll.coins = facts_of.coins
	toll.settled = true
	return toll
