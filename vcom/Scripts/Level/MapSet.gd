@tool
## The plots and parcels battles are made of (Docs/PLOTS.md): one plot is drawn for each
## battle, and a parcel for each of its slots ([BattleLayout]). Which set is fought on is
## [constant IN_USE]; another look of country would be another set.
##
## A battle's players are told its plot and parcels by their places in these lists
## ([method BattleLayout.facts]), so both have to have the same ones: [method fingerprint]
## is part of what two games compare before they play ([method MatchServer.build]).
class_name MapSet
extends Resource

const IN_USE := "res://Resources/Maps/Grassland.tres"

## Each a scene whose root is a [Plot].
@export var plots: Array[PackedScene] = []
## Each a scene whose root is a [Parcel].
@export var parcels: Array[PackedScene] = []

var _plots: Array[Plot.Plan] = []
var _parcels: Array[Parcel.Plan] = []

static var _current: MapSet


## The set battles are fought on.
static func current() -> MapSet:
	if _current == null:
		_current = load(IN_USE) as MapSet
		if _current == null:
			push_error("MapSet: none at '%s'." % IN_USE)
			_current = MapSet.new()
	return _current


## What each of [member plots] has for a battle, in order: read from their scenes the first
## time, or [param afresh], since in the editor they may have been painted since.
func plot_plans(afresh := false) -> Array[Plot.Plan]:
	if afresh or _plots.size() != plots.size():
		_plots.clear()
		for scene in plots:
			_plots.append(Plot.read(scene))
	return _plots


## The same of [member parcels].
func parcel_plans(afresh := false) -> Array[Parcel.Plan]:
	if afresh or _parcels.size() != parcels.size():
		_parcels.clear()
		for scene in parcels:
			_parcels.append(Parcel.read(scene))
	return _parcels


## A number two games have alike only if everything their battles are laid out from is:
## every piece of every plot and parcel, where the starts and the slots are, and their order.
func fingerprint() -> int:
	var parts := []
	for plan in plot_plans():
		parts.append_array([plan.level.kinds, plan.level.pieces, plan.starts])
		for slot in plan.slots:
			parts.append_array([slot.cell, slot.size])
	for plan in parcel_plans():
		parts.append_array([plan.level.kinds, plan.level.pieces, plan.size])
	return hash(parts)
