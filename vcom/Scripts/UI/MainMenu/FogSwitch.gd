## The button whoever sets a battle up turns its fog of war on or off with ([HostPage],
## [JoinPage]). It says which it is, and starts out on.
class_name FogSwitch
extends Button

## Turned on or off by the player.
signal changed(on: bool)

var on := true:
	set(value):
		on = value
		text = "Fog of War: %s" % ("On" if on else "Off")


func _init() -> void:
	MenuStyle.dress(self, 20)
	custom_minimum_size = MenuStyle.BUTTON_SIZE
	size_flags_horizontal = SIZE_SHRINK_CENTER
	tooltip_text = "On, enemies are only shown while one of your squad sees them. Off, they always are."
	on = true
	pressed.connect(func() -> void:
		on = not on
		changed.emit(on))


## What A does on it, for the gamepad's prompts ([TabbedMenu]).
func gamepad_hint(_focused: Control) -> Array:
	return [[&"A"], "Change"]
