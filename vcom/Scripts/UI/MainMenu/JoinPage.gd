## Where the address of another player's match is typed to join it, the last one
## joined there to start with, and then how that is going: a wheel turning while it is
## tried, whose match it is while the host has yet to start it, or why it came to
## nothing. On a server nobody plays on ([DedicatedServer]) the first to join leads
## the match, and has the buttons the host has on theirs ([HostPage]).
class_name JoinPage
extends CenterContainer

## Try the match at [param address], as it was typed.
signal join_requested(address: String)

const NOWHERE := "That is not an address a match can be at."

var _entry: TextEntry
var _join: Button
var _wheel: LoadingWheel
var _status: Label
var _start: Button
var _turn_away: Button
var _client: MatchClient


func _init(address: String) -> void:
	name = "Join Match"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 520
	column.add_theme_constant_override(&"separation", 18)
	add_child(column)
	var title := MenuStyle.label("Enter the host's address", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_entry = TextEntry.new(64, 30)
	_entry.allowed = "abcdefghijklmnopqrstuvwxyz0123456789.-:"
	_entry.text = address
	_entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_entry.text_changed.connect(func(_text: String) -> void: _refresh())
	_entry.text_submitted.connect(func(_text: String) -> void: _ask())
	column.add_child(_entry)
	_join = MenuStyle.button("Join")
	_join.pressed.connect(_ask)
	column.add_child(_join)
	# As tall with nothing in it, so nothing over it moves.
	var turning := CenterContainer.new()
	turning.custom_minimum_size.y = LoadingWheel.RADIUS * 2.0 + LoadingWheel.WIDTH
	column.add_child(turning)
	_wheel = LoadingWheel.new()
	turning.add_child(_wheel)
	_status = MenuStyle.paragraph("", 18, MenuStyle.CAPTION_COLOR)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Room for the longest there is to say.
	_status.custom_minimum_size.y = 56
	column.add_child(_status)
	_start = MenuStyle.button("Start Battle")
	_start.pressed.connect(func() -> void: _client.begin())
	column.add_child(_start)
	_turn_away = MenuStyle.button("Turn Them Away")
	_turn_away.pressed.connect(func() -> void: _client.kick(1))
	column.add_child(_turn_away)
	_refresh()


## Shows how [param client] gets on joining a match. Null if there was no trying:
## what was typed is no address.
func follow(client: MatchClient) -> void:
	_client = client
	if _client == null:
		_say(NOWHERE, true)
		return
	_client.changed.connect(_refresh)
	_client.turned_away.connect(_on_turned_away)
	_say("", false)
	_refresh()


func focus_selection() -> bool:
	_entry.start()
	return true


func _ask() -> void:
	if not _join.disabled:
		join_requested.emit(_entry.entered())


func _on_turned_away(why: String) -> void:
	_client = null
	_refresh()
	_say(why, true)
	if is_inside_tree():
		_join.grab_focus()


func _refresh() -> void:
	_entry.editable = _client == null
	_join.disabled = _client != null or _entry.entered().is_empty()
	var leads := _client != null and _client.is_leader() and _client.names.size() > 1
	var led := _start.visible
	_start.visible = leads
	_turn_away.visible = leads
	_wheel.visible = _client != null and not leads
	if leads and not led and is_inside_tree():
		_start.grab_focus()
	elif led and not leads and is_inside_tree():
		_join.grab_focus()
	if _client == null:
		return
	match _client.stage:
		MatchClient.Stage.JOINING:
			_say("Connecting", false)
		MatchClient.Stage.LOBBY:
			if leads:
				_say("%s has joined" % _client.names[1], false)
			elif _client.is_leader():
				_say("You are the first here. Waiting for another player.", false)
			else:
				_say("You have joined %s. Waiting for them to start the battle." % _client.names[0], false)
		MatchClient.Stage.LOADING, MatchClient.Stage.BATTLE:
			_say("Loading", false)


func _say(words: String, is_wrong: bool) -> void:
	_status.text = words
	_status.add_theme_color_override(
		&"font_color", BattleReportScreen.KILLED_COLOR if is_wrong else MenuStyle.CAPTION_COLOR)
