# How these characters are rigged and animated

What a full-colour model's rig adds to the grey figure's, the dwarves' bones, the Freemen's and the Dark Ones', and how they fare in the game's animations. The
game's own rig, every animation and how they are written are `Docs/ANIMATIONS.md`'s; read its sections 1, 5 and 13.8 first.

## The idea

A figure is rigid: every voxel belongs to one bone and turns with it. The grey figure has 18 bones, and its animations are
written in code and worked out afresh for each model from its joints, so **a new model gets every animation without any being
redrawn**. All twelve play all 252.

A model can have **bones of its own** beyond the 18, for what should slant or swing. No animation knows of them: once an
animation has posed the 18, the rig places the rest by the model's rules (`HumanoidAnimations._dress()`).

**Why a slant is a pose and not part of the skeleton's rest:** blood, where hits land and breaking apart on death all count
on each bone resting unturned. A turn held in every pose is only another rotation to them, so they need no change.

## What a layout can say

A model's layout is a dictionary in `vcom/Scripts/Characters/VoxelRig.gd`, listed by the model's path in `LAYOUTS`. Every
layout has `scale`, `joints` and `regions`. The rest are optional; `turns` to `plumb` are applied in this order. The last column is the
Guardian's, where he has one:

| Key | Form | What it does | The Guardian uses it for |
|---|---|---|---|
| `from` | a layout, or a list | Made from those: joints, turns and the rest are all of theirs together, a later one's winning and its own last. Its own regions are looked through before theirs | the plain dwarf and the beard |
| `middle` | `Vector2(x, y)` | What is put over the middle of the tile, in the model's own voxels, in place of the middle of its whole box | the middle of his body, whatever his beard and horns stick out |
| `extra_bones` | `[[name, parent], ...]` | The model's own bones, parent before child. Each needs a joint and regions | all 14 |
| `turns` | `{bone: degrees}` | Held at this turn in every pose | horns 14° open to the front; robe flaps 8° outward and 4° off the body |
| `hang` | `{bone: ancestor}` | Turns to either side with its parent, but hangs straight down as the ancestor stands. While the game runs it also stays clear of the chest and of a shield, and sways (below). One behind its head stays out of the head and off the back instead | the braid |
| `follow` | `{bone: [thigh, way, least, most]}` | Swings forward (`way` 1) or back (-1) with a share of a thigh's swing: `least` standing, `most` with the thigh level. A list of thighs means whichever has swung further | robe flaps, the braid's end |
| `share` | `{bone: [source, share, up]}` | Turned part of the way another bone is. `up`, if given, is the share it comes down to as the source points straight up | shoulder plates: half their arm's turn, 0.15 with it straight up, so they do not go into the horns |
| `plumb` | `{bone: ancestor}` | Hangs as the ancestor does, whatever is between | hems, straight down under a lifted flap |
| `keep_clear` | `[bone, ...]` | Hands, grips and weapons are pushed out of these bones' boxes, sideways or forward, never up or down | the trunk, the skirt and the braid |
| `stands_back` | `true` | Behind cover, the whole figure stands back by as far as its body would reach into it | yes |
| `own_colors` | `true` | Drawn in the model's own colours, not painted its unit's | yes |
| `palms` | `{hand: Vector3}` | Where in a hand things are held, from its wrist, in voxels, in place of the middle of the hand's voxels | the Chosen's: the middle of his claw, most of which is on other bones |
| `writhes` | `{bone: degrees}` | Sways by itself while the game runs, so far either way about each axis (below) | the Chosen's stalk and the ends of his tentacle |
| `snaps` | `{bone: degrees}` | Opens that far, and snaps shut, every few seconds (below) | both halves of the Chosen's claw |

- **`keep_clear`** is there because the animations were written for the grey figure's thin body. Without it a dwarf's hands
  and gun sink into his belly.
- **`stands_back`** (`HumanoidAnimations._behind()`) looks at five moments of each `crouch_`, `wall_`, `hunker_`, leaning and
  low overwatch animation as it is baked, finds how far any voxel of the body is inside the cover, and moves the whole
  figure back by the most of them. What it holds is not counted.
- An animation that moves only some bones takes with it any of the model's own that hang from or follow them (`_with_own()`).
- **A shield** is worn as far out as the arm is thick, and carried as much further from the body as the shoulders are wide,
  with nothing to say in the layout. Raised or planted, it is also held further out by as much as anything of the model's own
  on its head, horns or a beard, would come through it (`_into_shield()`).

## What hangs, while the game runs

The game turns a figure's head to look, up to 70° aside and 35° up or down, after the animations have posed it
(`AimModifier.gd`). No animation knows of that, and a long beard turned so far would be inside the shoulder. So the bake
gives each bone in `hang` a `HangModifier.gd` after it, which every frame:

1. hangs it straight down from the chin, turned 0.45 of the way the head is, and lifted 0.4 of the way it tips back;
2. swings it: its end is drawn to where it should be but gets there late, about two swings a second and still again within half
   a second of him stopping. At most 24°; measured, 18° as he runs, 15° as he turns round and 9° as he strikes;
3. brings it clear of the chest and belly;
4. swings it back behind a shield on his left arm, eased, so that nothing jumps as the shield is put away.

**What hangs behind the head**, its joint behind the head's, as the Raider's horsehair is, is another matter: it goes all the way round
with the head, sways the same, lies along the head where it would swing into it (`_off_the_head()`), and is swung back off the
body where its end would be in that (`_off_the_back()`). The poses have it so too (`HumanoidAnimations._dress()`).

It works out nothing the rules read, and does nothing on a figure with no such bone. Its constants are at the top of the script.

## What stirs by itself, while the game runs

A layout with `writhes` or `snaps` gets one `StirModifier.gd` at the bake, after the look and what hangs. It turns each of those bones
from the pose the animations leave it in, so it goes with every one of them and never builds up:

- **What writhes** sways on a slow wave and a quicker one, a different pace about each axis, each bone apart from the others. Turning a bone
  about its own length shows nothing, so give it the other two.
- **What snaps** opens in half a second, stands open a third of one and shuts in a tenth, then waits 2.6 to 6 seconds. All of a figure's
  snap together, on one clock, or the halves of a claw would open apart.
- **No two figures stir together**: each starts at a moment of its own, on a generator of its own.
- Once down, it lies still, as a beard does (`CharacterModel._hangs`).

**How far is enough:** parts a few voxels long hardly showed they moved at 11 to 17°; at 20 to 30° they do.

## Where to put a joint

Joints are in rig voxels: x across (the model's left is +x), y up from the floor, z forward, from the middle of the model.

- **Shoulder**: one voxel into the arm from the body, so a lowered arm hangs beside the body and not in it.
- **Elbows, wrists, knees, ankles**: where one part's box meets the next. **Hips**: the top of each leg.
- **A part that hangs** (a flap, a beard, a cape): its top edge, tucked under or against what it hangs from, so swinging it
  never opens a gap.
- **A shoulder plate**: its inner edge, on top of the chest, so it tilts over the arm without lifting off.
- **A tilted ornament**: the inner edge of its base, so it dips toward the head and does not float off it.
- **Front to back**: down the middle of the limbs. The rig centres a model on its whole box unless the layout gives its
  `middle`: give it, for a model with anything sticking out in front or behind, or that moves everything.

`regions` are boxes in the model's own voxels, and the first that holds a voxel takes it, so list small parts first.

## The dwarf

`DWARF` is every dwarf's body, `DWARF_BEARD` what any of the eight beards adds, and each unit type's layout is made `"from"`
the two and adds its helmet: `DWARF_GUARDIAN`,
`DWARF_GUILDGUNNER` and `DWARF_BREAKER`. The Initiate's beard is too short to hang, so `DWARF_INITIATE` is made from `DWARF` alone.
x is for the left side, minus for the right. Every z is -0.5.

| Joint | x, y | | Joint | x, y |
|---|---|---|---|---|
| Hips | 0, 7 | | Upper arm | 6.5, 15.5 |
| Spine | 0, 10 | | Lower arm | 11.5, 15.5 |
| Chest | 0, 14 | | Hand | 15.5, 15.5 |
| Neck | 0, 16 | | Upper leg | 2.5, 7 |
| Head | 0, 17 | | Lower leg | 2.5, 4 |
| | | | Foot | 2.5, 1 |

| Own bone | Hangs from | Moves |
|---|---|---|
| `LeftOrnament`, `RightOrnament` (the horns) | Head | held 14° open to the front |
| `Crest` (what is on the middle of a helmet; not the Guardian's) | Head | with the head |
| `Beard` | Head | hangs, as above |
| `BeardEnd`, from the belt down | `Beard` | forward with either knee, 0.05 to 0.5 of its swing |
| `LeftPauldron`, `RightPauldron` | Chest | half their arm's turn, less with it raised |
| `FrontLeftFlap`, `FrontRightFlap` | Hips | held outward; forward with its thigh, 0.1 to 0.5 |
| `BackLeftFlap`, `BackRightFlap` | Hips | held outward; back with its thigh, 0.4 to 0.9 |
| a `Hem` for each flap | its flap | plumb with the hips |

The back flaps follow their legs more closely than the front ones since they hang only a voxel off them; the front ones hang three.

## The Freemen

`HUMAN` is every Freeman's body, and every Dark One's (`Human/human.py`). What he wears that moves by itself is in four more parts, and each unit type's
layout (`FREEMAN_INFANTRY`, `FREEMAN_MARKSMAN`, `FREEMAN_RAIDER`, `FREEKNIGHT`) is made `"from"` `HUMAN` and those of them he needs, with
regions only for what is his alone. Every z is -0.5.

| Joint | x, y | | Joint | x, y |
|---|---|---|---|---|
| Hips | 0, 10 | | Upper arm | 5.5, 18.5 |
| Spine | 0, 13 | | Lower arm | 9.5, 18.5 |
| Chest | 0, 16 | | Hand | 13.5, 18.5 |
| Neck | 0, 20 | | Upper leg | 2.5, 10 |
| Head | 0, 21 | | Lower leg | 2.5, 5 |
| | | | Foot | 2.5, 1 |

| Part | Own bones | Hang from | Move | Worn by |
|---|---|---|---|---|
| `HUMAN_HAT` | `Hat`: hair, hats, helmets | Head | with the head; no hand is kept clear of it | all |
| `HUMAN_SHOULDERS` | `LeftPauldron`, `RightPauldron` | Chest | 0.6 of their arm's turn, 0.15 with it straight up | all but the Infantry |
| `HUMAN_SKIRT` | four flaps and four hems, as a dwarf's | Hips | nearly all the way with their thighs, front and back: they are a voxel off his legs | all; hems only the Freeknight |
| `HUMAN_TAIL` | `Tail`: horsehair, 13 long | Head | hangs behind it, as above | the Raider |

## The Dark Ones

They are made `"from"` the same parts: `DARK_CULTIST` from `HUMAN_HAT` (his hair) and `HUMAN_SKIRT`, the other three from those and
`HUMAN_SHOULDERS`. All four have hems, torn ones. Only the Chosen has bones of his own:

| Own bone | On | Moves |
|---|---|---|
| `Stalk`, the eye over his helm | `Hat` | writhes, 24° |
| `Claw` and `Jaw`, the outer and inner halves of his claw | `LeftHand`, which keeps only its root | snap open, 30° and 28° |
| `CurlOver`, `CurlFront`, `CurlBack`, the ends of the tentacle that is his other hand | `RightHand` | writhe, 20 to 24° |

- **His claw and his tentacle hold what hands do**, at the same place a hand would: `palms` says where in the claw.
- **The eye in his chest is all on `Chest`**, though it reaches down over the spine, or its pupil would bend where he does.
- **The reef and the shell are on his shoulder plates' bones**, and half way down his arms, so they rise with an arm as plates do.

## Going down

A model needs no clips of its own to go down (`Docs/DYING.md`): each pose is lifted until nothing but its flaps, hems, beard and horsehair is in the ground, and how far it reaches is measured from it at the bake. Its beard and flaps hang by themselves again once it is up.
The holes knocked in it are cut from its own voxels, so a hollow model shows what is behind them in red. After a bake, look at `down_*` once: a wide pack or shield is what sticks out of a tile.

## In the game's animations

Measured on 2026-12-31 over every animation that poses the whole body, voxel by voxel, against the shapes of the game's
cover (`_tools/measure_clips.gd`). In voxels, 16 to a tile, the worst of any:

| | Grey figure | Guardian |
|---|---|---|
| Body inside cover | 1.2 | none |
| Feet in the floor | 1.9 | 1.9 |
| Out of the back of the tile, hunkered | none | 3.6 |
| Out of the back of the tile, in other cover | none | 3.0 |

The other three keep out of cover as well. Out of the back of the tile, at the worst: the Initiate 3.2, the Guildgunner 4.8, the
Breaker 6.3, which is the tips of his horns as he kneels on overwatch.

**The Freemen**, likewise: no body in cover, by more than a hundredth of a voxel. Out of the back of the tile, hunkered: the Infantry 2.5,
the Marksman 2.4, the Raider and the Freeknight 4.2. In the floor as they hunker, a shin 2.4, and 3.9 of the Freeknight's surcoat.

**The Dark Ones**, likewise: no body in cover, by more than a fiftieth of a voxel, which is the tip of a tentacle. Out of the back of the tile, hunkered:
the Cultist 3.3, the Legionnaire 4.2, the Lord 6.0, the Chosen 6.4, a torn hem each time. In the floor as they hunker, 3.7 to 3.9 of a hem.

A gun held over low cover goes through it on all of them, by up to 15 voxels: the animations always have.

**Played on the same day**, with Guardians on both sides carrying both shields: fifteen battles of random orders (moves, shots,
strikes, throws, overwatch, hunkering, reloads, medkits), the map and the battle agreeing after every turn; a match between
two games; hiring, saving and loading him. The grey figure bakes to the same bytes as before any of this was added.

**The other three, on the day they were added:** eight battles of random orders, every type on both sides, the map and the battle
agreeing after every turn; a match between two games; hiring, saving and loading each. Looked at by day and at night, from over the
shoulder as a shot is lined up, going down, getting up, tending somebody and breaking apart. The Breaker's horns leave the target
in view.

**The Freemen, on the day they were added:** eight battles of random orders with their own skills learned, against dwarves and against
each other, with both shields, three guns and two melee weapons between them, the map and the battle agreeing after every turn; a match
between two games, Freemen against dwarves; hiring, saving and loading each. Looked at in the same ways as the other three dwarves, with
gear slung on their backs as well. The grey figure and the dwarves bake to the same animations and meshes as before.

**The Dark Ones, on the day they were added:** eight battles of random orders with their own skills learned, against dwarves, Freemen and each other, every
one of them taking up a Devotion, the map and the battle agreeing after every turn; a match between two games, Dark Ones against
Freemen; hiring, saving and loading each. Looked at in the same ways as the others, and over the shoulder on TestMap: the Chosen's coral and the Lord's crown
leave the target in view. Every other figure was baked again for `devote`, and compared key by key: nothing else of any changed.

**The Guardian was looked at** standing, running, aiming, kneeling, hunkering, every strike, parry and draw, throwing, reloading, cheering,
hit, shoved, bleeding and breaking apart; both shields carried, raised, planted, taken off his back and put there; lining up
and firing over his shoulder; by day and at dusk.

**One clip was made for the Dark Ones**, `devote`, and every figure has it (`Docs/ANIMATIONS.md`). Never Lowered is the raised shield's own guard, the Tower Shield's hunker its plant. What is
new in motion besides is the braid, the Raider's horsehair, and what stirs on the Chosen.

## Known gaps

- **Hunkered down, his back is a quarter of a tile outside his own**, the price of keeping out of the cover.
- **The toe of a boot comes through the front of the skirt** for a moment in every stride, by up to 4 voxels, and by as much
  hunkered. Three stiffer and looser skirts were tried, and none was better.
- **Shoulder plates and horns still meet a little** as he draws a hammer over his shoulder, by up to 14 voxels of a horn's tip,
  and a two-handed weapon's haft or a fist brushes a horn in some throws and swings. Not noticeable at the speed it is played.
- **The braid lies on the shoulder plate or the arm** when he leans out or looks far aside and up, by up to 30 voxels.
- **A shield being put away or taken** passes through his back and a horn for a moment, and one on his back is partly in the
  skirt as he kneels to aim. The grey figure's goes through its head by far more.
- **The Breaker's horns meet a shield**: up to 12 voxels of a tip go into one he holds up, and 4 come out of the front of a Steel
  Shield as he strikes or parries. His forearms sink into horns and beard as he cheers.
- **Downed, a dwarf's front hem is 3 voxels in the ground**, and meant to be: cloth and beards may be ("Going down", above). It does
  not show.
- **A shield slung on the Raider's back passes through the end of his horsehair.** From behind it looks draped over a Steel Shield, and
  tucked behind a Tower Shield.
- **A Freeman's thigh comes through the front of his coat** for a moment as he falls or gets up, by up to 11 voxels, and by up to 8 as he
  crouches. The Freeknight's boot meets the hem of his surcoat in some strikes, by up to 8.
- **Behind a shield as he hunkers, the front of the Freeknight's helm is in the back of it**, by up to 25 voxels. None come out of its front.
- **Thrown with a heavy machine gun in the other hand**, a grenade takes that gun through his head, by up to 30 voxels: the grey figure's
  goes through by 48.
- **The Chosen's claw and reef are in each other and in his helm** more than anyone's gear is: his left shoulder up to 26 voxels in his head as he
  falls forward, and his right 9 in his helm as he draws a sword. They are the same colours as what they go into, and it hardly shows.
- **The Dark Ones' helms meet a shield** as the Freeknight's does: up to 28 voxels of the Lord's are in the back of one he hunkers behind, and 2
  come out of the front of a Steel Shield as he blocks.
- **The Chosen's claw snaps whatever it is holding**, a gun or a shield. What it holds stays where it is.
- **The animations do not know short legs.** Nothing scales a kneel or a stride by a model's legs. A unit shorter than the dwarf
  would put its shins in the floor.
- **Raised flaps are stiff boards**, as every part here is.
- **What is on the `Head` bone moves the hands.** Weapons and fists are kept clear of the head by the box round its voxels,
  so wide horns on that bone push them out. Give such things a bone of their own, as the horns have.
- **Size.** A dwarf's animation file is 3.6 to 3.9 MB, a person's 3.1 to 3.6, to the grey figure's 2.5, each bone of a model's own adding to every animation.
