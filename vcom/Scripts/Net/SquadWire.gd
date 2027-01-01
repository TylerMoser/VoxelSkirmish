## A squad on its way to a match: written by the player's game, and read by the
## server as if whoever sent it might have made it up.
##
## Rosters are kept on each player's own machine, so a server cannot know that a
## character was honestly hired, equipped and brought up. What it can tell is
## whether they could have been: a unit type some faction has for hire, items in
## slots that take them, no two of them two-handed weapons, classes they could have
## chosen, skills in an order they can be learned, wounds they could have come out of a battle with, colours for places a palette
## has. Anything else is
## refused, which also keeps out every path that is not one of the game's own
## resources. Rosters kept by a server, with accounts, would settle the rest.
##
## Each player's game reads the other's characters the same way, a sheet at a time,
## out of what the battle tells of their units ([method Combatant.facts]).
class_name SquadWire

const RECRUITS := "res://Resources/Recruits/"
const RESOURCES := "res://Resources/"
const NAME_LENGTH := 24
## The most of anything counted that is believed.
const MOST_COUNTED := 100000


## [param squad] to send, each in the colours their figure wears: [param livery], their
## roster's, with their own over it. Whoever gets it knows nothing of the roster.
static func write(squad: Array[Character], livery: Dictionary[int, Color] = {}) -> Array:
	return squad.map(func(who: Character) -> Dictionary:
		var data := RosterStore.write_character(who)
		data["livery"] = Livery.write(livery.merged(who.livery, true))
		return data)


## The squad [param sent] says, or none at all if it is not one.
static func read(sent: Variant, most: int) -> Array[Character]:
	var squad: Array[Character] = []
	if not (sent is Array) or sent.is_empty() or sent.size() > most:
		return squad
	var taken := {}
	for each: Variant in sent:
		var who := _read(each)
		if who == null or taken.has(who.uid):
			return [] as Array[Character]
		taken[who.uid] = true
		squad.append(who)
	return squad


## [param name] fit to be shown: on one line, and no longer than names are.
static func clean_name(name: Variant) -> String:
	var clean := ""
	for letter in str(name) if name is String else "":
		if letter.unicode_at(0) >= 32 and letter.unicode_at(0) != 127:
			clean += letter
	clean = clean.strip_edges().left(NAME_LENGTH)
	return clean if not clean.is_empty() else "Player"


static func _read(sent: Variant) -> Character:
	if not (sent is Dictionary):
		return null
	var type := _find(sent.get("type"), RECRUITS) as Character
	if type == null or not (sent.get("uid") is String) or not (sent.get("color") is String):
		return null
	var who := type.hire(clean_name(sent.get("name")))
	who.uid = (sent.uid as String).left(64)
	who.color = Color.from_string(sent.color, type.color)
	for count: String in ["experience", "skill_points"]:
		var value: Variant = sent.get(count)
		if not (value is int) or value < 0 or value > MOST_COUNTED:
			return null
		who.set(count, value)
	# Left out of the sheets each player has of the other's, whose units are told in theirs.
	if not Livery.is_livery(sent.get("livery", {})):
		return null
	who.livery = Livery.read(sent.get("livery"))
	if not _equip(who, sent.get("equipment")) or not _train(who, sent) or not _teach(who, sent.get("learned")):
		return null
	if not _hurt(who, sent.get("wounds"), sent.get("dying")):
		return null
	# Only now, as whether they may have a second class, or two weapons for both hands, goes by what they have learned.
	return who if who.has_fair_classes() and who.two_hander_barring(&"weapon_2", who.weapon_2) == null else null


static func _equip(who: Character, equipment: Variant) -> bool:
	if not (equipment is Dictionary):
		return false
	for slot in Character.slots:
		var path: Variant = equipment.get(String(slot[1]), "")
		var item := _find(path, RESOURCES)
		if item == null and path is String and path.is_empty():
			who.set(slot[1], null)
		elif is_instance_of(item, slot[2]):
			who.set(slot[1], item)
		else:
			return false
	return true


## Gives [param who] the classes [param sent] says. False if either is no class.
static func _train(who: Character, sent: Dictionary) -> bool:
	for slot in Character.CLASS_SLOTS:
		var path: Variant = sent.get(String(slot))
		var trained := _find(path, RESOURCES) as CharacterClass
		if trained == null and not (path is String and path.is_empty()):
			return false
		who.set(slot, trained)
	return true


## Has [param who] learn what [param learned] says, one at a time in the order it
## says, as far as each tree allows; nothing a skill does as it is learned is
## done, since it was then. False if any of it could not have been.
static func _teach(who: Character, learned: Variant) -> bool:
	if not (learned is Dictionary):
		return false
	who.learned.clear()
	for path: Variant in learned:
		var source := _find(path, RESOURCES) as SkillSource
		if source == null or source.tree == null or not (learned[path] is Array):
			return false
		if not Character.TREES.any(func(entry: Array) -> bool: return who.get(entry[1]) == source):
			return false
		var ids: Array[StringName] = []
		for id: Variant in learned[path]:
			var node := source.tree.find(StringName(id)) if id is String or id is StringName else null
			if node == null or ids.count(node.id) >= node.takes() or not source.tree.is_open(node, ids):
				return false
			ids.append(node.id)
		who.learned[source] = Array(ids)
	return true


## Has [param who] be as hurt, and as near to dying, as they are sent as being. False if nobody could be: with no health to
## fight with, or none lost and dying all the same.
static func _hurt(who: Character, wounds: Variant, dying: Variant) -> bool:
	if not (wounds is int and dying is int) or wounds < 0 or wounds >= who.total(&"max_health"):
		return false
	if dying < 0 or dying > Character.DYING_LIMIT or (dying > 0 and wounds == 0):
		return false
	who.wounds = wounds
	who.dying = dying
	return true


## The game's own resource at [param path] under [param folder], or null.
static func _find(path: Variant, folder: String) -> Resource:
	if not (path is String) or not path.begins_with(folder) or path != path.simplify_path():
		return null
	return load(path) if ResourceLoader.exists(path) else null
