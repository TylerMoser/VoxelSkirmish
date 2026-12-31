## The names of the abilities skills give ([AbilityGrant], [AbilityBonus]), for the rules and
## actions that ask for them: written once, so that none can be asked for by a name no skill
## gives. What each does is written where it is asked for.
##
## The names are in the skills' [code].tres[/code] files, so one renamed here is renamed there too.
class_name Abilities
extends RefCounted

# --- The Scout's ---

## Tiles added to the first move of every turn ([method Combatant.move_tiles]).
const MOBILITY := &"mobility"
## Evasion for each enemy its character sees ([HitChance]).
const ELUSIVE := &"elusive"
## The first overwatch shot at its character each turn misses ([HitChance]).
const LIGHTNING_REFLEXES := &"lightning_reflexes"
## A free move for every kill on its character's own turn ([member Combatant.free_moves]).
const HIT_AND_RUN := &"hit_and_run"
## Damage with a gun against somebody flanked ([method Blow.flanking_on]).
const FLANKER := &"flanker"
## Aim for each enemy its character sees ([HitChance]).
const TARGET_RICH := &"target_rich"
## The chance of a critical hit with a gun, for each enemy its character sees
## ([HitChance]).
const OPPORTUNIST := &"opportunist"
## A strike, as a reaction, at an enemy walking next to its character
## ([method Combatant.can_bladestorm]).
const BLADESTORM := &"bladestorm"
## Ignoring a melee hit, as a reaction, and striking back ([method Combatant.can_parry]).
const PARRY := &"parry"
## A move before a strike, for nothing ([method Combatant.can_charge]).
const CHARGE := &"charge"

# --- The Support's ---

## The chance of a hit stunning whoever it lands on, whatever with ([method Combatant.stun_chance]).
const STOPPING_POWER := &"stopping_power"
## Health a medkit gives back on top of its own, when its character carries it or is healed with it: the
## better of the two, as with the next two ([method Combatant.medkit_skill], [method Combatant.heal_with]).
const FIELD_MEDIC := &"field_medic"
## Uses a battle of each medkit, on top of the one ([method Combatant.medkit_uses]).
const WELL_STOCKED := &"well_stocked"
## How far off a medkit may be used on somebody whoever uses it sees, in tiles
## ([method LineOfSight.can_treat]).
const LONG_TOSS := &"long_toss"
## Marking an enemy, and the chance to hit that gives everyone on its character's side against them
## ([member Combatant.marks]).
const MARK := &"mark"
## The chance of a critical hit its character's marks give on top of that.
const WEAK_POINTS := &"weak_points"
## Marking whoever its character shoots at: the first of a turn, or with a second level
## everyone ([method Combatant.marks_by_shooting]).
const TRACER_ROUNDS := &"tracer_rounds"
## What an overwatch shot gives up less of its chance to hit, taken by anyone near its character
## ([method LineOfSight.help_near]).
const COVERING_FIRE := &"covering_fire"
## Damage added to every round of an overwatch shot, likewise ([method LineOfSight.help_near]).
const CROSSFIRE := &"crossfire"
## Reactions a turn on top of the one ([method Combatant.reactions_per_turn]).
const VIGILANT := &"vigilant"

# --- The Sharpshooter's ---

## Taking aim, and the chance to hit every shot of its character's then has on top, until it moves
## ([member Combatant.aiming]).
const AIM := &"aim"
## The chance to hit a shot gains for every level its character is above whoever it is at, on top of what
## anybody's does ([HitChance]). With a sniper rifle alone ([constant Item.SNIPER]), as the next is.
const HIGH_GROUND := &"high_ground"
## Damage every round of such a shot does more, in halves of a point for every level ([method Blow.plunging_on]).
const PLUNGING_FIRE := &"plunging_fire"
## What of the chance to hit that cover, and hunkering down behind it, take off its character's shots counts for
## nothing ([HitChance]).
const KEEN_EYE := &"keen_eye"
## Overwatch shots at whoever is about to shoot; with a second level, throw a grenade as well, with a
## third use a medkit, and with a fourth strike ([method Combatant.reacts_to]).
const HAIR_TRIGGER := &"hair_trigger"
## An action back for every kill on its character's own turn; with a second level, the reaction back that a
## kill was made with ([method Combatant.regain_reaction]).
const CLEAN_KILL := &"clean_kill"
## The first shot of a turn for an action less, or with a second level for none ([method Combatant.shoot_cost]).
const QUICKDRAW := &"quickdraw"
## Half cover counting as full against shots at its character ([method LineOfSight.find_shot]).
const LOW_PROFILE := &"low_profile"
## Hunkering down for nothing as its character's turn ends, if it has attacked nobody in it, and whatever it has
## done ([method Combatant.digs_in]).
const GO_TO_GROUND := &"go_to_ground"
const DUG_IN := &"dug_in"

# --- The Heavy's ---

## Tiles added to how far its character throws a grenade ([method Combatant.throw_range]).
const STRONG_ARM := &"strong_arm"
## Armor taking nothing off how far its character moves ([method Character.slowing_armor]).
const UNBURDENED := &"unburdened"
## Throws a battle of each grenade, on top of the one ([method Combatant.grenade_uses]).
const BANDOLIER := &"bandolier"
## Damage with grenades; with a second level machine guns as well, with a third every other gun for both hands, and with
## a fourth twice as much with all of them ([method Combatant.firepower]).
const FIREPOWER := &"firepower"
## Firing a gun at somebody until its magazine is empty ([method Combatant.can_unleash]).
const UNLEASH := &"unleash"
## Strikes that do double for a turn, at the price of everything that protects its character until the next
## ([member Combatant.all_out]).
const ALL_OUT_ATTACK := &"all_out_attack"
## Two two-handed melee weapons carried at once; with a second level, any two ([method Character.two_hander_barring]).
const GIANTS_GRIP := &"giants_grip"
