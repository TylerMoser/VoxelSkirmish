# Gamepad

The gamepad in full: `InputDevice`, every binding, the `TileCursor` (which the keyboard's arrow keys step
too), the on-screen keyboard (`OnScreenKeyboard`), and the prompts (`ControlHints`, `ButtonGlyph`). It was split out of `CLAUDE.md`, which keeps a summary and the
convention that the game must stay playable with the pad alone (Conventions). A section named here
that is not in this file (Gotchas, Verification, Known gaps, another subsystem's notes) is
`CLAUDE.md`'s.

## How it works

**The gamepad plays everything, and the screen says how.** `InputDevice` (the autoload
`InputDevices`, first of them so it is there when the pause menu's widgets ready) watches every
event in `_input`, paused or not, and sets the static `InputDevice.gamepad` to whichever was touched
last: a pad button, or a stick or trigger past `STICK_THRESHOLD`, for the gamepad; a key, a mouse
button, or the mouse moved `MOUSE_THRESHOLD` pixels in one event (the game moves it itself as it
changes the cursor's shape) for the keyboard and mouse. It hides the mouse while the gamepad is in
use and emits `changed`; everything else reads the static by the class's name, so a probe can still
name them (see Gotchas), and `InputDevice.watch()` connects to the signal. Being last to see `_input`,
it never sees an event another `_input` handled, so new gamepad handling goes in `_unhandled_input`.
The layout is an Xbox controller's (a Steam Deck's), bound in `project.godot` beside the keys: most
actions gained a button (A `confirm_action` and `ui_accept`, B `cancel_action`, `ui_cancel` and
`reaction_continue`, Menu `pause_menu`, View `end_turn`, LB / RB the squad and the targets,
R3 `toggle_grid`, the right stick's x `camera_rotate_*`, the d-pad's up / down
`floor_up` / `floor_down` as PageUp / PageDown, and nothing else: the user's choice, so they change the floor on a
combat map with floors (`FloorSelector`, `Docs/CUTAWAY.md`) and do nothing anywhere else; the zoom actions,
`camera_zoom_*`, had them until the user had them taken off), and the pad has actions of its own: `cursor_*` (the left stick), `next_action` /
`previous_action` (d-pad right / left), `recenter` (L3), `camera_zoom_stick_*` (the right stick's y),
`menu_next_tab` / `menu_previous_tab` (RB / LB), `menu_next_subtab` / `menu_previous_subtab` (RT / LT),
`reaction_fire` / `reaction_next` / `reaction_previous` (A, RB, LB), and the on-screen keyboard's
`keyboard_delete` (X), `keyboard_space` (Y), `keyboard_shift` (L3) and `keyboard_caret_left` /
`keyboard_caret_right` (LB / RB), `ask_assist` (X, `R` on the keyboard: who is to assist the shot lined up), and `unit_info` (Y, `F` on the keyboard; the on-screen keyboard's Y is
only while it is up, when it takes every button). Godot's own `ui_*` already
had the d-pad and the left stick, so the menus' focus moves as with the arrow keys, and the Skills
page's trees, where they scroll, scroll to follow it (`Docs/SKILLS.md`).

Where the mouse points, the gamepad has a pointer of its own. In combat it is the `TileCursor`, which
`ActionController` makes and shows on the player's turn, not busy, with someone selected, and puts on
whoever is selected as the selection changes, the turn starts, or L3 is pressed: the left stick steps
it a tile at a time in eight ways relative to the camera (up the screen is away from it), finding
the tile nearest its height in the next column with one (a tile hidden with what the floor selector
has cut away counts as none, and a cursor left on one as it is cut comes down to the nearest shown in
its column), and the camera follows it: easing after a step,
as the player's own panning does, and gliding to wherever it is put, on the player's turn only
(`Docs/CAMERA.md`). Actions ask
`ActionController.pointed_tile()` (the cursor's tile with the gamepad, the mouse's tile without),
which is how Move previews and walks and Throw Grenade aims; `cursor_moved()` tells the active action
it moved, which is how Shoot and Strike line up the target the cursor reaches, and they snap the
cursor to each target `LB` / `RB` line up. A strike with Charge starts from the target too, and the
cursor stepped off it on to a tile it can be struck from picks that tile. A, being `confirm_action`, already fired, struck, threw,
went on overwatch, hunkered or reloaded; on Move it walks to the cursor, or selects the squad member standing
there. B goes back: from any action to Move, and from Move to none. Switching device tells the active action so
(`UnitAction.pointer_changed()`), which begins it again from the new pointer, unless it has somebody lined up:
they stay lined up, or a nudge of the mouse would undo a choice of target.

A reaction window's buttons (A, LB / RB, B) also answer whether to fire at an enemy before they act (`FirstFire`) and whether to shoot again after a miss (`ShootAgain`), as they do a shield's. While a
Devotion is being chosen LB / RB go through them, as through targets. **An action with a button of its own to say** gives it in `UnitAction.more_hints()`, as Shoot does X while somebody could assist.

**Over a shoulder, and while an attack is filmed, there is no tile to point at** (`Docs/ACTION_CAMERA.md`): the
cursor hides, LB / RB go through the targets, A attacks, B goes back, and picking up the other device changes
nothing but the prompts. The cursor is where it was left when the view comes back, on whoever is selected. **Any
button skips** an attack being filmed, and does nothing else.

**The arrow keys step the same cursor**, for playing without a mouse (`InputDevice.arrows`): the press of one on the
map brings it out on whoever is selected, each step goes one of four ways along the grid, up being whichever is
nearest to away from the camera, and it repeats while held as the stick does; Enter then does at it what A does.
The mouse moved or clicked, or the gamepad, takes pointing back. So **whatever asks where the player points asks
`InputDevice.points_with_cursor()`** (the gamepad or the arrow keys), and only what shows a button, or hides the
mouse, asks `gamepad`; `changed` is emitted for either changing.

The prompts are `ControlHints` panels of rows, a `ButtonGlyph` or two and the words: down the right in
combat (`ActionController._show_hints()`, A's words from the active action's `confirm_hint()`, and a
"Floor" row for the d-pad's up / down on a map with floors, and "Additional info" for Y while the cursor is on
someone, `ActionController.unit_under_cursor()`; over a shoulder only the rows that still do something) and along the bottom of every `TabbedMenu` (`_gamepad_hints()`), shown only
with the gamepad. A menu's row is compact (`ControlHints.new(false, true)`), as its frame leaves it a
strip only 3.8% of the window high under it (`TabbedMenu.MARGIN`), 27 px at the least, a window 720
high: its glyphs are drawn 20 px high rather than 24 (`ButtonGlyph`'s height scales its pills, its
letters and the d-pad's arms, the edge staying 2 px), its words 14 px rather than 15, outlined in the
box's colour, as it has no box, and it is centred in the strip, clear of the frame and the window's
edge by 3.7 px at 720 (anchored at the strip's middle, growing every way, as `_collapse()` keeps it).
Done at the user's request, as the box ran over the frame's edge once the frame grew; the sizes, the
outline and dropping the box were not asked about.

A menu's A words come from the focused control: its own `gamepad_hint(focused)` if it
has one (a `SkillButton`: "Hold: Learn" while learnable, else nothing), else the first ancestor's that
says something (`ItemBrowser`'s action), else the text on a button A presses, and nothing on a
toggle the focus alone selects. What a button does whatever has the focus is the open tab's `more_hints()`, as the right stick turning the model
on a Details page (`CharacterBrowser`, `RecolorPage`). Elsewhere the HUD swaps a key for a glyph: the button that makes an attack
or confirms an action (`ConfirmButton`) and the tick of a medkit, a Stabilize, a mark, a debt or a hand lent have an A, the row of targets LB and RB, the action
bar d-pad arrows at its ends in place of its numbers, the Additional Info prompt's `F` becomes a Y, and a reaction window picks out one
prompt with an A (`Reactions._focus`, or `ShieldReactions._focus` for shields and parries, first in squad order, moved by LB / RB, through both of someone's two) instead of numbering
them all. Decided without asking the user: the Xbox layout and
its labels; the d-pad choosing actions rather than moving the cursor (its up / down, which zoomed,
are the floor selector's alone since, at the user's asking); B going back to Move rather than to no action, as
Esc does since; the arrow keys' cursor; A on a squad member
with Move up selecting them; LB / RB, not the d-pad, moving a reaction's pick; and the cursor's marker, a pyramid bobbing over the tile, over a unit's head when
one stands there.

### The on-screen keyboard

**Every `TextEntry` has it, so every place the game asks for text does**, with nothing to do there: the
player's name, a roster's and a character's, a host's address, and any dialog or page to come, over a
battle too. A on an entry opens it (`TextEntry.open_keyboard()`); `TextEntry.start()`, which
pages and dialogs that are there to be typed into call, opens it at once with the gamepad in use. A
plain `LineEdit` would leave the pad with nothing to type with: never use one. A `TextArea`, for more than a
line, has it as well (below).

**The entry keeps the focus.** The keys are drawn, not buttons: `OnScreenKeyboard` holds a place on them
of its own (`_cell`), and while it is up the entry hands it every gamepad event from `_gui_input`
(`take()`) and accepts it, so nothing moves the focus, changes tab or closes the menu behind. So the
caret and the selection show, a dialog's own focus is never touched, and a real key pressed is typed
where the caret is. It edits through the entry (`put()`, `erase_back()`, `step_caret()`), which emits
`text_changed` as typing does. As with a real keyboard, everything is selected as it opens, so the
first letter replaces a suggested name; LB or RB first keeps it, to be added to.

A line being typed in keeps up and down to itself, which would leave a pad or a keyboard with no way on from one in the middle of a page:
`ColorEditor._on_code_input()` has them lead out of it.

The d-pad or left stick moves over the keys, going round at the edges and repeating while held, as X and
LB / RB do, at the `TileCursor`'s rate; A types; Y is a space, X deletes, L3 is Shift. Menu is Done:
it closes the keyboard and emits the entry's `text_submitted`, as Enter does, so it names, hires or
renames at once, and is refused while the line is blank and someone is waiting for it. B closes the
keyboard alone, what was typed kept; a second B is the dialog's. The wide keys do the same as the
buttons drawn on them. A letter beginning a word is offered as a capital, and Shift changes the next
one alone. An entry with `allowed` set has every other key greyed out, and its letters in whichever
case it takes, and an entry that takes a colon, as an address with a port does, has it where the
apostrophe is.

**In a `TextArea`** (a roster's or a character's lore) it has more, since several paragraphs are written there:
a **New Line** key beside a narrower Space, and RT for it (`keyboard_new_line`; a trigger pulled is many events,
so it counts once until it is let go); the right stick as well as LB / RB moves the caret, up and down its rows too
(`keyboard_caret_up` / `keyboard_caret_down`); and Shift gives the digits' row the marks prose wants, `! ? " : ; ( ) & / *`
(`MARKS`). Capitals are offered at the start of a sentence, not of each word: each entry says when with
`wants_capital()`. Nothing is selected as it opens, or the first letter would replace the lot; the caret goes to the end
the first time, and after that is where it was left. Done only closes it. Such a box may be too tall for the keyboard to
miss: it then lies wherever it covers less, and the box keeps its text clear of it (`TextArea.make_room()`, by its
margins). Without the keyboard up, up and down scroll the box, and move on once there is no more to see that way.
The keyboard holds either as a `Control`, a `LineEdit` and a `TextEdit` having no class in common: what it calls
(`put()`, `erase_back()`, `step_caret()`, `wants_capital()`, `can_finish()`, `finish()`, `close_keyboard()`, `allowed`) both must have.

It is a `CanvasLayer` (110, over the menus' 100) made as a child of its entry, so it goes when the page
or dialog does and is paused only if they are. It lies along the bottom of the window, or along the
top when the entry is low enough to be covered. It has prompts of its own, and `TabbedMenu` puts its row
away meanwhile (`OnScreenKeyboard.showing`), as anything else with prompts and a `TextEntry` would have
to. The keyboard or the mouse being touched closes it (`InputDevice.changed`). Decided without asking the
user: the layout and the buttons; its opening by itself; Done accepting the whole dialog; capitals.

## Probing it

The gamepad is probed headless: `Input.parse_input_event()` of an `InputEventJoypadButton` (press,
a frame or two, release) or an `InputEventJoypadMotion` (an axis value, then 0 to let go) reaches the
game, the menus' focus included, as a key does, and switches `InputDevice.gamepad` on as a real pad
would; `InputDevice.use_gamepad(true)` switches it without an event. A stick held for a while steps
the tile cursor (`ActionController.cursor`, `current()`) on its repeat; `cursor.snap_to(tile)` puts
it anywhere. Read the prompts off the `ControlHints` panels (`ctrl.hints`, a
menu's `_hints`): each row is an `HBoxContainer` whose last child is the words' `Label`. Hold a
`SkillButton` by pressing A on it and waiting past 2 s before letting go. The on-screen keyboard is
`OnScreenKeyboard.showing`, null when it is not up; set its `_cell` (a column and a row of `ROWS`, the
wide keys the row under them) and press A, or press the d-pad there. A `--script` probe reaches it with
`load("res://Scripts/UI/OnScreenKeyboard.gd").showing`. To see the glyphs and the
cursor, render in a window as for any frame.

## Known gaps

- The on-screen keyboard has the letters A to Z, digits, a space and `' , . -`, with ten more marks in a `TextArea`: no
  accented letters nor other marks, though a real keyboard can type them. It is always laid out as QWERTY. It cannot be
  clicked: touching the mouse closes it.
- The gamepad's buttons are drawn and named as an Xbox controller's (a Steam Deck's), whatever pad is
  plugged in: a PlayStation or Nintendo pad works, as the same buttons by place, but its prompts name
  the Xbox ones. Nothing can be rebound, from the pad or the keyboard, and there is no rumble. It has
  only been driven by simulated input (`Input.parse_input_event()`), never a real pad or a Deck.
- The tile cursor steps whole tiles, and never on to one more than `HIGHEST_STEP` (4) cells above the
  one it is on: a tile atop a taller stack than that, which no map has, would be the mouse's alone.
  The move path is
  drawn only a shade bluer than the range round it, with the pad as with the mouse.
- With the gamepad a reaction window's prompts lose their numbers (one has an A, the others none), so
  the numbers' order is not shown, and the combat prompts' ten rows (eleven on a map with floors, seven over a
  shoulder) are a tall column: a player who knows the pad has no way to hide them.
- LT and RT do nothing in a battle. The arrow keys' cursor goes four ways, not the stick's eight.
- The d-pad's up / down do nothing on a combat map without floors; the camera
  zooms on the right stick alone, smoothly, with no step at a time on the pad.
- A menu's row of prompts is small, its glyphs' letters 11 px and Menu's and View's 9, and it fits
  under the frame only while `TabbedMenu.MARGIN.y` leaves 20 px or more there: a frame grown further,
  or rows of prompts made taller, would run them over its edge again.
