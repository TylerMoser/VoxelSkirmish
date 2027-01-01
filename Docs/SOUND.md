# Sound

Everything the player hears: the rules audio keeps to, how it is played, every cue and when it is heard, how
to add or change one, and where every file came from. `CLAUDE.md` keeps a summary. Read this before adding a
sound file, a cue, or anything that makes a noise.

All 307 files in `vcom/Audio/` are public domain (CC0, or for the music the Public Domain Mark): free, fit
to redistribute in a public repository, fit to sell, and with no credit owed to anyone. They were chosen by
what their makers called them and by measuring them (length, loudness, pitch, where the sound starts), **not by
ear**, so expect to want some changed.

## The rules

**What may go in the repository**

- **Public domain only: CC0 or the Public Domain Mark.** The repository is public, so a file in it is handed
  out on its own, which most "royalty-free" licences forbid (Sonniss, Pixabay, Mixkit, ZapSplat). Nothing that
  asks for credit (CC BY), passes its terms on (CC BY-SA, GPL) or forbids selling (NC).
- **Check the licence on the page the file is downloaded from**, and that whoever put it there made it. An
  archive.org page marked CC0 is worth nothing by itself: many are other people's records.
- **A recording has two rights**, the piece's and the performance's. Mozart being out of copyright does not
  make a recording of him free; both have to be.
- **No file without its row here** ("Every file"), with where it is from, by whom, under what licence, and when
  it was taken. It goes in with the file, not after.

**How the game may use it**

- **Audio is only for show.** Nothing in the rules reads it or waits for it. What is picked at random draws on
  `Sounds`' own generator, never the battle's, so a seeded fight still replays exactly.
- **A sound must not give away what the fog of war hides.** Whatever a unit does is heard through
  `Unit._sound()`, which is silent while the player is not shown it. Anything else heard at a place asks
  `CombatGrid.shows(unit)` first, as a window broken by a walk does (`heard`).
- **Nothing is told by sound alone.** Every cue that matters goes with something on screen.
- **`Sounds` names no autoload**, and nothing in `Scripts/Battle/` or `Scripts/Net/` names `Sounds`.
- **A sound in the world stops with the game when it is paused;** music, ambience and the interface do not.
- **Loudness is set in one place**, `SoundCues`, with every file levelled alike. Do not make a file louder to
  be heard better.

## How it is played

| Script (`Scripts/Audio/`) | What it does |
|---|---|
| `Sounds.gd` | Plays everything, by static calls: `play(cue)`, `play_at(cue, point)`, `play_music(tracks)`, `play_battle_music(time)`, `surround(time)`, `voice_of(name)`, `run_at(pace)` |
| `SoundCues.gd` | The table of cues: decibels, how far the pitch strays, the most at once, the least time between two |
| `SoundBuses.gd` | The buses, one a slider, their default volumes, and what they do to each other |
| `BattleSound.gd` | A node in each combat map, after `TimeOfDay`: its music and ambience by the hour |

`Sounds` is one node, made by the first call (`Settings` makes it as the game starts) and kept under the root,
so music carries over from scene to scene. A cue with several files never plays the same one twice running.

**In the world.** `play_at()` is heard from the tactical camera, whichever has the view (`CameraDirector` puts an
`AudioListener3D` on it, or every cut to a close view would throw the battle to the other ear): at full loudness
within `Sounds.FULL_WITHIN` (16) of it, half as loud at twice that, and panned most of the way to its side. That
keeps a battle audible with the camera zoomed right out.

**In slow motion** (`Docs/ACTION_CAMERA.md`) what is heard in the world goes as slowly, and so as much lower:
`Sounds.run_at(pace)`, which `SlowMotion` calls, for what is sounding and what comes next alike. Music, ambience and
the interface go on as they were.

**The interface** needs no calls. `Sounds` listens to every button and tab container as it enters the tree: a
hover, a press, the keyboard's or pad's selection moving, a tab changing. A press that makes a sound of its own
(buying, going back) is heard only as that.

**Voices.** A unit has one of six voices, by its name (`Sounds.voice_of()`), so it keeps it from battle to
battle and sounds the same on both players' computers.

**Music.** A battle takes its two pieces in turn, starting with the one the last battle did not, three seconds
apart. A change of music crossfades over 1.5 seconds.

### Buses and volumes

| Bus and slider | Default | What is on it |
|---|---|---|
| Master | 80% | Everything, through a limiter that keeps a pile-up from crackling |
| Music | 55% | Music, which drops while effects are loud and comes back after |
| Effects | 80% | Weapons, hits, footsteps, destruction, coins |
| Interface | 70% | Menus, turns, clocks |
| Ambience | 50% | Birdsong, crickets, wind |
| Voices | 75% | Grunts and death cries |

The sliders are on the main menu's Settings page and the pause menu's **Sound** tab, so they can be reached
during a battle (`UI/VolumeSlider.gd`, shared by both). Moving one plays something on its bus. `Settings` saves
them in `settings.cfg` (`SaveFolder`), under `[sound]`; at 0 the bus is muted.

## Every cue, and when it is heard

### In a battle

| Cue | When |
|---|---|
| `<weapon>_shot`, `_reload` | A gun fires, or is reloaded: `Weapon.sound` names the family (the Rifle's is `rifle`) |
| `<weapon>_swing`, `_hit` | A melee weapon is swung, and lands: `sword`, `axe` or `hammer`, `_light` for a light one and `_heavy` for the medium and heavy. The swing is heard at its clip's `swing` moment |
| `critical` | A critical hit lands, over the hit's own |
| `stun` | Someone is stunned |
| `body_hit` | A round or blast hurts someone |
| `<armor>_hit`, `_move` | A hit meets armor, whether or not it gets through; its wearer hunkers down, takes up overwatch or changes weapons. `Armor.sound`: Light Armor's is `armor_light`, and Chainmail's, Half-Plate's and Full-Plate's `armor_heavy` |
| `<voice>_hurt`, `_death`, `_effort` | A unit is hurt, or goes down; dies; swings a weapon |
| `body_fall` | A unit going down reaches the ground (its clip's `lands`), or dies, or is pushed by a hammer with nowhere to go |
| `grenade_pin`, `grenade_throw`, `explosion` | A grenade is readied, leaves the hand, goes off |
| `medkit_open`, `medkit_heal` | A medkit is taken out, and heals. The second for an ally healed by Inspire too. One tossed is heard leaving the hand as a grenade is |
| `stabilize`, `put_together` | Hands are laid on somebody who is down; the chunks knocked off somebody fly back to them as they get up (`Docs/DYING.md`) |
| `mark` | An enemy is marked, by the action or by a shot that does it; an ally is lent an action; a debt is named |
| `aim` | A unit takes aim |
| `all_out` | A unit makes an All Out Attack, inspires its allies, or takes up a Devotion |
| `shield_raise`, `shield_metal_block` | A shield is raised, or moved between the arm and the back; a hit lands on one raised. `Shield.sound` is `shield_metal` |
| `step_grass` | Each stride of a walk, slowing with it in a reaction window |
| `fall`, `land` | A unit's ground goes from under it, and it comes down |
| `<material>_hit`, `_break` | A round chips a piece; a piece breaks. `Destruction.sound`: `wood`, `stone`, `dirt` or `grass` |
| `glass_break` | A window or lamp shatters |
| `block_land` | A block that lost its support lands |
| `coin_appear`, `coin_pickup` | A coin comes out of a broken block; the squad takes one, or is paid for downing an enemy |
| `match_start`, `turn_yours`, `turn_enemy` | The battle's first turn; every turn after it |
| `reaction_open`, `reaction_tick` | A reaction window, a shield to raise, or an enemy to fire at before they act, is the player's to answer; each second of it going |
| `timer_warning`, `timer_tick` | The player's own turn has 30 seconds left; each of its last 10 |
| `select_unit`, `select_action`, `action_unavailable` | A squad member or an action is picked; a dimmed action is clicked |
| `confirm`, `error` | An order is given; the battle refuses it |
| `cursor_move` | The gamepad's tile cursor steps |

### In the menus

| Cue | When |
|---|---|
| `menu_move`, `menu_hover`, `menu_select` | The selection moves; the mouse comes over a button; a button is pressed |
| `menu_tab`, `menu_back` | A tab or page is turned to; a page, dialog or action is backed out of |
| `menu_open`, `menu_close` | The pause menu or any other full-window menu opens or closes |
| `buy`, `sell`, `hire`, `learn`, `equip`, `unequip` | As it is done; `equip` as a class is chosen too |
| `player_joined` | Another player joins the match, heard by both |
| `error` | A host turns the player away |

### Music and ambience

| Where | Music | Ambience |
|---|---|---|
| Main menu | `main_menu` | None |
| Battle by day | `day_battle_1`, `day_battle_2` | `day_birds`, `wind`, and now and then `day_call` |
| Battle at dusk | `night_battle_1`, `night_battle_2` | `dusk_birds`, `night_crickets`, `wind`, `day_call` |
| Battle at night | `night_battle_1`, `night_battle_2` | `night_crickets`, `wind`, `night_call` |
| Won | `victory`, once | As before |
| Lost, drawn or forfeited | `defeat`, once | As before |

### Collected, waiting for their feature

In the repository and in `SoundCues` (marked `waiting`), and heard as soon as something names them:

| For | Cues | To hear them |
|---|---|---|
| Shields | `shield_bash`, `shield_wood_block`, `shield_wood_break`, `shield_metal_break` | Set a wooden `Shield`'s `sound` to `shield_wood`; the bash and the breaks need `Sounds.play_at()` from whatever a shield comes to do |
| Other ground | `step_dirt`, `step_stone`, `step_wood` | Have `Unit._tread()` ask what the tile is made of |

## Changing it

- **How loud, or how varied:** the cue's line in `SoundCues`.
- **Another variation:** put the file beside the others with the next number (`rifle_shot_5.ogg`), import, and
  add its row below. A cue with only one file has no number: make that one `_1` first.
- **Replacing one:** the same name in the same place, and its row changed.
- **A new cue:** its files in the folder of its bus, a line in `SoundCues`, and `Sounds.play()` or
  `Sounds.play_at()` where it happens. A misspelt cue, or one with no files, is an error in the log.
- **A new weapon, armor or breakable block:** its `sound`, in the inspector. Left empty on a weapon or a block, it
  is silent.
- **Music:** the file in `Audio/Music/`, and its name in one of the lists at the top of `Sounds.gd`.
- After adding files, run `--headless --path . --import` once, and commit the `.import` files too.

### Making a file

Every effect, voice and interface sound is mono Ogg Vorbis at 44.1 kHz, cut to start at once and faded at its
end, and levelled so that its loudest 50 milliseconds average -14 dBFS. Many are several recordings laid over
each other, or one at another pitch, which is why some rows below name more than one source. `critical` and `stun`
are made of files already here (`body_hit`, `shield_metal_block`, `hammer_heavy_hit`), lower, with those files' sources, and
`mark` of two of the interface's (`select_unit_1`, `reaction_tick`), two notes rising; `all_out` is armor shifting, two low bashes and a swing
(`armor_heavy_move`, `shield_bash`, `sword_heavy_swing`); `stabilize` is a medkit's cloth over two low heartbeats (`medkit_open`, `body_hit`); and `put_together`
is earth and wood breaking, backwards, up to a last blow (`dirt_break`, `wood_break`, `body_hit`). Ambience loops are
stereo, crossfaded into themselves so the join is not heard. Music is stereo, about -18 LUFS, with the quiet
passages brought up so they are not lost under a battle.

A reload is timed to the figure's clip, or rather the clip to it: the times in `HumanoidAnimations.gd`'s `GUNS` (`seat`)
and `_reload_keys()` are the clicks in the gun's sound, the rifle's magazine going home about 0.75 seconds in. Keep
them in a replacement, or change both. Two variations of one reload have their last click at the same time.

**A machine gun's shot is its whole burst**, five rounds to a file, as `Weapon.rounds` has it, and `Weapon.pace`
(0.093 s the light one, 0.115 the heavy) is how far apart they are in it. The shotgun is racked after each shot
(`shotgun_pump`), at the `rack` of its clip.

## Probing it

`Sounds.node().sounded` is emitted with each cue as it starts and where, headless too. Connect to it after a
frame, then drive the battle or the menus. A cue's least time between two runs on the real clock, so a probe
running faster than life hears fewer ticks. To hear or measure the mix, run with
`--write-movie out/f.avi`, which records the sound as well. Last measured this way in a fought battle: -22.8
LUFS overall, peaking at -2.2 dBFS, so nothing clipped.

## Known gaps

- **Nobody has listened to it.** The files and the mix were chosen and set by measuring.
- A character has no gender, so a voice may not suit a name. Give `Character` a voice of its own to settle it.
- The factions' actions have no sounds of their own, only others' (`mark`, `all_out`, `medkit_heal`), and dwarves and Dark Ones have the voices everyone has.
- Every footstep is on grass, whatever is underfoot, and a landing sounds the same on anything.
- A crate, a wall, a lamp and a tree trunk all break as wood.
- Chainmail and plate sound the same, and no armor is heard as its wearer walks.
- The street lamps do not hum, being indoors muffles nothing, and there is no weather.
- The game goes on being heard while its window is not in front.
- **Someone streaming the game may still get a copyright claim on the music.** The recordings are public
  domain, but automatic checks mix up performances of famous pieces. The table below is what to dispute it with.
- An exported build needs nothing special: `.ogg` files are imported as resources.

## Every file

No credit is owed for any of these. It is given anyway.

### `Audio/Music/` (7 files)

All from the [Musopen Collection as FLAC](https://archive.org/details/MusopenCollectionAsFlac), taken
2026-12-28: recordings that [Musopen](https://musopen.org), a non-profit, paid for by a Kickstarter to release
to the public domain, under the
[Public Domain Mark 1.0](https://creativecommons.org/publicdomain/mark/1.0/). The composers are long out of
copyright. Each was trimmed of silence, evened out and levelled.

| File | Length | Piece | Original, in the collection |
|---|---|---|---|
| `main_menu.ogg` | 4:00 | Mozart, *The Marriage of Figaro*, overture | `Mozart_MarriageOfFigaro/WolfgangAmadeusMozart-MarriageOfFigaro.flac` |
| `day_battle_1.ogg` | 7:42 | Mendelssohn, Symphony No. 4 "Italian", I. Allegro vivace | `Mendelssohn_ItalianSymphony/FelixMendelssohn-SymphonyNo.4InAMajorOp.90italian-01-AllegroVivace.flac` |
| `day_battle_2.ogg` | 4:23 | Mendelssohn, Symphony No. 3 "Scottish", II. Vivace non troppo | `Mendelssohn_ScottishSymphony/FelixMendelssohn-SymphonyNo.3InAMinorscottishOp.56-02-VivaceNonTroppo.flac` |
| `night_battle_1.ogg` | 2:32 | Grieg, *Peer Gynt* Suite No. 1, IV. In the Hall of the Mountain King | `Greig_PeerGynt/EdvardGrieg-PeerGyntSuiteNo.1Op.46-04-InTheHallOfTheMountainKing.flac` |
| `night_battle_2.ogg` | 3:58 | Grieg, *Peer Gynt* Suite No. 1, III. Anitra's Dance | `Greig_PeerGynt/EdvardGrieg-PeerGyntSuiteNo.1Op.46-03-AnitrasDream.flac` |
| `victory.ogg` | 1:38 | Beethoven, *Egmont* overture, its close (from 7:22) | `Beethoven_EgmontOvertureOp.84/LudwigVanBeethoven-EgmontOvertureOp.84.flac` |
| `defeat.ogg` | 2:14 | Grieg, *Peer Gynt* Suite No. 1, II. Åse's Death, its opening | `Greig_PeerGynt/EdvardGrieg-PeerGyntSuiteNo.1Op.46-02-AasesDeath.flac` |

### The packs everything else is from

41 packs from [OpenGameArt](https://opengameart.org), each marked
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) on its page when it was taken. The tables after this
one say which files each was used in.

| Pack | Author | Licence | Taken |
|---|---|---|---|
| [10 Impact/Shield Blocks](https://opengameart.org/content/10-impactshield-blocks) | StarNinjas | CC0 | 2026-12-28 |
| [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx) | rubberduck | CC0 | 2026-12-28 |
| [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx) | rubberduck | CC0 | 2026-12-28 |
| [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2) | rubberduck | CC0 | 2026-12-28 |
| [12 Coin Sound Effects](https://opengameart.org/content/12-coin-sound-effects) | StarNinjas | CC0 | 2026-12-28 |
| [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds) | qubodup | CC0 | 2026-12-28 |
| [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes) | StarNinjas | CC0 | 2026-12-28 |
| [25 CC0 bang / firework SFX](https://opengameart.org/content/25-cc0-bang-firework-sfx) | rubberduck | CC0 | 2026-12-28 |
| [35 wooden cracks/hits/destructions](https://opengameart.org/content/35-wooden-crackshitsdestructions) | qubodup | CC0 | 2026-12-28 |
| [5 Hit Sounds + Dying](https://opengameart.org/content/5-hit-sounds-dying) | TinyWorlds | CC0 | 2026-12-28 |
| [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) | Kenney | CC0 | 2026-12-28 |
| [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) | rubberduck | CC0 | 2026-12-28 |
| [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx) | rubberduck | CC0 | 2026-12-28 |
| [85 Short music jingles](https://opengameart.org/content/85-short-music-jingles) | Kenney | CC0 | 2026-12-28 |
| [AMB Morning Sounds (Perfect Loop)](https://opengameart.org/content/amb-morning-sounds-perfect-loop) | Kresiek The Furry | CC0 | 2026-12-28 |
| [Ambient Bird Sounds](https://opengameart.org/content/ambient-bird-sounds) | isaiah658 | CC0 | 2026-12-28 |
| [Bird,cricket,frog and mosquito sounds](https://opengameart.org/content/birdcricketfrog-and-mosquito-sounds) | Aj_ | CC0 | 2026-12-28 |
| [Breaking Rock](https://opengameart.org/content/breaking-rock) | themightyglider | CC0 | 2026-12-28 |
| [Cave In](https://opengameart.org/content/cave-in) | StarNinjas | CC0 | 2026-12-28 |
| [Chunky Explosion](https://opengameart.org/content/chunky-explosion) | Joth | CC0 | 2026-12-28 |
| [Correct Bell](https://opengameart.org/content/correct-bell) | Fupi | CC0 | 2026-12-28 |
| [Crickets Ambient Noise - loopable](https://opengameart.org/content/crickets-ambient-noise-loopable) | Wolfgang_ | CC0 | 2026-12-28 |
| [Death sounds](https://opengameart.org/content/death-sounds-0) | Exewin | CC0 | 2026-12-28 |
| [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud) | TinyWorlds | CC0 | 2026-12-28 |
| [equipment clicks III](https://opengameart.org/content/equipment-clicks-iii) | LFA | CC0 | 2026-12-28 |
| [Fantasy Accessory SFX Library](https://opengameart.org/content/fantasy-accessory-sfx-library) | Vehicle | CC0 | 2026-12-28 |
| [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library) | Vehicle | CC0 | 2026-12-28 |
| [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) | qubodup | CC0 | 2026-12-28 |
| [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans) | Nocturnal_Vanguard | CC0 | 2026-12-28 |
| [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack) | cicifyre | CC0 | 2026-12-28 |
| [Glass Break](https://opengameart.org/content/glass-break) | TinyWorlds | CC0 | 2026-12-28 |
| [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain) | thebardofblasphemy | CC0 | 2026-12-28 |
| [Gun reload sounds](https://opengameart.org/content/gun-reload-sounds) | SpringySpringo | CC0 | 2026-12-28 |
| [Handgun Reload Sound Effect](https://opengameart.org/content/handgun-reload-sound-effect) | zer0_sol | CC0 | 2026-12-28 |
| [Impact](https://opengameart.org/content/impact) | qubodup | CC0 | 2026-12-28 |
| [Interface Sounds](https://opengameart.org/content/interface-sounds) | Kenney | CC0 | 2026-12-28 |
| [Shotgun Reload Sound effects](https://opengameart.org/content/shotgun-reload-sound-effects) | zer0_sol | CC0 | 2026-12-28 |
| [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack) | artisticdude | CC0 | 2026-12-28 |
| [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library) | bart | CC0 | 2026-12-28 |
| [Tick and Tock](https://opengameart.org/content/tick-and-tock) | cemkalyoncu | CC0 | 2026-12-28 |
| [wind1](https://opengameart.org/content/wind1) | Luke.RUSTLTD | CC0 | 2026-12-28 |

### `Audio/Effects/` (202 files)

| File | Length | Made from |
|---|---|---|
| `aim_1.ogg` | 0.4 s | [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/quiver-leather-squeeze-07.wav`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/metalLatch.ogg` |
| `aim_2.ogg` | 0.4 s | [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/quiver-leather-squeeze-05.wav`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/metalLatch.ogg` |
| `all_out_1.ogg` | 0.8 s | [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `chain_01.ogg`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth1.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_01.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_slam_01.ogg`; [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-3.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `all_out_2.ogg` | 0.8 s | [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `chain_02.ogg`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth2.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_02.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_slam_02.ogg`; [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-4.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `armor_heavy_hit_1.ogg` | 0.3 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMetal.flac`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_hit_01.ogg` |
| `armor_heavy_hit_2.ogg` | 0.3 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMetal.flac`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_hit_04.ogg` |
| `armor_heavy_hit_3.ogg` | 0.3 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMetal.flac`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_hit_05.ogg` |
| `armor_heavy_move_1.ogg` | 0.5 s | [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `chain_01.ogg`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth1.ogg` |
| `armor_heavy_move_2.ogg` | 0.4 s | [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `chain_02.ogg`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth2.ogg` |
| `armor_heavy_move_3.ogg` | 0.8 s | [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `chain_03.ogg`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth3.ogg` |
| `armor_light_hit_1.ogg` | 0.3 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/dropLeather.ogg`; [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/belt-buckle-01.wav` |
| `armor_light_hit_2.ogg` | 0.3 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/dropLeather.ogg`; [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/belt-buckle-04.wav` |
| `armor_light_hit_3.ogg` | 0.3 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/dropLeather.ogg`; [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/belt-buckle-05.wav` |
| `armor_light_move_1.ogg` | 0.3 s | [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/quiver-leather-squeeze-07.wav` |
| `armor_light_move_2.ogg` | 0.4 s | [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/quiver-leather-squeeze-05.wav` |
| `armor_light_move_3.ogg` | 0.4 s | [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/quiver-leather-squeeze-11.wav` |
| `axe_heavy_hit_1.ogg` | 0.6 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/chop.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_cracking_02.ogg`, `metal_hit_01.ogg` |
| `axe_heavy_hit_2.ogg` | 0.6 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/chop.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_cracking_03.ogg`, `metal_hit_02.ogg` |
| `axe_heavy_hit_3.ogg` | 0.6 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/chop.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_cracking_04.ogg`, `metal_hit_03.ogg` |
| `axe_heavy_swing_1.ogg` | 0.4 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-3.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `axe_heavy_swing_2.ogg` | 0.4 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-8.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `axe_heavy_swing_3.ogg` | 0.4 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-9.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `axe_light_hit_1.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/chop.ogg`; [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `blade_01.ogg` |
| `axe_light_hit_2.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/chop.ogg`; [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `blade_02.ogg` |
| `axe_light_hit_3.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/chop.ogg`; [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `blade_03.ogg` |
| `axe_light_swing_1.ogg` | 0.3 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-2.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `axe_light_swing_2.ogg` | 0.3 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-8.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `axe_light_swing_3.ogg` | 0.3 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-5.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `block_land_1.ogg` | 0.7 s | [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_07.ogg`; [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_wood_hit_01.ogg` |
| `block_land_2.ogg` | 0.7 s | [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_07.ogg`; [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_wood_hit_02.ogg` |
| `body_fall_1.ogg` | 0.8 s | [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/dropLeather.ogg`; [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_metal_falling_02.ogg` |
| `body_fall_2.ogg` | 0.4 s | [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/dropLeather.ogg`; [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_metal_falling_03.ogg` |
| `body_fall_3.ogg` | 0.5 s | [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/dropLeather.ogg`; [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_metal_falling_05.ogg` |
| `body_hit_1.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_01.ogg` |
| `body_hit_2.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_02.ogg` |
| `body_hit_3.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_03.ogg` |
| `body_hit_4.ogg` | 0.4 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_04.ogg` |
| `coin_appear_1.ogg` | 0.3 s | [12 Coin Sound Effects](https://opengameart.org/content/12-coin-sound-effects), StarNinjas: `coin.10.ogg` |
| `coin_appear_2.ogg` | 0.2 s | [12 Coin Sound Effects](https://opengameart.org/content/12-coin-sound-effects), StarNinjas: `coin.6.ogg` |
| `coin_pickup_1.ogg` | 0.3 s | [12 Coin Sound Effects](https://opengameart.org/content/12-coin-sound-effects), StarNinjas: `coin.1.ogg` |
| `coin_pickup_2.ogg` | 0.3 s | [12 Coin Sound Effects](https://opengameart.org/content/12-coin-sound-effects), StarNinjas: `coin.3.ogg` |
| `coin_pickup_3.ogg` | 0.3 s | [12 Coin Sound Effects](https://opengameart.org/content/12-coin-sound-effects), StarNinjas: `coin.8.ogg` |
| `coin_pickup_4.ogg` | 0.4 s | [12 Coin Sound Effects](https://opengameart.org/content/12-coin-sound-effects), StarNinjas: `coin.9.ogg` |
| `critical_1.ogg` | 0.7 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_01.ogg`; [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword_clash.1.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_sheet_01.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `metal_07.ogg`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg` |
| `critical_2.ogg` | 0.7 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_02.ogg`; [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword_clash.3.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_sheet_02.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `metal_08.ogg`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg` |
| `critical_3.ogg` | 0.7 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_03.ogg`; [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword_clash.1.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_sheet_01.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `metal_09.ogg`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg` |
| `dirt_break_1.ogg` | 1.3 s | [Cave In](https://opengameart.org/content/cave-in), StarNinjas: `cave_in_-_starninjas.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_03.ogg` |
| `dirt_break_2.ogg` | 1.3 s | [Cave In](https://opengameart.org/content/cave-in), StarNinjas: `cave_in_-_starninjas.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_03.ogg` |
| `dirt_break_3.ogg` | 1.3 s | [Cave In](https://opengameart.org/content/cave-in), StarNinjas: `cave_in_-_starninjas.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_03.ogg` |
| `dirt_hit_1.ogg` | 0.5 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL1.flac`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg` |
| `dirt_hit_2.ogg` | 0.5 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandR1.flac`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg` |
| `dirt_hit_3.ogg` | 0.4 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL2.flac`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg` |
| `dirt_hit_4.ogg` | 0.4 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandR2.flac`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg` |
| `explosion_1.ogg` | 2.9 s | [Chunky Explosion](https://opengameart.org/content/chunky-explosion), Joth: `Chunky Explosion.mp3`; [25 CC0 bang / firework SFX](https://opengameart.org/content/25-cc0-bang-firework-sfx), rubberduck: `cannon_01.ogg`, `bang_03.ogg` |
| `explosion_2.ogg` | 3.2 s | [Chunky Explosion](https://opengameart.org/content/chunky-explosion), Joth: `Chunky Explosion.mp3`; [25 CC0 bang / firework SFX](https://opengameart.org/content/25-cc0-bang-firework-sfx), rubberduck: `cannon_02.ogg`, `bang_03.ogg` |
| `explosion_3.ogg` | 2.6 s | [Chunky Explosion](https://opengameart.org/content/chunky-explosion), Joth: `Chunky Explosion.mp3`; [25 CC0 bang / firework SFX](https://opengameart.org/content/25-cc0-bang-firework-sfx), rubberduck: `cannon_04.ogg`, `bang_03.ogg` |
| `fall.ogg` | 1.2 s | [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_02.ogg` |
| `glass_break_1.ogg` | 1.1 s | [Glass Break](https://opengameart.org/content/glass-break), TinyWorlds: `glass_breaking.wav` |
| `glass_break_2.ogg` | 0.5 s | [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_glass_breaking_01.ogg`, `bfh1_glass_falling_01.ogg` |
| `glass_break_3.ogg` | 1.0 s | [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_glass_breaking_04.ogg`, `bfh1_glass_falling_02.ogg` |
| `glass_break_4.ogg` | 0.8 s | [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_glass_breaking_06.ogg`, `bfh1_glass_falling_04.ogg` |
| `grass_break_1.ogg` | 0.7 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves01.ogg`, `leaves02.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_cracking_01.ogg` |
| `grass_break_2.ogg` | 0.6 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves01.ogg`, `leaves02.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_cracking_01.ogg` |
| `grass_break_3.ogg` | 0.8 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves01.ogg`, `leaves02.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_cracking_01.ogg` |
| `grass_hit_1.ogg` | 0.3 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves01.ogg` |
| `grass_hit_2.ogg` | 0.4 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves02.ogg` |
| `grass_hit_3.ogg` | 0.3 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves01.ogg` |
| `grenade_pin_1.ogg` | 0.2 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/metalLatch.ogg` |
| `grenade_pin_2.ogg` | 0.4 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/metalClick.ogg` |
| `grenade_throw_1.ogg` | 0.4 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-4.wav`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth4.ogg` |
| `grenade_throw_2.ogg` | 0.4 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-8.wav`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth4.ogg` |
| `grenade_throw_3.ogg` | 0.4 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-9.wav`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth4.ogg` |
| `hammer_heavy_hit_1.ogg` | 0.6 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `metal_07.ogg`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg` |
| `hammer_heavy_hit_2.ogg` | 0.8 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `metal_08.ogg`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg` |
| `hammer_heavy_hit_3.ogg` | 0.6 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `metal_09.ogg`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_wood_hit_01.ogg` |
| `hammer_heavy_swing_1.ogg` | 0.5 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-8.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `hammer_heavy_swing_2.ogg` | 0.5 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-3.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `hammer_heavy_swing_3.ogg` | 0.5 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-9.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `hammer_light_hit_1.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_hit_01.ogg`; [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_wood_hit_02.ogg` |
| `hammer_light_hit_2.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_hit_04.ogg`; [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_wood_hit_02.ogg` |
| `hammer_light_hit_3.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_hit_05.ogg`; [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_wood_hit_02.ogg` |
| `hammer_light_swing_1.ogg` | 0.3 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-10.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `hammer_light_swing_2.ogg` | 0.3 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-2.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `hammer_light_swing_3.ogg` | 0.3 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-4.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `hmg_reload.ogg` | 1.8 s | [Gun reload sounds](https://opengameart.org/content/gun-reload-sounds), SpringySpringo: `assaultriflereload1_0.wav`; [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `chain_03.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_close_01.ogg` |
| `hmg_shot_1.ogg` | 1.5 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/AK-47/C_36P.wav` |
| `hmg_shot_2.ogg` | 1.6 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/AK-47/C_36P.wav` |
| `hmg_shot_3.ogg` | 1.6 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/AK-47/C_36P.wav` |
| `land_1.ogg` | 0.4 s | [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/boots-leather-jump-01.wav`; [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL1.flac` |
| `land_2.ogg` | 0.5 s | [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/boots-leather-jump-02.wav`; [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL2.flac` |
| `land_3.ogg` | 0.3 s | [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/boots-leather-jump-03.wav`; [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL3.flac` |
| `lmg_reload.ogg` | 1.6 s | [Gun reload sounds](https://opengameart.org/content/gun-reload-sounds), SpringySpringo: `assaultriflereload1_0.wav`; [equipment clicks III](https://opengameart.org/content/equipment-clicks-iii), LFA: `equipment_clicks3.wav` |
| `lmg_shot_1.ogg` | 1.3 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/AK-47/C_34P.wav` |
| `lmg_shot_2.ogg` | 1.3 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/AK-47/C_34P.wav` |
| `lmg_shot_3.ogg` | 1.3 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/AK-47/C_34P.wav` |
| `mark_1.ogg` | 0.4 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/pluck_001.ogg`; [Tick and Tock](https://opengameart.org/content/tick-and-tock), cemkalyoncu: `tick2.wav` |
| `mark_2.ogg` | 0.4 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/pluck_001.ogg`; [Tick and Tock](https://opengameart.org/content/tick-and-tock), cemkalyoncu: `tick2.wav` |
| `medkit_heal_1.ogg` | 0.5 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth1.ogg`; [Fantasy Accessory SFX Library](https://opengameart.org/content/fantasy-accessory-sfx-library), Vehicle: `sfx/vial-glass-round-uncork-01.wav`; [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `item_gem_03.ogg` |
| `medkit_heal_2.ogg` | 0.3 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth2.ogg`; [Fantasy Accessory SFX Library](https://opengameart.org/content/fantasy-accessory-sfx-library), Vehicle: `sfx/vial-glass-round-uncork-02.wav`; [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `item_gem_03.ogg` |
| `medkit_open_1.ogg` | 0.5 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/clothBelt2.ogg`, `OGG/beltHandle1.ogg` |
| `medkit_open_2.ogg` | 0.7 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/clothBelt.ogg` |
| `pistol_reload_1.ogg` | 1.3 s | [Handgun Reload Sound Effect](https://opengameart.org/content/handgun-reload-sound-effect), zer0_sol: `reload.wav` |
| `pistol_reload_2.ogg` | 1.2 s | [Handgun Reload Sound Effect](https://opengameart.org/content/handgun-reload-sound-effect), zer0_sol: `reload.wav` |
| `pistol_shot_1.ogg` | 0.5 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/Walther PPQ/X_31P.wav` |
| `pistol_shot_2.ogg` | 0.5 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/Walther PPQ/X_31P.wav` |
| `pistol_shot_3.ogg` | 0.7 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/Bersa/F_41P.wav` |
| `pistol_shot_4.ogg` | 0.7 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/Bersa/F_41P.wav` |
| `put_together_1.ogg` | 1.0 s | [Cave In](https://opengameart.org/content/cave-in), StarNinjas: `cave_in_-_starninjas.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_03.ogg`, `hit_02.ogg`; [35 wooden cracks/hits/destructions](https://opengameart.org/content/35-wooden-crackshitsdestructions), qubodup: `wood_impact/crack07.mp3.flac`; [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac` |
| `put_together_2.ogg` | 1.0 s | [Cave In](https://opengameart.org/content/cave-in), StarNinjas: `cave_in_-_starninjas.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_03.ogg`, `hit_04.ogg`; [35 wooden cracks/hits/destructions](https://opengameart.org/content/35-wooden-crackshitsdestructions), qubodup: `wood_impact/crack09.mp3.flac`; [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac` |
| `rifle_reload_1.ogg` | 1.2 s | [Gun reload sounds](https://opengameart.org/content/gun-reload-sounds), SpringySpringo: `assaultriflereload1_0.wav`; [equipment clicks III](https://opengameart.org/content/equipment-clicks-iii), LFA: `equipment_clicks3.wav` |
| `rifle_reload_2.ogg` | 1.1 s | [Gun reload sounds](https://opengameart.org/content/gun-reload-sounds), SpringySpringo: `assaultriflereload1_0.wav`, `gunreload1.wav`; [equipment clicks III](https://opengameart.org/content/equipment-clicks-iii), LFA: `equipment_clicks3.wav` |
| `rifle_shot_1.ogg` | 0.9 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/AR-15/D_24P.wav` |
| `rifle_shot_2.ogg` | 0.9 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/AR-15/D_24P.wav` |
| `rifle_shot_3.ogg` | 0.8 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/SKS/U_19P.wav` |
| `rifle_shot_4.ogg` | 0.8 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/SKS/U_19P.wav` |
| `shield_bash_1.ogg` | 0.4 s | [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_01.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_slam_01.ogg` |
| `shield_bash_2.ogg` | 0.5 s | [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_02.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_slam_02.ogg` |
| `shield_bash_3.ogg` | 0.5 s | [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_03.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_slam_03.ogg` |
| `shield_metal_block_1.ogg` | 0.8 s | [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword_clash.1.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_sheet_01.ogg` |
| `shield_metal_block_2.ogg` | 0.6 s | [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword_clash.3.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_sheet_02.ogg` |
| `shield_metal_block_3.ogg` | 0.4 s | [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword_clash.5.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_sheet_04.ogg` |
| `shield_metal_block_4.ogg` | 0.2 s | [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword_clash.8.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_sheet_05.ogg` |
| `shield_metal_break_1.ogg` | 1.5 s | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_slam_01.ogg`, `metal_falling_01.ogg` |
| `shield_metal_break_2.ogg` | 0.9 s | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_slam_01.ogg`, `metal_falling_02.ogg` |
| `shield_raise_1.ogg` | 0.5 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth1.ogg`, `OGG/handleSmallLeather.ogg`; [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/belt-buckle-05.wav` |
| `shield_raise_2.ogg` | 0.3 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth2.ogg`, `OGG/handleSmallLeather.ogg`; [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/belt-buckle-05.wav` |
| `shield_raise_3.ogg` | 0.5 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/cloth3.ogg`, `OGG/handleSmallLeather.ogg`; [Fantasy Weapons and Apparel SFX Library](https://opengameart.org/content/fantasy-weapons-and-apparel-sfx-library), Vehicle: `sfx/belt-buckle-05.wav` |
| `shield_wood_block_1.ogg` | 0.6 s | [10 Impact/Shield Blocks](https://opengameart.org/content/10-impactshield-blocks), StarNinjas: `impact.1.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_hit_01.ogg` |
| `shield_wood_block_2.ogg` | 0.3 s | [10 Impact/Shield Blocks](https://opengameart.org/content/10-impactshield-blocks), StarNinjas: `impact.3.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_hit_03.ogg` |
| `shield_wood_block_3.ogg` | 0.4 s | [10 Impact/Shield Blocks](https://opengameart.org/content/10-impactshield-blocks), StarNinjas: `impact.6.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_hit_04.ogg` |
| `shield_wood_block_4.ogg` | 0.3 s | [10 Impact/Shield Blocks](https://opengameart.org/content/10-impactshield-blocks), StarNinjas: `impact.9.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_hit_08.ogg` |
| `shield_wood_break_1.ogg` | 0.7 s | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_breaking_01.ogg`, `wood_falling_01.ogg` |
| `shield_wood_break_2.ogg` | 0.5 s | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_breaking_02.ogg`, `wood_falling_02.ogg` |
| `shotgun_pump_1.ogg` | 0.5 s | [Shotgun Reload Sound effects](https://opengameart.org/content/shotgun-reload-sound-effects), zer0_sol: `ShotgunSounds/Rack.mp3` |
| `shotgun_pump_2.ogg` | 0.5 s | [Shotgun Reload Sound effects](https://opengameart.org/content/shotgun-reload-sound-effects), zer0_sol: `ShotgunSounds/Rack.mp3` |
| `shotgun_reload_1.ogg` | 1.7 s | [Shotgun Reload Sound effects](https://opengameart.org/content/shotgun-reload-sound-effects), zer0_sol: `ShotgunSounds/First Shell.mp3`, `ShotgunSounds/Rack.mp3` |
| `shotgun_reload_2.ogg` | 1.8 s | [Shotgun Reload Sound effects](https://opengameart.org/content/shotgun-reload-sound-effects), zer0_sol: `ShotgunSounds/Shell in Chamber.mp3`, `ShotgunSounds/Rack.mp3` |
| `shotgun_shot_1.ogg` | 1.1 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/Nova/O_17P.wav` |
| `shotgun_shot_2.ogg` | 1.1 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/Nova/O_17P.wav` |
| `shotgun_shot_3.ogg` | 1.0 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/CD/H_16P.wav` |
| `shotgun_shot_4.ogg` | 1.0 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/CD/H_16P.wav` |
| `sniper_reload_1.ogg` | 1.2 s | [Gun reload sounds](https://opengameart.org/content/gun-reload-sounds), SpringySpringo: `gunreload1.wav` |
| `sniper_reload_2.ogg` | 1.3 s | [Gun reload sounds](https://opengameart.org/content/gun-reload-sounds), SpringySpringo: `gunreload1.wav`, `shotguncock_0.wav` |
| `sniper_shot_1.ogg` | 1.1 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/Mosin Nagant/M_26P.wav` |
| `sniper_shot_2.ogg` | 1.1 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/Mosin Nagant/M_26P.wav` |
| `sniper_shot_3.ogg` | 1.2 s | [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library), bart: `Prepared SFX Library/Mosin Nagant/M_26P.wav` |
| `stabilize_1.ogg` | 0.8 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/clothBelt.ogg`; [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_01.ogg` |
| `stabilize_2.ogg` | 0.8 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/clothBelt2.ogg`, `OGG/beltHandle1.ogg`; [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `hit_03.ogg` |
| `step_dirt_1.ogg` | 0.4 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL1.flac` |
| `step_dirt_2.ogg` | 0.4 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandR1.flac` |
| `step_dirt_3.ogg` | 0.3 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL2.flac` |
| `step_dirt_4.ogg` | 0.3 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandR2.flac` |
| `step_dirt_5.ogg` | 0.3 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL3.flac` |
| `step_dirt_6.ogg` | 0.3 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandR3.flac` |
| `step_grass_1.ogg` | 0.4 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves01.ogg`; [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL1.flac` |
| `step_grass_2.ogg` | 0.5 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves02.ogg`; [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandR1.flac` |
| `step_grass_3.ogg` | 0.4 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves01.ogg`; [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL2.flac` |
| `step_grass_4.ogg` | 0.5 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves02.ogg`; [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandR2.flac` |
| `step_grass_5.ogg` | 0.3 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves01.ogg`; [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandL3.flac` |
| `step_grass_6.ogg` | 0.4 s | [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud), TinyWorlds: `leaves02.ogg`; [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-SandR3.flac` |
| `step_stone_1.ogg` | 0.3 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-StoneL1.flac` |
| `step_stone_2.ogg` | 0.3 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-StoneR1.flac` |
| `step_stone_3.ogg` | 0.3 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-StoneL2.flac` |
| `step_stone_4.ogg` | 0.3 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-StoneR2.flac` |
| `step_stone_5.ogg` | 0.3 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-StoneL3.flac` |
| `step_stone_6.ogg` | 0.3 s | [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone), qubodup: `Fantozzi-footsteps/flac/Fantozzi-StoneR3.flac` |
| `step_wood_1.ogg` | 0.2 s | [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_footstep_wood_01.ogg` |
| `step_wood_2.ogg` | 0.2 s | [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_footstep_wood_02.ogg` |
| `step_wood_3.ogg` | 0.1 s | [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_footstep_wood_03.ogg` |
| `step_wood_4.ogg` | 0.2 s | [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_footstep_wood_04.ogg` |
| `stone_break_1.ogg` | 0.8 s | [Breaking Rock](https://opengameart.org/content/breaking-rock), themightyglider: `rock_break.ogg`; [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `stones_03.ogg` |
| `stone_break_2.ogg` | 0.6 s | [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_rock_breaking_01.ogg`; [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `stones_02.ogg` |
| `stone_break_3.ogg` | 1.0 s | [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_rock_breaking_02.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_02.ogg` |
| `stone_break_4.ogg` | 0.9 s | [Breaking Rock](https://opengameart.org/content/breaking-rock), themightyglider: `rock_break.ogg`; [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_rock_falling_01.ogg` |
| `stone_hit_1.ogg` | 0.6 s | [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_rock_falling_03.ogg`; [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactStone.flac` |
| `stone_hit_2.ogg` | 0.3 s | [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_rock_falling_05.ogg`; [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactStone.flac` |
| `stone_hit_3.ogg` | 0.3 s | [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_rock_falling_07.ogg`; [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactStone.flac` |
| `stone_hit_4.ogg` | 0.3 s | [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), rubberduck: `bfh1_rock_falling_08.ogg`; [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactStone.flac` |
| `stun_1.ogg` | 1.3 s | [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword_clash.1.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_sheet_01.ogg`; a ringing tone made for the game |
| `stun_2.ogg` | 1.3 s | [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword_clash.3.ogg`; [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `metal_sheet_02.ogg`; a ringing tone made for the game |
| `sword_heavy_hit_1.ogg` | 1.0 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword - StarNinjas/sword.1.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_02.ogg` |
| `sword_heavy_hit_2.ogg` | 0.7 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac`; [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword - StarNinjas/sword.7.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_02.ogg` |
| `sword_heavy_hit_3.ogg` | 0.7 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword - StarNinjas/sword.8.ogg`; [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `slam_02.ogg` |
| `sword_heavy_swing_1.ogg` | 0.4 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-3.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `sword_heavy_swing_2.ogg` | 0.4 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-4.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `sword_heavy_swing_3.ogg` | 0.4 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-9.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `sword_light_hit_1.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword - StarNinjas/sword.3.ogg` |
| `sword_light_hit_2.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat02.flac`; [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword - StarNinjas/sword.4.ogg` |
| `sword_light_hit_3.ogg` | 0.5 s | [Impact](https://opengameart.org/content/impact), qubodup: `qubodupImpact/qubodupImpactMeat01.flac`; [20 Sword Sound Effects (Attacks and Clashes)](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes), StarNinjas: `sword - StarNinjas/sword.6.ogg` |
| `sword_light_swing_1.ogg` | 0.2 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-1.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `sword_light_swing_2.ogg` | 0.2 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-6.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `sword_light_swing_3.ogg` | 0.2 s | [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack), artisticdude: `swishes/swish-7.wav`; [100 CC0 SFX #2](https://opengameart.org/content/100-cc0-sfx-2), rubberduck: `sfx100v2_air_03.ogg` |
| `wood_break_1.ogg` | 1.1 s | [35 wooden cracks/hits/destructions](https://opengameart.org/content/35-wooden-crackshitsdestructions), qubodup: `wood_impact/crack07.mp3.flac` |
| `wood_break_2.ogg` | 1.2 s | [35 wooden cracks/hits/destructions](https://opengameart.org/content/35-wooden-crackshitsdestructions), qubodup: `wood_impact/crack09.mp3.flac` |
| `wood_break_3.ogg` | 1.3 s | [35 wooden cracks/hits/destructions](https://opengameart.org/content/35-wooden-crackshitsdestructions), qubodup: `wood_impact/impactwood07.mp3.flac` |
| `wood_break_4.ogg` | 0.6 s | [35 wooden cracks/hits/destructions](https://opengameart.org/content/35-wooden-crackshitsdestructions), qubodup: `wood_impact/impactwood14.mp3.flac` |
| `wood_break_5.ogg` | 0.8 s | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_breaking_02.ogg`, `wood_falling_05.ogg` |
| `wood_hit_1.ogg` | 0.2 s | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_hit_01.ogg`, `wood_cracking_01.ogg` |
| `wood_hit_2.ogg` | 0.3 s | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_hit_02.ogg`, `wood_cracking_02.ogg` |
| `wood_hit_3.ogg` | 0.3 s | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_hit_04.ogg`, `wood_cracking_03.ogg` |
| `wood_hit_4.ogg` | 0.2 s | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_hit_06.ogg`, `wood_cracking_04.ogg` |
| `wood_hit_5.ogg` | 0.3 s | [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), rubberduck: `wood_hit_08.ogg`, `wood_cracking_02.ogg` |

### `Audio/Voices/` (58 files)

| File | Length | Made from |
|---|---|---|
| `man_1_death_1.ogg` | 0.6 s | [5 Hit Sounds + Dying](https://opengameart.org/content/5-hit-sounds-dying), TinyWorlds: `ogg/die1.ogg` |
| `man_1_death_2.ogg` | 0.8 s | [Death sounds](https://opengameart.org/content/death-sounds-0), Exewin: `exewinDeathSoundsPack/4.ogg` |
| `man_1_death_3.ogg` | 1.1 s | [Death sounds](https://opengameart.org/content/death-sounds-0), Exewin: `exewinDeathSoundsPack/6.ogg` |
| `man_1_effort_1.ogg` | 0.3 s | [5 Hit Sounds + Dying](https://opengameart.org/content/5-hit-sounds-dying), TinyWorlds: `ogg/hit2.ogg` |
| `man_1_effort_2.ogg` | 0.3 s | [5 Hit Sounds + Dying](https://opengameart.org/content/5-hit-sounds-dying), TinyWorlds: `ogg/hit4.ogg` |
| `man_1_hurt_1.ogg` | 0.4 s | [5 Hit Sounds + Dying](https://opengameart.org/content/5-hit-sounds-dying), TinyWorlds: `ogg/hit1.ogg` |
| `man_1_hurt_2.ogg` | 0.4 s | [5 Hit Sounds + Dying](https://opengameart.org/content/5-hit-sounds-dying), TinyWorlds: `ogg/hit2.ogg` |
| `man_1_hurt_3.ogg` | 0.5 s | [5 Hit Sounds + Dying](https://opengameart.org/content/5-hit-sounds-dying), TinyWorlds: `ogg/hit3.ogg` |
| `man_1_hurt_4.ogg` | 0.4 s | [5 Hit Sounds + Dying](https://opengameart.org/content/5-hit-sounds-dying), TinyWorlds: `ogg/hit5.ogg` |
| `man_2_death_1.ogg` | 1.3 s | [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain), thebardofblasphemy: `death pain grunts.wav` |
| `man_2_death_2.ogg` | 1.5 s | [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain), thebardofblasphemy: `death pain grunts.wav` |
| `man_2_death_3.ogg` | 1.8 s | [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain), thebardofblasphemy: `death pain grunts.wav` |
| `man_2_death_4.ogg` | 1.3 s | [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain), thebardofblasphemy: `death pain grunts.wav` |
| `man_2_effort_1.ogg` | 0.4 s | [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain), thebardofblasphemy: `death pain grunts.wav` |
| `man_2_effort_2.ogg` | 0.4 s | [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain), thebardofblasphemy: `death pain grunts.wav` |
| `man_2_hurt_1.ogg` | 0.4 s | [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain), thebardofblasphemy: `death pain grunts.wav` |
| `man_2_hurt_2.ogg` | 0.7 s | [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain), thebardofblasphemy: `death pain grunts.wav` |
| `man_2_hurt_3.ogg` | 0.8 s | [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain), thebardofblasphemy: `death pain grunts.wav` |
| `man_2_hurt_4.ogg` | 0.4 s | [grunts of male death and pain](https://opengameart.org/content/grunts-male-death-and-pain), thebardofblasphemy: `death pain grunts.wav` |
| `man_3_death_1.ogg` | 0.7 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-05.flac` |
| `man_3_death_2.ogg` | 0.8 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-10.flac` |
| `man_3_death_3.ogg` | 0.8 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-15.flac` |
| `man_3_effort_1.ogg` | 0.4 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-08.flac` |
| `man_3_effort_2.ogg` | 0.3 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-11.flac` |
| `man_3_effort_3.ogg` | 0.3 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-12.flac` |
| `man_3_hurt_1.ogg` | 0.4 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-01.flac` |
| `man_3_hurt_2.ogg` | 0.5 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-04.flac` |
| `man_3_hurt_3.ogg` | 0.4 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-06.flac` |
| `man_3_hurt_4.ogg` | 0.5 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-09.flac` |
| `man_3_hurt_5.ogg` | 0.4 s | [15 vocal male strain/hurt/pain/jump sounds](https://opengameart.org/content/15-vocal-male-strainhurtpainjump-sounds), qubodup: `slightscream-14.flac` |
| `woman_1_death_1.ogg` | 0.8 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_1_death_2.ogg` | 0.7 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_1_death_3.ogg` | 0.9 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_1_effort_1.ogg` | 0.2 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_1_effort_2.ogg` | 0.4 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_1_hurt_1.ogg` | 0.6 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_1_hurt_2.ogg` | 0.6 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_1_hurt_3.ogg` | 0.4 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_1_hurt_4.ogg` | 0.6 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_1_hurt_5.ogg` | 0.5 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_2_death_1.ogg` | 0.8 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_2_death_2.ogg` | 0.7 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_2_death_3.ogg` | 0.4 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 1/damaged1.wav` |
| `woman_2_effort_1.ogg` | 0.3 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 1/attack1.wav` |
| `woman_2_effort_2.ogg` | 0.4 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 1/attack2.wav` |
| `woman_2_effort_3.ogg` | 0.4 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 1/attack3.wav` |
| `woman_2_hurt_1.ogg` | 0.3 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 1/damaged1.wav` |
| `woman_2_hurt_2.ogg` | 0.4 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 1/damaged2.wav` |
| `woman_2_hurt_3.ogg` | 0.3 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 1/damaged3.wav` |
| `woman_3_death_1.ogg` | 1.0 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_3_death_2.ogg` | 0.9 s | [Female Hurt Grunts & Groans](https://opengameart.org/content/female-hurt-grunts-groans), Nocturnal_Vanguard: `female_hurt_grunts_groans_1.ogg` |
| `woman_3_death_3.ogg` | 0.6 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 3/damaged1.wav` |
| `woman_3_effort_1.ogg` | 0.2 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 3/attack1.wav` |
| `woman_3_effort_2.ogg` | 0.3 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 3/attack2.wav` |
| `woman_3_effort_3.ogg` | 0.4 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 3/attack3.wav` |
| `woman_3_hurt_1.ogg` | 0.4 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 3/damaged1.wav` |
| `woman_3_hurt_2.ogg` | 0.3 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 3/damaged2.wav` |
| `woman_3_hurt_3.ogg` | 0.3 s | [Female RPG Voice Starter Pack](https://opengameart.org/content/female-rpg-voice-starter-pack), cicifyre: `RPG Voice Starter Pack/Type 3/damaged3.wav` |

### `Audio/Interface/` (32 files)

| File | Length | Made from |
|---|---|---|
| `action_unavailable.ogg` | 0.1 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/error_008.ogg` |
| `buy_1.ogg` | 0.7 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/handleCoins.ogg` |
| `buy_2.ogg` | 0.3 s | [12 Coin Sound Effects](https://opengameart.org/content/12-coin-sound-effects), StarNinjas: `coin.3.ogg` |
| `confirm.ogg` | 0.3 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/confirmation_001.ogg` |
| `cursor_move.ogg` | 0.0 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/select_001.ogg` |
| `equip_1.ogg` | 0.5 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/clothBelt.ogg` |
| `equip_2.ogg` | 0.3 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/beltHandle2.ogg` |
| `error.ogg` | 0.2 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/error_006.ogg` |
| `hire.ogg` | 0.5 s | [85 Short music jingles](https://opengameart.org/content/85-short-music-jingles), Kenney: `OGG/jingles_PIZZA/jingles_PIZZA16.ogg`; [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/bookPlace1.ogg` |
| `learn.ogg` | 1.1 s | [85 Short music jingles](https://opengameart.org/content/85-short-music-jingles), Kenney: `OGG/jingles_PIZZA/jingles_PIZZA02.ogg`; [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), rubberduck: `item_gem_04.ogg` |
| `match_start.ogg` | 1.2 s | [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `gong_01.ogg`; [85 Short music jingles](https://opengameart.org/content/85-short-music-jingles), Kenney: `OGG/jingles_PIZZA/jingles_PIZZA13.ogg` |
| `menu_back.ogg` | 0.1 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/back_002.ogg` |
| `menu_close.ogg` | 0.2 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/bookClose.ogg` |
| `menu_hover.ogg` | 0.0 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/tick_004.ogg` |
| `menu_move.ogg` | 0.0 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/select_002.ogg` |
| `menu_open.ogg` | 0.4 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/bookOpen.ogg`, `OGG/bookFlip2.ogg` |
| `menu_select.ogg` | 0.2 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/select_004.ogg` |
| `menu_tab_1.ogg` | 0.4 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/bookFlip2.ogg` |
| `menu_tab_2.ogg` | 0.2 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/bookFlip3.ogg` |
| `player_joined.ogg` | 1.1 s | [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `bell_01.ogg`; [85 Short music jingles](https://opengameart.org/content/85-short-music-jingles), Kenney: `OGG/jingles_PIZZA/jingles_PIZZA15.ogg` |
| `reaction_open.ogg` | 0.4 s | [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), rubberduck: `bell_02.ogg`; [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/maximize_006.ogg` |
| `reaction_tick.ogg` | 0.1 s | [Tick and Tock](https://opengameart.org/content/tick-and-tock), cemkalyoncu: `tick2.wav` |
| `select_action.ogg` | 0.1 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/toggle_001.ogg` |
| `select_unit_1.ogg` | 0.1 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/pluck_001.ogg` |
| `select_unit_2.ogg` | 0.1 s | [Interface Sounds](https://opengameart.org/content/interface-sounds), Kenney: `Audio/pluck_002.ogg` |
| `sell_1.ogg` | 0.4 s | [12 Coin Sound Effects](https://opengameart.org/content/12-coin-sound-effects), StarNinjas: `coin.5.ogg` |
| `sell_2.ogg` | 0.2 s | [12 Coin Sound Effects](https://opengameart.org/content/12-coin-sound-effects), StarNinjas: `coin.7.ogg` |
| `timer_tick.ogg` | 0.2 s | [Tick and Tock](https://opengameart.org/content/tick-and-tock), cemkalyoncu: `tick.wav` |
| `timer_warning.ogg` | 1.6 s | [Correct Bell](https://opengameart.org/content/correct-bell), Fupi: `bell.wav` |
| `turn_enemy.ogg` | 0.9 s | [85 Short music jingles](https://opengameart.org/content/85-short-music-jingles), Kenney: `OGG/jingles_PIZZA/jingles_PIZZA11.ogg` |
| `turn_yours.ogg` | 0.8 s | [85 Short music jingles](https://opengameart.org/content/85-short-music-jingles), Kenney: `OGG/jingles_PIZZA/jingles_PIZZA10.ogg` |
| `unequip.ogg` | 0.3 s | [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects), Kenney: `OGG/dropLeather.ogg` |

### `Audio/Ambience/` (8 files)

| File | Length | Made from |
|---|---|---|
| `day_birds.ogg` | 63.2 s | [AMB Morning Sounds (Perfect Loop)](https://opengameart.org/content/amb-morning-sounds-perfect-loop), Kresiek The Furry: `amb_morning.wav` |
| `day_call.ogg` | 0.2 s | [Bird,cricket,frog and mosquito sounds](https://opengameart.org/content/birdcricketfrog-and-mosquito-sounds), Aj_: `birdsCrickets/bird2.wav` |
| `dusk_birds.ogg` | 29.7 s | [Ambient Bird Sounds](https://opengameart.org/content/ambient-bird-sounds), isaiah658: `birds-isaiah658.ogg` |
| `night_call_1.ogg` | 0.8 s | [Bird,cricket,frog and mosquito sounds](https://opengameart.org/content/birdcricketfrog-and-mosquito-sounds), Aj_: `birdsCrickets/birdNight.wav` |
| `night_call_2.ogg` | 0.7 s | [Bird,cricket,frog and mosquito sounds](https://opengameart.org/content/birdcricketfrog-and-mosquito-sounds), Aj_: `birdsCrickets/frog.wav` |
| `night_call_3.ogg` | 2.3 s | [Bird,cricket,frog and mosquito sounds](https://opengameart.org/content/birdcricketfrog-and-mosquito-sounds), Aj_: `birdsCrickets/cricket2.wav` |
| `night_crickets.ogg` | 21.2 s | [Crickets Ambient Noise - loopable](https://opengameart.org/content/crickets-ambient-noise-loopable), Wolfgang_: `crickets-oneloop.mp3` |
| `wind.ogg` | 52.0 s | [wind1](https://opengameart.org/content/wind1), Luke.RUSTLTD: `wind1.wav` |

