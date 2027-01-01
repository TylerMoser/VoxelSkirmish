# Menus

Everything outside a battle, in full: the main menu and its pages, rosters and how they are saved,
hiring and the shop, starting and leaving a battle, and the player's settings. `CLAUDE.md` keeps a
summary and the rules a change must keep. Characters, equipment and items are `Docs/ROSTER.md`'s, the
Skills page `Docs/SKILLS.md`'s, the pad's bindings and prompts `Docs/GAMEPAD.md`'s.

## How it works

### The main menu

`Scenes/MainMenu.tscn` is the main scene: a `CanvasLayer` with `MainMenu.gd`, a `TabbedMenu` like the
pause menu, so it has its frame, tabs, sub-tab buttons and gamepad prompts. The pages are in
`Scripts/UI/MainMenu/`:

| Page | What it is |
|---|---|
| `NamePage` | Asks for the player's name; the first page while `Settings.player_name` is empty |
| `HomePage` | **Rejoin Match** first, while there is one to go back to (`Campaign.can_rejoin()`), Host Match, Join Match, Roster Management, Settings, Exit Game (which quits at once: nothing is unsaved) |
| `RosterListPage` | The rosters down the left, the one pointed at summed up on the right. Roster Management, with **+ Create Roster** under the list, and the choice of a roster to host or join with, where one with nobody on it is greyed out and having none says to make one first |
| `FactionPage` | The factions (`Campaign.FACTIONS`) down the left, the selected one's description and **Create Roster** on the right |
| `CharactersTab`, `HireTab`, `ShopTab`, `LoreTab` | Edit Roster: the open roster as four tabs. Along the bottom of Characters, **Rename** and **Dismiss Character** for whoever is selected, **Rename** and **Delete Roster** |
| `SquadPage` | Who fights, up to `Campaign.SQUAD_SIZE`; passed over when everyone can go and nobody is hurt (`Character.is_hurt()`), so that the hurt can be left at home. Its footer names those ticked who are dying |
| `HostPage` | This computer's address, the `LoadingWheel` and **Start vs Enemy AI** until someone joins; then their name, **Start Battle** and **Turn Them Away**. Over them **Fog of War** (`FogSwitch`), on or off for either kind of battle |
| `JoinPage` | A box for the host's address, the last one joined in it to start with, and **Join**; then how that is going, or why it came to nothing. On a dedicated server the first to join has the host's **Fog of War**, **Start Battle** and **Turn Them Away**. Anyone else is told whether the fog is on |
| `RejoinPage` | Going back to a match the game went down in the middle of |
| `SettingsPage` | A row for each of `Settings` |

`MainMenu` decides what leads where: a page only says with a signal what was chosen. It keeps a trail
of the callables that showed each page. `_go(show)` adds one, `_go_instead()` replaces the last (a
roster just made takes its faction page's place, so Back goes to the list) and `_go_back()` shows the
one before. Pages are built afresh each time, so none holds state or shows anything stale; each has a
`focus_selection()` saying what takes the keyboard. The Back button, Esc and B go back, and on the
first page Esc and B ask whether to exit. The pad's Menu button does nothing here, but `MainMenu` takes
`pause_menu` as well as `cancel_action`, or the pause menu, an autoload and so asked after it, would
open over it.

**A match belongs to its page.** The host and join pages have a match under way (`MainMenu._in_match`),
which `_show()` leaves as any other page takes their place. They follow `Campaign.client`, a
`MatchClient`, through its `changed` signal and never the server. `Docs/MULTIPLAYER.md` has the rest.

**Dialogs.** `MenuDialog` is a question over any `TabbedMenu`, the pause menu included
(`show_dialog()`): a name to type (`ask_for()`), or a yes or no. A yes or no starts on Cancel, so a
stray Enter or A never does what cannot be undone. `confirmed` comes after it has closed and given the
focus back to what had it; whatever then removes that control has to put the focus somewhere itself,
or the pad and the arrow keys are left with nothing to move from (dismissing the last character gives
it to the tabs).

**Typing.** Every line the player types is a `TextEntry`, never a plain `LineEdit`: that is what gives
it the gamepad's on-screen keyboard, wherever it is (`Docs/GAMEPAD.md`, "The on-screen keyboard").
`start()` it where typing is what the page or dialog is for. One that takes only some characters says
which in `allowed`, for the keyboard to grey out the rest, and tidies what a real keyboard types itself
(`JoinPage`). More than a line is a `TextArea`, never a plain `TextEdit`, for the same reason and more: a
`TextEdit` keeps Tab and the arrow keys for itself, so nothing but the mouse could leave it. In a
`TextArea` Tab moves on, Esc goes back to the tabs it is under (a second Esc is the menu's), and so does up
from its very beginning. With `editable` false it is there to be read, and the arrow and page keys scroll it.

`MenuStyle` holds the colours, boxes, buttons and labels the pages share.

### Rosters

A `Roster` is its characters, inventory, gold, `Faction`, name and id. `Campaign.rosters` is all of
them and `Campaign.roster` the open one; `Campaign.inventory` and `gold` are the open one's. A
`Faction` (`Resources/Factions/`) has a name, a description, the tree it `teaches` and its `recruits`, the unit types it can
hire (`Resources/Recruits/<Faction>/`), each a `Character` whose `hire_cost` is its price, 15 to 50. `Docs/FACTIONS.md` has
every one, with its stats and skills. **Hiring**
(`Campaign.hire()`) copies the type (`Character.hire()`), remembers it as `unit_type` and gives the
copy a colour nobody on the roster has while there is one. **The shop** sells one of everything in
`Resources/ShopStock.tres` and never runs out: `Campaign.buy()` at `Item.price`, `sell()` at
`Item.sale_price()`, half, rounded down. Both are held for (`HoldButton`, in a `PurchaseBar`).

**Letting go.** `Campaign.dismiss()` sends a character away for nothing, their gear back to the
inventory as a death's is (`lose()`). `Campaign.delete_roster()` deletes a roster and its file, and the
menu goes back to the list; it changes nothing if the file cannot be deleted, as the roster would be
back at the next launch. Both refuse during a battle, and both are only reached through a dialog. They
are on the Characters tab rather than the list of rosters, where the one summed up follows the mouse,
so a click on a button beside it could meet another roster than the one meant.

**Lore** (the user's, 2026-12-31). The player writes what they like about each roster (`Roster.lore`, on the
**Lore** tab, `LoreTab`) and each character on it (`Character.lore`, on their **Lore** page, `LorePage`, beside
Skills), both in a `LoreBox`, a `TextArea` that knows whose it is showing. There is no limit to it and
no button to save it: each letter goes to `Campaign.write_lore()`, which writes the roster to disk within
`LORE_SAVE_DELAY` (2 s), and before another roster is opened or the game closes, so a crash costs two seconds of writing. A
`TextEdit` says it has changed only as the frame ends, so the box also looks before it shows somebody else and as it
leaves the tree. During a battle it can be read on the pause menu's Roster tab and not written: the
roster is not saved then. It is written by `RosterStore` alone, never in what `write_character()` gives a
match's server, so no opponent is sent it. It goes with a character who dies or is dismissed; dismissing says so.

**Saving.** `Campaign` saves the open roster after every change made between battles, and as a battle
ends. `RosterStore` writes `user://rosters/<id>.json`, naming resources by path, so a changed stat or
price reaches rosters already saved. So never move or rename a faction, recruit, item or skill source
once in play: a roster naming one that is gone loses that part of it, with a warning. A file that
cannot be read is left where it is and out of the list. Raise `RosterStore.VERSION` if the shape
changes, and read the old one. A new property that is a character's or a roster's own, not its type's,
has to be both written and read there.

### Battles

`Campaign.start_battle(map, chosen, fog)` changes to the map, `fog` as the host's page had it
(`Docs/FOG.md`); `Campaign.squad()` is then those chosen.
`TurnManager` awaits the banner, then the battle report being closed, and calls `Campaign.end_battle()`,
which goes back to the main menu. **Forfeit Match**, on the pause menu's System tab, asks and then calls
`Campaign.forfeit_battle()`, which tells the battle's server; once it answers, the `TurnManager` stops
the battle there (its `outcome` is `FORFEITED`), shows the report and calls `Campaign.leave_battle()`: no
victory gold and none of the experience for surviving, though what was earned on the way is kept. However the map goes, `TurnManager._exit_tree()` calls
`Campaign.settle_battle()`, which gives everybody on the roster half their health back (`Docs/DYING.md`) and saves, so closing the game mid-battle keeps
its losses as forfeiting does. Against the computer nothing is written to disk before then; in a battle
with another player every loss is, as it happens (`Docs/MULTIPLAYER.md`, "What is saved, and when").

Over a battle with another player the pause menu and the report do not stop the game
(`TabbedMenu._stops_game()`), and the System tab says so.

Against the computer a battle is with one of each unit type of a faction drawn at random (`Campaign._field_faction()`,
`Docs/FACTIONS.md`).

A map opened on its own (from the editor, or a probe) is fought by `StartingRoster.tres`, one of each of the Freemen's types, which has no
id and so is never saved, and stays open once the battle is over and its report closed.

### The battle report

After every battle, won, lost or forfeited, and before the main menu: how it went, the enemies downed
and the turns it took; a row for each squad member with whether they lived,
damage taken and health left, damage dealt, how many they downed, whether they are dead, down or dying and with what health they will go into the next battle, and the experience earned, with any skill point it
came to; and the gold from coins, kills (if a skill paid for any), the victory and the survivors' skills, the total, and what the roster
has now. Two scripts:

- **`BattleReport`** (`Scripts/Combat/`) is the tally, one for each side, kept by the `Battle` as it
  settles each thing (`_hit()`, `_earn()`, `_order_throw()`, `_pay_for()`, `_end()`) and sent, as plain values, in
  its last message. It holds a `Fighter` for each unit, the dead included. Damage
  is health really lost: what a killing blow had to spare does not count, healing takes nothing back
  off, and hurting one's own side is damage taken by them and dealt by nobody.
- **`BattleReportScreen`** (`Scripts/UI/`) shows it: a `TabbedMenu` with one tab, over the battlefield,
  which stays paused under it. Continue has the keyboard and keeps it; Esc, B and Menu close it too. It
  does not call the base's `_unhandled_input()`, whose tab keys would take the focus off Continue.

A new way to earn gold in battle has to be added to the report as well, or its total falls short of what
the roster gained: a sum on `BattleReport`, in `total_gold()` and `facts()` / `told()`, set in `Battle`
where the side's `purse` is paid, and a figure in `_gold_line()`. The roster is not saved until the report
is closed (`settle_battle()`, as the map goes), nor if the game is killed on it; closing the window saves
it.

### Settings

The autoload `Settings` keeps the name, resolution, full screen, the two cameras, blood, lamp lights and
volumes in `user://settings.cfg`, written as each changes. It is before `PauseMenu` and `Campaign`. The cameras,
blood and lamp lights stay the statics battles read (`CameraDirector.targeting` and `often`, `Blood.enabled`,
`Lamps.area_lights`); it sets them as the game starts. **Targeting Camera** is on or off, and **Action Cameras** how
many attacks are filmed, from none to all (`Docs/ACTION_CAMERA.md`): the user's, 2026-12-28, switched off separately.
They are on the pause menu's **System** tab too, a button each that goes on to the next choice (`SystemTab`): each
attack asks after them afresh, so unlike blood and lamp lights they can change during a battle. The resolution is the window's size. Godot's full screen is always the desktop's own
resolution, so there it is `scaling_3d_scale`: how finely the battle is drawn, the menus and HUD
staying sharp. A headless run, `--write-movie` and the editor's Game tab never have their window
changed, and one opened with `--resolution` keeps its size until a setting is changed. The volumes are the
audio buses' own (`SoundBuses`, `Docs/SOUND.md`), a `VolumeSlider` each, which the pause menu's **Sound** tab
(`SoundTab`) has as well, being wanted during a battle. Every row has to fit a window 720 high, and just does
(`SettingsPage.ROW_HEIGHT`, `ROW_GAP`): one more needs them smaller, or the page to scroll.

## Recipes

- **A page:** a `Control` in `Scripts/UI/MainMenu/`, named by its title in `_init()`, with a
  `focus_selection()` and signals for what is chosen; a `_show_...()` in `MainMenu` that builds it,
  connects it and calls `_show([page])`; and a `_go.bind(...)` wherever leads to it. Import once, for its
  `class_name`.
- **A unit type:** a `Character` `.tres` in `Resources/Recruits/<Faction>/` with a `hire_cost`, its stats and both its trees
  (`Docs/FACTIONS.md`, "Recipes"), in its faction's `recruits`, in the order it is to be shown. Its `figure` is the baked scene
  its units wear in battle (`characters/README.md`), the grey figure if empty. Whatever is equipped in it, every hire comes
  with.
- **A faction:** a `Faction` `.tres`, in `Campaign.FACTIONS`.
- **Something to sell:** its `price`, and a stack of it in `Resources/ShopStock.tres`.
- **A setting:** a property of `Settings` whose setter saves it, a line each in its `_load()` and
  `_save()`, and a row in `SettingsPage` (`_add_switch()` for one with two ways to be).
- **Something more in the battle report:** what a fighter did is a property of `BattleReport.Fighter`,
  sent by its `facts()` and read by `told()`, filled in by `Battle`, and a column in `BattleReportScreen`
  (`COLUMNS`, and a `_cell()` in `_row()`).
- **Another map to fight on:** nothing chooses between maps; `MainMenu.BATTLE` is the one.

## Probing it

- **Redirect the user folder**, or a probe reads and writes the player's own rosters and settings: set
  `APPDATA` to a scratch folder in the same command (it does not last from one shell call to the next).
  Set `Settings.player_name` first, or the menu opens on the name page.
- **Drive pages in a window** (`CLAUDE.md`, "Headless quirks"): a `--script` probe that changes to
  `MainMenu.tscn`, finds buttons by their text (a `HoldButton`'s is its `caption`, and `text` is empty)
  and clicks them, presses keys or the pad's buttons with `root.push_input(event, true)`. Send a mouse
  motion before each click, and hold a `HoldButton` for more than its 2 seconds of frames.
- **Shut the player's own mouse out**: moving over the window it lets go of a button the probe is
  holding, which looks like a hold that failed. `DisplayServer.window_set_input_event_callback(func(_e):
  pass)` does it (`push_input()` still gets in). Set that, `root.unfocusable` and a `root.position` off
  the screen after a frame or two: in `_initialize()` they do not hold.
- The resolution's list (a `PopupMenu`) is the exception: it closes its selection without the window's
  focus, and reads the d-pad from `Input`, so it needs a focusable window and
  `Input.parse_input_event()`.
- Read the focus (`root.gui_get_focus_owner()`) after anything that removes a control: none at all is a
  pad left stranded.

- **The battle report:** call `Campaign.forfeit_battle()`, or fight a battle out through the actions; a
  `Unit` hurt from outside changes only what is shown, never the battle. A probe that waits for the main
  menu after a battle has to press Continue first. The tallies are
  `Campaign._server.battle.sides[side].report`, and what the screen was given `Campaign.client.result`.

- **Lore:** a `LoreBox` is a page's `_box`. Type into it with key events that have a `unicode`; its `text` set by
  a script says nothing until `_keep()`. Whether its caret shows needs a window with the focus, or
  `box.notification(NOTIFICATION_WM_WINDOW_FOCUS_IN)`.

## Known gaps

- A dead character's lore is gone with them: nothing keeps a record of the fallen. A roster's own lore cannot be read
  during a battle, only its characters'.
- Players find each other by address, not by a code, until Epic's services (`Docs/MULTIPLAYER.md`).
- A roster that has lost everyone, with less gold than its faction's cheapest unit type (15 or 20) and nothing to sell, can never hire again: it can
  only be deleted. Neither that nor dismissing someone can be undone.
- There are ten colours to tell characters apart by; from the eleventh on a roster they repeat.
- **Save** and **Load** on the pause menu are still greyed out; rosters save themselves.

## Decided with the user (2026-12-26)

A new roster is empty with 100 gold; hires are faction unit types, as many as wanted, at 20 gold (each type's own price since 2026-12-30);
the shop is unlimited; losses, experience and gold carry over from a battle against the AI and wounds
heal (by half, since 2026-12-31: `Docs/DYING.md`); the player picks up to four; names are typed over a default and can be changed; a battle ends
at the main menu and can be forfeited. Then (2026-12-27): Exit Game at the bottom of the home page; rosters
deleted and characters dismissed, each with a dialog to be sure; and an on-screen keyboard for the
gamepad that works wherever something is typed.

## Decided without asking

Health and dying shown in the strip of characters (`CharacterButton`) only for the hurt; the Details page's Dying, with what it means, beside its list and not in it, which has no room for a row more at 1280 by 720 (2026-12-31).

Of lore, which the user asked for as a box to write several paragraphs in, for each roster and each character: where
the two are; that it is plain text, without limit, saved as it is written; that it is only read during a battle; and
that opponents are not sent it.

Esc on the first page asks whether to exit, though Exit Game does not; closing the game mid-battle
counts as forfeiting; codes, once there are any, leave out I, L, O, 0 and 1, which are easily misread; a
roster with nobody on it cannot be taken to a match; dismissing someone pays nothing back but keeps their
gear; and where the two buttons for it are.

Of the battle report, which the user left to be judged (they asked for each character's experience and
damage taken, and the coins): everything else on it; that it is shown after a forfeit as well, since
losses, used grenades and coins are kept then too; and that it lists only those who fought.
