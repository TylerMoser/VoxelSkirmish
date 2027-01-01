## The shot being lined up, drawn over the map: the sight line from wherever
## the shooter is firing from, a reticle on the target with its name and health over it,
## and at the bottom of the screen the [AttackPanel] with its odds and what it would do.
## Once the trigger goes, it draws each round's tracer to wherever
## it stops, marks the spot where a stray round struck terrain, and calls the
## result over the target.
##
## It is all screen space, redrawn every frame from the world positions it was
## handed, so it keeps up with the camera without any 3D nodes to place. Seen from close to
## ([CameraDirector]) there is no sight line, which would start in the shooter's own head,
## the round's tracer is one in the world ([Tracer]), and results are called larger; while
## an attack is filmed, nothing is drawn but the round and what came of it.
##
## A melee strike is lined up the same way ([method show_strike]) and has its
## result called the same way; it has no round to draw. So is a medkit on an
## ally ([method show_heal]), in green, with a [TargetPanel] over them and the health it
## gives back called over them ([method flash_heal]). A shot of the squad's already called,
## as a reaction's is, has that panel too while it plays out.
##
## The button on either panel emits [signal confirmed], for the action lining it up to go
## ahead.
##
## So is a grenade throw ([method show_throw]): its arc, cut short with a cross
## where something blocks it, and a bracket on everyone its blast would catch,
## with the damage each would take. A blast can hurt several at once, so its
## results are called together ([method flash_results]).
##
## Gold the squad picks up is called here too ([method flash_pickup]), each
## pickup on its own, so it never replaces a result or another pickup.
class_name ShotOverlay
extends Control

## The player clicked the button that makes the attack lined up, or uses the medkit.
signal confirmed
## The player clicked the unit called [param id] among those who could shoot as well.
signal assist_clicked(id: int)

## Half-width of the reticle, and the length of each of its corner arms.
const RETICLE_SIZE := 22.0
const RETICLE_ARM := 8.0
const RETICLE_WIDTH := 2.0
## Pixels between the top of the reticle and the target panel above it.
const PANEL_GAP := 10.0
## How far round the middle of a target's head the reticle keeps, in metres, once that is
## more than [constant RETICLE_SIZE] on the screen: close to, it fits the head.
const RETICLE_REACH := 0.4
## The name over a target lined up, the row of its health under that, a square's size and
## the most the row may take, and the gaps between those and the reticle.
const TAG_FONT_SIZE := 17
const TAG_SQUARE := Vector2(8.0, 7.0)
const TAG_MOST_WIDTH := 150.0
const TAG_GAP := 7.0

const LINE_COLOR := Color(1.0, 0.45, 0.35, 0.85)
const LINE_WIDTH := 2.0
const LINE_DASH := 9.0
const RETICLE_COLOR := Color(1.0, 0.3, 0.25)
## Fire coming the other way, drawn paler so it does not read as your own aim.
const INCOMING_COLOR := Color(1.0, 0.88, 0.85, 0.9)
## A medkit lined up on an ally: its line, reticle and the health it gives back,
## green rather than an attack's red.
const HEAL_COLOR := TargetPanel.HEAL_COLOR
const HEAL_LINE_COLOR := Color(0.45, 0.9, 0.5, 0.85)

## How long a hit or a miss stays up, how far it drifts while it fades, and
## how far it clears the target by.
const RESULT_SECONDS := 0.9
const RESULT_RISE := 26.0
const RESULT_GAP := 8.0
const RESULT_FONT_SIZE := 24
## The same called over somebody seen from close to.
const CLOSE_RESULT_FONT_SIZE := 44
## The size of what else came of an attack, called on a second line under what it did, as a
## share of that.
const RESULT_ASIDE := 0.62
const HIT_COLOR := Color(1.0, 0.82, 0.3)
const MISS_COLOR := Color(0.85, 0.88, 0.95)
const RESULT_OUTLINE_COLOR := Color(0.04, 0.04, 0.07)
const RESULT_OUTLINE_WIDTH := 5
## Gold picked up, called in the colour the menus show the party's gold in.
const GOLD_COLOR := Color(1.0, 0.9, 0.55)

## How fast a round flies, in cells a second, and the length of the streak its
## tracer draws, in cells.
const ROUND_SPEED := 60.0
const TRACER_LENGTH := 2.0
const TRACER_WIDTH := 2.0
const TRACER_COLOR := Color(1.0, 0.95, 0.7)
## A softer, wider streak under the tracer, so it reads against bright ground.
const TRACER_GLOW_WIDTH := 6.0
const TRACER_GLOW_COLOR := Color(1.0, 0.65, 0.25, 0.4)
## The mark where a round struck terrain: how long it stays up, and the flash
## it starts as and the ring that flash spreads into, in pixels.
const IMPACT_SECONDS := 0.5
const IMPACT_FLASH_RADIUS := 5.0
const IMPACT_RADIUS := 16.0
const IMPACT_WIDTH := 2.0
const IMPACT_COLOR := Color(1.0, 0.85, 0.55)

## A throw's arc, drawn as dots this far apart on screen over a faint line, in
## the colour of a clear throw or of a blocked one. A blocked arc ends in a
## cross where it is stopped.
const ARC_DOT_SPACING := 11.0
const ARC_DOT_RADIUS := 2.5
const ARC_LINE_WIDTH := 1.5
const ARC_COLOR := Color(1.0, 0.93, 0.8)
const ARC_BLOCKED_COLOR := Color(1.0, 0.3, 0.25)
const ARC_CROSS_SIZE := 7.0
const ARC_CROSS_WIDTH := 3.0
## The brackets on everyone a throw's blast would catch: the reticle, outlined
## so it shows against a unit its own colour, red on the enemy and the gold of
## the reaction pip on the squad, whom the blast hurts just the same. The
## damage each would take goes under the bracket.
const CAUGHT_ENEMY_COLOR := Color(1.0, 0.3, 0.25)
const CAUGHT_SQUAD_COLOR := Color(1.0, 0.78, 0.2)
const CAUGHT_FONT_SIZE := 16
const CAUGHT_GAP := 4.0

@export var director_path: NodePath = ^"../../CameraDirector"

## Eye the shot is taken from, and the eye it is aimed at.
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _aiming := false
## True while the line is someone shooting at the player rather than the
## player lining a shot up. It gets the line and the result, nothing else.
var _incoming := false
## The colours of the line and the bracket while what is lined up is no attack: a medkit's green on an
## ally, or a mark's violet on an enemy. Clear for an attack.
var _line_tint := Color.TRANSPARENT
var _bracket_tint := Color.TRANSPARENT
## Whoever the player is lining an attack up on, or null. Untyped, as they may be gone by
## the time it is read.
var _target: Variant = null
## Where their name and health were drawn last.
var _tag := Rect2()

## The results being called, as [code][position, text, colour][/code]: one for
## a shot or a strike, one for everyone a blast caught.
var _results: Array = []
## Where on the screen each of those drawn so far this frame is.
var _called: Array[Rect2] = []
## Whether the results sit under their targets rather than over them. The
## target panel owns the space above a shot the player is taking, and nothing
## owns it when the player is the one being shot at.
var _result_below := true
## Seconds of the results left to show. Zero once they have faded out.
var _result_left := 0.0
## The pickups being called, as [code][position, text, seconds left][/code],
## each fading on its own time.
var _pickups: Array = []

## The throw being lined up: the points its arc runs through, whether it ends
## where something blocks it, and everyone its blast would catch, as
## [code][position, text, friendly][/code].
var _throwing := false
var _arc := PackedVector3Array()
var _arc_blocked := false
var _caught: Array = []

## The rounds on their way, each as [code][round, seconds since it was fired][/code],
## until their tracers have drawn in to where they stopped.
var _rounds: Array = []
## How fast the rounds in the air go, as a share of their speed: nearly stopped while a
## shield is raised against one ([ShieldReactions]).
var rounds_go_at := 1.0
## Marks where rounds struck terrain, as [code][position, seconds left][/code].
var _impacts: Array = []

var _panel: TargetPanel
var _attack: AttackPanel
var _director: CameraDirector
## A streak in the world for each round, for a view from close to.
var _tracers: Array[Tracer] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)

	_panel = TargetPanel.new()
	_panel.confirmed.connect(confirmed.emit)
	add_child(_panel)
	_attack = AttackPanel.new()
	_attack.confirmed.connect(confirmed.emit)
	_attack.assist_clicked.connect(assist_clicked.emit)
	add_child(_attack)


func _ready() -> void:
	_director = get_node_or_null(director_path) as CameraDirector


# The camera moves under a still target, so redraw every frame rather than
# only when the shot changes.
func _process(delta: float) -> void:
	if _result_left > 0.0:
		_result_left = maxf(_result_left - delta, 0.0)
	var flown := delta * rounds_go_at
	for flying: Array in _rounds:
		flying[1] += flown
		# There now: the mark where it struck terrain.
		var path: Ballistics.Path = flying[0].path
		if path.struck != null and flying[1] >= _flight_of(flying[0]) and flying[1] - flown < _flight_of(flying[0]):
			_impacts.append([path.to, IMPACT_SECONDS])
	_rounds = _rounds.filter(func(flying: Array) -> bool:
		return flying[1] < _flight_of(flying[0]) + TRACER_LENGTH / ROUND_SPEED)
	for impact: Array in _impacts:
		impact[1] -= delta
	_impacts = _impacts.filter(func(impact: Array) -> bool: return impact[1] > 0.0)
	for pickup: Array in _pickups:
		pickup[2] -= delta
	_pickups = _pickups.filter(func(pickup: Array) -> bool: return pickup[2] > 0.0)
	_stretch_tracers()
	if _is_idle():
		visible = false
		set_process(false)
		return
	queue_redraw()


## Draws [param shot], fired from the eye at [param from] toward the eye at
## [param to], with [param estimate] as its odds. [param by] is the squad member the player
## is lining it up with; a shot already called, such as reaction fire playing out, has none,
## and only a panel over its target. [param shots] is how many of them they would fire, emptying a magazine; 0 for a
## shot like any other.
func show_shot(
	from: Vector3, to: Vector3, shot: LineOfSight.Shot, estimate: HitChance.Estimate, by: Unit = null, shots := 0
) -> void:
	_aim(from, to)
	if by == null:
		_panel.bind(shot, estimate)
		return
	_target = Unit.of(shot.target)
	_attack.show_shot(by, shot, estimate, shots)


## Draws a melee strike [param striker] is lining up on [param target], from the striker's
## eye at [param from] to the target's at [param to], with [param estimate] as its
## odds and [param which] of the striker's [member Unit.blades] it is made with: the same
## line, reticle and panel as a shot. [param pushed_to] is the tile it would send the target
## to, or null, and [param others] whoever else it would hit, bracketed as those a throw would
## catch are ([method show_throw]). [param steps] is how many tiles the striker moves first, with Charge.
func show_strike(
	from: Vector3, to: Vector3, striker: Unit, target: Unit, estimate: HitChance.Estimate, which: int,
	pushed_to: Variant = null, others := [], steps := 0
) -> void:
	_aim(from, to)
	_target = target
	_caught = others
	_attack.show_strike(striker, target, estimate, which, pushed_to, steps)


## Whether the player is lining an attack up, on [method target].
func is_lined_up() -> bool:
	return _target != null and is_instance_valid(_target)


## Whoever the player is lining an attack up on, or null.
func target() -> Unit:
	return _target if is_lined_up() else null


## Draws a medkit lined up on [param target], an ally, from the user's eye at
## [param from] to the ally's at [param to], with the [param amount] of health
## it would give back: the line, reticle and panel of a strike, in green, and
## the tick box if [param confirmable]. Lined up on the user itself, the two
## are one point, and there is no line, only the reticle and panel.
## [param kit] is what the panel calls the medkit: whose it is, if borrowed. [param verb] is what is done with it: stabilizing
## somebody who is down, with none, is drawn the same way.
func show_heal(
	from: Vector3, to: Vector3, target: Unit, amount: int, confirmable := false, kit := "Medkit", verb := "Heal"
) -> void:
	_panel.bind_heal(target, amount, confirmable, kit, verb)
	_aim(from, to)
	_line_tint = HEAL_LINE_COLOR
	_bracket_tint = HEAL_COLOR


## Draws a mark lined up on [param target], an enemy, from the eye at [param from] to theirs at
## [param to], as a medkit is, but in violet: [param worth] is what they would be marked with
## ([member Combatant.marks]).
func show_mark(from: Vector3, to: Vector3, target: Unit, worth: Vector2i) -> void:
	_panel.bind_mark(target, worth)
	_aim(from, to)
	_line_tint = Color(MarkBadge.COLOR, LINE_COLOR.a)
	_bracket_tint = MarkBadge.COLOR


## The same for anything else done to somebody that always works ([ReachAction]), all of it in [param color]:
## [param status], [param verb] and [param words] are what the panel says ([method TargetPanel.bind_pointed]).
func show_pointed(
	from: Vector3, to: Vector3, target: Unit, status: String, verb: String, words: String, color: Color
) -> void:
	_panel.bind_pointed(target, status, verb, words, color)
	_aim(from, to)
	_line_tint = Color(color, LINE_COLOR.a)
	_bracket_tint = color


## Shows on the panel of the shot lined up whom [param asker] could ask to shoot as well, and those asked
## ([method AssistList.show_offers]).
func show_assists(asker: Unit, offers: Array[Assist], chosen: Array[int]) -> void:
	_attack.show_assists(asker, offers, chosen)


func _aim(from: Vector3, to: Vector3) -> void:
	_from = from
	_to = to
	_aiming = true
	_incoming = false
	_line_tint = Color.TRANSPARENT
	_bracket_tint = Color.TRANSPARENT
	_target = null
	_caught = []
	_attack.visible = false
	visible = true
	set_process(true)
	queue_redraw()


## Draws a throw being lined up: its arc through [param arc], ending in a
## cross if it is [param blocked] where it stops, and a bracket on each of
## [param caught], [code][position, damage, friendly][/code] for everyone its
## blast would catch, with the damage under it. Replaces any throw drawn
## before; [method clear] puts it away.
func show_throw(arc: PackedVector3Array, blocked: bool, caught: Array) -> void:
	_arc = arc
	_arc_blocked = blocked
	_caught = caught
	_throwing = true
	visible = true
	set_process(true)
	queue_redraw()


## Calls [param text] at the world position [param at], for as long as
## [constant RESULT_SECONDS]. Outlives [method clear], so the result of a
## shot is still readable once the aim has been put away. Replaces whatever
## was being called before.
##
## [param below] puts it under the target, which is where it belongs while
## the target panel holds the space above. Callers decide once rather than
## letting it follow the panel, which would jump as the panel comes and goes.
func flash_result(at: Vector3, text: String, hit: bool, below := true) -> void:
	flash_results([[at, text, hit]], below)


## Calls several results at once, as a blast that caught several units does:
## each of [param results] is [code][position, text, hit][/code], called as
## [method flash_result] calls one, or with a colour of its own after
## [code]hit[/code]. What follows a line break in the text is called under the rest of it,
## smaller. Together they replace whatever was being called before, and each keeps clear of
## those before it, however close together they stand.
func flash_results(results: Array, below := true) -> void:
	_results.clear()
	for result: Array in results:
		var color: Color = result[3] if result.size() > 3 else (HIT_COLOR if result[2] else MISS_COLOR)
		_results.append([result[0], result[1], color])
	_result_below = below
	_result_left = RESULT_SECONDS
	visible = true
	set_process(true)


## Calls [param text], the health a medkit gave back such as "+4 HP", at the
## world position [param at] in green, as [method flash_result] calls a hit.
func flash_heal(at: Vector3, text: String, below := true) -> void:
	flash_results([[at, text, true, HEAL_COLOR]], below)


## Calls that somebody at the world position [param at] has been marked, as [method flash_heal] does a
## medkit's health.
func flash_mark(at: Vector3, below := true) -> void:
	flash_results([[at, "Marked", true, MarkBadge.COLOR]], below)


## The same of somebody marked by a shot as it is fired, whose own result is still to come: it takes the place
## of nothing.
func call_mark(at: Vector3) -> void:
	flash_pickup(at, "Marked", MarkBadge.COLOR)


## Calls [param text] over the world position [param at], in gold unless in [param color], for as long
## as a result: gold picked up, such as "+1 Gold" over a squad member who has
## taken a coin. Unlike a result it replaces nothing, so a pickup made as a shot
## lands, or several at once, are all called. Outlives [method clear] as a
## result does.
func flash_pickup(at: Vector3, text: String, color := GOLD_COLOR) -> void:
	_pickups.append([at, text, RESULT_SECONDS, color])
	visible = true
	set_process(true)


## Draws the line of a shot taken at the player, from the eye at [param from]
## to the eye at [param to]. No reticle and no panel: those belong to the
## player's own aim.
func show_incoming(from: Vector3, to: Vector3) -> void:
	_from = from
	_to = to
	_aiming = true
	_incoming = true
	visible = true
	set_process(true)
	queue_redraw()


## Draws [param fired] flying from where it was fired to where it stops, with any others
## still on their way, and returns how many seconds that takes. A round that struck terrain
## leaves a mark where it hit. Pass it to [method Unit.shoot_at], which has it land then. The
## tracer comes out of the gun's muzzle where the round says that was, and a hit's goes in
## where it is seen to land on the target ([method Ballistics.Path.drawn_to]), not at the eye
## it flies to.
func show_round(fired: Ballistics.Round) -> float:
	_rounds.append([fired, 0.0])
	visible = true
	set_process(true)
	queue_redraw()
	return _flight_of(fired)


func clear() -> void:
	_aiming = false
	_incoming = false
	_line_tint = Color.TRANSPARENT
	_bracket_tint = Color.TRANSPARENT
	_throwing = false
	_target = null
	_arc = PackedVector3Array()
	_caught = []
	_panel.visible = false
	_attack.visible = false
	if _is_idle():
		visible = false
		set_process(false)
	queue_redraw()


## Where what is said over the target is on the screen, its panel or its name and health,
## for whatever has to keep off it; empty while there is none.
func panel_rect() -> Rect2:
	if visible and is_lined_up():
		return _tag
	return _panel.get_global_rect() if visible and _panel.visible else Rect2()


## Where the attack lined up is laid out at the bottom of the screen; empty while none is.
func attack_rect() -> Rect2:
	return _attack.get_global_rect() if visible and _attack.visible else Rect2()


## Whether there is nothing left to draw: no aim or throw up, no tracer still
## drawing in, no mark where a round struck, and no result or pickup showing.
func _is_idle() -> bool:
	return (
		not _aiming
		and not _throwing
		and _result_left <= 0.0
		and _rounds.is_empty()
		and _impacts.is_empty()
		and _pickups.is_empty()
	)


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var close := _is_close()
	# While an attack is filmed there is only it to look at.
	var aiming := _aiming and not (_director != null and _director.is_filming())
	# On the head of whoever is lined up, where their figure has it.
	var at := target().head() if is_lined_up() else _to

	# Nothing to aim at once the target is behind the camera.
	var in_front := aiming and not camera.is_position_behind(at)
	# Never hidden and shown again in between: its tick would lose hold of the click on it.
	_panel.visible = in_front and not is_lined_up() and not _incoming
	if in_front:
		var middle := camera.unproject_position(at)
		if not close and not camera.is_position_behind(_from) and not _from.is_equal_approx(_to):
			draw_dashed_line(
				camera.unproject_position(_from),
				middle,
				INCOMING_COLOR if _incoming else (_line_tint if _line_tint.a > 0.0 else LINE_COLOR),
				LINE_WIDTH,
				LINE_DASH,
				true,
				true,
			)
		if is_lined_up():
			var reach := camera.unproject_position(at + camera.global_basis.y * RETICLE_REACH).distance_to(middle)
			reach = maxf(reach, RETICLE_SIZE)
			_draw_reticle(middle, RETICLE_COLOR, close, reach)
			_draw_tag(target(), middle, reach)
		elif not _incoming:
			_draw_reticle(middle, _bracket_tint if _bracket_tint.a > 0.0 else RETICLE_COLOR)
			_panel.position = _panel_position(middle)

	if _throwing:
		_draw_arc(camera)
	if _throwing or aiming:
		for caught: Array in _caught:
			_draw_caught(camera, caught[0], caught[1], caught[2])

	if not close:
		for flying: Array in _rounds:
			_draw_round(camera, flying)
	for impact: Array in _impacts:
		if not close or _is_in_sight(camera, impact[0]):
			_draw_impact(camera, impact[0], impact[1])

	# Clear of the head it is called over, however large that is on the screen.
	var lift := Vector3.UP * RETICLE_REACH if close else Vector3.ZERO
	var screen := Rect2(Vector2.ZERO, size)
	_called.clear()
	if _result_left > 0.0:
		for result: Array in _results:
			if not camera.is_position_behind(result[0]):
				_draw_result(
					camera.unproject_position(result[0] + lift), result[1], result[2], _result_below and not close,
					_result_left, close and screen.has_point(camera.unproject_position(result[0])))
	for pickup: Array in _pickups:
		if not camera.is_position_behind(pickup[0]):
			_draw_result(
				camera.unproject_position(pickup[0] + lift), pickup[1], pickup[3], false, pickup[2],
				close and screen.has_point(camera.unproject_position(pickup[0])))


## Where the target panel goes for a reticle at [param target]: over it, or
## under it when a target near the top of the screen leaves no room above,
## and never off either side.
func _panel_position(target: Vector2) -> Vector2:
	var clearance := RETICLE_SIZE + PANEL_GAP
	var top := target.y - clearance - _panel.size.y
	if top < PANEL_GAP:
		top = target.y + clearance
	var furthest_left := maxf(size.x - _panel.size.x - PANEL_GAP, PANEL_GAP)
	var left := clampf(target.x - _panel.size.x * 0.5, PANEL_GAP, furthest_left)
	return Vector2(left, top)


## Whether the view is down among the units, or on an attack.
func _is_close() -> bool:
	return _director != null and _director.is_close()


## The name and health of [param unit], lined up, over the reticle round
## [param middle] that keeps [param reach] from it, what the attack would take of the health
## pulsing; kept on the screen, however high or far to one side they are.
func _draw_tag(unit: Unit, middle: Vector2, reach: float) -> void:
	var font := get_theme_default_font()
	var name_width := font.get_string_size(unit.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TAG_FONT_SIZE).x
	var most := maxi(unit.max_health, 1)
	var row_width := minf(most * TAG_SQUARE.x + (most - 1) * HealthPips.GAP, TAG_MOST_WIDTH)
	var tag := Rect2()
	tag.size = Vector2(maxf(name_width, row_width), font.get_height(TAG_FONT_SIZE) + TAG_SQUARE.y)
	tag.position = middle - Vector2(tag.size.x * 0.5, reach + TAG_GAP + tag.size.y)
	tag.position = tag.position.clamp(
		Vector2(PANEL_GAP, PANEL_GAP), (size - tag.size - Vector2(PANEL_GAP, PANEL_GAP)).max(Vector2.ONE * PANEL_GAP)
	).round()
	_tag = tag.grow(HealthPips.BACK_MARGIN)
	var baseline := Vector2(
		tag.get_center().x - name_width * 0.5, tag.position.y + font.get_ascent(TAG_FONT_SIZE) - 3.0)
	draw_string_outline(
		font, baseline, unit.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TAG_FONT_SIZE, RESULT_OUTLINE_WIDTH,
		RESULT_OUTLINE_COLOR)
	draw_string(font, baseline, unit.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TAG_FONT_SIZE)
	var certain := mini(_attack.dealt.x, unit.health)
	HealthPips.draw_row(
		self,
		Rect2(Vector2(tag.get_center().x - row_width * 0.5, tag.end.y - TAG_SQUARE.y), Vector2(row_width, TAG_SQUARE.y)),
		unit.health, most, HealthPips.ENEMY_COLOR, certain, mini(_attack.dealt.y, unit.health) - certain)


## Whether nothing of the level is between [param camera] and [param at], or just short of
## it, a mark there being on the face of something.
func _is_in_sight(camera: Camera3D, at: Vector3) -> bool:
	var from := camera.global_position
	var to := at.move_toward(from, 0.1)
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_viewport().find_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Four corner brackets around [param center], leaving the target itself
## clear to look at, in [param color], over a dark outline if
## [param outlined], each [param reach] out from it.
func _draw_reticle(center: Vector2, color := RETICLE_COLOR, outlined := false, reach := RETICLE_SIZE) -> void:
	# Each stroke as [colour, width], the outline first so the colour goes over it.
	var strokes := [[RESULT_OUTLINE_COLOR, RETICLE_WIDTH + 2.0]] if outlined else []
	strokes.append([color, RETICLE_WIDTH])
	for stroke: Array in strokes:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var point := center + corner * reach
			var arm := corner * RETICLE_ARM * reach / RETICLE_SIZE
			draw_line(point, point - Vector2(arm.x, 0.0), stroke[0], stroke[1], true)
			draw_line(point, point - Vector2(0.0, arm.y), stroke[0], stroke[1], true)


## The arc of the throw being lined up: a faint line through its points with
## dots spaced evenly along it on screen, however it is foreshortened, and a
## cross where it ends if something blocks it there.
func _draw_arc(camera: Camera3D) -> void:
	var color := ARC_BLOCKED_COLOR if _arc_blocked else ARC_COLOR
	var faint := color
	faint.a *= 0.35
	# Distance along the screen still to go before the next dot.
	var to_dot := 0.0
	for index in _arc.size() - 1:
		if camera.is_position_behind(_arc[index]) or camera.is_position_behind(_arc[index + 1]):
			continue
		var from := camera.unproject_position(_arc[index])
		var to := camera.unproject_position(_arc[index + 1])
		draw_line(from, to, faint, ARC_LINE_WIDTH, true)
		var length := from.distance_to(to)
		var along := to_dot
		while along <= length:
			draw_circle(from.lerp(to, along / length) if length > 0.0 else from, ARC_DOT_RADIUS, color)
			along += ARC_DOT_SPACING
		to_dot = along - length
	if _arc_blocked and not _arc.is_empty() and not camera.is_position_behind(_arc[-1]):
		var stop := camera.unproject_position(_arc[-1])
		for arm: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
			draw_line(stop - arm * ARC_CROSS_SIZE, stop + arm * ARC_CROSS_SIZE, color, ARC_CROSS_WIDTH, true)


## The bracket on someone a throw's blast would catch, whose eye is at
## [param at]: in red on an enemy and in gold on the squad, [param friendly],
## with [param text], the damage they would take, under it.
func _draw_caught(camera: Camera3D, at: Vector3, text: String, friendly: bool) -> void:
	if camera.is_position_behind(at):
		return
	var center := camera.unproject_position(at)
	var color := CAUGHT_SQUAD_COLOR if friendly else CAUGHT_ENEMY_COLOR
	_draw_reticle(center, color, true)
	var font := get_theme_default_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, CAUGHT_FONT_SIZE).x
	var corner := center + Vector2(-width * 0.5, RETICLE_SIZE + CAUGHT_GAP + font.get_ascent(CAUGHT_FONT_SIZE))
	draw_string_outline(
		font, corner, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, CAUGHT_FONT_SIZE, RESULT_OUTLINE_WIDTH, RESULT_OUTLINE_COLOR
	)
	draw_string(font, corner, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, CAUGHT_FONT_SIZE, color)


## The tail and the head of the tracer of [param flying], one of [member _rounds], as far as it
## has got: a streak [constant TRACER_LENGTH] long behind the round, which draws in to where it
## is drawn landing ([method Ballistics.Path.drawn_to]) once it gets there. Empty once it
## has.
func _streak_of(flying: Array) -> PackedVector3Array:
	var fired: Ballistics.Round = flying[0]
	var start := fired.drawn_from()
	var end := fired.path.drawn_to()
	var length := start.distance_to(end)
	var travelled: float = flying[1] * ROUND_SPEED
	if is_zero_approx(length) or travelled >= length + TRACER_LENGTH:
		return []
	return [
		start.lerp(end, clampf(travelled - TRACER_LENGTH, 0.0, length) / length),
		start.lerp(end, minf(travelled, length) / length),
	]


## Shows each round's tracer in the world while the view is close, and only then.
func _stretch_tracers() -> void:
	while _tracers.size() < _rounds.size():
		var tracer := Tracer.new()
		add_child(tracer)
		_tracers.append(tracer)
	var close := _is_close()
	for index in _tracers.size():
		var streak := _streak_of(_rounds[index]) if close and index < _rounds.size() else PackedVector3Array()
		if streak.is_empty():
			_tracers[index].visible = false
		else:
			_tracers[index].stretch(streak[0], streak[1])


## The tracer of [param flying], one of [member _rounds], seen from above.
func _draw_round(camera: Camera3D, flying: Array) -> void:
	var streak := _streak_of(flying)
	if streak.is_empty() or camera.is_position_behind(streak[0]) or camera.is_position_behind(streak[1]):
		return
	var from := camera.unproject_position(streak[0])
	var to := camera.unproject_position(streak[1])
	draw_line(from, to, TRACER_GLOW_COLOR, TRACER_GLOW_WIDTH, true)
	draw_line(from, to, TRACER_COLOR, TRACER_WIDTH, true)


## Seconds [param fired] takes to get to where it stops.
static func _flight_of(fired: Ballistics.Round) -> float:
	return fired.drawn_from().distance_to(fired.path.drawn_to()) / ROUND_SPEED


## The mark where a round struck terrain at [param at], with [param left]
## seconds to go: a flash that spreads into a ring as it fades.
func _draw_impact(camera: Camera3D, at: Vector3, left: float) -> void:
	if camera.is_position_behind(at):
		return
	var center := camera.unproject_position(at)
	var gone := 1.0 - left / IMPACT_SECONDS
	var color := IMPACT_COLOR
	color.a = 1.0 - gone
	draw_circle(center, lerpf(IMPACT_FLASH_RADIUS, 0.0, gone), color)
	draw_arc(
		center, lerpf(IMPACT_FLASH_RADIUS, IMPACT_RADIUS, gone), 0.0, TAU, 24, color, IMPACT_WIDTH, true
	)


## A result, [param text] in [param color] at [param at], drifting up and
## fading as its time runs out, with [param left] seconds of it to go. If it is seen from
## [param close] to it is larger, and kept on the screen, whose top a head may be up
## against. It is
## outlined because it lands over the map, which is as bright as the text is.
func _draw_result(at: Vector2, text: String, base_color: Color, below: bool, left: float, close: bool) -> void:
	var gone := 1.0 - left / RESULT_SECONDS
	var font := get_theme_default_font()
	var font_size := CLOSE_RESULT_FONT_SIZE if close else RESULT_FONT_SIZE
	# Each line's words, size, width and height.
	var lines := []
	var all := Vector2.ZERO
	for words in text.split("\n"):
		var line_size := font_size if lines.is_empty() else roundi(font_size * RESULT_ASIDE)
		var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, line_size).x
		lines.append([words, line_size, width, font.get_height(line_size)])
		all = Vector2(maxf(all.x, width), all.y + font.get_height(line_size))
	var color := base_color
	# Hold it, then fade it away over the back half.
	color.a = minf((1.0 - gone) * 2.0, 1.0)

	# Either way it drifts upward: from below it climbs toward the target,
	# from above it climbs away from it.
	var gap := RETICLE_SIZE + RESULT_GAP
	var offset := gap + (1.0 - gone) * RESULT_RISE if below else -gap - gone * RESULT_RISE
	# Where the first line stands: whatever else there is goes under it, or lifts it.
	var top: float = at.y + offset - font.get_ascent(font_size) - (0.0 if below else all.y - lines[0][3])
	var middle := at.x
	if close:
		middle = clampf(middle, PANEL_GAP + all.x * 0.5, maxf(size.x - all.x * 0.5 - PANEL_GAP, PANEL_GAP + all.x * 0.5))
		top = maxf(top, PANEL_GAP)
	var box := Rect2(middle - all.x * 0.5, top, all.x, all.y)
	for other in _called:
		if box.intersects(other):
			box.position.y = other.end.y if below else other.position.y - box.size.y
	_called.append(box)

	var outline := RESULT_OUTLINE_COLOR
	outline.a = color.a
	var y := box.position.y
	for line: Array in lines:
		var corner := Vector2(middle - float(line[2]) * 0.5, y + font.get_ascent(line[1]))
		draw_string_outline(
			font, corner, line[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, line[1], RESULT_OUTLINE_WIDTH, outline)
		draw_string(font, corner, line[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, line[1], color)
		y += line[3]
