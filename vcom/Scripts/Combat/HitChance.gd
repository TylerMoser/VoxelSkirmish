## The odds a shot lands, worked out from the shooter, the target and the
## ground between them:
##
##   Aim + Aiming - Evasion - Cover - Hunkered + Flanking + Height - Distance - Reaction
##
## Every term is whole percentage points, and the total is held between 0 and
## 100. The terms are kept so the HUD can show its working rather than a bare
## number the player has to take on faith.
##
## Everything about the shot is measured from where it is actually taken:
## a unit leaning out of cover shoots from the tile it leans out to. It is
## measured to the tile the target stands on, even for a shot that only sees
## the target where it leans out of its own cover: that cover still counts.
##
## The distance term is the gun's to say: [member Weapon.aim_drop] for every whole
## [constant Weapon.DISTANCE_STEP] tiles.
##
## A machine gun fires several rounds a shot, each with odds of its own
## ([member Estimate.odds]): the sum above for the first, and less for those after it
## ([constant BURST]), none ever under [constant BURST_LEAST].
##
## A melee strike's odds are the same sum with the striker's melee accuracy
## for its aim, what it strikes with, and nothing about the ground counting (see
## [method for_strike]):
##
##   Melee Accuracy + Weapon - Evasion
##
## Skills have terms of their own among these, under their own names: those that go by how many enemies
## somebody sees ([method LineOfSight.enemies_seen]) or how far above the target the shooter is, those that
## make more or less of its cover, and the one that makes an overwatch shot sure to miss
## ([method Estimate.rule_out]). Those of the factions are among them too: what a unit is inspired by, devoted to or afraid
## of ([method accuracy_parts], [method evasion_parts]), and the ones that make a shot sure to hit
## ([method Estimate.guarantee]). Aiming is an action of its own, with a skill ([method Combatant.aim_bonus]).
##
## Whether a hit is a critical one is no part of the sum: it is rolled on its own once
## the attack has hit, at [member Estimate.critical].
class_name HitChance
extends RefCounted

## Aim the target's cover takes off the shot.
const HALF_COVER := 20
const FULL_COVER := 40
## Aim a target that has hunkered down ([member Combatant.hunkered]) takes off a
## shot on top of its cover's, for as long as its cover counts against the
## shot: flanked, or with its cover shot away, it has nothing to hunker behind.
const HUNKER := 20
## Aim gained for catching a target whose cover faces the wrong way.
const FLANKING := 20
## Aim gained on top of that when somebody else flanks them as well, with the skill for it ([constant Abilities.PINCER]).
const PINCER := 40
## Melee accuracy gained for each point of Strength that ganging up gives ([method Blow.ganging_up]).
const GANG_UP := 15
## Aim a reaction shot, such as overwatch fire, gives up for being snapped
## off at a moving target rather than lined up.
const REACTION_PENALTY := 15
## Aim each round of a burst gives up, in the order they are fired, as the gun climbs:
## as many as the most a [member Weapon.rounds] may be. And the least chance any round
## of a burst has, whatever is against it: with so much lead in the air some of it
## tells.
const BURST: Array[int] = [0, 25, 50, 50, 50]
const BURST_LEAST := 10


## One named part of the sum.
class Term:
	var label: String
	var value: int

	func _init(term_label: String, term_value: int) -> void:
		label = term_label
		value = term_value


## A worked-out chance to hit, and how it was arrived at.
class Estimate:
	## The parts that went into it, in the order they apply. Parts worth
	## nothing are left out, so the breakdown only lists what mattered.
	var terms: Array[Term] = []
	## The terms added up, before being held to 0..100.
	var raw := 0
	## The chance the shot lands, as a percentage: of a burst, its first round's.
	var chance := 0
	## The chance of each round it fires, first to last. What a shot is rolled at, and
	## what an order to take one says its player was shown.
	var odds := PackedInt32Array([0])
	## How likely each hit is to be a critical one, as a percentage: the weapon's own
	## chance ([member Weapon.crit_chance]) and what the attacker's skills, and any mark on its
	## target, add.
	var critical := 0
	## What makes it a sure miss, whatever else counts for it, or nothing.
	var ruled_out := ""

	## An estimate for a shot of [param rounds].
	func _init(rounds := 1) -> void:
		odds.resize(rounds)

	## One a shot has been fired at already, of which only its [param odds] are told: what makes them up is not.
	static func told(shown: PackedInt32Array) -> Estimate:
		var estimate := Estimate.new(shown.size())
		estimate.odds = shown
		estimate.chance = shown[0]
		return estimate

	## Adds [param value] percentage points under [param label].
	func add(label: String, value: int) -> void:
		raw += value
		var least := BURST_LEAST if odds.size() > 1 else 0
		for index in odds.size():
			# Off the chance the first is shown to have, so a sum of over 100 is no help
			# to the rest.
			odds[index] = maxi(clampi(raw, 0, 100) - BURST[index], least)
		chance = odds[0]
		if value != 0:
			terms.append(Term.new(label, value))

	## Adds each of [param parts], [code][name, amount][/code] pairs, [param times] over: -1 for what counts against it.
	func add_all(parts: Array, times := 1) -> void:
		for part: Array in parts:
			add(part[0], part[1] * times)

	## Makes its first round sure to hit, and those after it as likely as that leaves them ([constant BURST]), if they were
	## not as likely already: [param label] is what does that.
	func guarantee(label: String) -> void:
		if raw < 100:
			add(label, 100 - raw)

	## Makes it a sure miss, whatever else counts for it, every round of a burst with it:
	## [param label] is what does that, and takes off all there was.
	func rule_out(label: String) -> void:
		if raw > 0:
			terms.append(Term.new(label, -raw))
		ruled_out = label
		raw = 0
		chance = 0
		odds.fill(0)

	## The odds of the rounds after the first, in words; empty for a shot of one.
	func later_odds() -> String:
		return ", ".join(Array(odds).slice(1).map(func(each: int) -> String: return "%d%%" % each))


## The chance [param shooter] lands [param shot], with the gun it is taken with. [param reaction] marks a
## shot taken as a reaction, out of the shooter's own turn. [param sight] is the board's they
## are both on, for who sees whom. [param asker] is whoever asked for it as they shoot at the same target themselves
## ([Assist]), whose skills say what it gives up for being a reaction.
static func for_shot(
	sight: LineOfSight, shooter: Combatant, shot: LineOfSight.Shot, reaction := false, asker: Combatant = null
) -> Estimate:
	var gun := shooter.gun(shot.gun)
	var estimate := Estimate.new(gun.rounds)
	var mark := shot.target.mark_from(shooter.side)
	if shooter.marks_by_shooting():
		# It is marked before the shot is fired, which is the first to gain by it.
		mark = mark.max(shooter.mark_of_its())
	if asker != null and asker.marks_by_shooting():
		# As it will be by then, theirs being fired first.
		mark = mark.max(asker.mark_of_its())
	var pincer := shooter.ability_level(Abilities.PINCER)
	if pincer > 0 and not sight.is_pincered(shooter, shot):
		pincer = 0
	estimate.critical = clampi(
		gun.crit_chance + _for_each_seen(sight, shooter, Abilities.OPPORTUNIST) + mark.y, 0, 100)
	estimate.add("Aim", shooter.aim)
	estimate.add("Aiming", shooter.aim_bonus())
	estimate.add_all(accuracy_parts(sight, shooter))
	estimate.add("Spotter", _in_company(sight, shooter, Abilities.SPOTTER))
	estimate.add("Target Rich", _for_each_seen(sight, shooter, Abilities.TARGET_RICH))
	estimate.add("Marked", mark.x)
	estimate.add(
		"Ledger Sights", shooter.ability_amount(Abilities.LEDGER_SIGHTS) * shot.target.grudge_of(shooter.side))
	estimate.add_all(evasion_parts(sight, shot.target), -1)
	estimate.add("Cover", -(HALF_COVER if shot.low_profile else cover_penalty(shot.cover)))
	estimate.add("Low Profile", HALF_COVER - FULL_COVER if shot.low_profile else 0)
	var hunkering := hunker_penalty(shot.target, shot.cover)
	estimate.add("Hunkered", -hunkering)
	# Hunkering down is part of the cover it is done behind, and never more is ignored than the two are worth.
	estimate.add("Keen Eye", mini(shooter.ability_amount(Abilities.KEEN_EYE), cover_penalty(shot.cover) + hunkering))
	estimate.add("Flanking", FLANKING if shot.flanked else 0)
	estimate.add("Pincer", PINCER if pincer == 1 else 0)
	# Height tells both ways: shooting uphill costs as much as shooting down
	# gains.
	estimate.add("Height", (shot.from.y - shot.target_tile.y) * shooter.height_bonus)
	estimate.add("High Ground", _high_ground(shooter, shot, gun))
	# Only whole steps count, so the number holds still while the player
	# shuffles about within a step.
	estimate.add("Distance", -floori(shot.distance / Weapon.DISTANCE_STEP) * gun.aim_drop)
	var asked := asker.ability_level(Abilities.ASSIST) if asker != null else 0
	estimate.add("Reaction", -reaction_penalty(sight, shooter) if reaction and asked < 2 else 0)
	if pincer > 1:
		estimate.guarantee("Pincer")
	if asked > 2:
		estimate.guarantee("Assist")
	if reaction and shot.target.slips_overwatch():
		estimate.rule_out("Lightning Reflexes")
	return estimate


## What an overwatch shot of [param shooter]'s gives up from where it stands: less with somebody near
## it who has the skill for that ([constant Abilities.COVERING_FIRE]).
static func reaction_penalty(sight: LineOfSight, shooter: Combatant) -> int:
	return maxi(REACTION_PENALTY - sight.help_near(shooter, Abilities.COVERING_FIRE), 0)


## What [param shooter]'s skills give [param shot] for the levels it is above its target, over what anybody has
## for them: with a sniper rifle, and no other gun ([constant Abilities.HIGH_GROUND]).
static func _high_ground(shooter: Combatant, shot: LineOfSight.Shot, gun: Weapon) -> int:
	return shot.levels_above() * shooter.ability_amount(Abilities.HIGH_GROUND) if gun.has_tag(Item.SNIPER) else 0


## Each thing that makes up the Evasion [param target] has where it stands, as a [code][name, amount][/code] pair, which
## every attack on it loses: its own, and what its skills, those of others on its side, and its enemies' make of it. It has
## none of any kind while it is [member Combatant.all_out], nor devoted to survival, unless it has the skill for that
## ([constant Abilities.UNCANNY_SURVIVAL]). What fear takes off it is never more than there is.
static func evasion_parts(sight: LineOfSight, target: Combatant) -> Array:
	var survives := target.devotion == Abilities.DEVOTION_TO_SURVIVAL
	var uncanny := target.is_devoted_with(Abilities.DEVOTION_TO_SURVIVAL, Abilities.UNCANNY_SURVIVAL)
	if target.all_out or (survives and not uncanny):
		return []
	var parts := [
		["Evasion", target.evasion],
		["Weakened Target", -target.weakened_by(target.evasion)],
		["Elusive", _for_each_seen(sight, target, Abilities.ELUSIVE)],
		["Shoulder to Shoulder", _in_company(sight, target, Abilities.SHOULDER_TO_SHOULDER)],
		["Inspired Target", target.inspired.x],
		["Uncanny Survival", Combatant.UNCANNY_EVASION if uncanny else 0],
	]
	var fear := sight.fear_on(target)
	if fear > 0:
		parts.append(["Fearful Target", -clampi(Combatant.total_of(parts), 0, fear)])
	return Combatant.worth_naming(parts)


## All of it together, on the board it is on.
static func evasion_of(target: Combatant) -> int:
	return Combatant.total_of(evasion_parts(LineOfSight.new(target.on), target))


## Each thing besides its own Aim or Melee Accuracy that a unit's chance to hit gains or loses by, a shot or, with
## [param melee], a strike, whoever it is at and as a [code][name, amount][/code] pair: what being dying as the battle began takes off it,
## what inspires it, what it is devoted to, and whom it fears.
static func accuracy_parts(sight: LineOfSight, unit: Combatant, melee := false) -> Array:
	var perfect := Abilities.DEVOTION_TO_PERFECTION
	return Combatant.worth_naming([
		["Weakened", -unit.weakened_by(unit.melee_accuracy if melee else unit.aim)],
		["Inspired", unit.inspired.x],
		["Devotion to Perfection", unit.devoted_amount(perfect, perfect)],
		[
			"Beyond Perfection",
			Combatant.BEYOND_PERFECTION if unit.is_devoted_with(perfect, Abilities.BEYOND_PERFECTION) else 0],
		["Blood Rite", unit.devoted_amount(Abilities.DEVOTION_TO_BLOOD, Abilities.BLOOD_RITE) if melee else 0],
		["Fearsome", -sight.fear_on(unit)],
	])


## What [param unit]'s skills give it of [param ability], one that counts next to anybody on its side.
static func _in_company(sight: LineOfSight, unit: Combatant, ability: StringName) -> int:
	var amount := unit.ability_amount(ability)
	return amount if amount != 0 and sight.has_company(unit) else 0


## What [param unit]'s skills give it of [param ability], one that counts for each enemy it sees.
static func _for_each_seen(sight: LineOfSight, unit: Combatant, ability: StringName) -> int:
	# Few have any, and looking for whom it sees takes a while.
	var each := unit.ability_amount(ability)
	return each * sight.enemies_seen(unit) if each != 0 else 0


## The chance [param striker] lands a melee strike on [param target], standing
## next to it, with the weapon at [param which] of its [member Combatant.blades]. The
## shot's sum, with [member Combatant.melee_accuracy] for [member Combatant.aim] and the
## weapon's own [member Weapon.strike_bonus]: the target's evasion counts as it does
## against a shot, but for now cover, flanking, height and distance are worth nothing in
## melee, so they are left out as any term worth nothing is, and so is a
## hunkered target's cover ([method hunker_penalty]). A strike made as a reaction gives nothing up
## for it, as a shot does: it is as good as any other.
static func for_strike(sight: LineOfSight, striker: Combatant, target: Combatant, which: int) -> Estimate:
	var blade := striker.blade(which)
	var estimate := Estimate.new()
	var mark := target.mark_from(striker.side)
	estimate.critical = clampi(blade.crit_chance + mark.y, 0, 100)
	estimate.add("Melee Accuracy", striker.melee_accuracy)
	estimate.add(blade.display_name, blade.strike_bonus)
	estimate.add_all(accuracy_parts(sight, striker, true))
	estimate.add("Gang Up", GANG_UP * Blow.ganging_up(sight, striker, target))
	estimate.add("Marked", mark.x)
	estimate.add_all(evasion_parts(sight, target), -1)
	return estimate


## The aim [param cover] takes off a shot.
static func cover_penalty(cover: LineOfSight.Cover) -> int:
	match cover:
		LineOfSight.Cover.HIGH:
			return FULL_COVER
		LineOfSight.Cover.LOW:
			return HALF_COVER
		_:
			return 0


## The aim [param target] takes off a shot for having hunkered down, when
## [param cover] is what it has against the shot: [constant HUNKER] behind
## cover of either height, nothing in the open. Melee counts no cover, so
## [method for_strike] counts no hunkering either.
static func hunker_penalty(target: Combatant, cover: LineOfSight.Cover) -> int:
	return HUNKER if target.hunkered and cover != LineOfSight.Cover.NONE else 0


## Whether a shot with [param chance] of landing does, rolled on [param rng]: the
## [Battle]'s own, as nothing else ever rolls one.
static func roll(chance: int, rng: RandomNumberGenerator) -> bool:
	return rng.randi_range(1, 100) <= chance
