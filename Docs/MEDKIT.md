# Medkit

The medkit in full: `Medkit`, `UseMedkitAction`, `Combatant.medkits_used` and `Unit.use_medkit()`, and the figure's
showing of it. It was split out of `CLAUDE.md`, which keeps a summary and the rule that must not
drift ("A medkit is never rolled, never used up, and heals only its user or an ally in its reach"). What a
Support's skills change is in "With a Support's skills"; everything else here is how it goes without them. A
section named here that is not in this file (Gotchas, Verification, Known gaps, another subsystem's
notes) is `CLAUDE.md`'s.

## How it works

**A medkit heals an ally next to the unit, or the unit itself, once a battle for each one carried,
and the squad members beside its carrier can draw on its uses.** `Medkit.tres` is a
`Medkit` (`BattleItem`, tagged `medkit`, `heal` 4), so it
goes in an item slot and gives `UseMedkitAction`. It is never used up, as no grenade is: what a battle
spends is counted in `Combatant.medkits_used`, how often each of the medkits it carries (`medkits()`) has been used, none
as the battle begins (one use each, so two give two) and one more in `spend_medkit()`; the item stays
in `Unit.equipment`, on the figure's belt and on the character, and the next battle starts the count
again. Nothing is kept on the character (the user's: "only once per mission, per Medkit given to a
character"). The action is laid out as `StrikeAction` (the user's: "similarly to how a character with a
melee weapon chooses the target"): its targets are the allies, up or down (`Docs/DYING.md`), in `ally_group` (`players`) that
`Unit.is_wounded()` (health short of `max_health`), next to the unit as `Tactics.is_next_to()` has it,
nearest first, then the unit itself if it is wounded (`UseMedkitAction._patients()`; the user's "let the
Medkit heal the character holding it as well"; last, so an ally beside comes up first, as my call); Tab /
Shift+Tab, LB / RB and the tile cursor cycle them (the cursor on the unit's own tile lines itself up);
Enter / Space, A, a click on the one lined up (either button) or the panel's tick heals; a click on another
lines it up. It is lined up and seen from above, never over a shoulder (`Docs/ACTION_CAMERA.md`), and Esc or B goes
back. It costs `Battle.MEDKIT_COST` (1) and is available with a use left, an action left and
someone to treat: itself wounded, or a wounded ally beside. `ShotOverlay.show_heal()` draws a line, a reticle
and the small `TargetPanel` over the ally, in green (`bind_heal()`: the ally's health now and after, "+N HP"
where the odds would go, and a tick to click, or the gamepad's A), where an attack has the `AttackPanel`
(`Docs/HUD.md`). `Battle._order_medkit()` is the single place one is used, and spends the use; `Unit.use_medkit()` shows
it: it has the figure play `CharacterModel.use_medkit()` (turn to the ally, the medkit off the belt and
held out, returning at the clip's `apply`; on itself, `Unit._chest_of()` passes null and the figure keeps
its facing and presses the medkit to its own middle, `use_medkit_self`), and the health goes up then.
`Combatant.heal()` clamps at `max_health`, so an ally 2 short gains 2, and `Campaign` writes the new
health on the character's `wounds` as it does every change. `Playback` calls the gain over the ally in
green (`ShotOverlay.flash_heal()`), waits `Unit.recover()` and completes. Its button counts the uses left
in its corner (`UnitAction.uses_left()`, drawn by `ActionButton.uses`, -1 for the actions with no count).
Since its targets are squad members, a left click on one would select them (`PlayerSquad`);
`ActionController` asks the active action first (`UnitAction.takes_click_on()`), and Use Medkit takes a
left click on any ally it offers, so selecting one of them means Tab, the squad panel or putting the
action away first; a left click on the unit itself, while it is on offer, lines it up or heals it too.
Lined up on itself, `ShotOverlay.show_heal()` gets one point for both ends and draws no line, only the
reticle and panel over it. Decided without asking the user: one action; never above the most health;
nothing rolled; the left click taken; the count on the button; the green; the figure's showing of it, the
kit on the belt and a clip over the left arm alone; and, once healing itself was asked for, itself offered
last, no line to itself, and the figure pressing the kit to its own middle without turning. Some enemies
carry one, and use it (`TreatBehavior`, `Docs/ENEMY_AI.md`).

A use can be borrowed (the user's: "allow allies next to a character holding a Medkit to use the 'Use
Medkit' action, even if they are not equipped with one"; their own uses first; "it should still use 1
usage ... for the unit equipped with the Medkit", so a carrier whose last use a neighbour spent has none
left). Whose use the action spends is `UseMedkitAction.supplier(unit, target)`: the first of `_sources(unit)` with a use
left for that target and in reach of them, the unit itself first if it carries any, then the squad members, up or down, in `ally_group`
next to it (`Tactics.is_next_to()`) who do, in the group's order, which is the squad's. So the
action is granted (`is_granted()`, overriding the tag test) to a carrier always and to anyone else only
while somebody beside them has a use to lend, and available only with somebody to treat; its targets are the unit's own, as
before (the wounded next to the *user*, and itself), and `uses_left()` counts the unit's uses and every
lender's. `_heal()` names the supplier in its order (`from`), a use of whose the battle spends, refusing it where the user's own would do;
the user spends the action. The panel's status line names a borrowed kit ("Blue's Medkit · 7 → 10 HP",
`TargetPanel.bind_heal(..., kit)`, through `ShotOverlay.show_heal()`), and the figure, given the kit
(`CharacterModel.use_medkit(point, borrowed)`), makes a prop of it in the left hand from `take` to
`stow` (`_borrowed`, one of `_medkits` meanwhile) when it has none of its own on its belt, or takes its
own spent one otherwise. Decided without asking: the squad's order picking among several lenders, and
the player not choosing; the count on the button including the neighbours'; the panel's naming; a kit
appearing in the borrower's hand while the lender's figure does nothing and keeps its own on its belt;
and a carrier's spent use being taken before a neighbour's whenever it has one left, as "use their
usages first" reads.

**An ally who is down gets up** with as much health as it would heal (the user's: `Docs/DYING.md`), at any reach it has, and the message says `revived`. Kneeling to them the figure uses it low; the panel says
"Down → 4 HP" and its button **Revive**. Somebody down goes on lending their own medkits to whoever is next to them, for anybody in reach, themselves included; the dead lend nothing.

## With a Support's skills

The left path of the Support's tree (`Docs/SKILLS.md`, "The Support") bends three of the numbers above, in the user's
words (2026-12-30):

- **Field Medic**, +1 / 2 / 3 / 5 health: `Combatant.heal_with(kit, target)`, the kit's `heal` and the skill's amount.
- **Well Stocked**, each medkit good for 2 / 3 / 4 / 5 uses a battle: `Combatant.medkit_uses(target)`.
- **Long Toss**, any ally in sight within 4 / 8 / 12 / 16 tiles: `LineOfSight.can_treat(unit, target, carrier)`, asked by the
  action and the battle alike. In sight is by the eyes of whoever uses it (`sees()`), as a shot would see them, a lean out of cover among
  it, and the distance is measured from them across the ground, as sight range is. Next to them is always in reach, seen or not, as ever.

**Each does what it does once, the better of two characters': whoever carries the medkit, and whoever is healed with it** (the
user's, 2026-12-30, in place of going by whoever used it). `Combatant.medkit_skill(ability, target)`, asked of the carrier, is the one
place that is worked out, and all three go by it. So:

- A Support is healed better, more often and from further off by anybody's medkit. Their own do the same for everyone.
- **Somebody only borrowing one, to use on a third, brings no skill to it**, a Support neither: they are neither of the two.
- **How often a medkit can still be used depends on whom for**, which is why what is kept is the uses spent, not the uses left. An ordinary
  soldier's medkit, once used, is done for everyone but a Support with Well Stocked, who can be healed with it up to the number their
  own skill says, the first use included. `next_medkit(target)` takes the most used of those carried that still can be, so a fresh one
  is kept for somebody who needs it fresh.
- The action goes by a pair, somebody to heal and whose medkit, all through: `supplier(unit, target)`. The unit's own is taken first, but where
  it is used up for them, or does not reach, a neighbour's that does is. The count on the button is for whoever is lined up, and with
  nobody lined up for the one there it is most for. The caption names anyone who can be healed from further off for a skill of
  their own, and `why_not()` anyone the medkits here can still be used on when they are done for everybody else.

Out of arm's reach the medkit is tossed: the figure takes it off its belt and throws it underhand
(`CharacterModel.toss_medkit()`, the clip `toss_medkit`, `Docs/ANIMATIONS.md`), a `ThrownGrenade` with the medkit's
model flies a low arc to the ally's chest (`Playback._toss()`, `Throwing.toss()`), and they mend as it gets there. It is only
for show, traced through nothing, and out of `ThrownGrenade.GROUP`, so it breaks no glass. A medkit is never used up, so it is
back on the belt once the arm is down. The caption says the reach and the health, and Additional Info's Equipment page how many uses
each medkit has left ("2 of 3 uses left") and what it does, for anybody: by its carrier's skills alone.

**Decided without asking:** which medkit is taken of several; the count and the words above; that a use for a Support counts against the
same medkit as any other; and that borrowing itself still takes standing next to whoever carries it, however far off the one healed
is, and still goes by the unit's own first, even where a neighbour's would heal more.

## Probing it

A medkit is probed headless, as the rest is (`CLAUDE.md`'s Verification).
A new hire has none (the shop sells them), so put one in the inventory and equip it before the map loads
(`Campaign.inventory.add(item)`, `Campaign.equip(character, &"item_1", item)`), with an ally wounded the
same way (its character's `wounds`). Stand it next to the medic, activate `UseMedkit` and send Enter, A,
LB / RB, or call `_click(unit)`; wound the medic too and it is offered last, or alone; stand a squad
member with no medkit next to the medic to borrow (`use.supplier(unit, target)`, `_sources(unit)`; a Move's
`changed` puts the button on the bar, `ActionBar`'s button for it `visible`); `_targets` is what is on
offer, `current_target()` what is lined up, and the overlay's `_panel._chance_label.text` the "+N HP"
shown. Mouse clicks on an ally have to be driven in a window, where `Input.warp_mouse()` and a parsed
`InputEventMouseButton` reach `ActionController` as a player's would. The clips are seen with
`PreviewAnimations.gd -- use_medkit --over <base pose>` (or `use_medkit_self`), which moves the medkit to
the hand between the clip's `take` and `stow` as the game does; which one a figure plays is
`model._tree.get(&"parameters/left_pick/current_state")`.

## Known gaps

- A medkit heals its user or an ally in reach, and only in battle: everyone gets half their health back for nothing once one is over.
  Tossed, it flies straight through whatever leaning out saw past, since it goes from tile to tile.
  A borrower cannot choose whose medkit to draw on (the first in the squad's order whose will do lends), the
  lender's figure takes no part, and the borrower's hand reaches to its own belt for a kit that is not
  there and appears in its hand; the button's count includes uses that walking away would lose.
  Its uses are counted only on the action's button and in Additional Info, and a medkit's prop does not show whether it has
  been used. With Use Medkit up, a left click on a wounded ally beside the medic heals or lines them up
  rather than selecting them. Treating itself, the figure keeps facing whoever it last turned to. The medkit hangs at the back of the belt, so the left hand's reach for it
  falls a little short of a slot on the right, as a grenade's does at a throw.
