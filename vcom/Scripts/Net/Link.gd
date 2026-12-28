## One end of a line between a [MatchServer] and a player's [MatchClient]. What is
## sent at one end is [signal received] at the other, whole, in order and once.
## How it gets there is a subclass's: [LocalLink] within one game, [PeerLink]
## between two.
class_name Link
extends RefCounted

signal received(message: Dictionary)
## The line has gone, whoever let go of it. Said once.
signal closed

## Whether anything can be sent. A line still being made is not yet open.
var is_open := false


func send(_message: Dictionary) -> void:
	pass


## Hands over what has come since last time. Nothing is ever received outside it.
func poll() -> void:
	pass


## Whether to put up with a long silence from the other end, as while either is
## loading a map, which holds a whole game up, without taking the line for gone.
func be_patient(_patient: bool) -> void:
	pass


## Lets go of the line, once what was sent has got there if it can. Says nothing
## at this end.
func close() -> void:
	is_open = false
	_forget()


func _on_lost() -> void:
	is_open = false
	closed.emit()
	_forget()


## Lets go of everyone listening. What listens is often bound to the line itself,
## which would hold it for good.
func _forget() -> void:
	for heard: Signal in [received, closed]:
		for connection in heard.get_connections():
			heard.disconnect(connection.callable)
