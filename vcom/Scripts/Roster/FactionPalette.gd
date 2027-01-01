## What the colours of a [Faction]'s models are called, for the player to recolour
## them by ([RecolorPage]). All of a faction's models share one palette, laid out in
## rows of [constant ROW] places, a row for each kind of thing: Cloth is places 1 to 8,
## its shades from dark to light, whichever of the models it is on.
##
## It holds only names. The colours themselves, and which of them a model wears, are
## read from the models ([FigureColors]), so they cannot fall out of step with them.
##
## Written by the script that holds the palettes, [code]palette.py[/code], beside the
## models' source art (its [code]PALETTE.md[/code]): never by hand.
class_name FactionPalette
extends Resource

## How many places a row has, used or spare.
const ROW := 8

## What each row is of, in order: "Cloth", "Linen".
@export var groups: PackedStringArray = []
## What each row's shades are called, from its first place on: "dark", "main".
@export var shades: Array[PackedStringArray] = []


## The row [param place] is in, counted from 0.
static func row_of(place: int) -> int:
	@warning_ignore("integer_division")
	return (place - 1) / ROW


## What row [param row] is of. A row no name was given is called by its number.
func group_name(row: int) -> String:
	return groups[row] if row < groups.size() else "Colors %d" % (row + 1)


## What the shade at [param place] is called, or its number in its row.
func shade_name(place: int) -> String:
	var row := row_of(place)
	var at := (place - 1) % ROW
	return shades[row][at] if row < shades.size() and at < shades[row].size() else str(at + 1)
