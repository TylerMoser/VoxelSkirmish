## The classes a character can choose from for one of their two class slots, on the
## Skills page in place of a tree: a button each, and under it what the class is
## about. The class they have there already is among them, in the accent, and
## choosing it keeps it; the one in the other slot is left out.
class_name ClassPicker
extends VBoxContainer

signal chosen(trained: CharacterClass)

## Every class there is, in the order listed.
const CLASSES: Array[CharacterClass] = [
	preload("res://Resources/Classes/Scout.tres"),
	preload("res://Resources/Classes/Support.tres"),
	preload("res://Resources/Classes/Sharpshooter.tres"),
	preload("res://Resources/Classes/Heavy.tres"),
]
## Wide enough for a class's words to take one line, and four of them low enough
## to be seen at once in the smallest window. A fifth would have to be scrolled to.
const WIDTH := 400.0
const BUTTON_SIZE := Vector2(280, 34)
## Between a button and its words, and between one class and the next.
const WORDS_GAP := 2
const CLASS_GAP := 8

## A button for each class offered, from the top.
var buttons: Array[Button] = []


func _init(character: Character, slot: StringName) -> void:
	custom_minimum_size.x = WIDTH
	size_flags_horizontal = SIZE_SHRINK_CENTER
	add_theme_constant_override(&"separation", CLASS_GAP)
	for trained in CLASSES:
		if not character.can_take_class(slot, trained):
			continue
		var entry := VBoxContainer.new()
		entry.add_theme_constant_override(&"separation", WORDS_GAP)
		add_child(entry)
		var button := MenuStyle.button(trained.display_name, BUTTON_SIZE, 17)
		if character.get(slot) == trained:
			for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color"]:
				button.add_theme_color_override(state, MenuStyle.ACCENT_COLOR)
		button.pressed.connect(func() -> void: chosen.emit(trained))
		entry.add_child(button)
		buttons.append(button)
		var words := MenuStyle.paragraph(trained.description, 14, MenuStyle.CAPTION_COLOR)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		entry.add_child(words)


## What A does on a class, for the gamepad's prompts ([TabbedMenu]).
func gamepad_hint(_focused: Control) -> Array:
	return [[&"A"], "Choose Class"]
