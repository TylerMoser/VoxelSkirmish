## Health over the units as the battle is seen from above: over each that has lost some,
## and over whoever the player points at, however well they are, with the mouse, the tile
## cursor, a card of the squad's or a head in the row of targets. Nobody else has any, so
## the map stays clear (the user's choice). Whoever is stunned has theirs as well, with a gold
## star beside it, whoever is marked with a violet ring ([MarkBadge]), whoever a grudge is held against with how many
## ([GrudgeBadge]), and whoever is in an enemy's aura with its sign, since the computer's units have
## nothing else over them to say so.
##
## Anybody who is down has how near they are to dying over them instead, both sides' alike ([DyingPips]).
##
## Whoever is lined up has theirs over them already ([ShotOverlay]), and the view down
## among the units has none.
##
## Screen space, redrawn every frame from where the units are.
extends Control

## A square's size, and the most a whole row may take, in pixels.
const SQUARE := Vector2(5.0, 5.0)
const MOST_WIDTH := 96.0
## Where on a unit it stands, in metres over their feet, and how far over that in pixels:
## clear of their head, and under the words over an enemy ([EnemyStance]).
const HEIGHT := 1.85
const LIFT := 7.0
## How far the star of someone stunned, or the ring of someone marked, reaches from its middle; that from the end
## of the row; and from one's middle to the next's, in pixels.
const STAR_REACH := 8.0
const STAR_AFTER := 9.0
const STAR_STEP := 17.0
## The same over somebody down: how high over the ground, clear of them as they lie, and how large each of the drops is.
const LYING_HEIGHT := 1.0
const DROP := 9.0

@export var controller_path: NodePath = ^"../../ActionController"
@export var overlay_path: NodePath = ^"../ShotOverlay"
@export var info_path: NodePath = ^"../UnitInfoPrompt"
@export var row_path: NodePath = ^"../TargetRow"

var _controller: ActionController
var _overlay: ShotOverlay
var _info: UnitInfoPrompt
var _row: TargetRow


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	_controller = get_node_or_null(controller_path) as ActionController
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	_info = get_node_or_null(info_path) as UnitInfoPrompt
	_row = get_node_or_null(row_path) as TargetRow
	if _controller == null:
		push_error("HealthBars: no ActionController at '%s'." % controller_path)
		set_process(false)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _controller == null or _controller.is_close():
		return
	var pointed: Array[Unit] = []
	if _info != null:
		pointed.append(_info.pointed_at())
	if _row != null:
		pointed.append(_row.hovered())
	var lined_up := _overlay.target() if _overlay != null else null
	for node in get_tree().get_nodes_in_group(Unit.GROUP):
		var unit := node as Unit
		# Hidden by the fog of war, or with what is cut away from the view.
		if unit == null or not unit.visible or unit == lined_up:
			continue
		if unit.is_down():
			_draw_dying(camera, unit)
			continue
		var grudges := FactionBadges.grudges_on(unit)
		if (
			unit.health >= unit.max_health and not unit.stunned and unit.marks.is_empty() and grudges == 0
			and unit.auras.is_empty() and unit not in pointed
		):
			continue
		var over := unit.global_position + Vector3.UP * HEIGHT
		if camera.is_position_behind(over):
			continue
		var most := maxi(unit.max_health, 1)
		var width := minf(most * SQUARE.x + (most - 1) * HealthPips.GAP, MOST_WIDTH)
		var at := camera.unproject_position(over) - Vector2(width * 0.5, LIFT + SQUARE.y)
		HealthPips.draw_row(
			self, Rect2(at.round(), Vector2(width, SQUARE.y)), unit.health, most,
			HealthPips.SQUAD_COLOR if unit.is_in_group(&"players") else HealthPips.ENEMY_COLOR)
		var beside := at.round() + Vector2(width + STAR_AFTER, SQUARE.y * 0.5)
		if unit.stunned:
			StunBadge.draw_star(self, beside, STAR_REACH)
			beside.x += STAR_STEP
		if not unit.marks.is_empty():
			MarkBadge.draw_mark(self, beside, STAR_REACH)
			beside.x += STAR_STEP
		beside.x -= STAR_REACH
		if grudges > 0:
			beside.x += GrudgeBadge.draw_count(self, beside, STAR_REACH * 2.0, grudges) + 3.0
		if not unit.auras.is_empty():
			var sign := Rect2(beside - Vector2(0.0, STAR_REACH), Vector2.ONE * STAR_REACH * 2.0)
			draw_texture_rect(FactionBadges.AURA_ICON, sign.grow(1.5), false, GrudgeBadge.RIM_COLOR)
			draw_texture_rect(FactionBadges.AURA_ICON, sign, false, FactionBadges.AURA_COLOR)


## Draws how near [param unit], who is down, is to dying.
func _draw_dying(camera: Camera3D, unit: Unit) -> void:
	var over := unit.global_position + Vector3.UP * LYING_HEIGHT
	if camera.is_position_behind(over):
		return
	var row := Vector2(DyingPips.width(DROP), DROP)
	DyingPips.draw_row(self, Rect2((camera.unproject_position(over) - row * 0.5).round(), row), unit.state.dying)
