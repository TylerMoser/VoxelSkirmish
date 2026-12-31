## How fast a battle is seen to play: slower than life for the moments worth it, a kill or
## a reaction, as the [CameraDirector] has it.
##
## It slows everything at once, figures, debris, tweens, timers and the sounds of the
## battle, through the engine's own time scale. [b]Nothing about the match may slow with
## it[/b]: how long a player has to choose, and how long the server waits for anyone, are
## in real seconds, and may be another player's ([method unslowed]).
class_name SlowMotion
extends RefCounted

## What share of its usual speed everything goes at: 1 but for those moments.
static var pace := 1.0

## The frame it last changed on, and what it was before: a frame already under way was
## measured at that.
static var _changed_on := -1
static var _before := 1.0


## Has everything go at [param share] of its usual speed. A probe that hurries the whole
## engine along keeps its own hurry.
static func run_at(share: float) -> void:
	if is_equal_approx(share, pace):
		return
	if _changed_on != Engine.get_process_frames():
		_changed_on = Engine.get_process_frames()
		_before = pace
	Engine.time_scale *= share / pace
	pace = share
	Sounds.run_at(share)


## The real seconds in [param delta], this frame's as the engine gives it, slowed.
static func unslowed(delta: float) -> float:
	return delta / (_before if _changed_on == Engine.get_process_frames() else pace)
