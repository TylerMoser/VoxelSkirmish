## What a character wears into battle, in their Armor slot.
##
## It gives the wearer Armor, taken off every hit as Defense is but a thing apart from it:
## Armor Piercing goes through it and axes hack it away, neither of which touches the
## Defense that skills and shields give. The heavier kinds slow the wearer down for it. A
## move here is an action spent walking, so a walk that costs two actions is two of
## them: the wearer covers the same ground however their walks are cut up.
class_name Armor
extends Item

## The Armor it gives ([method Combatant.armor_value]): how much less every hit its wearer
## takes does, but for what the hit goes through ([member Weapon.armor_piercing]).
@export_range(0, 20, 1) var armor_value := 0
## Tiles taken off every move the wearer makes: off their [member Character.move_range],
## in [method Character.total], so it shows wherever their Move does.
@export_range(0, 10, 1) var move_penalty := 0
## Tiles taken off each move after the first the wearer makes in a turn, on top of
## [member move_penalty] ([method Combatant.move_tiles]).
@export_range(0, 10, 1) var later_move_penalty := 0
## The family its sounds are in ([SoundCues]): this and [code]_hit[/code] as a hit
## meets it, [code]_move[/code] as its wearer hunkers down or takes up overwatch.
@export var sound := &"armor_light"


## How far a move after the first of a turn takes a wearer whose first takes them
## [param first] tiles. Never less than one tile: no armor stops anyone walking.
func later_move(first: int) -> int:
	return maxi(first - later_move_penalty, 1)


## How far each move takes someone whose Move is [param move], wearing [param armor] or null and
## with [param more] tiles from their skills on the first of a turn, to be read: "4", or "6, then 3"
## if those after it fall short.
static func move_words(move: int, armor: Armor, more := 0) -> String:
	var first := move + more
	var later := armor.later_move(move) if armor != null else move
	return str(first) if later == first else "%d, then %d" % [first, later]
