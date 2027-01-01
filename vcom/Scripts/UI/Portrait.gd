## A small picture of somebody, wherever one of the menus or the HUD has to say who it
## means: the head and shoulders of the figure their unit wears, in its colours
## ([PortraitStudio]), before a backdrop of the colour they are told apart by
## ([member Character.color]), since two of one unit type look alike.
class_name Portrait
extends TextureRect

var _figure := ""
var _livery: Dictionary[int, Color] = {}
var _color := Color.TRANSPARENT


func _init(across: float) -> void:
	custom_minimum_size = Vector2(across, across)
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_KEEP_ASPECT_COVERED
	# They are all shown much smaller than they are taken.
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size_flags_horizontal = SIZE_SHRINK_CENTER
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


## Of [param who], on [param roster] or for hire to it, whose colours they wear.
func show_character(who: Character, roster: Roster) -> void:
	show_look(who.figure, roster.livery_of(who), who.color)


## Of [param unit], as it is on the map.
func show_unit(unit: Unit) -> void:
	show_look(unit.state.figure, unit.state.livery, unit.color)


## Of the figure at [param figure] in [param livery], for somebody told apart by [param color].
## Nothing is done if that is who it is of already, so it can be said every frame.
func show_look(figure: String, livery: Dictionary[int, Color], color: Color) -> void:
	if texture != null and figure == _figure and color == _color and livery == _livery:
		return
	_figure = figure
	_livery = livery.duplicate()
	_color = color
	texture = PortraitStudio.picture(figure, livery, color)
