## One thing a computer-controlled unit has settled on doing next, or to stop for the turn.
##
## It is an order, just as a player's game would send it ([constant Battle.ORDERS]), and the [Battle] checks it, charges
## for it and carries it out as it does a player's: an [EnemyAI] can do nothing a player could not. A shot or a
## strike carries the odds it was chosen at, which are those it has to have.
class_name AIAction
extends RefCounted

## The order, but for whose it is, which is the battle's to say. Empty to stop for the turn.
var order := {}


func _init(what := {}) -> void:
	order = what


func is_end() -> bool:
	return order.is_empty()


## Walk through [param tiles], ending on the last of them.
static func move(tiles: Array[Vector3i]) -> AIAction:
	return AIAction.new({"kind": "move", "path": tiles})


## Take [param shot], at the odds in [param estimate].
static func shoot(shot: LineOfSight.Shot, estimate: HitChance.Estimate) -> AIAction:
	return AIAction.new({"kind": "shoot", "gun": shot.gun, "target": shot.target.id, "odds": estimate.odds})


## Strike [param target], next to the unit, with the melee weapon at [param blade] of its own.
static func strike(target: Combatant, blade: int, estimate: HitChance.Estimate) -> AIAction:
	return AIAction.new({"kind": "strike", "blade": blade, "target": target.id, "chance": estimate.chance})


## Throw the grenade it has ready at [param tile].
static func throw_at(tile: Vector3i) -> AIAction:
	return AIAction.new({"kind": "throw", "tile": tile})


## Use a medkit of [param carrier]'s on [param target].
static func treat(target: Combatant, carrier: Combatant) -> AIAction:
	return AIAction.new({"kind": "medkit", "target": target.id, "from": carrier.id})


static func stabilize(target: Combatant) -> AIAction:
	return AIAction.new({"kind": "stabilize", "target": target.id})


## Load a fresh magazine into the gun at [param gun] of its own. Not named [code]reload[/code]: called on the
## class, that would be the class's own [method Script.reload].
static func reload_gun(gun: int) -> AIAction:
	return AIAction.new({"kind": "reload", "gun": gun})


static func overwatch(gun: int) -> AIAction:
	return AIAction.new({"kind": "overwatch", "gun": gun})


static func hunker() -> AIAction:
	return AIAction.new({"kind": "hunker"})


## Do nothing more this turn.
static func end_turn() -> AIAction:
	return AIAction.new()
