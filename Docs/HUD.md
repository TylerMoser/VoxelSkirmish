# The action bar, Additional Info and the Controls tab

How the battle's HUD names what can be done and who is there: the action bar's icons and the words over
them, the Additional Info screen on any unit, and the pause menu's list of controls. The gamepad's own
prompts are `Docs/GAMEPAD.md`'s, the target panel `Docs/SHOOTING.md`'s, the floor selector
`Docs/CUTAWAY.md`'s and the magazine `Docs/AMMO.md`'s.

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
| `strike` | `3-gear/sword` |
| `overwatch` | `8-ui/visible` |
| `reload` | `3-gear/bullet` |
| `hunker_down` | `3-gear/shield` |
| `throw_grenade` | `3-gear/bomb` |
| `use_medkit` | `2-items/medical-kit` |
| `keyboard`, `controller` | `9-media/keyboard`, `1-game/controller` |

**The caption says it in words.** `ActionBar` makes an `ActionCaption` in the HUD, over itself: for the
button under the mouse, else the action that is up. It has the name, `describe(unit)` (what it does and
costs, with the unit's own numbers), and for one that cannot be taken `why_not(unit)`; for one that is up,
with the keyboard in use, the confirming key and `confirm_hint()`. The default action, Move, is up whenever
nothing else is, so it gets only its name unless the mouse is on it. The caption hides while an action
plays out, on anyone else's turn, and while the turn is being ended, whose bar has the same place.

`ActionButton.BUTTON_SIZE` (52) and `ActionBar.GAP` (6) are what keep all eight actions and the d-pad's
arrows clear of the squad panel's four cards at 1280 wide. A ninth action needs them smaller again.

**A new action** needs `icon`, `describe()` and `why_not()`, the last covering every reason
`is_available()` can be false, in the order a player would want to hear them. `too_few_actions()` is the usual
first. A new picture needs `--import` run once.

## Additional Info

`UnitInfoPrompt`, a HUD node in each combat map, finds whoever the player points at: the unit under the
mouse, the squad panel's card under it, or whoever stands on the gamepad's tile cursor. It offers
`unit_info` (`F` / Y) under their feet, or wherever is first clear of the target panel and the bottom of
the HUD (`_place_by_unit()`). It offers nobody while an action plays out, while a reaction is being
decided, over a menu, or once the battle is over. The mouse finds nobody through the HUD.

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
has what was in it. The computer's units are nobody's characters, so have no skills and no experience.

## The Controls tab

`ControlsTab` (`SubTabs`), the pause menu's fourth: a sub-tab for the keyboard and mouse and one for a
controller. Each time the tab comes into view it opens on the one for the device in use
(`InputDevice.gamepad`); it does not change over as the device does while it is open. The rows are data
(`KEYBOARD`, `CONTROLLER`). A `KeyCap` reads an action's keys from the input map and names them by the
player's own keyboard layout, so they never go stale, but which actions are listed, and all of the
controller's buttons, are by hand: **a new control needs a row here as well as in `README.md`.** Each page
fits a 1280 x 720 window; past that it scrolls (`ScrollPage`, which Additional Info uses too).

## Probing it

- The mouse, in a window: a pushed event moves no cursor, and a window's viewport reads the system's for
  `get_mouse_position()`. Put the map in a `SubViewport` with `handle_input_locally` and push the events into
  that, which goes by them; the player's own mouse is left alone.
- `InputDevices` and the pause menu are the root window's, so the gamepad and the Controls tab are probed
  there, with `Input.parse_input_event()`.
- What is shown of another player's unit: play a match between two processes (`Docs/MULTIPLAYER.md`), and
  open a `UnitInfoScreen` on one of `enemies`.

## Known gaps

- With the gamepad, Additional Info is only on the player's own turn, as the tile cursor is.
- Portraits are still colour swatches.
- The keys cannot be changed; the Controls tab only lists them.

## Decided without asking

Which icons; the caption, its words and that it says why an action is greyed out; `F` and Y; the prompt
giving the name and health; squad cards counting as pointing at someone; Additional Info pausing a battle
against the computer; and that all there is to know of another player's unit takes in what it has left this
turn, its tally and its experience.
