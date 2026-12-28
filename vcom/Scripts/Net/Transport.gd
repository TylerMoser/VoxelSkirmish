## How two machines get a line to each other. For now by address: the host listens
## on a UDP port with ENet, and whoever joins types where that is, which works
## within a home network, or across the internet if the host's router forwards the
## port to them.
##
## This is the one place that knows. Joining by a code ([MatchCode]) through Epic's
## matchmaking and relays goes beside it: another [MultiplayerPeer] in a
## [PeerHub], and nothing above ([MatchServer], [MatchClient]) any different.
class_name Transport

## The port hosts listen on, and how many after it are tried while that is taken.
const PORT := 27333
const TRIES := 10
## Machines that may be on the line at once: more than a match seats, so one too
## many can be told so.
const MOST_PEERS := 8


## Has [param server] listen for players. Returns the port, or 0 if every one it
## could use is taken. A match hosted here a moment ago gives its port up first, if
## it takes a moment's wait: a router forwards the one port, not the next.
static func listen(server: MatchServer, port := PORT, tries := TRIES) -> int:
	Lingering.finish()
	for at in tries:
		var peer := ENetMultiplayerPeer.new()
		if peer.create_server(port + at, MOST_PEERS) == OK:
			server.add_hub(PeerHub.new(peer, Wire.MOST_TO_SERVER))
			return port + at
	return 0


## A line being made to a host at [param address] and [param port], or null if that
## is nowhere.
static func reach(address: String, port: int) -> Link:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		return null
	return PeerHub.new(peer, Wire.MOST).to_server()


## [param typed], an address with or without [code]:port[/code] after it, as
## [code][address, port][/code]. Empty if it cannot be one.
static func parse(typed: String) -> Array:
	var address := typed.strip_edges()
	var port := PORT
	# An IPv6 address has colons of its own, and stands in brackets before a port.
	if address.begins_with("[") and address.contains("]"):
		var after := address.get_slice("]", 1)
		address = address.get_slice("]", 0).trim_prefix("[")
		if after.begins_with(":"):
			port = _port(after.substr(1))
	elif address.count(":") == 1:
		port = _port(address.get_slice(":", 1))
		address = address.get_slice(":", 0)
	if address.is_empty() or port <= 0 or address.contains(" "):
		return []
	return [address, port]


## Where others on the same network can reach this machine: its IPv4 addresses, the
## likeliest first, without those only it can use.
static func own_addresses() -> PackedStringArray:
	var home := PackedStringArray()
	var others := PackedStringArray()
	for address in IP.get_local_addresses():
		if address.contains(":") or address.begins_with("127.") or address.begins_with("169.254."):
			continue
		if address.begins_with("192.168."):
			home.append(address)
		elif address.is_valid_ip_address():
			others.append(address)
	home.append_array(others)
	return home


## [param address] with [param port] after it, unless it is the one everyone tries.
static func written(address: String, port: int) -> String:
	return address if port == PORT else "%s:%d" % [address, port]


static func _port(typed: String) -> int:
	return typed.to_int() if typed.is_valid_int() and typed.to_int() > 0 and typed.to_int() < 65536 else 0
