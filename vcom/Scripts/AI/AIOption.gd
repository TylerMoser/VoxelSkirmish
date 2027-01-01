## Something a unit could do from some tile, as an [AIBehavior] puts it to the [TacticalThought] that is planning its
## turn: what it costs, what it is worth, and how to go about it.
##
## It may stand for more than one action, such as two shots at the same target. Only the first of them is ever
## done before the unit thinks again.
class_name AIOption
extends RefCounted

## The actions it takes, all of them together.
var cost := 0
## What it is worth, in the points a [Temperament] goes by.
var worth := 0.0
## The first thing to do for it. Null for one from a tile the unit has yet to get to: it will see once it is there.
var action: AIAction


func _init(takes: int, is_worth: float, first: AIAction = null) -> void:
	cost = takes
	worth = is_worth
	action = first
