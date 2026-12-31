## A shield: something to raise against a hit, not to attack with.
##
## It goes in a weapon slot, and so is a [Weapon], but it is neither a gun nor a melee
## weapon by its tags: nothing shoots, strikes or reloads with it, and none of what a
## [Weapon] says of attacks counts for one. Carrying one costs a second weapon and
## nothing else; it goes with anything in the other slot, two-handed guns included.
##
## Whoever carries one may raise it as a reaction when a hit is about to land on them
## ([method Combatant.can_raise_shield]): it adds [member raised_defense] to their
## defense against that hit and every other until the turn is over (Docs/SHIELDS.md).
class_name Shield
extends Weapon

## Added to the bearer's defense while it is raised.
@export_range(0, 20, 1) var raised_defense := 1
## Whether its bearer can hunker down anywhere, behind the shield itself, and has full
## cover from every side while they do ([method Combatant.is_behind_shield]).
@export var hunker_anywhere := false


## Seconds before it lands that an attack stops, for shields to be raised against it
## ([ShieldReactions]).
const AHEAD := 0.1


## Whether the attack that the battle tells of in [param event] stops to be met with a
## shield, or parried: one that may yet be, or the computer's, which have been.
static func may_meet(event: Dictionary) -> bool:
	return event.has("held") or not (event.get("raised", []) as Array).is_empty()
