## Messages as bytes: how a [MatchServer] and a [MatchClient] say things to each
## other over a [Link]. A message is a dictionary of plain values with a
## [code]kind[/code]; no object is ever sent, nor made out of what is received, so
## a packet from a stranger can hold nothing worse than wrong values.
##
## A packet's first byte says whether what follows is packed: a battle told whole
## to someone joining it again can be large, and is mostly repetition.
class_name Wire

## The most a packet may hold once unpacked, in bytes: from the server, which may
## tell of a whole worn level, and to it, which only ever takes orders and the ground a
## squad has seen, packed already to a kilobyte or so.
const MOST := 16 * 1024 * 1024
const MOST_TO_SERVER := 64 * 1024
## Messages this long and over are packed.
const PACKED_FROM := 1024
const PLAIN := 0
const PACKED := 1


static func pack(message: Dictionary) -> PackedByteArray:
	var bytes := var_to_bytes(message)
	var packet := PackedByteArray()
	if bytes.size() < PACKED_FROM:
		packet.append(PLAIN)
		packet.append_array(bytes)
		return packet
	packet.resize(5)
	packet[0] = PACKED
	packet.encode_u32(1, bytes.size())
	packet.append_array(bytes.compress(FileAccess.COMPRESSION_ZSTD))
	return packet


## What [param packet] says, or nothing at all if it is no message, or would come
## to more than [param most] bytes.
static func unpack(packet: PackedByteArray, most := MOST) -> Dictionary:
	if packet.size() < 2 or packet.size() > most:
		return {}
	var bytes := PackedByteArray()
	if packet[0] == PLAIN:
		bytes = packet.slice(1)
	elif packet[0] == PACKED and packet.size() > 5:
		var size := packet.decode_u32(1)
		if size > most:
			return {}
		bytes = packet.slice(5).decompress(size, FileAccess.COMPRESSION_ZSTD)
	if bytes.size() < 8:
		return {}
	var message: Variant = bytes_to_var(bytes)
	return message if message is Dictionary and message.get("kind") is String else {}
