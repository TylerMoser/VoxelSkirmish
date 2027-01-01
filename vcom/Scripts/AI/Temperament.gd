## What sort of fighter a computer-controlled unit is, in numbers: how it weighs what it might gain against what it might
## lose, and how near it likes to be. Every [AIBehavior] and [AIConsideration] goes by these, and none of them asks what
## kind of unit it is for.
##
## A point is a point of health, its own or an enemy's. So a unit with a [member caution] of 1 would as soon
## do 3 damage as be spared 3.
##
## Stateless, like the [TacticalAI] it belongs to. These are the numbers to change to make the computer play otherwise,
## or better or worse.
class_name Temperament
extends Resource

@export_group("What counts")
## What every point of damage it may expect to take next turn is worth avoiding.
@export_range(0.0, 3.0, 0.05) var caution := 0.4
## How much of its caution, and of what it makes of lying in wait, it loses for every turn of its side's in which nobody
## has been hurt, so that nobody hides from a fight for good.
@export_range(0.0, 1.0, 0.05) var impatience := 0.15
## What downing an enemy is worth, on top of the damage that takes.
@export_range(0.0, 30.0, 0.5) var kill_worth := 8.0
## What a hit is worth though their armor should stop all of it: it has them raise their shield, and beats doing nothing.
@export_range(0.0, 5.0, 0.1) var spite := 0.3
## What a point of damage to its own side by its own grenade costs.
@export_range(0.0, 5.0, 0.1) var care_for_friends := 2.0
## What getting somebody of its side on their feet again is worth.
@export_range(0.0, 30.0, 0.5) var rescue_worth := 7.0
## What part of what an overwatch shot would do, if it came to one, it is worth to wait for it.
@export_range(0.0, 2.0, 0.05) var watchfulness := 0.75

@export_group("Where to be")
## What every step nearer to its enemies is worth, as long as it is further off than it likes, while it sees any of
## them, and while it is looking for them.
@export_range(0.0, 2.0, 0.05) var eagerness := 0.3
@export_range(0.0, 2.0, 0.05) var searching := 0.45
## What every step it is nearer than it likes costs it.
@export_range(0.0, 2.0, 0.05) var standoff := 0.1
## How far off it may like to be at the most, in tiles, whatever it carries; and what part of its best damage it still has to
## do from there, which says where between here and there that is ([method Tactics.best_range]).
@export_range(1, 20, 1) var longest_range := 12
@export_range(0.5, 1.0, 0.05) var range_tolerance := 0.8
## What half cover from where its enemies are is worth in itself, and full cover twice over, besides what it saves it.
@export_range(0.0, 5.0, 0.1) var love_of_cover := 0.7
## What every tile further than [member company] from the nearest of its own side costs it, and being right next to
## one, where a grenade would catch both.
@export_range(0.0, 2.0, 0.05) var loneliness := 0.2
@export_range(1, 20, 1) var company := 7
@export_range(0.0, 5.0, 0.1) var crowding := 0.6
