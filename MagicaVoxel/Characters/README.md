# Characters

Where the voxel models for the twelve unit types are made: their source art, the scripts that draw them, and what is
known about making them. All twelve are done and in the game.

- **This file**: what is here, how a model gets into the game, which of the twelve are done.
- [`GUIDE.md`](GUIDE.md): how to make a model in this style, start to finish.
- [`RIG.md`](RIG.md): how these models are rigged and animated, and their known gaps.
- [`PALETTE.md`](PALETTE.md): the palette all models of a faction share, so they can be recoloured together.

![The Freemen, the dwarves and the Dark Ones, a row each, from the front and from behind](Lineup.png)

*Each row begins with the grey figure every unit without a model wears. The Freemen: Infantry, Marksman, Raider and Freeknight. The
dwarves: Initiate, Guildgunner, Breaker and Guardian. The Dark Ones: Cultist, Legionnaire, Chosen and Lord. All in the game's
`stand_unarmed` animation.*

## What is here

| | |
|---|---|
| `DwarfGuardian/` | **The Guardian**: `DwarfGuardian.vox`, `make_dwarf_guardian.py` which draws it, and two pictures. The plain dwarf with beard 7 and helmet 2 |
| `DwarfInitiate/` | **The Initiate**: his `.vox`, the script that draws him and prints his layout, and two pictures. 1 in `Initiates/` |
| `DwarfGuildgunner/` | **The Guildgunner**, likewise. The Greatcoat in `Guildgunners/` with horns B |
| `DwarfBreaker/` | **The Breaker**, likewise. The Smith in `Breakers/` with the great ram's horns and beard A |
| `FreemanInfantry/` | **The Freemen's Infantry**: his `.vox`, the script that draws him and prints his layout, and two pictures. The Militiaman, 1 in `Infantry/` |
| `FreemanMarksman/` | **Their Marksman**, likewise. The Gamekeeper, 9 in `Marksmen/` |
| `FreemanRaider/` | **Their Raider**, likewise. The Cuirassier, 6 in `Raiders/`, without his horsehair and plume |
| `Freeknight/` | **Their Freeknight**, likewise. The Great Helm, 2 in `Freeknights/` |
| `DarkCultist/` | **The Dark Ones' Cultist**: his `.vox`, the script that draws him and prints his layout, and two pictures. The Acolyte without his pendant, 21B in `Cultists/` |
| `DarkLegionnaire/` | **Their Legionnaire**, likewise. The Dark Templar in silver, 3B in `Legionnaires/` |
| `DarkChosen/` | **Their Chosen**, likewise. Bare Eye, B of the mixtures in `Chosen/` |
| `DarkLord/` | **Their Lord**, likewise. The Crowned Helm, 2 in `Lords/` |
| `Palettes/` | Each faction's palette as a chart and for MagicaVoxel, its four before and after it, and a test of recolouring them (`PALETTE.md`) |
| `DwarfC/` | **The plain dwarf**, bare-faced and with drums on his helmet, whom no unit wears. `make_dwarf_c.py` draws his body for every other dwarf, so keep it. `Compare.png` and `CompareMoves.png` show the versions that led to him |
| `Beards/` | Eight beards. `Beards.png` shows them all, `BeardsMoving.png` in six poses; `make_beards.py` draws them |
| `Helmets/` | Eight helmets. `Helmets.png` shows them all, `HelmetsMoving.png` in five poses; `make_helmets.py` draws them and prints what each needs of the rig |
| `Initiates/` | Eight proposals for the Initiate: the plain dwarf in cloth and leather, with beard 1 and helmet 1, its horns a voxel shorter (the user's). **The user chose 1, the Tunic.** `Initiates.png` shows them all, `InitiatesMoving.png` in five poses, `BesideGuardian.png` next to the Guardian; `make_initiates.py` draws them and has the layout they need |
| `Guildgunners/` | Twelve proposals for the Guildgunner (the user calls him the Marksman). 1 is the user's own: Initiate 4's body, helmet 8, beard 4. **The user chose 4, the Greatcoat, with horns B, the small ram's.** `Guildgunners.png` shows the twelve, `GuildgunnersMoving.png` in five poses, `BesideOthers.png` next to the Guardian and the Initiate; `make_guildgunners.py` draws them, from the clothes in `Initiates/`. `GreatcoatHorns.png` shows the Greatcoat with twelve pairs of horns, A to L, and `GreatcoatHornsMoving.png` in five poses; `make_greatcoats.py` draws those. Both scripts print the layout of any (`--layout <number or letter>`) |
| `Breakers/` | Fifteen proposals for the Breaker. **The user chose 2, the Smith, with the horn shape of 1, the Berserker, in the Smith's own dark horn, and beard A, forked.** `Breakers.png` shows the fifteen, `BreakersMoving.png` in six poses with melee weapons, `BesideOthers.png` next to the Guardian and the chosen Initiate and Guildgunner; `make_breakers.py` draws them, from the clothes in `Initiates/` and `Guildgunners/` and the horns of `make_greatcoats.py`, and prints the layout of any (`--layout <number>`). `SmithBeards.png` shows the Smith with those horns and twelve beards, A to L, and `SmithBeardsMoving.png` in six poses; `make_smiths.py` draws those, and prints their layouts (`--layout <letter>`) |
| `Human/` | The person every Freeman and every Dark One is drawn on: `human.py`, his sizes, the clothes and gear most of them share, writing a finished one and working out his layout |
| `Infantry/` | Twenty-four proposals for the Freemen's Infantry. **The user chose 1, the Militiaman.** `Infantry.png` shows them all, `InfantryMoving.png` in five poses, `BesideDwarves.png` among the dwarves; `make_infantry.py <folder> [numbers]` draws them |
| `Marksmen/` | Twenty proposals for the Freemen's Marksman. **The user chose 9, the Gamekeeper.** `Marksmen.png` shows them all, `MarksmenMoving.png` in five poses, `BesideOthers.png` beside the Militiaman and the Guildgunner; `make_marksmen.py <folder> [numbers]` draws them |
| `Raiders/` | Twenty proposals for the Freemen's Raider. **The user chose 6, the Cuirassier.** `Raiders.png` shows them all, `RaidersMoving.png` in five poses, `BesideOthers.png` beside the Militiaman and the Gamekeeper; `make_raiders.py <folder> [numbers]` draws them |
| `Freeknights/` | Twenty proposals for the Freemen's Freeknight. **The user chose 2, the Great Helm.** 1 is the old branch's white knight drawn again on `Human/`'s body. `Freeknights.png` shows them all, `FreeknightsMoving.png` in five poses, `BesideOthers.png` beside the other three chosen Freemen; `make_freeknights.py <folder> [numbers]` draws them |
| `Cultists/` | Forty proposals for the Dark Ones' Cultist, poor or lost worshippers of something forgotten under the sea. **The user chose 21B, the Acolyte without his pendant**, number 41 to the script. On `Human/`'s body, sallow and hollow-eyed. `Cultists.png` shows the first twenty, `CultistsMoving.png` in five poses, `BesideOthers.png` beside the Freemen's Infantry and the dwarves' Initiate; `make_cultists.py <folder> [numbers]` draws them. 21 to 40, asked for after those, are all young men in torn clothes, ten in robes and ten in shirts and trousers: `TornCultists.png`, `TornMoving.png`, `TornBeside.png`, `make_torn_cultists.py`. `Acolyte.png` shows 21 and 21B together |
| `Legionnaires/` | Twenty proposals for the Dark Ones' Legionnaire. **The user chose 3B, the Dark Templar in silver** where 3 has gold, number 21 to the script; `DarkTemplar.png` shows the two together. People still, of a rank with the Freeknight: the Cultist's torn plum robe under or over iron, and the eye he does not wear. 1 to 7 are the faithful, armed; 8 to 13 wear a helm or a mask; 14 to 20 are of the sea. `Legionnaires.png` shows them all, `LegionnairesMoving.png` in five poses, `BesideOthers.png` beside the chosen Cultist and the Freeknight; `make_legionnaires.py <folder> [numbers]` draws them |
| `Lords/` | Twenty-four proposals for the Dark Ones' Lord; **the user chose 2, the Crowned Helm**. All made from the Legionnaire, with more on him and in gold. 1 to 8 wear his helm and something on it, 9 to 16 show a face, 17 to 24 have more on the armour. `Lords.png` shows them all, `LordsMoving.png` in five poses, `BesideOthers.png` beside the chosen Cultist and Legionnaire; `make_lords.py <folder> [numbers]` draws them |
| `Chosen/` | Sixty proposals for the Dark Ones' Chosen: 1 to 20 made from the Cultist (`from_cultist.py`), 21 to 40 from the Legionnaire (`from_legionnaire.py`), 41 to 60 new (`original.py`). What is done to all of them, tentacles, claws, eyes, mouths, wings, is in `corrupt.py`. `FromCultist.png`, `FromLegionnaire.png` and `Original.png` show them, the same names with `Moving` in five poses and with `Beside` next to the three chosen Dark Ones; `make_chosen.py <folder> [numbers]` draws them. **The user then asked for a mixture**: the crab's claw and one stalk of 25, the reef of 33 on his other side with the tentacle hand of 21, and the eye of 30 on his chest. `Mixed.png`, `MixedMoving.png` and `MixedBeside.png` show twelve of that, A to L; `make_mixed.py <folder> [numbers]` draws them (A is 1). **The user chose B, Bare Eye** |
| `_tools/build.py` | Draws models, puts them in the game, checks their rigs and takes their pictures, in one go |
| `_tools/palette.py` | The factions' palettes, and their charts |
| `_tools/dwarves.py` | What the dwarves' scripts share: writing one, and working out his layout; `Human/human.py` uses it for the others |
| `_tools/` | Also `vox.py` (reads and writes `.vox`), `render.py` (the previews) and five check scripts for Godot (`GUIDE.md`, "Checking a model") |

**Keep the comparison pictures and their scripts** (`Beards/`, `Helmets/`, `Initiates/`, `Guildgunners/`, `Breakers/`, `Infantry/`, `Marksmen/`, `Raiders/`, `Freeknights/`, `Cultists/`, `Legionnaires/`, `Lords/`, `Chosen/`): the user asked
to, and the finished models are drawn by those scripts.

| # | Beard | Helmet |
|---|---|---|
| 1 | Trimmed: the Initiate's | Goat horns: the Initiate's, a voxel shorter |
| 2 | Goatee | **Ram horns: the Guardian's** |
| 3 | Rounded: the Guildgunner's | Bull horns |
| 4 | Bushy | Antlers |
| 5 | Forked: the Breaker's | Wings |
| 6 | Pointed | Crest |
| 7 | **Braided: the Guardian's** | Crown |
| 8 | Great | Miner's lamp |

`Preview.png` is a model as drawn, arms out. `Poses.png` is the same model animated, which is how it is meant to look:
its slants and flares come from the rig, not from the drawing.

| | Voxels | Shades | Across, deep, tall | Bones |
|---|---|---|---|---|
| Initiate | 1,876 | 18 | 35, 12, 30 | 30 |
| Guildgunner | 2,395 | 26 | 35, 13, 28 | 33 |
| Breaker | 2,548 | 26 | 35, 15, 31 | 32 |
| Guardian | 2,498 | 25 | 35, 12, 29 | 32 |
| Infantry | 1,634 | 22 | 33, 14, 30 | 27 |
| Marksman | 1,702 | 22 | 33, 14, 31 | 29 |
| Raider | 1,750 | 22 | 33, 12, 32 | 29 |
| Freeknight | 2,252 | 12 | 33, 13, 31 | 29 |
| Cultist | 1,796 | 12 | 33, 13, 30 | 27 |
| Legionnaire | 2,185 | 14 | 33, 13, 31 | 29 |
| Chosen | 2,685 | 28 | 35, 13, 32 | 35 |
| Lord | 2,556 | 15 | 33, 13, 31 | 29 |

![The Guardian's poses](DwarfGuardian/Poses.png)

![The Raider's poses](FreemanRaider/Poses.png)

![The Chosen's poses](DarkChosen/Poses.png)

## Changing one

Edit its script, then, from the git root:

```bash
python MagicaVoxel/Characters/_tools/build.py DwarfGuardian
```

About 25 seconds; it takes several names at once, four in 40. It draws the `.vox`, copies it to `vcom/Characters/`, imports and bakes it, checks that every voxel is
on the bone it was drawn for, and takes `Poses.png` again. It stops at the first thing that goes wrong. `--game <a copy of
vcom/>` does it all to a copy, to try something without touching the game. A change of
shape, not only of colours, wants the checks in `GUIDE.md` as well.

## A new one

1. Draw it and write its layout (`GUIDE.md`).
2. Run `build.py` with its name. It gives a new model the plain dwarf's import settings.
3. Set **Figure** on its unit type (`vcom/Resources/Recruits/<Faction>/`) to its baked scene, `vcom/Scenes/<Name>.tscn`.

Everyone of that type then wears it, hired before or after, the player's, another player's and the computer's. A unit type
with no figure wears the grey one.

## The twelve

Roles are the user's; stats and skills are in `Docs/FACTIONS.md`.

| Faction | Unit | Role | Model |
|---|---|---|---|
| Freemen | Infantry | Basic soldier | **done** (2026-12-31) |
| | Raider | Assault, shock troop | **done** (2026-12-31) |
| | Marksman | Gun specialist | **done** (2026-12-31) |
| | Freeknight | Elite | **done** (2026-12-31) |
| Dark Ones | Cultist | Super basic soldier | **done** (2026-12-31) |
| | Legionnaire | Elite with standard abilities | **done** (2026-12-31) |
| | Chosen | Elite with weird abilities | **done** (2026-12-31) |
| | Lord | Super elite | **done** (2026-12-31) |
| Dwarven Guilds | Initiate | Basic soldier | **done** (2026-12-31) |
| | Guildgunner | Gun specialist | **done** (2026-12-31) |
| | Breaker | Melee specialist | **done** (2026-12-31) |
| | Guardian | Shield, armor and defense specialist | **done** (2026-12-31) |

## Where the dwarf came from

The branch `claude/happy-cray-yvpnrb` of the old project (GitHub `TylerMoser/VCOM`), made on 2026-12-21 and never merged. It
is fetched here as `upstream/claude/happy-cray-yvpnrb`. He was retrieved on 2026-12-31 as he was drawn, without his halberd.

- **Not wanted** (the user's, 2026-12-31): the branch's dwarf lord, and both dwarves' weapons.
- **Left there:** a white knight in the same style, drawn again as 1 in `Freeknights/`:
  `git archive upstream/claude/happy-cray-yvpnrb MagicaVoxel/Characters/WhiteKnight | tar -x -C <folder>`. His layout is
  in that branch's `vcom/Scripts/Characters/VoxelRig.gd`.
- **`BRANCH.md`** there is the session's own notes. What it says of characters is in these three files.

## Decided with the user (2026-12-31)

- The dwarf's front has no medallion and no hanging strip, only a plain belt buckle; bigger shoulder plates; dark green cloth
  in place of yellow; fair skin.
- **No drums** on any helmet. They came from the reference picture, and the user does not like them.
- The Guardian wears beard 7 and helmet 2. The other beards and helmets are for the other dwarves.
- The first version of the dwarf, and the second, were deleted once the Guardian was chosen.
- The Initiate is 1 in `Initiates/`, the simplest of the dwarves; the Guildgunner the Greatcoat with the small ram's horns
  (`make_greatcoats.py`, B); the Breaker the Smith with the great ram's horns and the forked beard (`make_smiths.py`, A).
  All three went into the game together on 2026-12-31, once the user said so.
- **All models of a faction share one palette**, for recolouring them later.
- The user likes goat's and ram's horns as a direction for the dwarves.
- The Freemen's Infantry is 1 in `Infantry/`, the Militiaman; their Marksman 9 in `Marksmen/`, the Gamekeeper; their Raider 6 in
  `Raiders/`, the Cuirassier; their Freeknight 2 in `Freeknights/`, the Great Helm. All four went into the game together on 2026-12-31.
- The Dark Ones' Cultist is 21B in `Cultists/`, the Acolyte: the lowest of them, so with no adornment at all. Their Legionnaire is 3B in
  `Legionnaires/`, the Dark Templar in silver: still human, and about the Freeknight's equal in rank. Their Lord is 2 in
  `Lords/`, the Crowned Helm, and their Chosen B of the mixtures in `Chosen/`, Bare Eye. All four went into the game together on 2026-12-31.
- **Only the Chosen is corrupted.** The Lord is visibly human, and is the Legionnaire with more detail and ornament on him, in gold. The
  Chosen was a man once, and has plainly been changed by his god.
- **Gold is kept for the Dark Ones' Lord.** The Legionnaire's trim is silver for that reason, his buckle too, and the Chosen should have none either.

- **All twelve were touched up by the user by hand** (2027-01-01), and their scripts draw them so, to the voxel: the corners of belts and hems filled
  in (`dwarves.corners()`), ends of collars and helms' trim that stuck out behind taken off, the Raider's horsehair and plume taken off, the Guardian's hands bare and
  the gold of his shoulder plates carried further, the Lord's jewels gold. The proposals and their pictures are as they were.
- **A model changed in MagicaVoxel has to be drawn so by its script as well**, or the next `build.py` undoes it. Compare the two voxel by voxel
  (`_tools/vox.py`'s `read()`), less whatever was added round the canvas: the rig's regions go by places in the file.

## Decided without asking

- **All twelve keep their own colours** in every squad. The unit's colour is still on its card and everywhere else on screen.
- **The computer's stood under a red marker**, as another player's units did, since they are no longer grey. The user had it taken out on
  2027-01-01.
- **The Guardian's ram horns are a row shorter than in the comparison picture**, and the shoulder plates rise less with a raised arm, so
  that the two do not run into each other.
- **His braid swings** as he moves, and stays behind a shield he holds up. So do the Guildgunner's and the Breaker's beards.
- **The Dark Ones' colours**, until the user says otherwise: worn plum cloth, and a sickly green for their god's mark, an eye with arms
  under it. Blue and green are taken, and blood would not show on red.
- **The Chosen is never quite still**: the eye on its stalk and the ends of the tentacle writhe, and his claw opens and snaps shut every three to
  six seconds. His claw was one piece in the pictures he was chosen from.
- **Taking up a Devotion has an animation of its own**, which every figure has: a hand on the heart, the head bowed, then the hand thrown up to the
  sky and the eyes after it. It had borrowed the look down at a medkit.
- **The Freemen's blue, their linen and the rest are the shades they were drawn in.** Only three colours nearly equal to another became it
  (`PALETTE.md`).
