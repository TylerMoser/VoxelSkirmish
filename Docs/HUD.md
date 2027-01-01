# The battle's HUD

What is on the screen in a battle: the action bar and the words over it, an attack being lined up, the health
over units, what shows in which view, the Additional Info screen on any unit, and the pause menu's list of
controls. The gamepad's own prompts are `Docs/GAMEPAD.md`'s, the cameras `Docs/ACTION_CAMERA.md`'s and
`Docs/CAMERA.md`'s, the floor selector `Docs/CUTAWAY.md`'s and the magazine `Docs/AMMO.md`'s.

**It can all be worked with the mouse alone, the keyboard alone or the gamepad alone** (promised to the user,
2026-12-28). So whatever can be pressed has something to click, whatever is clicked has a key, and a new
control needs all three.

## The action bar

**An action is an icon** (the user's, 2026-12-27: icons in place of words, as XCOM 2 has). Each
`UnitAction` sets its `icon` in `_init()` beside its `display_name`, and `ActionButton` draws it, tinted: pale,
white under the mouse, the accent while it is up, faint while it cannot be taken. Only the icon fades, not
the button, or the map shows through it. The count of uses left (`uses_left()`) is a badge over the icon, a
child after it, since a control's own `_draw()` comes out under its children.

The icons are white, 256 px, copied from `Icons/white/` to `vcom/UI/Icons/` under the game's own names, and
imported at 128 px with mipmaps (both set in their `.import`), or they shimmer at the 40 px they are drawn at:

| In the game | From `Icons/white/` |
|---|---|
| `move` | `3-gear/warrior-boots-lv1` |
| `shoot` | `6-buildings/target` |
| `strike` | `3-gear/sword` (the Shortsword's) |
| `overwatch` | `8-ui/visible` |
| `reload` | `3-gear/bullet` |
| `hunker_down` | `3-gear/shield` |
| `stabilize` | none: a heart with a beat cut through it, drawn by `Icons/make_stabilize_icon.py` |
| `throw_grenade` | `3-gear/bomb` |
| `use_medkit` | `2-items/medical-kit` |
| `mark` | `9-media/location` |
| `aim` | none: a gunsight, drawn by `Icons/make_aim_icon.py` |
| `unleash`, `all_out_attack` | none: rounds one after another, and two blades crossed, made by `Icons/make_heavy_icons.py` |
| `lend_a_hand`, `inspire` | `8-ui/user-add`, `2-items/bullhorn` |
| `name_the_debt`, `devotion` | `2-items/book`, `1-game/demon-02` |
| `aura` | `1-game/skull`: no action's, but a badge's |
| `keyboard`, `controller` | `9-media/keyboard`, `1-game/controller` |

**With a choice of weapons there is a button for each** (the user's, 2026-12-29). An action made with a gun or a
melee weapon sets `UnitAction.by_weapon` and says which it could be made with (`weapons(unit)`: `Unit.guns`, or
`Unit.blades`), and `ActionController` puts a second of it right after the first, `which` 1: `ShootSecond`,
`OverwatchSecond`, `ReloadSecond`, `StrikeSecond`. Nobody without a second weapon is granted it, so their bar is as
it was. With one (`has_choice()`):

- An attack (`is_attack`: Shoot, Strike) has the weapon's own icon (`Weapon.action_icon`, by `button_icon()`), and a
  Shoot the shots left in that gun, bottom-right, clear of the muzzle. Strike has it with a single weapon too, so an axe
  is never a sword on the bar.
- Overwatch and Reload keep their icon with the gun's small in the bottom-right corner (`button_mark()`).
- Unleash keeps its icon with the gun's in the corner too, so it has no count there: the panel says how many shots it is.
- `title()` names it in the caption: "Shoot: Shotgun", or of two alike "Shoot: Pistol (Weapon 2)".
- Going from one to the other keeps whoever was lined up, if the other weapon can reach them.

The guns' icons (`rifle`, `pistol`, `shotgun`, `sniper_rifle`, `light_machine_gun`, `heavy_machine_gun`) were drawn
for the game but for the `pistol`, `Icons/white/3-gear/pistol`; they are not `Item.icon`, which the inventory shows.
The Shortsword's is `strike`, and the other melee weapons' (`longsword` ... `great_hammer`) are made by
`Icons/make_melee_icons.py`. **A new weapon needs an `action_icon`**, or two buttons will look alike.

**The caption says it in words.** `ActionBar` makes an `ActionCaption` in the HUD, over itself: for the
button under the mouse, else the action that is up. It has the name, `describe(unit)` (what it does and
costs, with the unit's own numbers), and for one that cannot be taken `why_not(unit)`; for one that is up,
with the keyboard in use, the confirming key and `confirm_hint()`. An action that has only to be confirmed,
with nobody and nowhere to point at (`UnitAction.has_button`: Overwatch, Hunker Down, Aim, All Out Attack, Inspire, Devotion, Reload), has those as a
`ConfirmButton` there, gold, which does it (`confirm()`): the mouse would have nothing to click otherwise. The
default action, Move, is up whenever nothing else is, so it gets only its name unless the mouse is on it. The
caption hides while an action plays out, on anyone else's turn, for the attack lined up (which has a panel of
its own there), and while the turn is being ended, whose bar has the same place.

**An action with something to choose has it in the caption** (`UnitAction.choices()`; a Devotion, so far): a row each with its name and what it does, the one picked lit. Tab,
LB / RB or a click picks one, and the button, or a click on the one picked, takes it.

**The number keys** `1` to `9`, `0` for a tenth, `-` for an eleventh, `=` for a twelfth, Backspace for a thirteenth and `\` for a fourteenth (`ActionButton.KEYS`), choose an action as they are numbered along the bar, a small figure in each
button's corner while the keyboard is in use (`ActionController._choose_number()`), and put it away again. The
bar shows only what a unit has, so a number is a place on it, not always the same action. `1` to `9`, `-`, `=` and Backspace choose
reactions too, but never at the same time: nothing on the bar can be taken while one is being decided.

`ActionButton.BUTTON_SIZE` (52) and `ActionBar.GAP` (6) are what keep all eight actions and the d-pad's
arrows clear of the squad panel's cards at 1280 wide, which take the room of four however many there are
(`SquadPanel.AT_FULL_SIZE`: a squad of six has smaller ones). Past `ActionBar.ROOMY` (8) the buttons are
`ActionButton.SMALL_SIZE` (42) and `SMALL_GAP` (4) apart, which keeps ten clear, and past `SNUG` (10) `SMALLER_SIZE` (40)
and `SMALLEST_GAP` (2), which keeps eleven. Past `TIGHT` (11) they are `SMALLEST_SIZE` (37), which keeps twelve, past `PACKED` (12) `LEAST_SIZE` (34), which keeps
thirteen, and past `CRAMMED` (13) `TINY_SIZE` (31), which keeps fourteen: the most there are, for a unit with two guns, a grenade, a medkit, an Unleash for each gun, Mark or Aim, and an action of its
faction's or its unit type's, which takes a Heavy who is a Support or a Sharpshooter too.
A fifteenth would need them smaller again, and a key (`action_15`, `ActionController.NUMBER_KEYS`).

**A new action** needs `icon`, `describe()` and `why_not()`, the last covering every reason
`is_available()` can be false, in the order a player would want to hear them. `too_few_actions()` is the usual
first. A new picture needs `--import` run once. One made on an enemy has the rest of "An attack lined up" to
do as well.

## An attack lined up

Laid out as XCOM 2 does, the user's choice of four (2026-12-28). `ShotOverlay` is shown a shot or a strike by its
action and has all of it but the corners:

- **`AttackPanel`**, a block at the bottom of the screen over the action bar. On the left the chance to land and
  every term it is the sum of, always there; on the right the damage and what makes it up, a row each (Flanker, Spread, Strength,
  Puncture, Blunt, Nowhere to Go, the target's Armor with the AP, their Defense, a Raised Shield, and what a critical hit
  would do, with its chance), and
  "Leaves 5–7 health", that it downs them (kills, only for somebody at the limit of dying: `Docs/DYING.md`), or that it may, by the least and the most a hit that is not critical does (every
  figure of damage is such a range: `Docs/MELEE.md`, "Spread"); under it, in words,
  what else a strike does (grazes, shreds, pushes, stuns); in the middle what
  it is, whom it is on, their cover, and the **button that makes it**, a `ConfirmButton` (Enter's cap, or A).
  A machine gun's odds are its first round's, called so, with the later rounds' under the terms ("Rounds 3 to 5"),
  and its damage a round's "x 5", with how many hits would down them. With skills adding to the first round (`Docs/SHOOTING.md`), the damage is that one's, called so, and "Rounds 2 to 5" a row of its own; what distance takes off the damage has a line of its own.
  **Unleash** says the same of every shot in the magazine: "to hit, each", "x 5" or, of three bursts, "x 15", and how many rounds or bursts there are. **Firepower**
  is a row of its own, and so is an **All Out Attack**'s x2 on a strike.
- **The reticle** round the target's head, wherever its figure has it (`Unit.head()`), with **its name and health**
  over that, the health the attack would take pulsing, and faintly what only a high roll would. From above, the sight line too; over a shoulder there is
  none, as it would start inside the shooter's head. **Everyone an axe would cleave through** has brackets of their own
  with the damage they would take, and the tile a hammer would push the target to is tinted (`strike_push`). A strike with
  **Charge** has the tiles it could be made from in green, the way to the one chosen brighter and that tile gold, and the panel says
  "After a charge of 3 tiles".
- **`TargetRow`**, bottom right over the magazine: a head (`TargetHead`), their portrait, with the odds under it for everyone the
  action up could be made on, or whom the unit could shoot while another action is up, so what it could do from
  where it stands is seen without asking. A click lines them up, and on the one lined up makes the attack: never at
  odds that were not on the screen. Beside it is the key that goes on to the next (Tab, or LB / RB).
- **`SoldierPanel`**, bottom left in place of the squad's cards: whoever is making the attack, their portrait, health,
  actions and reaction.

A right-click, Esc or B goes back (`UnitAction.goes_back_on()`), and so does choosing the action again. The panel
and the button never take the keyboard, and let a right-click through (`MOUSE_FILTER_PASS`), or Enter and going
back would depend on what was last clicked. A reaction's shot called, a medkit lined up and an enemy about to be marked have the
smaller `TargetPanel` over the target instead.

A Support's skills are said in words under the damage: "20% chance to stun on a hit" ("each enemy hit" of an axe), and "Marks them as it is fired" of a shot
that will. **Marked** is a term of the odds, and of what the target is seen to be in, after their cover.

**A card has a red badge**, two blades crossed (`AllOutBadge`), in the middle of its right edge for as long as its unit is all out, on the enemy's turn too; the words over
an enemy say "All Out", as Additional Info does. A target who is has "All Out" with what it is seen to be in.

**Those who could assist** a Freeman's shot are along the foot of the panel (`AssistList`): a chip for each, nearest first, with their portrait, name and odds. A click asks them, or no longer; `R` / `X`
goes through every choice there is, the most first. Those asked are lit and numbered in the order they fire, with the damage they would do and what makes their odds up under them. With nobody who could there is none of it.

**What a faction's skills do is a line of the odds or the damage by the skill's name**, whichever of the two has it: "Inspired Target", "Fearful Target" and the like are the target's.

**An action made on an enemy** gives `lined_up()`, `odds(unit)` and `pick(target)`, starts on `first` if that is
set, and calls `ShotOverlay.show_shot()` or `show_strike()`; the row, the panels, the health and Additional Info go
by those.

## Marking

`MarkAction` (`Docs/SKILLS.md`, "The Support") lines an enemy up as a medkit does an ally, from above, in violet
(`MarkBadge.COLOR`): a line, brackets, and a `TargetPanel` with "+15 to hit, +10% critical" where the odds would be, since nothing is
rolled (`ShotOverlay.show_mark()`, `TargetPanel.bind_mark()`). It cycles, clicks, confirms and goes back as an attack does; the row of
targets has a head for each it could mark, with "+15" for odds, but only while it is up. It gives `lined_up()`, `odds()` and `pick()`, and
is no attack (`is_attack`), so it is never seen over a shoulder.

**Whoever is marked**, by whichever side, has a violet ring with a cross through it (`MarkBadge`): beside their health
over the map (`HealthBars`, which shows it for as long as they are marked), and over the portrait on a squad member's card, whose tooltip
says what enemies gain by it. An `EnemyStance` says "Marked", and Additional Info has a **Marked** row. "Marked" is called over them as it
happens.

**Lend a Hand and Name the Debt** are lined up the same way (`ReachAction`, their base), in green and in the colour of old paper, with the ground they reach tinted.

**What factions' skills have going on with a unit** is a row of small tabs over its card (`FactionBadges`): Inspired, its Devotion's letter, the Grudge Marks against it and a skull for an enemy's aura, in words in
the card's tooltip. An `EnemyStance` has the words, and Additional Info both. They are over the card and not on the portrait, whose corners and edges are all taken.

## Health over the units

`HealthBars` draws a square a health point (`HealthPips.draw_row()`, shrinking for those with many) over **whoever
has lost some, and whoever is pointed at** (the user's, 2026-12-28), with the mouse, the tile cursor, a card or a
head in the row; over whoever has Grudge Marks, with a ledger and how many (`GrudgeBadge.draw_count()`), over whoever is in an enemy's aura, with a skull;
over somebody who is down, whoever's they are, always and with nothing else, how near they are to dying (`DyingPips`, round and red so as not to be read as health: `Docs/DYING.md`);
and over whoever is stunned, with a gold star beside it (`StunBadge.draw_star()`), a badge being quicker to
find than the words over an enemy. Nobody else has any. None show from close to, and whoever is lined up has theirs from
`ShotOverlay`.

**On a card** the portrait of somebody down goes dark under "Down", with `DyingPips` where the health bar was. Up again, or in from the last battle, while they are dying a small
row of them stays along the portrait's top, and under it the two chevrons of `WeakenedBadge` for whoever went into the battle so. The card's tooltip and Additional Info say both in words. Another player's units and the
computer's have "Down 2 / 5" by their `EnemyStance`, if they have one, which comes down over them.

## What shows when

`BattleHud`, the HUD's own script. While an attack is lined up the soldier's panel takes the place of the squad's
cards. While one is filmed everything there is to press fades out (`PUT_AWAY`, 0.12 real seconds) and only what came
of it is left, with the banner and what is said of the match. It fades them by `modulate`, so a widget goes on
showing and hiding itself as it did; **a new widget that should go away while filming needs its path in
`PUT_AWAY`.** The floor selector and the End Turn button hide themselves whenever the view is close.

**A panel with a button on it is never hidden and shown again in one frame.** The button lets go of the mouse as it hides, so a click held for longer than a frame, which is every real one, came to nothing: the target panel's tick was so until
2026-12-31, for a medkit, a mark, a debt and a hand lent, with nobody any the wiser since a click on the target does the same (`ShotOverlay._draw()`).

**Whatever is held down lets go as a menu opens.** What the menu stops never hears the mouse let go in it, and would
go on by itself once it closed: the End Turn button filled and ended the turn. So it, Move's path and the camera's
drag each drop what is held at `NOTIFICATION_PAUSED`, and the first two while `InputDevice.menu_up` too, as nothing
stops behind a menu in a battle with another player.

## Ending the turn, and reactions, by mouse

`EndTurnButton`, top right, is a `HoldButton` held as long as Shift is (`TurnManager.end_turn_hold_time`, 1 s), and
not a click, since half a squad may have actions left. It hides with the gamepad, whose prompts say how. Either
way each turn takes a hold of its own: one kept up through the enemy's turn does not end the next.
`EndTurnPrompt`'s bar rises over the `AttackPanel` if there is one.

`ReactionPrompts` shows the odds of every round of a machine gun's burst, and takes a click on anyone's odds, or on Continue, for the key beside it (`picked`, `passed`). It is
over the whole screen, so it says where it can be clicked (`_has_point()`), and lets everything but a left click
there through to the camera.

The same prompts and notice ask whether to strike somebody walking past (Bladestorm), and whether to raise a shield or parry,
in words of their own (`Prompt.text`; `Docs/SHIELDS.md`). **Whoever may do either of two things has two prompts**, one under the
other, the second on `7`, `8`, `9`, `-`, `=` or Backspace, in the squad's order (`ReactionPrompts.SECOND_KEYS`: the bar's keys, which do nothing
meanwhile), and says which is which ("7 Strike 85%"). Until a squad could be six (2027-01-01) they were `5` to `8`. A shot that is sure to miss says why ("0% Lightning Reflexes").

**And whether to fire at somebody before they act** (`FirstFire`; `Docs/SHOOTING.md`, "Firing first"): "Fire first?" at the top, with who is about to do
what, the odds beside each who may, and **Hold fire** for Continue. On the other player's screen it is "They may fire at A first". Somebody who does not
do it after all has "Shot Called Off", "Strike Called Off", "Throw Called Off" or "Medkit Not Used" called over them.

**And whether to shoot again after a miss** (`ShootAgain`; `Docs/SHOOTING.md`, "Shooting again"): "Shoot again?", the odds beside them, and **Let it be**.

A shield raised is a second badge on its bearer's card, `HunkerBadge` with its defense as `words`. A third, the star
(`StunBadge`), is whoever is stunned. A gunsight halfway down the portrait's left edge (`AimBadge`) is whoever has taken aim, and an `EnemyStance` says "Aiming". **Free moves** (Hit and Run) are green arrowheads in the top-left corner, one each up to
three (`FreeMoveBadge`), on the soldier's panel too, and "Free Move" is called over whoever has just earned one. Its `COLOR` is
that of every tile a move for nothing reaches.

**A card's row of pips** is a circle an action and a triangle a reaction, as many as they have a turn (`UnitCard.fill_reactions()`),
hollow once spent; with more than four in all they are drawn smaller to fit (`_fit_pips()`).

**What an attack did** is called over whoever it was done to (`ShotOverlay.flash_results()`, a strike's words from
`Playback.results_of()`): "CRITICAL 13", and on a smaller line under it "Stunned, -2 Armor". Several at once are moved up
clear of each other (`_called`).

## Additional Info

`UnitInfoPrompt`, a HUD node in each combat map, finds whoever the player points at: the unit under the
mouse, the squad panel's card under it, or whoever stands on the gamepad's tile cursor. It offers
`unit_info` (`F` / Y) under their feet, or wherever is first clear of an attack lined up and the bottom of
the HUD (`_place_by_unit()`). Over a shoulder it is always whoever is lined up, wherever the mouse is. It
offers nobody while an action plays out, while a reaction is being decided, over a menu, or once the battle
is over. The mouse finds nobody through the HUD.

**Pointing at a Chosen or a Lord whose aura tells on their enemies** also tints the ground it reaches (the `aura` layer), whoever's they are.

It opens a `UnitInfoScreen`, a `TabbedMenu` with a header over its tabs (whose they are, their stance and
health): **Stats** (`UnitStatsPage`: each stat and what it does, what is left this turn, this battle's
tally, and a character's experience), **Equipment** (`UnitGearPage`: a card a slot) and **Skills** (the roster's own
`SkillsPage`, `read_only`). It is made for each opening and freed as it closes. `UnitInfoScreen.showing` is the
one open: `TurnManager` closes it before the battle report. It stops the game as the pause menu does, and
over a battle with another player does not: there it follows the unit's signals, and closes if it dies or is
lost in the fog of war. Nobody the player is not shown is offered in the first place.

**It shows the same of every unit, whoever's** (the user's, 2026-12-28: another player's were first shown only
as far as the field gives them away). The battle tells each game as much of the other side as of its own
(`Docs/MULTIPLAYER.md`). For the skills and experience another player's `Unit.character` is a copy, read by
`PlayerSquad._enlist()` out of the sheet their unit came with: as they were when the battle began, on no
roster here, and never written to. So the screen works on a copy of it, given what the battle has
earned them since (`UnitInfoScreen._catch_up()`), and `UnitGearPage` leaves a slot empty once the unit no longer
has what was in it. The computer's units are nobody's characters, so have no skills and no experience, only the name and stats of a unit type.

## The Controls tab

`ControlsTab` (`SubTabs`), the pause menu's fourth: a sub-tab for the keyboard and mouse and one for a
controller. Each time the tab comes into view it opens on the one for the device in use
(`InputDevice.gamepad`); it does not change over as the device does while it is open. The rows are data
(`KEYBOARD`, `CONTROLLER`). A `KeyCap` reads an action's keys from the input map and names them by the
player's own keyboard layout, so they never go stale, but which actions are listed, and all of the
controller's buttons, are by hand: **a new control needs a row here as well as in `README.md`.** A page that
does not fit scrolls (`ScrollPage`, which Additional Info uses too): at 1280 x 720 the keyboard's does, its last
rows, the menus' own, under the fold; the controller's fits.

## Probing it

- The mouse, in a window: a pushed event moves no cursor, and a window's viewport reads the system's for
  `get_mouse_position()`. Put the map in a `SubViewport` with `handle_input_locally` and push the events into
  that, which goes by them; the player's own mouse is left alone. Or push them into the root window, where they
  click the HUD and units but `get_mouse_position()` goes on reading the real mouse, and shield the probe from
  that (Gotchas).
- A whole turn by each device in turn, walking, going on overwatch, shooting, throwing, healing and ending it with
  nothing but that device's events, is what shows a control was forgotten.
- `InputDevices` and the pause menu are the root window's, so the gamepad and the Controls tab are probed
  there, with `Input.parse_input_event()`.
- What is shown of another player's unit: play a match between two processes (`Docs/MULTIPLAYER.md`), and
  open a `UnitInfoScreen` on one of `enemies`.

## Known gaps

- With the gamepad, Additional Info is only on the player's own turn, as the tile cursor is.
- With every badge there is on one card its portrait is all but covered (`Portrait`: `Docs/MENUS.md`, "Portraits").
- `AttackPanel` and the row of targets have only just room for each other at 1280 wide: past four targets the row
  goes to a second line, and with the gamepad's two buttons beside it there is none to spare.
- What a shot would do to anyone but its target is not said (a grenade's preview does, and a cleave's).
- `Ctrl` no longer does anything in a battle: the odds' terms, which it showed, are always there.
- The keys cannot be changed; the Controls tab only lists them.
- Six on overwatch next to each other, as they start, have their odds close together when the view is far out.

## Decided without asking

The skills' prompts, their second keys, their green and the arrowhead (2026-12-30). Mark's violet, its icon, its ring and where that is
shown; `-` for an eleventh action, and the bar's third size. Aim's icon, its badge and where that is; `=` for a twelfth, and the bar's fourth size; and
the words for firing first. Unleash's and All Out Attack's icons, the red badge and where it is; Backspace for a thirteenth action, and the bar's fifth size.

The factions' (2026-12-30): the badges, their colours and where they are; the icons; the choice of a Devotion in the caption; the chips for assists and `R`; `\` for a fourteenth action, and the bar's sixth size.

The melee weapons' rows, words, star and icons (`Docs/MELEE.md`). With two guns: that Overwatch and Reload have a button each as well as Shoot; that two melee weapons alike are one
Strike; the drawn icons; the shots left on Shoot's button; and the smaller buttons past eight.

That the row of targets is there while nothing is lined up; every term of the odds being shown always, so with no
key for it; the End Turn button and where it is; the buttons over the bar for actions with nothing to point at;
the arrow keys (`Docs/GAMEPAD.md`). Before those: which icons; the caption, its words and that it says why an action
is greyed out; `F` and Y; the prompt
giving the name and health; squad cards counting as pointing at someone; Additional Info pausing a battle
against the computer; and that all there is to know of another player's unit takes in what it has left this
turn, its tally and its experience.
