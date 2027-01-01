## Decides what a computer-controlled unit does. Each unit is handed one of
## these as a shared resource ([member Combatant.ai], [member EnemyType.ai]), the way it
## is handed a [Weapon].
##
## It only ever decides. On the computer's turn the [Battle] has it think over what a unit does
## next ([method think]), once for each thing it does, and carries that out as it would a player's order;
## and it is asked whether, and when, one on overwatch fires at somebody walking by
## ([method choose_reaction]). All it has to go by is the [Tactics] it is given, which know no more than
## the unit's side does ([Intel]).
##
## For a new kind of enemy extend this, or, far more often, give a [TacticalAI] other numbers or other
## things to weigh. Docs/ENEMY_AI.md has both.
##
## Shared between every unit that uses it, so an AI must stay stateless:
## anything it works out belongs in the [Tactics] or the [AIThought] it is at.
class_name EnemyAI
extends Resource

## The worst chance to hit, as a percentage, that is worth a reaction.
@export_range(1, 100, 1, "suffix:%") var least_reaction_chance := 10
## The chance to hit it does not wait for anything better than.
@export_range(1, 100, 1, "suffix:%") var good_reaction_chance := 60


## A shot a unit on overwatch could take at somebody walking by.
class ReactionShot:
	var unit: Combatant
	## How far along the walk, in tiles.
	var at := 0
	var shot: LineOfSight.Shot
	var estimate: HitChance.Estimate


## Starts to think over what the unit [param tactics] are for does next. It need not be done at once:
## the [Battle] has it go on a little at a time ([method AIThought.go_on]), so that the game does not
## stop for it. One with little to think about only overrides [method choose_action].
func think(tactics: Tactics) -> AIThought:
	return AIThought.new(choose_action(tactics))


## What the unit does next: null to stop for the turn, as [method AIAction.end_turn] is.
func choose_action(_tactics: Tactics) -> AIAction:
	return null


## Which of [param shots], all one unit's at the same walk and in the order they come, it takes, or null for none.
##
## It goes by no more than a player has to, who sees whoever walks only as far as they have got: it fires at the first good
## chance, and failing that as they are about to go out of sight or come to a stop. That something better would have come
## it is not told, though it is all there.
func choose_reaction(shots: Array[ReactionShot]) -> ReactionShot:
	var latest: ReactionShot = null
	for option in shots:
		if latest != null and option.at > latest.at + 1 and latest.estimate.chance >= least_reaction_chance:
			break
		latest = option
		if option.estimate.chance >= good_reaction_chance:
			return option
	return latest if latest != null and latest.estimate.chance >= least_reaction_chance else null
