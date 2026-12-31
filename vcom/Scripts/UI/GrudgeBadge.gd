## A small ledger with a number on it: how many Grudge Marks are held against a unit ([member Combatant.grudges]). It stands
## beside the health of anyone on the map who has any ([HealthBars]), and the same icon and colour say it on a card
## ([FactionBadges]). A Grudge Mark is nothing to do with a Support's mark, which is a violet ring ([MarkBadge]).
class_name GrudgeBadge
extends RefCounted

## Everything to do with Grudge Marks is this colour, of old paper.
const COLOR := Color(0.95, 0.8, 0.55)
const RIM_COLOR := Color(0.06, 0.07, 0.1)
const ICON := preload("res://UI/Icons/name_the_debt.png")
const FONT_SIZE := 13
const OUTLINE_SIZE := 5
## Between the ledger and its number, in pixels.
const GAP := 2.0


## What [param marks] of them are called.
static func words(marks: int) -> String:
	return "%d Grudge Mark%s" % [marks, "" if marks == 1 else "s"]


## Draws the ledger on [param canvas], its middle left at [param at] and [param across] wide, and [param count] after it.
## Returns how far across the two come to.
static func draw_count(canvas: CanvasItem, at: Vector2, across: float, count: int) -> float:
	var box := Rect2(at - Vector2(0.0, across * 0.5), Vector2(across, across))
	canvas.draw_texture_rect(ICON, box.grow(1.5), false, RIM_COLOR)
	canvas.draw_texture_rect(ICON, box, false, COLOR)
	var font := ThemeDB.fallback_font
	var number := str(count)
	var from := Vector2(
		box.end.x + GAP, at.y + (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5)
	canvas.draw_string_outline(
		font, from, number, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, OUTLINE_SIZE, RIM_COLOR)
	canvas.draw_string(font, from, number, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, COLOR)
	return across + GAP + font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
