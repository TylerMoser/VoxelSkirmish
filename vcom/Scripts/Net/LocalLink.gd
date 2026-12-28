## A line between a server and a player in the same game: the host's own, and a
## battle's against the computer. Everything still goes through as bytes
## ([Wire]), so nothing can be shared between the two by accident and the host
## plays by just what a player across a network would be sent.
class_name LocalLink
extends Link

## The other end, weakly, or neither would ever be let go.
var _other: WeakRef
var _inbox: Array[PackedByteArray] = []
var _let_go := false


## Both ends of a new line.
static func pair() -> Array[LocalLink]:
	var one := LocalLink.new()
	var two := LocalLink.new()
	one._other = weakref(two)
	two._other = weakref(one)
	one.is_open = true
	two.is_open = true
	return [one, two]


func send(message: Dictionary) -> void:
	var other := _other.get_ref() as LocalLink
	if is_open and other != null:
		other._inbox.append(Wire.pack(message))


func poll() -> void:
	while is_open and not _inbox.is_empty():
		received.emit(Wire.unpack(_inbox.pop_front()))
	if is_open and (_let_go or _other.get_ref() == null):
		_on_lost()


func close() -> void:
	super()
	var other := _other.get_ref() as LocalLink
	if other != null:
		# Said at its next poll, once it has had everything sent before.
		other._let_go = true
