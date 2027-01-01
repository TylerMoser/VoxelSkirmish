## Bottom-left row of cards, one per squad member. Clicking a card selects that
## unit, and the selected unit's card is highlighted.
##
## It has the room between the corner and the [code]ActionBar[/code] to stand in, which four cards fill in a
## window 1280 wide. A bigger squad's are all drawn smaller, to go in the same room, from the corner they stand in.
extends HBoxContainer

## How many cards there is room for at their full size.
const AT_FULL_SIZE := 4

@export var squad_path: NodePath = ^"../../PlayerSquad"

var _squad: PlayerSquad


func _ready() -> void:
	_squad = get_node_or_null(squad_path) as PlayerSquad
	if _squad == null:
		push_error("SquadPanel: no PlayerSquad at '%s'." % squad_path)
		return
	if not _squad.is_node_ready():
		await _squad.ready

	for unit in _squad.members:
		var card := UnitCard.new()
		add_child(card)
		card.bind(unit)
		card.pressed.connect(_squad.select.bind(unit))

	minimum_size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()
	_squad.selection_changed.connect(_on_selection_changed)
	_on_selection_changed(_squad.selected)


func _on_selection_changed(unit: Unit) -> void:
	for card: UnitCard in get_children():
		card.selected = card.unit == unit


## Draws the row as small as it has to be for its cards to take no more room than [constant AT_FULL_SIZE] would.
# A container's own size is what its cards need, so it is scaled as a whole: clicks follow.
func _fit() -> void:
	var cards := get_child_count()
	if cards == 0:
		return
	var gap := get_theme_constant(&"separation")
	var full := (get_combined_minimum_size().x + gap) / cards * AT_FULL_SIZE - gap
	pivot_offset = Vector2(0.0, size.y)
	scale = Vector2.ONE * minf(full / maxf(get_combined_minimum_size().x, 1.0), 1.0)
