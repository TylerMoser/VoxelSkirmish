## A line to one other machine, over a [PeerHub].
class_name PeerLink
extends Link

## What the hub calls the machine at the other end.
var peer_id: int

var _hub: PeerHub


func _init(hub: PeerHub, id: int) -> void:
	_hub = hub
	peer_id = id


func send(message: Dictionary) -> void:
	if is_open:
		_hub.send(peer_id, Wire.pack(message))


## A player's end moves its own hub, which has only the one line. A server's hub
## has many, and is moved by the server.
func poll() -> void:
	if peer_id == MultiplayerPeer.TARGET_PEER_SERVER:
		_hub.poll()


func be_patient(patient: bool) -> void:
	if is_open:
		_hub.be_patient(peer_id, patient)


func close() -> void:
	super()
	_hub.let_go(self)
