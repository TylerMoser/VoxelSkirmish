# Ammo

A gun's magazine in full: `Weapon.magazine` and `reload`, `Unit.rounds`, `ReloadAction`, the
enemies' reloads and the `AmmoIndicator`. It was split out of `CLAUDE.md`, which keeps a summary and
the rule that must not drift ("Every shot spends one of the magazine, in `Battle._fire()`"). The reload's clip is `Docs/ANIMATIONS.md`'s. A section named here that is not in this file
(Gotchas, Verification, Known gaps, another subsystem's notes) is `CLAUDE.md`'s.

## How it works

**Each gun a unit carries has its own magazine** (the user's choice of weapon, 2026-12-29). `Combatant.guns` are its
guns in slot order, two alike being two, `loads` the rounds in each, and `drawn` the one in its hands: the last it
shot, reloaded or went on overwatch with. `weapon` and `rounds` below are that one's. Whatever asks about a gun
takes its place in `guns` (`can_fire(which)`, `can_reload(which)`, `rounds_in(which)`, `shoot_cost(which)`...), or
the one in hand without. Changing guns costs nothing. A reaction is fired with the gun overwatch was taken with, and
the AI only ever uses the one in hand.

**A gun counts its rounds, and the unit holds them.** A `Weapon` has a `magazine` (shots, 5 for the
Rifle; 0 for a gun that never runs dry) and a `reload` (actions, 1 for the Rifle), both the user's
names for them; `has_magazine()` is a gun with one. The other guns' are the user's too (2026-12-28): Pistol 7 and 1,
Shotgun 5 and 1, Sniper Rifle 5 and 1, Light Machine Gun 4 and 2, Heavy Machine Gun 3 and 3. **A shot is what a
magazine is counted in, never a round of a burst**: a machine gun's five go for one of its magazine
(`Weapon.rounds`; `Docs/SHOOTING.md`, "Guns"), and `Weapon.shots_name()` calls those bursts wherever they are
written out. The weapon stays a stateless shared resource: the
rounds left are `Combatant.rounds` in the battle, filled as it begins (`Combatant.ready_up()`), and
`Unit.rounds` on the map, so every battle starts full and nothing is kept on the character (the user's
call). `Battle._fire()` takes one off before the roll, and `Unit.shoot_at()` as the trigger is seen to be
pulled, so every shot spends a round, hit or miss, the squad's, the enemies' and reaction fire alike, and
a magazine never goes below empty. Nothing lines a shot up without a round: `Unit.can_fire()` (a round
left, or a gun with no magazine) is asked by `ShootAction.is_available()`,
`OverwatchAction.is_available()`, `Reactions._find_offers()` and `Tactics.shots_at()`, so an empty gun
gets no Shoot, no Overwatch, no reaction prompt and no AI shot. `ReloadAction` is offered to a gun with a
magazine (`is_granted`) and available while `Unit.can_reload()` (rounds short of full) with
`reload_cost()` actions left, dimmed otherwise (the user's: "when the magazine is full, the action is
disabled"). Like Hunker Down it marks nothing on the map; Enter / Space, the button over the action bar
(`UnitAction.has_button`: `Docs/HUD.md`) or A orders it, and once the
battle has done it `Playback` plays `Unit.reload()`, a coroutine that awaits the figure's
`CharacterModel.reload()` and fills the magazine at the clip's `seat` moment, then waits out the clip
(`Unit.recover()`) before completing; full again, it is put away. Nothing is called over the unit's head:
a "Reloaded" call came first and was taken out at the user's request, the animation being enough for now.
Enemies have magazines too (the user's call): the assault AI reloads first when empty
(`Tactics.reload(true)`), and with nothing to shoot and nowhere nearer to go tops up a part-spent one
(`Tactics.reload()`) before ending its turn; `Battle._play_computer()` carries an `AIAction.Kind.RELOAD`
out as it does the player's. Another player's rounds are told as
one's own are, and Additional Info shows them (`Docs/HUD.md`).
`AmmoIndicator`, a HUD node in each map, draws the selected squad member's magazine in the bottom-right
corner (with two guns, that of the one the action up is made with, else the one in hand, its icon beside it), following `PlayerSquad.selection_changed` and the unit's `rounds_changed`;
the row of targets (`TargetRow`) stands on top of it while it shows, and `ActionController._place_hints()` the
gamepad's prompt column on top of both (the user's choice of corner). The action bar refreshes on the
controller's `changed`, as for actions: a round spent through an action, or on the enemies' turn, is caught then.

## Its scripts

`CLAUDE.md`'s Layout lists every script in a line or two; here is the indicator's in full (the
rounds themselves are `Unit.gd`'s, the gun's `Weapon.gd`'s, and the action is `ReloadAction.gd`).

```
  UI/
    AmmoIndicator.gd   HUD node, bottom-right: the magazine of the selected squad member's gun in use, a rectangle a round, filled
                       while loaded and hollow once fired, edged red when empty; hidden without a magazine
```

## Probing it

Ammo is probed headless, as the rest is (`CLAUDE.md`'s Verification): set `unit.rounds` and the battle's
own, `Campaign._server.battle.board.combatant(unit.id).rounds` (0 to empty it; `loads[which]` for one of two guns), read `can_fire()` /
`can_reload()` and the actions' `is_available()`, fire through `ShootAction._fire()` and reload by
activating `Reload` and sending Enter (or `ReloadAction._reload()`); `HUD/AmmoIndicator`'s `_rounds` and
`_magazine` are what it draws. An enemy's choice is `it.ai.choose_action(Tactics.new(it, battle.board,
foes))` (its `kind`), `it` and `foes` being the battle's `Combatant`s, and its turn comes by ending the
player's. The reload clip is seen with `PreviewAnimations.gd -- reload_rifle --over <base pose>`, or `reload_` and any other gun's `hold`.

## Known gaps

- There is one kind of magazine and no ammunition to buy, carry or run out of: a reload always fills
  it. Only the selected squad member's rounds are shown; an enemy's are seen only when it reloads, by
  the animation. The action bar dims and lights its buttons on the controller's `changed`, not on
  `Unit.rounds_changed`, so rounds set from outside an action (a probe) leave it stale until the next
  change. Reload has no key of its own: it is chosen on the bar (or the d-pad) and confirmed, as every
  action is. Every gun has a reload clip of its own (`Docs/ANIMATIONS.md`, "The other guns"), but no gun's
  model has a part that moves, so the hand mimes what it takes out and puts in. The assault AI tops up a part-spent magazine only
  when it has nothing else to do, never ahead of a fight.
