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

# --- The Freemen's ---

## Two gold for every coin its character walks on to; with a second level, gold for every enemy they kill as well
## ([method Combatant.coin_gold], [method Combatant.kill_gold]).
const UNMATCHED_GREED := &"unmatched_greed"
## Asking somebody else to shoot at whoever its character shoots at ([Assist]): as an overwatch shot, with a second
## level giving nothing up for that, and with a third sure to hit.
const ASSIST := &"assist"
## Tiles added to how far off whoever is asked may be ([method Combatant.assist_reach]).
const CARRYING_VOICE := &"carrying_voice"
## Damage added to every round of a shot its character has asked for ([method Combatant.assist_damage]).
const CONCENTRATED_FIRE := &"concentrated_fire"
## Evasion next to somebody on its character's side ([method HitChance.evasion_of]).
const SHOULDER_TO_SHOULDER := &"shoulder_to_shoulder"
## Handing an action of its character's to somebody on their side, and how far off, in tiles
## ([method Combatant.can_lend]).
const LEND_A_HAND := &"lend_a_hand"
## Melee accuracy and Strength for everyone else on its character's side who is next to whoever they strike
## ([method Blow.ganging_up]).
const GANG_UP := &"gang_up"
## The chance to hit somebody who is flanked by its character's shot, and by somebody else on their side as well
## ([method LineOfSight.is_pincered]): with a second level, a certainty.
const PINCER := &"pincer"
## The chance to hit with a shot next to somebody on its character's side ([HitChance]).
const SPOTTER := &"spotter"
## Asking for shots that take no reaction of whoever is asked ([Assist]).
const STANDING_ORDERS := &"standing_orders"
## Asking more than one for the same shot ([method Combatant.most_assists]).
const FIRING_LINE := &"firing_line"
## Inspiring everyone on its character's side near them, and what that gives them of Evasion, and of the chance to hit
## with a shot or a strike ([member Combatant.inspired]).
const INSPIRE := &"inspire"
## Tiles added to how far that goes ([method Combatant.inspire_reach]).
const RALLYING_CRY := &"rallying_cry"
## The damage with guns, and the Strength, it gives as well; and the health it gives back.
const BATTLE_FERVOR := &"battle_fervor"
const SECOND_WIND := &"second_wind"

# --- The Dark Ones' ---

## The Devotions ([member Combatant.devotion]), each by what it gives: Strength; tiles on the first move of a turn;
## Defense, at the price of all Evasion; and the chance to hit, with a shot or a strike.
const DEVOTION_TO_BLOOD := &"devotion_to_blood"
const DEVOTION_TO_CHANGE := &"devotion_to_change"
const DEVOTION_TO_SURVIVAL := &"devotion_to_survival"
const DEVOTION_TO_PERFECTION := &"devotion_to_perfection"
## What a Legionnaire has while devoted to each: melee accuracy; a tile on every move; a point off the Armor Piercing of
## whatever hits them; and a point of Defense.
const BLOOD_RITE := &"blood_rite"
const WARPED_STRIDE := &"warped_stride"
const HARDENED_SHELL := &"hardened_shell"
const FLAWLESS_GUARD := &"flawless_guard"
## What a Chosen has, likewise: enemies near them with no Strength ([method LineOfSight.is_sapped]), or a tile short on
## every move ([method LineOfSight.is_dragged]); their Evasion kept, and more of it; and more of what perfection gives.
const SAPPING_PRESENCE := &"sapping_presence"
const DRAGGING_PRESENCE := &"dragging_presence"
const UNCANNY_SURVIVAL := &"uncanny_survival"
const BEYOND_PERFECTION := &"beyond_perfection"
## What a Lord has, whichever they are devoted to: enemies near them with less Evasion and less of a chance to hit
## ([method LineOfSight.fear_on]), and how much further off; Strength for every attack that hurts them
## ([member Combatant.fed]); and living through what would have killed them, once ([method Combatant.take_damage]).
const FEARSOME := &"fearsome"
const LONG_SHADOW := &"long_shadow"
const FED_BY_PAIN := &"fed_by_pain"
const REFUSE_TO_DIE := &"refuse_to_die"

# --- The Dwarven Guilds' ---

## A Grudge Mark ([member Combatant.grudges]) on whoever lands a critical hit on its character; and on whoever lands any.
const LONG_MEMORY := &"long_memory"
const EVERY_SLIGHT := &"every_slight"
## Giving an enemy one, and how far off, in tiles ([method Combatant.can_name_debts]).
const NAME_THE_DEBT := &"name_the_debt"
## Strength against anyone with any ([method Blow.strength_of]).
const SETTLE_THE_SCORE := &"settle_the_score"
## A point off the Armor Piercing of whatever they hit its character with, and a point of Defense against it
## ([method Combatant.damage_from]).
const GRUDGE_HARDENED := &"grudge_hardened"
const UNBOWED := &"unbowed"
## The chance to hit them with a shot, for each of theirs ([HitChance]); damage with guns against them; critical hits on
## them that do twice as much ([member Blow.ruthless]); and shooting at them again after a miss, for a reaction
## ([method Combatant.can_shoot_again]).
const LEDGER_SIGHTS := &"ledger_sights"
const PAID_IN_LEAD := &"paid_in_lead"
const DOUBLE_ENTRY := &"double_entry"
const SECOND_BARREL := &"second_barrel"
## Strength for each of theirs, up to as much as this; and a point more of their armor shredded by every strike
## ([method Combatant.shred_on]).
const MOUNTING_ANGER := &"mounting_anger"
const CRACK_THE_SHELL := &"crack_the_shell"
## A point more of Armor from whatever armor its character wears ([method Character.fitted]).
const MASTER_FITTING := &"master_fitting"
## A point more of Defense from a raised shield against them; and a shield that is never down
## ([method Combatant.lower_shield]).
const HELD_AGAINST_THEM := &"held_against_them"
const NEVER_LOWERED := &"never_lowered"
