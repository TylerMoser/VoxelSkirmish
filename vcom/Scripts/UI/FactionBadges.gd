## What factions' skills have going on with a unit, as a row of small tabs over its card on the squad panel, an icon each and
## a number where there is one to give: that it is inspired, which Devotion it has taken up, how many Grudge Marks are held
## against it, and the enemies near it whose presence tells on it. Each has its own colour, which everything to do with it
## is in, and the card's tooltip says the same in words ([method lines_of]).
##
## The portrait's corners and edges are taken by what any unit may be up to, so these stand over the card, where they
## never change its size ([UnitCard]).
class_name FactionBadges
extends Control

const INSPIRED_COLOR := Color(0.5, 0.85, 1.0)
const DEVOTION_COLOR := Color(1.0, 0.42, 0.55)
const AURA_COLOR := Color(0.7, 0.95, 0.35)
const INSPIRED_ICON := preload("res://UI/Icons/inspire.png")
const DEVOTION_ICON := preload("res://UI/Icons/devotion.png")
const AURA_ICON := preload("res://UI/Icons/aura.png")
const TAB_COLOR := Color(0.06, 0.07, 0.1, 0.9)
## A tab's height, and its width with nothing but an icon in it; and between two of them.
const TAB := 20.0
const GAP := 2.0
const FONT_SIZE := 12
## As wide as they go before another row starts, over the last: a card's portrait, and a little to each side.
const ACROSS := 80.0

## What to show, as [method of] has it with where it goes at the end of each.
var _tabs: Array = []
var _tab := StyleBoxFlat.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = Vector2(0.0, TAB)
	_tab.bg_color = TAB_COLOR
	_tab.set_corner_radius_all(4)


## Shows what there is of [param unit]'s.
func show_unit(unit: Unit) -> void:
	_tabs = of(unit)
	visible = not _tabs.is_empty()
	var font := ThemeDB.fallback_font
	var at := Vector2.ZERO
	for tab: Array in _tabs:
		var across := TAB
		if not (tab[1] as String).is_empty():
			across += font.get_string_size(tab[1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x + 2.0
		if at.x > 0.0 and at.x + across > ACROSS:
			at = Vector2(0.0, at.y + TAB + GAP)
		tab.append(Rect2(at, Vector2(across, TAB)))
		at.x += across + GAP
	size = Vector2(ACROSS, at.y + TAB)
	queue_redraw()


## What there is to show of [param unit], each as [code][icon, number or nothing, colour][/code].
static func of(unit: Unit) -> Array:
	var tabs := []
	var state := unit.state
	if state.inspired != Vector3i.ZERO:
		tabs.append([INSPIRED_ICON, "+%d" % state.inspired.x, INSPIRED_COLOR])
	if state.is_devoted():
		tabs.append([DEVOTION_ICON, Combatant.DEVOTION_NAMES[state.devotion][0], DEVOTION_COLOR])
	var marks := grudges_on(unit)
	if marks > 0:
		tabs.append([GrudgeBadge.ICON, str(marks), GrudgeBadge.COLOR])
	if not unit.auras.is_empty():
		tabs.append([AURA_ICON, "", AURA_COLOR])
	return tabs


## The same in words, a line each: what it does to them.
static func lines_of(unit: Unit) -> Array[String]:
	var lines: Array[String] = []
	var state := unit.state
	if state.inspired != Vector3i.ZERO:
		lines.append("Inspired: %s, until their next turn" % inspired_words(state.inspired))
	if state.is_devoted():
		lines.append(devotion_words(state.devotion) + (": +%d Strength from being hurt" % state.fed if state.fed > 0 else ""))
	if grudges_on(unit) > 0:
		lines.append("%s held against them" % GrudgeBadge.words(grudges_on(unit)))
	if not unit.auras.is_empty():
		lines.append("Near an enemy: %s" % ", ".join(unit.auras))
	return lines


## Every Grudge Mark on [param unit]: there is only ever one side to hold any, with two in a battle.
static func grudges_on(unit: Unit) -> int:
	return unit.state.grudges.values().reduce(func(sum: int, marks: int) -> int: return sum + marks, 0)


## What being inspired with [param with] ([member Combatant.inspired]) gives.
static func inspired_words(with: Vector3i) -> String:
	return "+%d to hit and Evasion" % with.x + (", +%d Strength and gun damage" % with.y if with.y > 0 else "")


## What being devoted to [param to], one of [constant Combatant.DEVOTIONS], is called.
static func devotion_words(to: StringName) -> String:
	return "Devotion to %s" % Combatant.DEVOTION_NAMES[to]


func _draw() -> void:
	var font := get_theme_default_font()
	var baseline := (TAB + font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	for tab: Array in _tabs:
		var box: Rect2 = tab[3]
		draw_style_box(_tab, box)
		draw_texture_rect(tab[0], Rect2(box.position, Vector2(TAB, TAB)).grow(-3.0), false, tab[2])
		draw_string(
			font, box.position + Vector2(TAB - 1.0, baseline), tab[1], HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, tab[2])
