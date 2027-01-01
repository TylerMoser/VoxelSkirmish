## Writes rosters to disk and reads them back: a JSON file each under
## [constant FOLDER] in the [SaveFolder], named by [member Roster.id].
##
## Only what is a roster's own is written. Whatever the game defines is named by
## the path of its resource and looked up again as it is read: its faction, the
## type each character was hired as (and so their stats), items, their classes, and
## the skill trees they have learned from. So a change to a type's stats or an item reaches
## rosters already saved, and one resource gone missing costs only what named it,
## said in the log, not the whole roster. JSON rather than a saved [Resource],
## which can carry scripts and would run them as it loads.
##
## A roster saved in the middle of a battle, as one with another player is, says so ([member Roster.fighting]): should the
## game never come back to it, that battle has yet to be settled ([method Campaign.settle_battle]).
class_name RosterStore

const FOLDER := "rosters"
const EXTENSION := "json"
## Raised when what is written changes shape, so an older file can be told.
const VERSION := 1


## Every roster saved, oldest first. A file that cannot be read is left where it
## is, and out.
static func load_all() -> Array[Roster]:
	var rosters: Array[Roster] = []
	var folder := SaveFolder.path_to(FOLDER)
	if not DirAccess.dir_exists_absolute(folder):
		return rosters
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() != EXTENSION:
			continue
		var json := JSON.new()
		var error := json.parse(FileAccess.get_file_as_string(folder.path_join(file)))
		if error != OK or not (json.data is Dictionary) or int(json.data.get("version", 0)) != VERSION:
			push_error("RosterStore: '%s' is not a roster this version can read; left out." % file)
			continue
		rosters.append(_read_roster(json.data, file.get_basename()))
	rosters.sort_custom(func(a: Roster, b: Roster) -> bool:
		return a.id < b.id if a.created == b.created else a.created < b.created)
	return rosters


## Writes [param roster] over its last save. Written beside it first and then
## moved into its place, so a crash halfway never leaves half a roster. False,
## with the reason logged, when it cannot be.
static func save(roster: Roster) -> bool:
	DirAccess.make_dir_recursive_absolute(SaveFolder.path_to(FOLDER))
	var path := _path(roster.id)
	var draft := path + ".tmp"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		push_error("RosterStore: cannot write '%s' (%s)." % [draft, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(_write_roster(roster), "\t"))
	file.close()
	var error := DirAccess.rename_absolute(draft, path)
	if error != OK:
		push_error("RosterStore: cannot write '%s' (%s)." % [path, error_string(error)])
	return error == OK


## Deletes the save of the roster called [param id], for good. False, with the
## reason logged, when it is there and cannot be.
static func delete(id: String) -> bool:
	var path := _path(id)
	var error := DirAccess.remove_absolute(path) if FileAccess.file_exists(path) else OK
	if error != OK:
		push_error("RosterStore: cannot delete '%s' (%s)." % [path, error_string(error)])
	return error == OK


## An id no saved roster has.
static func new_id() -> String:
	var id := ""
	while id.is_empty() or FileAccess.file_exists(_path(id)):
		id = Crypto.new().generate_random_bytes(8).hex_encode()
	return id


static func _path(id: String) -> String:
	return SaveFolder.path_to(FOLDER).path_join("%s.%s" % [id, EXTENSION])


static func _write_roster(roster: Roster) -> Dictionary:
	var stacks := []
	for stack in roster.inventory.stacks:
		if stack != null and stack.item != null and stack.count > 0:
			stacks.append({"item": stack.item.resource_path, "count": stack.count})
	return {
		"version": VERSION,
		"name": roster.display_name,
		"created": roster.created,
		"lore": roster.lore,
		"livery": Livery.write(roster.livery),
		"faction": roster.faction.resource_path if roster.faction != null else "",
		"gold": roster.gold,
		"fighting": roster.fighting,
		"inventory": stacks,
		"characters": roster.characters.map(_write_with_lore),
	}


## [param character] as [method write_character] has them, with what is left out there, as
## that goes to whoever they fight as well ([SquadWire]): their lore, which nobody else is
## ever shown, and the colours that are theirs alone, which are sent with their roster's.
static func _write_with_lore(character: Character) -> Dictionary:
	var data := write_character(character)
	data["lore"] = character.lore
	data["livery"] = Livery.write(character.livery)
	return data


static func write_character(character: Character) -> Dictionary:
	var equipment := {}
	for slot in Character.slots:
		var item: Item = character.get(slot[1])
		if item != null:
			equipment[slot[1]] = item.resource_path
	var learned := {}
	for source in character.learned:
		learned[source.resource_path] = character.learned[source]
	return {
		"uid": character.uid,
		"name": character.display_name,
		"type": character.unit_type.resource_path if character.unit_type != null else "",
		"color": character.color.to_html(false),
		"experience": character.experience,
		"skill_points": character.skill_points,
		"wounds": character.wounds,
		"dying": character.dying,
		"main_class": _path_of(character.main_class),
		"multi_class": _path_of(character.multi_class),
		"learned": learned,
		"equipment": equipment,
	}


static func _path_of(resource: Resource) -> String:
	return resource.resource_path if resource != null else ""


static func _read_roster(data: Dictionary, id: String) -> Roster:
	var roster := Roster.new()
	roster.id = id
	roster.display_name = str(data.get("name", ""))
	roster.created = int(data.get("created", 0))
	roster.lore = str(data.get("lore", ""))
	roster.livery = Livery.read(data.get("livery"))
	roster.faction = _find(data.get("faction", ""), Faction) as Faction
	roster.gold = int(data.get("gold", 0))
	roster.fighting = bool(data.get("fighting", false))
	for stack in _entries(data.get("inventory")):
		var item := _find(stack.get("item", ""), Item) as Item
		if item != null:
			roster.inventory.add(item, int(stack.get("count", 0)))
	for character in _entries(data.get("characters")):
		var who := read_character(character)
		# Saved before nobody could carry two two-handed weapons: the second is put back.
		if who.two_hander_barring(&"weapon_2", who.weapon_2) != null:
			roster.inventory.add(who.weapon_2)
			who.weapon_2 = null
		roster.characters.append(who)
	return roster


## The dictionaries in [param list], anything else in it left out: a file edited
## by hand may hold whatever it likes.
static func _entries(list: Variant) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if list is Array:
		for entry: Variant in list:
			if entry is Dictionary:
				entries.append(entry)
	return entries


static func read_character(data: Dictionary) -> Character:
	var type := _find(data.get("type", ""), Character) as Character
	var character := type.hire(str(data.get("name", ""))) if type != null else Character.new()
	character.display_name = str(data.get("name", ""))
	# One saved before they had any gets one now.
	character.uid = str(data.get("uid", ""))
	if character.uid.is_empty():
		character.uid = Character.new_uid()
	character.lore = str(data.get("lore", ""))
	character.livery = Livery.read(data.get("livery"))
	character.color = Color.from_string(str(data.get("color", "")), character.color)
	character.experience = int(data.get("experience", 0))
	character.skill_points = int(data.get("skill_points", 0))
	for slot in Character.CLASS_SLOTS:
		# One saved before there were classes has whatever their type has.
		if data.has(String(slot)):
			character.set(slot, _find(str(data[String(slot)]), CharacterClass))
	var learned: Dictionary = data.get("learned", {})
	character.learned.clear()
	for path: String in learned:
		var source := _find(path, SkillSource) as SkillSource
		if source != null:
			var ids := []
			for node_id: String in learned[path]:
				ids.append(StringName(node_id))
			character.learned[source] = ids
			character.skill_points += _drop_lost_levels(source, ids)
	var equipment: Dictionary = data.get("equipment", {})
	for slot in Character.slots:
		character.set(slot[1], _find(equipment.get(String(slot[1]), ""), slot[2]))
	# Once they have learned what they have, which may give them more health to lose. One saved before anybody stayed hurt
	# is not.
	character.wounds = clampi(int(data.get("wounds", 0)), 0, character.total(&"max_health"))
	character.dying = clampi(int(data.get("dying", 0)), 0, Character.DYING_LIMIT) if character.wounds > 0 else 0
	return character


## Takes out of [param ids], what somebody has learned of [param source]'s tree, every level of a skill past the last it has
## by now: one taken before the skill had fewer. Returns how many, a skill point each, which are theirs to spend again.
static func _drop_lost_levels(source: SkillSource, ids: Array) -> int:
	var dropped := 0
	if source.tree == null:
		return dropped
	for node in source.tree.nodes:
		while ids.count(node.id) > node.takes():
			ids.remove_at(ids.rfind(node.id))
			dropped += 1
	return dropped


## The game's resource at [param path], if it is one of [param kind]. Null for an
## empty path, and, with a warning, for one that is gone or something else.
static func _find(path: String, kind: Script) -> Resource:
	if path.is_empty():
		return null
	var found: Resource = null
	if path.begins_with("res://") and ResourceLoader.exists(path):
		found = load(path)
	if not is_instance_of(found, kind):
		push_warning("RosterStore: a saved roster names '%s', which is not there any more." % path)
		return null
	return found
