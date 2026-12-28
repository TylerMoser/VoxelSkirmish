## A match server on its own, for a machine nobody plays on: run
## [code]Scenes/DedicatedServer.tscn[/code] headless. It holds one match at a time
## and, once that is over and everyone has gone, waits for the next. Whoever joins
## first leads.
##
## [codeblock]
## godot --headless --path . res://Scenes/DedicatedServer.tscn -- --port=27333
## [/codeblock]
extends Node

## A battle's clocks are not run on by a machine that stopped for a while.
const MOST_DELTA := 0.25
## Seconds players may stay on once their battle is over, reading its report, or
## have to come back and hear how it ended, before the next match is waited for.
const MOST_OVER := 120.0

var _server: MatchServer
var _port := Transport.PORT
var _over_for := 0.0


func _ready() -> void:
	# Nothing is drawn, so there is no need to look round more often than this.
	Engine.max_fps = 60
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--port="):
			_port = argument.get_slice("=", 1).to_int()
	_open()


func _process(delta: float) -> void:
	if _server == null:
		return
	Lingering.poll()
	var before := _server.stage
	_server.poll(minf(delta, MOST_DELTA))
	if _server.stage != before:
		print("Match: %s" % (MatchServer.Stage.keys()[_server.stage] as String).to_lower())
	if _server.stage != MatchServer.Stage.OVER:
		_over_for = 0.0
		return
	_over_for += delta
	if _over_for > MOST_OVER or _server.is_done():
		_server.close("")
		Lingering.finish()
		_open()


func _exit_tree() -> void:
	if _server != null:
		_server.close("The server has closed.")
		Lingering.finish()


func _open() -> void:
	_server = MatchServer.new()
	var port := Transport.listen(_server, _port, 1)
	if port == 0:
		push_error("DedicatedServer: port %d is taken." % _port)
		get_tree().quit(1)
		return
	print("Waiting for players on UDP port %d." % port)
