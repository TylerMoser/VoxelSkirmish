## Lines let go of that may still be carrying the last thing sent over them: that a
## player has given up, say, which has to get there for the other to have won. They
## are kept moving until it has, or for [constant MOST_SECONDS].
##
## Whoever runs matches calls [method poll], and [method finish] as the game
## closes.
class_name Lingering

const MOST_SECONDS := 1.5

## Each hub still finishing, with when to stop waiting for it, in milliseconds.
static var _hubs := {}


## Has [param hub], which nobody has any more use for, finish and close.
static func keep(hub: PeerHub) -> void:
	if not _hubs.has(hub):
		_hubs[hub] = Time.get_ticks_msec() + int(MOST_SECONDS * 1000.0)


static func poll() -> void:
	for hub: PeerHub in _hubs.keys():
		hub.poll()
		if hub.is_done() or Time.get_ticks_msec() > _hubs[hub]:
			_hubs.erase(hub)
			hub.shut()


## Holds everything up until the last of them is through.
static func finish() -> void:
	while not _hubs.is_empty():
		poll()
		OS.delay_msec(5)
