# Palettes

**Every model of a faction shares one palette**, so that a faction can be recoloured together (the user's, 2026-12-31). The same
colour is always the same thing, at the same place, in every one of their `.vox` files. `_tools/palette.py` holds it, and
nothing else does.

## The Dwarven Guilds'

![Each row, its shades, and which model uses them](Palettes/DwarvenGuilds.png)

42 shades in 15 rows. **A row is eight places for one kind of thing**, darkest first, the rest of it spare. Cloth is places 1 to
8, Linen 9 to 16, and so on. To recolour the faction's cloth is to change the Cloth row, whichever dwarf it is on.

![The four as they are, and with only palette rows changed](Palettes/DwarvenGuilds_Recolored.png)

*A test, in a copy of the game: the same four baked figures, with nothing changed but palette rows in their `.vox` files.*

- **Changing a colour needs no bake**: the game reads the colours from the `.vox` as it runs. Moving a voxel to another place does.
- **The Guardian's pale horns and everyone else's dark ones are two rows**, as are red hair and the Guildgunner's brown, so each
  can be recoloured alone.
- **Skin, eyes and mouth have rows of their own** as well, apart from everything worn.
- **Players recolour them by these rows** (`Docs/MENUS.md`, "Recolouring"), under the names `palette.py` gives them, which it writes to
  `vcom/Resources/Palettes/`. Their saves go by a colour's place, so never move one or change what it means; its name and its colour can change.
- Place 255 is the game's blood, and never used.

## The Freemen's

![Each row, its shades, and which model uses them](Palettes/Freemen.png)

41 shades in 15 rows. Every one of the four wears some of the Cloth row, the faction's blue.

![The four as they are, and with only palette rows changed](Palettes/Freemen_Recolored.png)

- **What both factions have is in the same row, its shades in the same order**: Cloth, Linen, Leather, Boots, Black, Steel, Gold, Skin
  and Eyes. The dwarves' Plate row is the Freemen's Facings here, the ochre of the Raider's collar, cuffs and epaulettes.
- **Two things drawn in one colour were taken apart**, so that each can be recoloured alone: the white of the Raider's breeches and gloves
  (Linen) from the shine on his breastplate (Steel), the ochre lines of the Marksman's tweed (Wool) from the Raider's facings,
  the Marksman's boots from his leather, and what is dark behind the Freeknight's visor (Steel's shadow) from black cloth and
  leather. `human.recast()` does it, in each finished model's script.
- **The Marksman's tweed is Wool**, with the Infantry's trousers, not Cloth: recolouring the faction's cloth leaves him brown, but for
  his waistcoat, his socks and the top of his hat.

## The Dark Ones'

![Each row, its shades, and which model uses them](Palettes/DarkOnes.png)

41 shades in 16 rows. Cloth is the worn plum all four wear.

![The four as they are, and with only palette rows changed](Palettes/DarkOnes_Recolored.png)

- **Cloth, Linen, Leather, Boots, Steel, Gold, Brown hair, Skin and Eyes are where the others have them.** The god's mark is where theirs is Black, which
  no Dark One has any of.
- **God's mark is one row**: the eye on their chests and backs, and the living one in the Chosen's. Changing it changes their god's colour on all three
  who bear it; the Cultist does not.
- **Gold is the Lord's alone** (the user's), and Silver the trim of the other two in iron. Neither is a shade of Steel, so either can be recoloured
  without the plate it is on.
- **The Chosen's shell and his coral are two rows**, though they look the same, two apart in each colour so that they cannot be confused
  (`CORAL` in `make_dark_chosen.py`). His tentacle and the raw flesh round his eye have their own.
- **What glows behind a visor** is Eyes, not God's mark.
- **Jewels is on none of them now**: the user made the Lord's gold (2027-01-01). Its places are kept, as every place is.

## Rules

1. **Never move a place or change what it means.** New shades go at the end of their row, new rows at the end of the list.
2. **A new kind of thing gets its own row**, even if its colour matches another's. Once two share a place they cannot be told apart.
3. **The whole palette goes into every model**, used or not. `Palette.write()` does that, and stops at any colour that has no shade.
4. **Another faction has a palette of its own**, laid out the same way: rows of eight, Cloth first, and whatever the others have too in
   the same row as theirs. Add it to `PALETTES`.

After a change, `python MagicaVoxel/Characters/_tools/palette.py` draws the chart again and checks every finished model against it.
`Palettes/<Faction>_MagicaVoxel.png` is the palette for MagicaVoxel to open, for drawing by hand.

## How it came about

The four dwarves were drawn one after another, with 56 colours between them. Only 8 were in all four, and the same green sat at place 5,
6 or 7. The 56 became 42 by merging those too close to tell apart: three nearly equal golds, blacks and steels, the
Guardian's gloves (he has had bare hands since) and trousers with the boots, the rope with the linen, the Initiate's horns with the other dark ones.

![Before and after](Palettes/DwarvenGuilds_BeforeAfter.png)

The Freemen shared their colours from the start, 40 of them (`Human/human.py`). Three nearly equal whites became one, the navy of
the Freeknight's trousers the dark blue, and a few were taken apart as above.

![Before and after](Palettes/Freemen_BeforeAfter.png)

The Dark Ones had 35 between them, 6 of those in all four. The reds and greens of the Chosen and the darkest shades came apart into rows of their own, and
two nearly equal shadows on the skin became one.

![Before and after](Palettes/DarkOnes_BeforeAfter.png)

The proposals (`Beards/` to `Breakers/`, `Infantry/` to `Freeknights/`, `Cultists/` to `Chosen/`) keep the colours they were drawn in. Those are
turned into the palette's as a finished model is written: beside each shade in `palette.py` are the colours that become it.
