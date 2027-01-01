# Making a character in this style

How the dwarves are made, as rules and steps for the next ones: from the notes, scripts and rig code of the branch the first
one came from, and from making all twelve and putting them in this game (2026-12-31). `RIG.md` has the rig itself.

## The style in short

- **A painted miniature, in voxels.** Full colour, a material to each part (plate, cloth, mail, leather, fur), small trims
  and ornaments. The dwarf was made from a picture of a real painted miniature.
- **Everything is drawn straight on the grid.** Nothing in the `.vox` is tilted or stepped to look tilted. What should
  slant or swing (a shoulder plate, a flared skirt, an ornament) is a straight box on a bone of its own, and the rig turns it.
  That is most of what sets these apart from the grey figure.
- **Broad, with one big thing to know it by.** The Guardian has his ram horns, and his braid from in front.
- **Parts stand out from each other by a voxel.** A buckle, a nose guard or a skirt hem is one voxel proud of what is behind
  it, so it catches light and shadow.

## Limits to draw within

| Limit | Why |
|---|---|
| At most **32 voxels tall** | A unit fills two cells of 16 voxels, and a figure voxel is the size of the level's (0.0625) |
| At most **62 voxels** along any side | `VoxelShape.WIDEST` |
| At most **254 colours**, never place 255 | 255 is the game's blood. `vox.py` refuses to write it |
| **One model** in the file, facing **-y**, in a **T-pose** with straight arms | What the rig reads |
| Details no finer than a voxel or two of strong contrast | In play a voxel is 1.5 to 2 pixels, about 5 zoomed all the way in; finer things flicker |
| **Empty hands** | The game puts the weapon in them. A new weapon is a `.vox` of its own |

**Faces and backs are both seen from close to**: the camera goes over a unit's shoulder as an attack is lined up, and in on
kills (`Docs/ACTION_CAMERA.md`). Lining a shot up, the player mostly sees the back of the helmet and what is on it.

## The dwarf's body

**Keep these proportions for every dwarf** and the same joints, turns and animations fit. Sizes in voxels; z is the height, 0 the floor.

| Height (z) | Part | Size |
|---|---|---|
| 0 | Soles | 4 wide, the toes 3 ahead of the leg |
| 1-3 | Boots and shins | each leg 4 across, 3 deep, a voxel between the two |
| 4-6 | Thighs, hidden under the skirt | the same |
| 7-9 | Hips, under the top of the skirt | skirt 13 wide, 8 deep |
| 3-6 | The skirt's hem | 15 wide, a voxel further out than the skirt |
| 10-11 | Belt | 13 wide, 8 deep |
| 12-13 | Belly | 13 wide, 8 deep |
| 14-15 | Chest | 11 wide, 8 deep |
| 16 | Collar | 9 wide |
| 13-17 | Arms, straight out | 3 by 3, 5 by 5 at the elbow; upper arm to 11 from the middle, forearm to 15, fist to 17 |
| 16-19 | Shoulder plates | over the inner half of the upper arm |
| 17-25 | Head and helmet | 7 by 7, the face or mask a voxel ahead |
| 26 up | Ornaments, a crest | up to z 31 |

- **Short legs make him a dwarf.** His thigh and shin were first 4 voxels each, and were cut to 3 so that he reads as one.
- **Draw the legs and hips whole under the skirt.** They show as soon as he runs or kneels.
- **The arms are longer than they look right.** The forearm has a voxel extra, to hold a rifle clear of the belly.

For people rather than dwarves there is the Freemen's body, below. A new body needs joints of its own (`RIG.md`).

## Drawing it

**Shapes**

- Build from boxes, then **take the corners off**: remove the four upright edges of the belt, belly, chest, helmet and
  elbows. It is all the rounding a body this size needs.
- **Helmets step in** over their top two or three rows to make a dome.
- **Widen by whole voxels**: a hem one voxel wider than the skirt over it, with the slant between left to the rig.
- **Keep it the same left and right**, apart from what is meant to be on one side. The generator checks this and stops on a
  stray voxel.
- **Parts that would hang together go on together.** Each separate flap or plate needs a bone, so decide early
  which ones move.

**Colours**

- **Pick colours as they look in full light.** The game's sun, sky and shadows do the shading.
- **Two to four shades a material**: the base, a lighter one for top edges and rivets, a darker one for undersides and gaps.
  The dwarves' gold is `(202, 146, 64)`, `(234, 193, 109)` and `(142, 98, 44)`.
- **Only colours of the faction's palette**, the same thing always in the same row (`PALETTE.md`). Writing a model stops at any other.
- **Few materials, repeated.** The dwarf is white plate, dark green cloth, gold trim, dark leather and grey mail, and each
  of them turns up in several places.
- **Rim plates with gold or a light edge.** It is what makes one plate read apart from the next.
- **Keep large parts off red.** Blood barely shows on it (`Docs/BLOOD.md`).
- A colour given MagicaVoxel's Glass or Emit material is see-through, or glows at dusk and at night, on a figure too.

**Patterns that worked**, in `make_dwarf_c.py` to copy unless it says otherwise:

| Pattern | How | Where |
|---|---|---|
| Scale mail | rows two voxels tall, a light row over a row of alternating dark and mid, each row shifted by one | `_scale()` |
| Layered plate | two or three stacked plates, each a voxel shorter, gold on the outer edge | the pauldrons in `_arms()` |
| A face in a hood or mask | drawn row by row; eyes one or two voxels each, a nose a voxel out | `_head()` |
| A buckle | a gold ring, the dark belt through its middle, a voxel out | `_torso()` |
| Braided hair | two shades crossing down it row by row, gold bands round it | `braided()` in `Beards/make_beards.py` |
| Curled horns | a coil of thick rounds seen from the side, a ridge in a darker shade every few, dark tips | `ram()` in `Helmets/make_helmets.py` |

## Making one, step by step

1. **Choose a reference**, a painted miniature or a drawing. Note its one big feature, its materials and what slants or swings.
2. **Measure it** against the body table and round to whole voxels. Where the two disagree, keep the skeleton and change the
   costume.
3. **Write a generator**, `MagicaVoxel/Characters/<Name>/make_<name>.py`. For a dwarf, start from `DwarfGuardian/make_dwarf_guardian.py`
   ("Another dwarf", below). For anyone else, copy `DwarfC/make_dwarf_c.py` and redraw it.
4. **Name the bone of every voxel as you draw it**: `m.put(bone, x0, x1, y0, y1, z0, z1, color)`. The `--bones` file made
   from this is what later proves the rig right.
5. **Run it**: `python make_<name>.py`. It needs Python 3 with Pillow and writes the `.vox` and `Preview.png`, the model from
   all four sides.
6. **Write its layout** in `VoxelRig.gd`: joints, regions, its own bones and how each moves (`RIG.md`). A dwarf's
   is made `"from"` `DWARF` and says only what differs.
7. **Put it in the game**: `python MagicaVoxel/Characters/_tools/build.py <Name>`, from the git root (`README.md`). It draws, imports, bakes
   and checks the model and writes `Poses.png`. From here on this is the only command a change needs. Its portraits in the menus and in battle are
   taken of it as the game runs, so there is nothing more to draw; they are framed by every bone under `Head`, so whatever is worn on the head
   has to hang from it.
8. **Check it**, as below, and go round again.

**A generator writes over its `.vox`.** To touch a model up by hand in MagicaVoxel, save it under another name, or stop using its
generator from then on. A model drawn wholly by hand works as well; it only has no `--bones` file to check against.

## Another dwarf

The body, legs, arms and rig are shared, so a new dwarf is his beard, his helmet and whatever sets his unit type apart.

1. **Ask the user** which beard and helmet, from `Beards/Beards.png` and `Helmets/Helmets.png`.
2. **Copy `DwarfGuildgunner/make_dwarf_guildgunner.py`**, or the Guardian's for one with plate. Clothes are in
   `Initiates/make_initiates.py` and those after it, beards and helmets in their folders. `dwarves.finish()` writes him in the
   palette.
3. **Have his layout worked out**: `dwarves.layout()` finds the regions from the drawing, and `--layout` prints them for
   `VoxelRig.gd`. It needs the joint and the turn of his horns, which for a helmet of `Helmets/` are here:

   ```bash
   python MagicaVoxel/Characters/Helmets/make_helmets.py --layout goat    # or ram bull antlers wings crest crown lamp
   ```

   ```gdscript
   const DWARF_BREAKER := {
   	"from": [DWARF, DWARF_BEARD],
   	# "joints", "regions" and "turns" as printed, and "extra_bones" if it prints any
   }
   ```

   `DWARF_BEARD` does for all eight beards. Take it out for a dwarf with none.
4. **List it in `LAYOUTS`**, then build and check him like any other model.

Known from the comparisons, to look at first: beards 4 and 8 are in the way of the front hand as he aims; the bull horns and
wings meet a raised hand; antlers, crest, crown and lamp push him furthest back behind cover, about 0.4 of a tile.

## Checking a model

`build.py` has already checked that every voxel is on the bone it was drawn for, and `Poses.png` shows the poses that go wrong
most easily. For a new shape, from `vcom/`, once it is baked: `$T` is the full path of `MagicaVoxel/Characters/_tools`, and `$G` is Godot, as in `CLAUDE.md`.

```bash
# How far it goes into the floor, and into cover, in every animation. Always with the grey figure to compare.
"$G" --headless --path . --script $T/measure_clips.gd -- Character_Bigger &
"$G" --headless --path . --script $T/measure_clips.gd -- DwarfGuardian & wait

# How far its own parts go through each other in every animation, in four shares side by side.
for i in 0 1 2 3; do "$G" --headless --path . --script $T/check_overlaps.gd -- DwarfGuardian $i 4 & done; wait

# Driven as the game drives it, a shield on its arm: what goes into the shield, and whether what hangs jerks.
"$G" --headless --path . --fixed-fps 60 --script $T/check_live.gd -- DwarfGuardian tower warhammer

# Beside the others, for size and style. Opens a window.
"$G" --path . --resolution 1280x440 --script $T/lineup.gd -- <out folder> Character_Bigger Freeknight DwarfGuardian

# Its animations as pictures. Opens a window.
"$G" --path . --script res://Scripts/Characters/PreviewAnimations.gd --resolution 360x400 -- stand_rifle run_rifle aim_rifle crouch_rifle wall_rifle hunker_rifle strike_warhammer cheer_rifle --scene res://Scenes/DwarfGuardian.tscn --out <out folder>
```

What to look for:

- **Hands and the gun** outside the body and the head, and both hands on the weapon.
- **The run, seen from the side:** legs not coming through the skirt.
- **The kneel and the hunker:** skirt and hems not in the floor. Up to a voxel cannot be seen.
- **`wall_`, `crouch_` and `hunker_` animations:** nothing past the face of the cover but a gun. `stands_back` in the layout sees
  to it (`RIG.md`); what it costs is how far the figure sticks out of the back of its tile.
- **The cheer, the throw and drawing a weapon:** raised fists and shoulder plates clear of anything on the helmet.
- **Both shields, raised and planted**, over a gun and a blade: horns and beard behind them.
- **Every weapon the unit is likely to carry.** A shield is
  `guard_tower take_shield --shield tower --over guard_melee`; `guard_melee` alone is only the body under one.

Setting `APPDATA` for Godot, as `CLAUDE.md` says to, can hide Pillow from Python. Run the generators without it.

## The Freemen's body

The old branch's white knight was too thin and plain to stand beside the dwarves, so the Freemen have a body of their own,
`Human/human.py`: four voxels taller than a dwarf to the eyes, narrower and shallower, with legs to be seen. Its docstring has every
height. What was found drawing the first twenty-four on it (`Infantry/`):

- **A Freeman is known by his hat first**, from above and from over his shoulder alike, then by his coat. Two with caps of one shape
  look the same on the map however unlike their clothes are.
- **Everything on his head but the head is on the `Hat` bone** (`on()`, `shell()`, `disk()`, all to z 31 at the most), so no pose is
  bent round a brim. Nothing may hang beside the head at z 20 to 24 but hair, ears or a hood: a bedroll there looked like headphones.
- **Their blue is the faction's cloth**, as green is the dwarves': some of it on every one, never red, which is blood's.
- **A long coat (`skirt()` to z 3 or 4) or a pack puts him out of the back of his tile** as he hunkers: 4 to 6 voxels, where bare
  trousers come to 2. No body of the twenty-four goes a voxel into the cover ahead.
- **What he wears that moves is a bone by its name**, and brings its part of the rig with it: `LeftPauldron` and `RightPauldron` (plates or
  epaulettes), the four `...Flap` and `...Hem` of a skirt, and `Tail`, what hangs down behind his head (`RIG.md`, "The Freemen").

## Another Freeman

1. **Propose him** as the others were (`Infantry/make_infantry.py` is the shortest to copy), on `human.person()`.
2. **Copy `Freeknight/make_freeknight.py`** for the one chosen: `draw()` takes the proposal and gives what was drawn in another thing's colour
   its own (`human.recast()`), `human.finish()` writes him in the Freemen's palette and stops at any colour that is not in it.
3. **Have his layout worked out**: `--layout` prints it for `VoxelRig.gd`. It is made `"from"` `HUMAN` and whichever of `HUMAN_HAT`,
   `HUMAN_SHOULDERS`, `HUMAN_SKIRT` and `HUMAN_TAIL` he has the bones of, with a region only for what is his alone. It stops at a bone
   with no note saying what is on it.
4. **List it in `LAYOUTS`**, build and check him like any other model.

**Another Dark One** is the same, from `DarkLegionnaire/make_dark_legionnaire.py`, which passes their palette to `human.finish()`:

- **Plum cloth, torn at the hem**, on all of them, and their god's eye on all but the lowest. Gold is the Lord's alone.
- **People, but for the Chosen** (the user's). He is a Legionnaire still, under what has grown on him: half his helm, his robe, his belt and
  the mark on his back are as they were, and that is what says he was a man.
- **Bones of one's own** (an eyestalk, a claw) go in `OWN`, in the layout's own words, and `own_bone()` says which voxels are on them, as
  `DarkChosen/make_dark_chosen.py` has it. `--layout` puts them in with the rest.
- **What grows is a voxel proud of what it grows on and jagged at the edge**; smooth, it looked like armour.
