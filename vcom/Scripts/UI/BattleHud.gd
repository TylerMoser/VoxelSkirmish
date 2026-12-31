## The battle's HUD, and which of it shows in which view.
##
## From above everything does. While an attack is lined up, whoever is making it has the
## bottom-left corner in place of the squad's cards ([SoldierPanel]). As an attack is filmed
## ([CameraDirector]) all of it fades away but what came of it, the banner and whatever is
## said of the match itself, as in XCOM 2: there is nothing to press but to skip it.
##
## Widgets that come and go by themselves are faded rather than hidden, so neither has to
## know of the other.
class_name BattleHud
extends CanvasLayer

## What fades away while an attack is filmed. The caption and the gamepad's prompts are
## made by those who fill them.
const PUT_AWAY: Array[NodePath] = [
	^"SquadPanel", ^"SoldierPanel", ^"ActionBar", ^"ActionCaption", ^"AmmoIndicator", ^"TargetRow",
	^"ControlHints", ^"UnitInfoPrompt",
]
const FADE_SECONDS := 0.12

@export var director_path: NodePath = ^"../CameraDirector"
@export var overlay_path: NodePath = ^"ShotOverlay"
@export var squad_panel_path: NodePath = ^"SquadPanel"
@export var soldier_panel_path: NodePath = ^"SoldierPanel"

var _director: CameraDirector
var _overlay: ShotOverlay
var _squad_panel: Control
var _soldier_panel: Control
var _shown := 1.0


func _ready() -> void:
	_director = get_node_or_null(director_path) as CameraDirector
	_overlay = get_node_or_null(overlay_path) as ShotOverlay
	_squad_panel = get_node_or_null(squad_panel_path) as Control
	_soldier_panel = get_node_or_null(soldier_panel_path) as Control
	if _overlay == null or _squad_panel == null or _soldier_panel == null:
		push_error("BattleHud: missing ShotOverlay, SquadPanel or SoldierPanel.")
		set_process(false)


func _process(delta: float) -> void:
	var lining_up := _overlay.is_lined_up()
	_squad_panel.visible = not lining_up
	_soldier_panel.visible = lining_up
	var goal := 0.0 if _director != null and _director.is_filming() else 1.0
	if _shown == goal:
		return
	_shown = move_toward(_shown, goal, SlowMotion.unslowed(delta) / FADE_SECONDS)
	for path in PUT_AWAY:
		var widget := get_node_or_null(path) as Control
		if widget != null:
			widget.modulate.a = _shown
