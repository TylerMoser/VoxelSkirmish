## The buses every sound in the game plays through, one for each volume slider on the
## Settings page, all of them into Master. Made in code, by whoever first asks for one,
## so there is no bus layout to keep in step with the sliders.
##
## A volume is a share of full, 0 to 1. The [code]Settings[/code] autoload keeps them
## from one launch to the next.
class_name SoundBuses

const MASTER := &"Master"
const MUSIC := &"Music"
const EFFECTS := &"Effects"
const INTERFACE := &"Interface"
const AMBIENCE := &"Ambience"
const VOICES := &"Voices"

## Every bus, in the order of its slider, and how loud it is until the player says
## otherwise: the battle over the interface, and both over the music and ambience.
const DEFAULTS := {
	MASTER: 0.8, MUSIC: 0.55, EFFECTS: 0.8, INTERFACE: 0.7, AMBIENCE: 0.5, VOICES: 0.75,
}

## How loud the effects are before the music gives way, how far it does, and how long it
## takes to come back.
const DUCK_ABOVE_DB := -20.0
const DUCK_RATIO := 2.5
const DUCK_RELEASE_MS := 700.0


static func volume(bus: StringName) -> float:
	return AudioServer.get_bus_volume_linear(_index(bus))


## At nothing the bus is muted as well, so it costs nothing to mix.
static func set_volume(bus: StringName, share: float) -> void:
	var index := _index(bus)
	AudioServer.set_bus_volume_linear(index, clampf(share, 0.0, 1.0))
	AudioServer.set_bus_mute(index, share <= 0.0)


## The mix the buses share, on top of their sliders: the music drops under a loud battle
## (it is what the battle's sounds set off, not itself), and nothing that piles up, a
## grenade in a house, is loud enough to crackle. Called once, by [Sounds].
static func set_up() -> void:
	for bus: StringName in DEFAULTS:
		_index(bus)
	if AudioServer.get_bus_effect_count(_index(MASTER)) == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		AudioServer.add_bus_effect(_index(MASTER), limiter)
	if AudioServer.get_bus_effect_count(_index(MUSIC)) == 0:
		var duck := AudioEffectCompressor.new()
		duck.sidechain = EFFECTS
		duck.threshold = DUCK_ABOVE_DB
		duck.ratio = DUCK_RATIO
		duck.attack_us = 2000.0
		duck.release_ms = DUCK_RELEASE_MS
		AudioServer.add_bus_effect(_index(MUSIC), duck)


## [param bus], made if it is not there yet, for a player to be put on.
static func ready_bus(bus: StringName) -> StringName:
	_index(bus)
	return bus


## Which bus [param bus] is, made if it is not there yet.
static func _index(bus: StringName) -> int:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		index = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, MASTER)
	return index
