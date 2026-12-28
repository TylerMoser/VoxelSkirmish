## Every line one machine has over a [MultiplayerPeer]: a server's to each player,
## or a player's to the server. It asks nothing of the peer but to carry packets,
## so whatever Godot has a peer for can carry a match: ENet, straight to an
## address, now ([Transport]), and Epic's relays later.
##
## It does not use the scene tree's multiplayer, whose calls are to nodes: a server
## with no map has none.
class_name PeerHub
extends RefCounted

## Another machine has made a line to this one.
signal joined(link: PeerLink)

## How long ENet goes without a word from a machine before it takes it for gone, in
## milliseconds: at the least, and at the most.
const TIMEOUT_LEAST := 8000
const TIMEOUT_MOST := 15000
## And while a map is loading at either end, which a slow machine may be at for long,
## neither hearing nor answering anything.
const TIMEOUT_LOADING := 60000

var _peer: MultiplayerPeer
## The largest packet taken from anyone.
var _most: int
## Every line, by the id of the machine at its other end.
var _links := {}


func _init(peer: MultiplayerPeer, most: int) -> void:
	_peer = peer
	_most = most
	_peer.peer_connected.connect(_on_connected)
	_peer.peer_disconnected.connect(_on_disconnected)


## A player's line to the server: not open until it has got through.
func to_server() -> PeerLink:
	var link := PeerLink.new(self, MultiplayerPeer.TARGET_PEER_SERVER)
	_links[link.peer_id] = link
	return link


func poll() -> void:
	if _peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
		_peer.poll()
	while (
		_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
		and _peer.get_available_packet_count() > 0
	):
		var from := _peer.get_packet_peer()
		var message := Wire.unpack(_peer.get_packet(), _most)
		var link: PeerLink = _links.get(from)
		if link != null and link.is_open and not message.is_empty():
			link.received.emit(message)
	if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		for id: int in _links.keys():
			_on_disconnected(id)


func send(to: int, packet: PackedByteArray) -> void:
	if _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	# Two may go in the same moment, and the one be told of the other.
	var line := _line_to(to)
	if line != null and line.get_state() != ENetPacketPeer.STATE_CONNECTED:
		return
	_peer.set_target_peer(to)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	_peer.put_packet(packet)


## Whether the machine [param id] may be silent for as long as a map takes to load.
func be_patient(id: int, patient: bool) -> void:
	var line := _line_to(id)
	if line != null:
		line.set_timeout(
			32, TIMEOUT_LOADING if patient else TIMEOUT_LEAST, TIMEOUT_LOADING if patient else TIMEOUT_MOST)


## Lets go of [param link], once it has carried what was sent over it. A player's hub
## has no other, and is left to finish ([Lingering]). A server's goes on listening:
## it is the server's to let go of.
func let_go(link: PeerLink) -> void:
	if not _links.has(link.peer_id):
		return
	_links.erase(link.peer_id)
	if _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		if link.peer_id == MultiplayerPeer.TARGET_PEER_SERVER:
			_peer.close()
		return
	var line := _line_to(link.peer_id)
	if line != null:
		line.peer_disconnect_later()
	else:
		_peer.disconnect_peer(link.peer_id)
	if link.peer_id == MultiplayerPeer.TARGET_PEER_SERVER:
		Lingering.keep(self)


## Whether every line let go of has gone.
func is_done() -> bool:
	if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return true
	var enet := _peer as ENetMultiplayerPeer
	if enet == null or enet.host == null:
		return true
	return enet.host.get_peers().all(func(line: ENetPacketPeer) -> bool: return not line.is_active())


## Ends every line at once, whatever is still on its way.
func shut() -> void:
	_links.clear()
	_peer.close()


## ENet's own line to the machine [param id], or null when what carries this hub is
## not ENet.
func _line_to(id: int) -> ENetPacketPeer:
	var enet := _peer as ENetMultiplayerPeer
	return enet.get_peer(id) if enet != null else null


func _on_connected(id: int) -> void:
	be_patient(id, false)
	var link: PeerLink = _links.get(id)
	if link != null:
		link.is_open = true
		return
	link = PeerLink.new(self, id)
	link.is_open = true
	_links[id] = link
	joined.emit(link)


func _on_disconnected(id: int) -> void:
	var link: PeerLink = _links.get(id)
	if link != null:
		_links.erase(id)
		link._on_lost()
