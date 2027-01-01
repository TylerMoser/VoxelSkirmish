## A band of characters and everything that is theirs: who they are, in the
## order the roster shows them, what they hold between them and their gold.
##
## The player keeps as many as they like, each of one [Faction], saved by
## [RosterStore]; the one being looked at or fought with is
## [member Campaign.roster].
class_name Roster
extends Resource

@export var characters: Array[Character] = []

var display_name := ""
var faction: Faction
## What the roster holds, less what its characters have equipped.
var inventory := Inventory.new()
## The whole roster's gold, one purse.
var gold := 0
## Names its save file. Empty for a roster that is never saved: the one a
## combat map opened on its own is fought with.
var id := ""
## When it was made, in seconds since 1970: rosters are listed oldest first.
var created := 0
## Whether the battle it is in has yet to be settled ([method Campaign.settle_battle]).
var fighting := false
## What the player has written about them, as many paragraphs as they like. Changed
## only through [method Campaign.write_lore].
var lore := ""
## The colours the player has given everybody on it in place of their models' own, by
## their places in the [member faction]'s palette ([Livery]). Changed only through
## [method Campaign.recolor].
var livery: Dictionary[int, Color] = {}


## The colours [param character]'s figure wears in place of its model's own: the
## roster's, and over them those that are theirs alone ([member Character.livery]).
func livery_of(character: Character) -> Dictionary[int, Color]:
	return livery.merged(character.livery, true)


## Whoever on the roster has [param uid] ([member Character.uid]), or null.
func find(uid: String) -> Character:
	for character in characters:
		if character.uid == uid and not uid.is_empty():
			return character
	return null


## The first of "[param base] 1", "[param base] 2" and so on that nobody on the
## roster is called: what a new hire is offered as a name.
func free_name(base: String) -> String:
	return first_free(base, characters.map(func(who: Character) -> String: return who.display_name))


## The first of "[param base] 1", "[param base] 2" and so on that is not in
## [param taken].
static func first_free(base: String, taken: Array) -> String:
	var number := 1
	while taken.has("%s %d" % [base, number]):
		number += 1
	return "%s %d" % [base, number]
