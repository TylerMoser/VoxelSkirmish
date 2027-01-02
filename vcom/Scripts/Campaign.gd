## The state that outlives any one battle: every roster the player has, and the
## one they have open, with who is on it, what it holds, what each of them has
## equipped, and its gold. An autoload, so the menus and combat read and change
## the same thing, and so saving has one place to look.
##
## Everything between battles reads and changes the open roster,
## [member roster]. Equipment moves only through [method equip] and
## [method unequip], which keep every item either in the inventory or on a
## character, never both; characters are taken on through [method hire], items
## bought and sold through [method buy] and [method sell], and skills learned
## through [method learn]. Each of these refuses during a battle, and saves the
## roster ([RosterStore]) once it has changed it.
##
## The main menu starts a battle with [method start_battle], fought by those of
## the roster chosen for it, up to [constant SQUAD_SIZE] of them, and what
## happens to them there stays with them: they are as hurt, and as near to dying, as it leaves them, and one who dies is
## taken off the roster ([method lose]). However the battle ends, won, lost, forfeited or the game
## closed, [method settle_battle] mends the living some of the way and saves what is left.
##
## Until a roster is opened it is [constant STARTING_ROSTER]'s, which is never
## saved: who fights on a combat map opened on its own, as from the editor.
##
## It also has the match being played ([member client]), and runs the
## [MatchServer] of one hosted here ([method host_match]) or of a battle against
## the computer ([method battle_on]), which is a match like any other with nobody
## else in it. What a battle does to the roster is all in what its server tells
## ([method _record]): in a match with another player it is saved as it is told, so
## closing the game undoes nothing.
extends Node

const STARTING_ROSTER := preload("res://Resources/StartingRoster.tres")
const STARTING_INVENTORY := preload("res://Resources/StartingInventory.tres")
const STARTING_GOLD := 100
## Every faction there is, in the order listed: those a roster may be of, and the computer's units
## ([method _field_faction]).
const FACTIONS: Array[Faction] = [
	preload("res://Resources/Factions/Freemen.tres"),
	preload("res://Resources/Factions/DwarvenGuilds.tres"),
	preload("res://Resources/Factions/DarkOnes.tres"),
]
## The most characters a battle takes: one per [SquadStart] a plot has for a side.
const SQUAD_SIZE := MatchServer.MOST_IN_SQUAD
## The fewest units the computer fields on a plot. It matches a bigger squad one for one ([method _enemies_for]).
const LEAST_ENEMIES := 4
## The most shields its units have between them (the user's, 2027-01-01).
const MOST_ENEMY_SHIELDS := 1
## What its units are marked by, having no colour of their own.
const ENEMY_COLOR := Color(0.32, 0.35, 0.4)
const MAIN_MENU := "res://Scenes/MainMenu.tscn"
## The most a battle's clocks move on in one go, after a map has held everything up
## as it loads.
const MOST_DELTA := 0.25
## What a match in progress with another player is found again by, should the game
## be closed in the middle of it, in the [SaveFolder], and how long it is worth trying, in seconds.
const TICKET := "match.cfg"
const TICKET_SECONDS := 900.0
## How long, in seconds, what changes many times a second may go unsaved: lore as it is
## written ([method write_lore]), a colour as it is chosen ([method recolor]).
const SAVE_DELAY := 2.0
## What characters of one unit type, who look alike, are told apart by: it is behind them in every
## [Portrait]. A new hire takes one nobody on the roster has, while there is one ([method hire]).
## None is near red, on which blood barely shows, or the enemies' slate grey.
const COLORS: Array[Color] = [
	Color(0.2, 0.45, 0.9), Color(0.25, 0.7, 0.35), Color(0.9, 0.8, 0.25), Color(0.6, 0.35, 0.8),
	Color(0.25, 0.75, 0.8), Color(1.0, 1.0, 1.0), Color(0.95, 0.6, 0.85), Color(0.6, 0.85, 0.3),
	Color(0.55, 0.4, 0.25), Color(0.15, 0.25, 0.55),
]

## The faction the computer fields in every battle, for a probe to pin; null for any of them.
static var enemy_faction: Faction

## Every roster the player has made, oldest first.
var rosters: Array[Roster] = []
## The one open: what the menus show and battles are fought with.
var roster: Roster = _starting_roster()
## The open roster's inventory: its stacks are the roster's to change, its items
## are the shared resources.
var inventory: Inventory:
	get:
		return roster.inventory
## The open roster's gold, one purse. Battles fought to the end earn it (see
## [method Battle.gold_for]), and so do coins, skills and selling;
## hiring and buying spend it.
var gold: int:
	get:
		return roster.gold
	set(value):
		roster.gold = value
## This player's end of the match being played, from the lobby until its battle has
## been left; null between them.
var client: MatchClient
## The port others join the match hosted here by, or 0.
var port := 0
## Whether a battle is being fought. Set by the combat scene's [TurnManager]
## while it is in the tree. Equipment and skills cannot change during one: a
## unit took its gear when the map loaded, and would not see the change.
var in_mission := false

## Who was chosen for the battle being fought, or the last one fought; the dead
## are left in, and [method squad] leaves them out. Empty before the first.
var _chosen: Array[Character] = []
## Whether the battle being fought was started from the main menu, and so goes
## back to it.
var _from_menu := false
## Whether a battle against the computer is fought in the fog of war.
var _fog := true
## The match's server, when it is run here.
var _server: MatchServer
## Whether the map is being opened again part way through its battle, which is then
## not over.
var _reopening := false
## Whether the battle's map is to be left for the main menu ([method leave_battle]).
var _leaving := false
## What the roster has been paid of what the battle has earned it.
var _paid := 0
## Whose unit each is, by the unit's id.
var _whose := {}
## What each has been given of the experience the battle has earned it, by the unit's
## id.
var _earned := {}
## Seconds until lore and colours changed since the last save are saved, or 0 with none.
var _save_in := 0.0


func _ready() -> void:
	rosters = RosterStore.load_all()
	for each in rosters:
		_settle_unfinished(each)


## Moves the match on. While a battle against the computer is paused this is too,
## and with it the battle.
func _process(delta: float) -> void:
	if _leaving:
		_leaving = false
		get_tree().change_scene_to_file(MAIN_MENU)
	if _save_in > 0.0:
		_save_in -= delta
		if _save_in <= 0.0:
			save()
	Lingering.poll()
	# In real seconds, however slowly what is on the screen is shown: whoever else is
	# playing, and their time, are not slowed with it.
	delta = minf(SlowMotion.unslowed(delta), MOST_DELTA)
	if _server != null:
		_server.poll(delta)
	if client != null:
		client.poll(delta)


## The game is closing: whatever was sent last has to get there.
func _exit_tree() -> void:
	_save_written()
	leave_match()
	Lingering.finish()


## Whether the match being played has another player in it: then nothing may stop
## for this one.
func is_online() -> bool:
	return client != null and client.is_online


## Makes a new roster of [param faction], with nobody on it, nothing in its
## inventory and [constant STARTING_GOLD] to spend, opens it and saves it.
func create_roster(faction: Faction, display_name: String) -> Roster:
	var made := Roster.new()
	made.id = RosterStore.new_id()
	made.created = int(Time.get_unix_time_from_system())
	made.faction = faction
	made.display_name = display_name
	made.gold = STARTING_GOLD
	rosters.append(made)
	open_roster(made)
	save()
	return made


## Makes [param which] the roster the menus show and battles are fought with.
## Not during a battle, which is being fought with the one open.
func open_roster(which: Roster) -> void:
	if not in_mission and which != null:
		_save_written()
		roster = which
		_settle_unfinished(which)


## Deletes [param which] for good, with its save. The open one is then the one
## never saved, until another is opened. False, changing nothing, during a battle
## or when its file cannot be deleted, since it would be back at the next launch.
func delete_roster(which: Roster) -> bool:
	if in_mission or not rosters.has(which) or not RosterStore.delete(which.id):
		return false
	rosters.erase(which)
	if roster == which:
		roster = _starting_roster()
	return true


func rename_roster(to: String) -> void:
	roster.display_name = to
	save()


func rename_character(character: Character, to: String) -> void:
	character.display_name = to
	save()


## Has [param text] be the lore of [param of], the open roster or somebody on it. It
## comes a letter at a time, so it is saved a moment later, with whatever else has
## been written by then. False, changing nothing, during a battle, which saves the
## roster only as it ends, or for anyone else.
func write_lore(of: Resource, text: String) -> bool:
	if not _may_write(of):
		return false
	of.set(&"lore", text)
	_save_soon()
	return true


## Has everybody on the open roster wear [param livery] in place of their models' own
## colours ([Livery]), or, where [param of] is somebody on it and not the roster, them alone,
## over the roster's. Empty to go back. A colour being chosen changes many times a second, so it is saved a moment
## later. False, changing nothing, during a battle, whose units are dressed as it
## begins, or for anyone else.
func recolor(of: Resource, livery: Dictionary[int, Color]) -> bool:
	if not _may_write(of):
		return false
	of.set(&"livery", livery.duplicate())
	_save_soon()
	return true


## Whether [param of] is the open roster or somebody on it, and there is no battle on.
func _may_write(of: Resource) -> bool:
	return not in_mission and (of == roster or (of is Character and roster.characters.has(of)))


func _save_soon() -> void:
	if _save_in <= 0.0:
		_save_in = SAVE_DELAY


## Saves the open roster, unless it is the one never saved.
func save() -> void:
	_save_in = 0.0
	if not roster.id.is_empty():
		RosterStore.save(roster)


## Saves whatever lore and colours are still to be.
func _save_written() -> void:
	if _save_in > 0.0:
		save()


## Takes one [param item] out of the inventory and puts it in [param slot]
## (a name from [member Character.slots]) on [param character], returning
## whatever was there to the inventory. False, changing nothing, during a
## mission, when there is none in the inventory, when the slot does not take
## that kind of item, or when it would be their second two-handed weapon
## ([method Character.two_hander_barring]).
func equip(character: Character, slot: StringName, item: Item) -> bool:
	if in_mission or item == null or not is_instance_of(item, Character.slot_kind(slot)):
		return false
	if character.two_hander_barring(slot, item) != null:
		return false
	if not inventory.take(item):
		return false
	var old: Item = character.get(slot)
	if old != null:
		inventory.add(old)
	character.set(slot, item)
	Sounds.play(&"equip")
	save()
	return true


## Returns what is in [param slot] on [param character] to the inventory and
## leaves the slot empty. False, changing nothing, during a mission or when
## the slot is already empty.
func unequip(character: Character, slot: StringName) -> bool:
	var old: Item = character.get(slot)
	if in_mission or old == null:
		return false
	inventory.add(old)
	character.set(slot, null)
	Sounds.play(&"unequip")
	save()
	return true


## Has [param character] learn [param node] of [param source]'s skill tree for
## a skill point ([method Character.learn]). False, changing nothing, during a
## mission, as equipping is: a unit takes what its character is when the map
## loads. Also false when the character cannot learn it yet.
func learn(character: Character, source: SkillSource, node: SkillTreeNode) -> bool:
	if in_mission or character == null or not character.learn(source, node):
		return false
	Sounds.play(&"learn")
	save()
	return true


## Has [param character] take [param trained] as the class in [param slot], one of
## [constant Character.CLASS_SLOTS] ([method Character.take_class]). Free, and
## theirs to change until they learn a skill of it. False, changing nothing,
## during a mission, or when the character cannot take it.
func take_class(character: Character, slot: StringName, trained: CharacterClass) -> bool:
	if in_mission or character == null or not character.take_class(slot, trained):
		return false
	Sounds.play(&"equip")
	save()
	return true


## Pays the [member Character.hire_cost] of [param recruit], one of the open
## roster's faction's unit types, and puts a new character of it, called
## [param as_name], at the end of the roster. Null, changing nothing, during a
## battle, for a type the faction does not have, or when the roster cannot
## afford one.
func hire(recruit: Character, as_name: String) -> Character:
	if in_mission or recruit == null or gold < recruit.hire_cost:
		return null
	if roster.faction == null or not roster.faction.recruits.has(recruit):
		return null
	gold -= recruit.hire_cost
	var hired := recruit.hire(as_name)
	hired.color = _free_color(recruit.color)
	roster.characters.append(hired)
	Sounds.play(&"hire")
	save()
	return hired


## Sends [param character] away for good, for nothing: off the roster, their gear
## back in the inventory. False, changing nothing, during a battle or when they
## are not on it.
func dismiss(character: Character) -> bool:
	if in_mission or not roster.characters.has(character):
		return false
	lose(character)
	save()
	return true


## Pays [param item]'s [member Item.price] for one of it, into the inventory.
## The shop never runs out. False, changing nothing, during a battle or when the
## roster cannot afford it.
func buy(item: Item) -> bool:
	if in_mission or item == null or gold < item.price:
		return false
	gold -= item.price
	inventory.add(item)
	Sounds.play(&"buy")
	save()
	return true


## Takes one [param item] out of the inventory for good and adds its
## [method Item.sale_price] to the gold, which may be nothing. False, changing
## nothing, during a battle or when the inventory has none: an equipped item is
## not in it, so it cannot be sold until it is unequipped.
func sell(item: Item) -> bool:
	if in_mission or item == null or not inventory.take(item):
		return false
	gold += item.sale_price()
	Sounds.play(&"sell")
	save()
	return true


## Who fights, at most [param count] of them, in roster order: those chosen for
## the battle being fought, which in between battles is the last one's, less any
## who died. When that leaves nobody (none fought yet, or not with this roster),
## the first on the roster. So it is who a combat map spawns ([PlayerSquad]),
## and who is ticked as the player comes to choose.
func squad(count := SQUAD_SIZE) -> Array[Character]:
	var going: Array[Character] = []
	for character in roster.characters:
		if going.size() < count and _chosen.has(character):
			going.append(character)
	return going if not going.is_empty() else roster.characters.slice(0, maxi(count, 0))


## Leaves the main menu for a battle on [param map], a scene's path, fought by
## [param chosen] against the computer, in the fog of war or not ([param fog]). False,
## changing nothing, when that is nobody, more than [constant SQUAD_SIZE], or anyone not
## on the open roster.
func start_battle(map: String, chosen: Array[Character], fog := true) -> bool:
	if not _can_field(chosen):
		return false
	_give_up_unfinished()
	leave_match()
	if get_tree().change_scene_to_file(map) != OK:
		return false
	_chosen = chosen.duplicate()
	_from_menu = true
	_fog = fog
	return true


## Hosts a match for another player to join, fought here by [param chosen]: runs
## its server and joins it. False, changing nothing, when it cannot be: in a battle,
## with nobody or too many chosen, or with nowhere to listen for the other player.
func host_match(chosen: Array[Character]) -> bool:
	if not _can_field(chosen):
		return false
	_give_up_unfinished()
	leave_match()
	var server := MatchServer.new()
	port = Transport.listen(server)
	if port == 0:
		return false
	_server = server
	var ends := LocalLink.pair()
	_server.add_line(ends[0])
	_take_up(MatchClient.new(), chosen)
	client.join(func() -> Link: return ends[1], Settings.player_name, chosen, roster.livery)
	return true


## Joins the match hosted at [param address], fought here by [param chosen]. What
## comes of it is [member client]'s to say. False, changing nothing, if there is no
## trying.
func join_match(address: String, chosen: Array[Character]) -> bool:
	var at := Transport.parse(address)
	if at.is_empty() or not _can_field(chosen):
		return false
	_give_up_unfinished()
	leave_match()
	_take_up(MatchClient.new(), chosen)
	_ticket = {"address": at[0], "port": at[1]}
	client.join(Transport.reach.bind(at[0], at[1]), Settings.player_name, chosen, roster.livery)
	return true


## Whether there is a match this game was closed in the middle of, that may still
## be waiting for it.
func can_rejoin() -> bool:
	return not in_mission and not _read_ticket().is_empty()


## Goes back to it, with the roster it is being fought with. False if there is
## none, or that roster has gone.
func rejoin_match() -> bool:
	var ticket := _read_ticket()
	if in_mission or ticket.is_empty():
		return false
	for each in rosters:
		if each.id == ticket.roster:
			leave_match()
			open_roster(each)
			_take_up(MatchClient.new(), [] as Array[Character])
			_paid = ticket.paid
			_earned = ticket.earned
			_ticket = ticket
			client.join_again(Transport.reach.bind(ticket.address, ticket.port), ticket.token)
			return true
	forget_ticket()
	return false


## Leaves the match being played, if any, for good: one hosted here is over for
## everyone, and a battle not yet decided is given up.
func leave_match() -> void:
	# Nor is the next battle to be fought on ground laid out for this one.
	Battlefield.next = null
	if client != null:
		client.leave()
		client = null
	if _server != null:
		# Hears what was just sent, and has whoever is left told of it.
		_server.poll(0.0)
		_server.close("The host has gone.")
		_server = null
	port = 0


## The match the battle on the map just opened, [param map]'s root, belongs to:
## the one being played, or, for a battle against the computer, one made for it out
## of what the map has on it, [param level] as it stands and whoever is to fight, the computer's
## on the second side's starts unless the map places them itself. That
## one is fought in the fog of war if the map [param has_fog] to show, unless it was
## started without ([method start_battle]).
func battle_on(map: Node, level: VoxelLevel, has_fog: bool) -> MatchClient:
	if client != null and not client.start.is_empty():
		return client
	leave_match()
	var laid_out := BattleMap.from_tree(map)
	if laid_out.level == null:
		return null
	# On the global generator, so a fight seeded by a probe comes out the same.
	var battle := Battle.new(laid_out.make_board(level.volume.copy()), randi())
	battle.map_path = laid_out.path
	battle.layout = laid_out.layout
	battle.board.fog = has_fog and _fog
	var ours := battle.add_side(Settings.player_name)
	var theirs := battle.add_side("Enemy", true)
	for unit in laid_out.placed_players:
		battle.add_unit(unit, ours)
	if not laid_out.starts.is_empty():
		battle.add_squad(squad(laid_out.starts[0].size()), ours, laid_out.starts[0], roster.livery)
	if not laid_out.starts.is_empty():
		# A map with no starts places everyone, as it wants them.
		_field_faction(laid_out.placed_enemies)
	for unit in laid_out.placed_enemies:
		battle.add_unit(unit, theirs)
	if laid_out.placed_enemies.is_empty() and laid_out.starts.size() > theirs:
		battle.add_units(_enemies_for(battle.sides[ours].report.fighters.size()), theirs, laid_out.starts[theirs])
	var ends := LocalLink.pair()
	_server = MatchServer.new()
	_take_up(MatchClient.of(ends[1]), _chosen)
	_server.play(battle, ends[0], ours)
	# It has begun, and has said so.
	client.poll(0.0)
	return client


## The computer's units for a battle on a plot, against a squad of [param squad_size]: as many of them, but
## no fewer than [constant LEAST_ENEMIES], since a faction is one of each of its types.
func _enemies_for(squad_size: int) -> Array[Combatant]:
	var units: Array[Combatant] = []
	for count in maxi(squad_size, LEAST_ENEMIES):
		var unit := Combatant.new()
		unit.color = ENEMY_COLOR
		units.append(unit)
	_field_faction(units)
	return units


## Makes the computer's [param units] ones of a faction, any of them, the player's own too: one of each of its unit types,
## in no particular order, and round again if there are more of them. Each brings one of the loadouts there are for its type,
## with no more than [constant MOST_ENEMY_SHIELDS] shields among them all, and fights as its type does ([EnemyType]).
func _field_faction(units: Array[Combatant]) -> void:
	var faction := enemy_faction if enemy_faction != null else FACTIONS[randi() % FACTIONS.size()]
	var types: Array[EnemyType] = []
	var shields := 0
	for unit in units:
		if types.is_empty():
			types = faction.enemies.duplicate()
			types.shuffle()
		types.pop_back().field(unit, randf(), shields < MOST_ENEMY_SHIELDS)
		if unit.shield() != null:
			shields += 1


## Goes back to the main menu once a battle started there is over, and what it
## came to has been seen. One opened on
## its own stays open, as it stands.
func end_battle() -> void:
	if _from_menu:
		leave_battle()


## Gives up the battle being fought: it stops there and then, and once the
## player has seen what it came to, is left ([method leave_battle]).
func forfeit_battle() -> void:
	if client == null or client.is_cut_off:
		leave_battle()
	else:
		client.forfeit()


## Leaves whatever battle is being fought for the main menu: a battle not yet
## decided is forfeited, and pays nothing for being fought. The map goes in
## [method _process], as late in a frame as anything can: taken away by a key press,
## it would be out of the tree but not yet freed as the frame starts, and whatever on
## it was waiting for that would carry on with no tree.
func leave_battle() -> void:
	_from_menu = false
	get_tree().paused = false
	_leaving = true


## Closes the books on a battle, however it went: everyone left on the roster, those who were not in it too, is mended some
## of the way ([method Character.heal_after_battle]), and the
## roster saved as the battle left it. The [TurnManager] calls it as its map
## goes, whatever the reason, so closing the game mid-battle keeps the losses
## as forfeiting does. Not when the map is only being opened again, back in a
## battle the line to had dropped.
func settle_battle() -> void:
	if _reopening:
		_reopening = false
		return
	leave_match()
	forget_ticket()
	_mend(roster)
	save()


## Has the battle [param which] was in behind it.
func _mend(which: Roster) -> void:
	for character in which.characters:
		character.heal_after_battle()
	which.fighting = false


## Settles the battle [param which] was in the middle of as the game went down, if it was, once there is no going back to
## it ([method rejoin_match]): it has been given up, as one left in any other way has. Whoever was still down in it would
## otherwise be so for good.
func _settle_unfinished(which: Roster) -> void:
	if in_mission or _read_ticket().get("roster", "") == which.id:
		return
	if which.fighting or which.characters.any(func(who: Character) -> bool: return who.health <= 0):
		_mend(which)
		if not which.id.is_empty():
			RosterStore.save(which)


## Gives up the match the open roster was in the middle of, if any, for the one it is about to go into.
func _give_up_unfinished() -> void:
	if roster.fighting:
		forget_ticket()
		_settle_unfinished(roster)


## What a battle whose server has gone comes to, for whoever is left of it: a win,
## with [param coins] still lying on the map to sweep up. As the server would have
## told it ([code]over[/code]), and recorded as if it had.
func claim_battle(coins: Array) -> Dictionary:
	var report := BattleReport.new()
	var changed := {}
	var found := {}
	for unit: Dictionary in client.units.values():
		if unit.side != client.side:
			report.enemies += 1
			# Down or dead: neither was standing any more.
			report.enemies_killed += 1 if client.known[unit.id].health <= 0 else 0
			continue
		var last: Dictionary = client.known[unit.id]
		var who: Character = _whose.get(unit.id)
		var fighter := BattleReport.Fighter.new()
		fighter.display_name = unit.name
		fighter.color = unit.color
		fighter.figure = unit.figure
		fighter.livery.assign(unit.livery)
		fighter.max_health = unit.max_health
		fighter.health = last.health
		fighter.dying = last.dying
		fighter.killed = last.dying > Character.DYING_LIMIT
		fighter.damage_taken = last.tally[0]
		fighter.damage_dealt = last.tally[1]
		fighter.kills = last.tally[2]
		fighter.left_gear = fighter.killed and not unit.equipment.is_empty()
		fighter.take_character(who, _earned.get(unit.id, 0))
		if who != null:
			report.kill_gold += fighter.kills * Combatant.gold_for_kill(who.ability_level(Abilities.UNMATCHED_GREED))
		if who != null and fighter.health > 0:
			fighter.earn(Battle.SURVIVAL_EXPERIENCE)
			changed[unit.id] = last.merged({"experience": fighter.experience}, true)
			var gold := who.combat_gold()
			if gold > 0:
				found[unit.id] = gold
				report.skill_gold += gold
		report.fighters.append(fighter)
	report.turns = client.turns_begun
	# What was taken up before the end: the purse holds only that until then, and what kills were worth.
	report.coin_gold = _paid - report.kill_gold + coins.size() * Battle.COIN_GOLD
	report.outcome_gold = Battle.gold_for(Battle.Outcome.WON)
	var over := {
		"kind": "over", "outcome": Battle.Outcome.WON, "swept": coins, "found": found,
		"report": report.facts(), "gave_up": [], "purse": report.total_gold(), "changed": changed,
	}
	_record(over)
	return over


func _can_field(chosen: Array[Character]) -> bool:
	return (
		not in_mission and not chosen.is_empty() and chosen.size() <= SQUAD_SIZE
		and chosen.all(func(who: Character) -> bool: return roster.characters.has(who))
	)


func _take_up(match_client: MatchClient, chosen: Array[Character]) -> void:
	client = match_client
	_chosen = chosen.duplicate()
	_paid = 0
	_whose.clear()
	_earned = {}
	_ticket = {}
	client.told.connect(_record)
	client.begun.connect(_on_begun)
	client.turned_away.connect(func(_why: String) -> void:
		if client != null and client.was_refused:
			forget_ticket()
			_settle_unfinished(roster))


## The battle has begun, or is told anew: opens its map, which puts what there is on
## it ([PlayerSquad]). A battle against the computer has its map open already.
func _on_begun() -> void:
	TimeOfDay.hour = client.start.hour
	if not client.is_online:
		return
	var map: String = client.start.map
	if not map.begins_with("res://Scenes/") or map != map.simplify_path() or not ResourceLoader.exists(map):
		push_error("Campaign: the host has a map this game does not, '%s'." % map)
		leave_match()
		return
	var told: Variant = client.start.get("layout")
	var layout := BattleLayout.from_facts(told)
	if layout == null and not (told is PackedInt32Array and told.is_empty()):
		push_error("Campaign: the host has a plot or a parcel this game does not, %s." % [told])
		leave_match()
		return
	Battlefield.next = layout
	_reopening = in_mission
	_from_menu = true
	get_tree().paused = false
	get_tree().change_scene_to_file(map)


## Puts on the roster what the battle says has come of it, as soon as it says so,
## though it may not have been seen yet: wounds, how near to dying they are, deaths, gold and
## experience. All of it as it stands rather than what changed, so being told twice,
## or told only what is left after a dropped line, comes out the same.
func _record(message: Dictionary) -> void:
	var lasting := false
	var changed: Dictionary = message.get("changed", {})
	if message.kind == "start":
		roster.fighting = true
		for unit: Dictionary in message.units:
			changed[unit.id] = unit
	for id: int in changed:
		# Nobody else's is on this roster, whatever they are called.
		if client.units[id].side != client.side:
			continue
		var facts: Dictionary = changed[id]
		var who := roster.find(client.units[id].character)
		if who == null:
			continue
		_whose[id] = who
		var before := [who.wounds, who.dying]
		who.wounds = maxi(who.total(&"max_health") - int(facts.health), 0)
		who.dying = facts.dying
		if [who.wounds, who.dying] != before:
			lasting = true
		var earned: int = facts.experience - _earned.get(id, 0)
		if earned > 0:
			who.gain_experience(earned)
			_earned[id] = facts.experience
			lasting = true
		if who.dying > Character.DYING_LIMIT:
			lose(who)
	for uid: String in message.get("fallen", []):
		var who := roster.find(uid)
		if who != null:
			lose(who)
			lasting = true
	if message.has("purse") and message.purse > _paid:
		gold += message.purse - _paid
		_paid = message.purse
		lasting = true
	if not is_online():
		return
	if lasting:
		save()
	if message.kind == "over":
		forget_ticket()
	else:
		_write_ticket(message.kind == "start" or lasting)


# --- Coming back to a match ------------------------------------------------


## Where the match being played is, while it is on another machine; empty for one
## hosted here, which goes when this game does.
var _ticket := {}


func _write_ticket(now: bool) -> void:
	if _ticket.is_empty() or roster.id.is_empty() or not now:
		return
	var file := ConfigFile.new()
	file.set_value("match", "address", _ticket.address)
	file.set_value("match", "port", _ticket.port)
	file.set_value("match", "token", client.token())
	file.set_value("match", "roster", roster.id)
	file.set_value("match", "paid", _paid)
	file.set_value("match", "earned", _earned)
	file.set_value("match", "at", Time.get_unix_time_from_system())
	file.save(SaveFolder.path_to(TICKET))


## The ticket on disk, if it is whole and not too old to be worth trying.
func _read_ticket() -> Dictionary:
	var file := ConfigFile.new()
	var path := SaveFolder.path_to(TICKET)
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return {}
	var ticket := {}
	for key: String in ["address", "port", "token", "roster", "paid", "earned", "at"]:
		ticket[key] = file.get_value("match", key, null)
	var whole: bool = (
		ticket.address is String and ticket.port is int and ticket.token is String and ticket.roster is String
		and ticket.paid is int and ticket.earned is Dictionary and ticket.at is float
	)
	if not whole or Time.get_unix_time_from_system() - ticket.at > TICKET_SECONDS:
		return {}
	return ticket


func forget_ticket() -> void:
	_ticket = {}
	var path := SaveFolder.path_to(TICKET)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Takes [param character], killed in battle or dismissed ([method dismiss]), off
## the roster for good. What
## they had equipped goes back to the inventory, whatever the battle's
## outcome. This is the one way gear leaves a
## character during a battle, which [method unequip] refuses: the unit that
## took it is gone.
func lose(character: Character) -> void:
	if not roster.characters.has(character):
		return
	roster.characters.erase(character)
	for slot in Character.slots:
		var item: Item = character.get(slot[1])
		if item != null:
			inventory.add(item)
			character.set(slot[1], null)


## [param wanted] if nobody on the roster has it, else the first of
## [constant COLORS] nobody has, else [param wanted] after all.
func _free_color(wanted: Color) -> Color:
	var taken := roster.characters.map(func(who: Character) -> String: return who.color.to_html(false))
	for color: Color in [wanted] + COLORS:
		if not taken.has(color.to_html(false)):
			return color
	return wanted


## The roster a combat map opened on its own is fought with. Its list and its
## stacks are its own, but its characters are the loaded [code].tres[/code].
static func _starting_roster() -> Roster:
	var copy := Roster.new()
	copy.characters = STARTING_ROSTER.characters.duplicate()
	for character in copy.characters:
		if character.uid.is_empty():
			character.uid = Character.new_uid()
	copy.inventory = STARTING_INVENTORY.duplicate_deep()
	copy.gold = STARTING_GOLD
	return copy
