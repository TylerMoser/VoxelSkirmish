## Everything the player hears: [method play] and [method play_at] a sound by its name
## ([SoundCues]), [method play_music], and [method surround] the battle with its ambience.
## All static, so anything may make a sound without being wired to anything, and none of
## it an autoload, so a class that makes sounds can still be named by a [code]--script[/code]
## probe. The first call makes the one node that does the playing, which stays under the
## root for good, so that music carries over from one scene to the next.
##
## Only for show: nothing in the rules reads it, and what it picks at random it picks on
## a generator of its own, never the battle's. Whoever makes a sound at a place in the
## world must first know the player is shown what makes it: a sound in the fog of war
## would tell them someone is there (Docs/SOUND.md, "The rules").
##
## The interface's everyday sounds need no calls: every button and tab in the game is
## listened to as it enters the tree. A press that has a sound of its own, as buying
## does, is heard only as that.
class_name Sounds
extends Node

## Every sound as it starts: its cue, and where in the world, or null. For probes.
signal sounded(cue: StringName, at: Variant)

const MUSIC_FOLDER := "res://Audio/Music"
const MENU_MUSIC: Array[StringName] = [&"main_menu"]
const DAY_MUSIC: Array[StringName] = [&"day_battle_1", &"day_battle_2"]
const NIGHT_MUSIC: Array[StringName] = [&"night_battle_1", &"night_battle_2"]
const VICTORY_MUSIC: Array[StringName] = [&"victory"]
const DEFEAT_MUSIC: Array[StringName] = [&"defeat"]

## How long one piece of music takes to give way to another, and the silence between two
## that follow each other.
const CROSSFADE_SECONDS := 1.5
const BETWEEN_SECONDS := 3.0
## How long closing the game waits for the last of the sound to stop.
const LET_GO_MSEC := 60

## What is to be heard around a battle, by [enum TimeOfDay.Period]: the loops in
## [code]Audio/Ambience[/code] with how loud each is, the calls now and then over
## them, and the fewest and most seconds from one call to the next.
const SURROUNDINGS := [
	{"loops": {&"day_birds": 0.0, &"wind": -8.0}, "call": &"day_call", "every": Vector2(12.0, 35.0)},
	{"loops": {&"dusk_birds": -5.0, &"night_crickets": -7.0, &"wind": -7.0}, "call": &"day_call", "every": Vector2(18.0, 45.0)},
	{"loops": {&"night_crickets": -1.0, &"wind": -5.0}, "call": &"night_call", "every": Vector2(10.0, 30.0)},
]
const SURROUND_FADE_SECONDS := 2.5

## A sound in the world keeps its full loudness this near the camera, and halves with each
## doubling of the distance past it: with the camera as far out as it goes a battle is
## still heard, only lower.
const FULL_WITHIN := 16.0
## How far to one side a sound in the world is panned, of all the way.
const PANNING := 0.7

static var _one: Sounds

var _rng := RandomNumberGenerator.new()
## The files of each cue asked for so far, and the last of them played.
var _files := {}
var _last := {}
## Those of each cue sounding now, and when the last began, in seconds.
var _sounding := {}
var _began := {}
var _stops_with_game: Node3D
## How fast sounds in the world go ([method run_at]).
var _pace := 1.0
var _music: AudioStreamPlayer
var _queue: Array[StringName] = []
var _next_track := 0
var _repeats := false
var _next_in := 0.0
var _surrounding := {}
var _call := &""
var _call_every := Vector2.ZERO
var _call_in := 0.0
## The frame an interface sound last played in, and the player last pressed anything
## or moved the keyboard's selection in.
var _spoke_in := -1
var _pressed_in := -1
var _moved_in := -1
var _first_battle := -1


## Starts listening for the interface, before anything has made a sound. Called as the
## game starts.
static func start() -> void:
	_node()


## Plays [param cue] as it is, nowhere in particular: the interface's sounds.
static func play(cue: StringName) -> void:
	_node()._when_ready(cue, null)


## Plays [param cue] at [param point] in the world.
static func play_at(cue: StringName, point: Vector3) -> void:
	_node()._when_ready(cue, point)


## Goes over to [param tracks], in [constant MUSIC_FOLDER], one after another and round
## again if [param again]. Nothing changes if they are what is playing already.
static func play_music(tracks: Array[StringName], again := true, first := 0) -> void:
	var node := _node()
	if node._queue == tracks:
		return
	node._queue = tracks
	node._next_track = first
	node._repeats = again
	if node.is_inside_tree():
		node._next_piece()


## The music for a battle at [param time] of day: the two pieces for it in turn, opening
## with whichever the last battle did not.
static func play_battle_music(time: TimeOfDay.Period) -> void:
	var node := _node()
	node._first_battle = node._rng.randi() % 2 if node._first_battle < 0 else 1 - node._first_battle
	play_music(DAY_MUSIC if time == TimeOfDay.Period.DAY else NIGHT_MUSIC, true, node._first_battle)


## Brings up the ambience of [param time] of day, in place of any there is.
static func surround(time: TimeOfDay.Period) -> void:
	var set_out: Dictionary = SURROUNDINGS[time]
	var node := _node()
	node._surround_with.call_deferred(set_out.loops, set_out.call, set_out.every)


## Lets the ambience die away.
static func leave_surroundings() -> void:
	if is_instance_valid(_one):
		_one._surround_with.call_deferred({}, &"", Vector2.ZERO)


## Has every sound in the world, those sounding now and those to come, go at
## [param pace] of its usual speed, and as much lower ([SlowMotion]). The music, the
## ambience and the interface go on as they were.
static func run_at(pace: float) -> void:
	var sounds := _node()
	for placed in sounds._stops_with_game.get_children():
		(placed as AudioStreamPlayer3D).pitch_scale *= pace / sounds._pace
	sounds._pace = pace


## The voice of whoever is called [param who]: one of [constant SoundCues.SPEAKERS], always
## the same for the same name, on every player's screen.
static func voice_of(who: String) -> StringName:
	return SoundCues.SPEAKERS[who.hash() % SoundCues.SPEAKERS.size()]


## The node that plays everything, if there is one yet: for probes.
static func node() -> Sounds:
	return _one if is_instance_valid(_one) else null


static func _node() -> Sounds:
	if not is_instance_valid(_one):
		_one = Sounds.new()
		_one.name = &"Sounds"
		# Deferred: the root may be busy adding the very scene that asked.
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_one)
	return _one


func _init() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_rng.randomize()
	# A sound in the world stops with the game while a menu is up; the rest goes on.
	_stops_with_game = Node3D.new()
	_stops_with_game.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_stops_with_game)


func _ready() -> void:
	SoundBuses.set_up()
	get_tree().node_added.connect(_on_node_added)
	get_tree().root.gui_focus_changed.connect(_on_focus_changed)
	for control in get_tree().root.find_children("*", "Control", true, false):
		_on_node_added(control)
	if not _queue.is_empty():
		_next_piece()


# As the game closes: a player still going would be holding its stream, and the mixing,
# on a thread of its own, takes a moment to let go of what it has been told to stop.
func _exit_tree() -> void:
	for player in get_children() + _stops_with_game.get_children():
		if player != _stops_with_game:
			player.call(&"stop")
			player.set(&"stream", null)
	OS.delay_msec(LET_GO_MSEC)


func _process(delta: float) -> void:
	if _next_in > 0.0:
		_next_in -= delta
		if _next_in <= 0.0:
			_next_piece()
	if _call.is_empty() or get_tree().paused:
		return
	_call_in -= delta
	if _call_in <= 0.0:
		_call_in = _rng.randf_range(_call_every.x, _call_every.y)
		_play(_call, null)


# Every device's presses, before anything else has them, being last under the root.
func _input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	_pressed_in = Engine.get_process_frames()
	for action: StringName in [
		&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev",
	]:
		if event.is_action_pressed(action, true):
			_moved_in = _pressed_in
			return


# --- Sounds ----------------------------------------------------------------

func _when_ready(cue: StringName, at: Variant) -> void:
	if is_inside_tree():
		_play(cue, at)
	else:
		_play.call_deferred(cue, at)


func _play(cue: StringName, at: Variant) -> void:
	var folder := SoundCues.folder_of(cue)
	if folder.is_empty():
		push_error("Sounds: no cue '%s' in SoundCues." % cue)
		return
	if folder == "Interface":
		_spoke_in = Engine.get_process_frames()
	var how: Array = SoundCues.CUES[folder][cue]
	var now := Time.get_ticks_msec() / 1000.0
	if _sounding.get(cue, 0) >= how[2] or now - _began.get(cue, -INF) < how[3]:
		return
	var stream := _pick(folder, cue)
	if stream == null:
		return
	_began[cue] = now
	_sounding[cue] = _sounding.get(cue, 0) + 1
	var pitch := 1.0 + _rng.randf_range(-how[1], how[1])
	var player: Node
	if at == null:
		var flat := AudioStreamPlayer.new()
		flat.stream = stream
		flat.volume_db = how[0]
		flat.pitch_scale = pitch
		flat.bus = SoundBuses.ready_bus(SoundCues.BUSES[folder])
		add_child(flat)
		flat.play()
		player = flat
	else:
		var placed := AudioStreamPlayer3D.new()
		placed.stream = stream
		placed.volume_db = how[0]
		# No louder for being near: the figure beside the camera is no nearer the ear.
		placed.max_db = how[0]
		placed.unit_size = FULL_WITHIN
		placed.panning_strength = PANNING
		# Far off is lower, not duller: the far side of the map is still the battle.
		placed.attenuation_filter_cutoff_hz = 20500.0
		placed.pitch_scale = pitch * _pace
		placed.bus = SoundBuses.ready_bus(SoundCues.BUSES[folder])
		placed.position = at
		_stops_with_game.add_child(placed)
		placed.play()
		player = placed
	player.connect(&"finished", _on_finished.bind(cue, player))
	sounded.emit(cue, at)


func _on_finished(cue: StringName, player: Node) -> void:
	_sounding[cue] -= 1
	player.queue_free()


## One of [param cue]'s files, never the one it had last unless it has no other.
func _pick(folder: String, cue: StringName) -> AudioStream:
	if not _files.has(cue):
		var streams := []
		for path in SoundCues.files_of(folder, cue):
			streams.append(load(path))
		if streams.is_empty():
			push_error("Sounds: '%s' has no file in %s/%s." % [cue, SoundCues.FOLDER, folder])
		_files[cue] = streams
	var files: Array = _files[cue]
	if files.is_empty():
		return null
	var index := _rng.randi() % files.size()
	if files.size() > 1 and index == _last.get(cue, -1):
		index = (index + 1) % files.size()
	_last[cue] = index
	return files[index]


# --- Music and ambience ----------------------------------------------------

## Fades out the piece playing, and the next in the queue in.
func _next_piece() -> void:
	_next_in = 0.0
	var fades := _music != null
	_let_go(_music, CROSSFADE_SECONDS)
	_music = null
	if _next_track >= _queue.size():
		if not _repeats or _queue.is_empty():
			return
		_next_track = 0
	var stream := _music_at(_queue[_next_track])
	_next_track += 1
	if stream == null:
		return
	_music = _hold(stream, SoundBuses.MUSIC, 0.0, CROSSFADE_SECONDS if fades else 0.0)
	_music.finished.connect(_on_music_finished.bind(_music))


func _on_music_finished(piece: AudioStreamPlayer) -> void:
	if piece != _music:
		return
	piece.queue_free()
	_music = null
	_next_in = BETWEEN_SECONDS


func _music_at(track: StringName) -> AudioStream:
	var path := "%s/%s.ogg" % [MUSIC_FOLDER, track]
	if not ResourceLoader.exists(path):
		push_error("Sounds: no music at '%s'." % path)
		return null
	return load(path)


func _surround_with(loops: Dictionary, call: StringName, every: Vector2) -> void:
	for old: AudioStreamPlayer in _surrounding.values():
		_let_go(old, SURROUND_FADE_SECONDS)
	_surrounding.clear()
	_call = call
	_call_every = every
	_call_in = every.x
	for loop: StringName in loops:
		var path := "%s/Ambience/%s.ogg" % [SoundCues.FOLDER, loop]
		if not ResourceLoader.exists(path):
			push_error("Sounds: no ambience at '%s'." % path)
			continue
		var stream := load(path) as AudioStreamOggVorbis
		stream.loop = true
		_surrounding[loop] = _hold(stream, SoundBuses.AMBIENCE, loops[loop], SURROUND_FADE_SECONDS)


## A player of [param stream] that lasts, brought up over [param seconds].
func _hold(stream: AudioStream, bus: StringName, volume: float, seconds: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = SoundBuses.ready_bus(bus)
	player.volume_db = volume
	add_child(player)
	if seconds > 0.0:
		player.volume_linear = 0.0
		player.create_tween().tween_property(player, ^"volume_linear", db_to_linear(volume), seconds)
	player.play()
	return player


## Fades [param player] out over [param seconds] and is rid of it.
func _let_go(player: AudioStreamPlayer, seconds: float) -> void:
	if player == null:
		return
	var tween := player.create_tween()
	tween.tween_property(player, ^"volume_linear", 0.0, seconds)
	tween.tween_callback(player.queue_free)


# --- The interface ---------------------------------------------------------

func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)
		button.mouse_entered.connect(_on_hovered.bind(button))
		return
	var tabs := node as TabContainer
	if tabs != null and not tabs.tab_changed.is_connected(_on_tab_changed):
		tabs.tab_changed.connect(_on_tab_changed)


## At the end of the frame, once whatever the press does has been done: if it was heard,
## or refused, that is enough.
func _on_pressed() -> void:
	_say_if_quiet.call_deferred(&"menu_select")


func _say_if_quiet(cue: StringName) -> void:
	if _spoke_in != Engine.get_process_frames():
		_play(cue, null)


func _on_hovered(button: BaseButton) -> void:
	if not button.disabled and not InputDevice.gamepad:
		_play(&"menu_hover", null)


## Only what the player did: a page puts its tabs in place by itself as well.
func _on_tab_changed(_tab: int) -> void:
	if _pressed_in == Engine.get_process_frames():
		_say_if_quiet(&"menu_tab")


func _on_focus_changed(_control: Control) -> void:
	if _moved_in == Engine.get_process_frames():
		_say_if_quiet.call_deferred(&"menu_move")
