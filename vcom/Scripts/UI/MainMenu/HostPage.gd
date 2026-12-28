## A match being hosted: the address another player joins it at, and a wheel turning
## until they do. Then their name, a button to start the battle and one to turn them
## away. The button under it starts a battle against the enemy AI instead, for as
## long as there is nobody. Either is fought in the fog of war, unless it is turned off
## here first ([FogSwitch]).
class_name HostPage
extends CenterContainer

## A battle against the computer, in the fog of war or not.
signal ai_requested(fog: bool)

const FORWARDING := (
	"For a player on your own network. For one across the internet, your router has to forward"
	+ " UDP port %d to this computer, and they type the address your network has there."
)

var _client: MatchClient
## Whether there were two of them when last looked, so whoever joins is heard once.
var _was_joined := false
var _fog: FogSwitch
var _start: Button
var _turn_away: Button
var _ai: Button
var _wheel: LoadingWheel
var _status: Label
## Whether a battle against the computer is on its way.
var _is_loading := false


## [param addresses] is where this computer can be reached, the likeliest first, and
## [param port] what it listens on, 0 if nothing.
func _init(addresses: PackedStringArray, port: int) -> void:
	name = "Host Match"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 620
	column.add_theme_constant_override(&"separation", 14)
	add_child(column)
	column.add_child(_centred(MenuStyle.label("Your address", 17, MenuStyle.CAPTION_COLOR)))
	var known := port > 0 and not addresses.is_empty()
	var written := Transport.written(addresses[0], port) if known else "Not connected"
	column.add_child(_centred(MenuStyle.label(written, 48, MenuStyle.ACCENT_COLOR if known else MenuStyle.MUTED_COLOR)))
	if known and addresses.size() > 1:
		var others := Array(addresses.slice(1, 4)).map(func(at: String) -> String: return Transport.written(at, port))
		column.add_child(_centred(MenuStyle.label("or %s" % " or ".join(others), 17, MenuStyle.CAPTION_COLOR)))
	var note := MenuStyle.paragraph(
		FORWARDING % port if known else "This computer is on no network another player could join it over.", 15,
		MenuStyle.MUTED_COLOR)
	column.add_child(_centred(note))
	column.add_child(_gap(6))
	# As tall with the wheel gone, so nothing under it moves.
	var turning := CenterContainer.new()
	turning.custom_minimum_size.y = LoadingWheel.RADIUS * 2.0 + LoadingWheel.WIDTH
	column.add_child(turning)
	_wheel = LoadingWheel.new()
	_wheel.visible = known
	turning.add_child(_wheel)
	_status = _centred(MenuStyle.label("", 20))
	column.add_child(_status)
	column.add_child(_gap(6))
	_fog = FogSwitch.new()
	_fog.changed.connect(func(on: bool) -> void:
		if _client != null:
			_client.set_fog(on))
	column.add_child(_fog)
	_start = MenuStyle.button("Start Battle")
	_start.pressed.connect(func() -> void: _client.begin())
	column.add_child(_start)
	_turn_away = MenuStyle.button("Turn Them Away")
	_turn_away.pressed.connect(func() -> void: _client.kick(1))
	column.add_child(_turn_away)
	_ai = MenuStyle.button("Start vs Enemy AI")
	_ai.pressed.connect(func() -> void: ai_requested.emit(_fog.on))
	column.add_child(_ai)
	_refresh()


## Shows how [param client], the host's own place in the match, is getting on. Null
## with no match to be had.
func follow(client: MatchClient) -> void:
	_client = client
	if _client != null:
		_client.changed.connect(_refresh)
	_refresh()


func focus_selection() -> bool:
	(_start if _start.visible else _ai).grab_focus()
	return true


## A battle against the computer is on its way: says so, and takes no more presses.
func show_loading() -> void:
	_is_loading = true
	_refresh()


func _refresh() -> void:
	var joined := _client != null and _client.names.size() > 1
	if joined and not _was_joined:
		Sounds.play(&"player_joined")
	_was_joined = joined
	# One against another player comes to nothing if they leave before it begins.
	var loading := _is_loading or (_client != null and _client.stage >= MatchClient.Stage.LOADING)
	var had_keyboard := [_start, _turn_away, _ai].any(func(button: Button) -> bool: return button.has_focus())
	_start.visible = joined
	_turn_away.visible = joined
	_ai.visible = not joined
	for button: Button in [_fog, _start, _turn_away, _ai]:
		button.disabled = loading
	_wheel.visible = loading or (_client != null and not joined)
	if loading:
		_status.text = "Loading"
	elif joined:
		_status.text = "%s has joined" % _client.names[1]
	else:
		_status.text = "Waiting for player" if _client != null else "Nobody can join"
	# The button that had the keyboard may have gone.
	if had_keyboard and is_inside_tree():
		focus_selection()


static func _centred(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


static func _gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	return gap
