# CLAUDE.md

Working notes for VoxelSkirmish, a turn-based tactics prototype (XCOM / Star Wars: Zero Company) in Godot
4.7 on a voxel grid. `README.md` has the player-facing rules and controls; this file is about
working in the code.

It is a fork of VCOM (git remote `upstream`, fetch only: never push there), being turned into a
different game: a campaign of rosters kept in menus, as in Mordheim or Necromunda, fought out in battles
between two players or against the computer. It was first cut back to its combat (2026-12-26). The main
scene is `Scenes/MainMenu.tscn`, and every battle `Scenes/Battle.tscn`, on ground put together from plots and
parcels (`Scenes/TestMap.tscn`, the map there was, is for tests). Git keeps what went, at 1340af70. `BoundaryMap`, in `Docs/`, was TestMap's field and forest without the house and lamps.

## Layout

The git root is `VoxelSkirmish/`; the Godot project is `vcom/`, which is where commands are run from.
`MagicaVoxel/` holds source `.vox` art outside the project: `Blocks/`, `Plants/` and `Items/` the
crate, ground, trees and props (the axes and hammers made by its `make_melee_weapons.py`); `Buildings/` the building pieces, all four in the game (`SimpleWall1`,
`SimpleTruss1`, `SimpleRoof1`, drawn by hand, and `SimpleWindow1`, made from the wall by its
`make_windows.py`: `Docs/LEVELS.md` has their offset and turn); `Lamps/` the street lamp,
drawn whole and cut into the game's three pieces by its `make_street_lamp.py` (`Lamps/README.md`);
`CharacterInspiration/` references, the plain figure, `Character_Bigger.vox`, and the first one it
replaced, `BaseCharacter.vox`, no longer in the game. The fence, the stone wall and the tall grass have
their only copies in `vcom/Blocks/`. `Icons/` holds placeholder icons for the UI; those in the game are copied to `vcom/UI/Icons/`.
`todo.txt` is the user's own plan for the game.
`MagicaVoxel/Characters/` is where the twelve unit types' models are made: read its `README.md`, `GUIDE.md`,
`RIG.md` and `PALETTE.md` (a faction's shared colours) first; `python MagicaVoxel/Characters/_tools/build.py DwarfGuardian` redraws one and puts it in the game.

The look is style 05 of VCOM's visual styles, Colour Bounce: in every combat map's Environment, sky and
sun (sun from the camera's left, blue procedural sky, SSAO and SSIL), plus 4x MSAA in `project.godot`.
It is the look by day; at dusk and at night `TimeOfDay` lights copies of them otherwise
(`Docs/LIGHTS.md`). `Docs/ANIMATIONS.md` documents the characters' rig and animations in full: where they came
from, every clip, every decision and gap, and recipes for adding more. Read it before touching them.

`Docs/` holds what was split out of this file to keep it under its 150,000-character limit, a
subsystem a file, each with how it works in full, how to probe it and its known gaps: `ACTION_CAMERA.md` (the
camera over a shoulder as an attack is lined up, and close on attacks as they play out; slow motion), `AMMO.md` (a
gun's magazine and reloading), `BLOOD.md`, `CAMERA.md` (how the tactical camera moves), `CUTAWAY.md` (seeing inside
buildings: the floor selector, cutting the level away from the view), `DESTRUCTION.md` (adding a
breakable block, voxel wear, loose models, the physics of debris), `DYING.md` (going down, being brought up, dying for good, wounds
kept between battles), `ENEMY_AI.md` (how the computer's units decide, what they know and bring), `FACTIONS.md` (the three factions, their unit types
and every skill and action of theirs), `FOG.md` (the fog of war: who is revealed
to whom, how it is shown, turning it off), `GAMEPAD.md` (its on-screen keyboard too), `GLASS.md` (glass
in voxel models and windows: how it is drawn, what a window is to the rules, shattering and its
shards, the window piece, the importer's part), `GRENADES.md`, `HUD.md` (an attack lined up, the action bar's
icons and caption, health over units, what shows in which view, Additional Info on a unit, the Controls tab),
`HUNKER.md`, `LEVELS.md` (combat maps as levels of voxel pieces: the volume, drawing it, edges),
`LEVEL_EDITOR.md` (the level editor that paints them: every control, making a map, adding pieces),
`LIGHTS.md` (glowing voxels, lamps and the light they cast, the time of day: making a lamp in
MagicaVoxel and overriding it, omni and area lights, broken lamps going dark),
`MEDKIT.md`, `MELEE.md` (the melee weapons and their rules, critical hits, stunning, Armor Piercing, Armor and Defense,
adding a weapon), `MULTIPLAYER.md` (the server every battle runs on, the line to it, matches between two
players, a dedicated server), `MENUS.md` (the main menu and its dialogs, rosters and saving them, hiring,
the shop, recolouring, settings, and recipes for adding a page, a setting, a faction, a unit type), `PLOTS.md` (plots
and parcels: how each battle's ground is drawn and laid, and making either), `ROSTER.md`
(characters and the units they become, equipment, items and the inventory), `SHIELDS.md` (the shields, raising one as a hit
lands, how the battle holds an attack for it, hunkering behind the Tower Shield), `SHOOTING.md` (sight and
leaning out, lining up, confirming and settling shots and strikes), `SKILLS.md`, `SOUND.md` (every sound and
piece of music, where each file is from, and the rules for adding one) and `VOXELS.md` (every
voxel model: how it is drawn and recoloured, and adding one). `Docs/ANIMATIONS.md` is the figure's in the
same way. This file keeps a summary of each and every rule that must not drift. Read a subsystem's file
before touching it, and put new detail about it there, not here; when this file nears the limit again,
split another subsystem out the same way.

```
vcom/Scripts/
  Unit.gd              a unit on the map, showing what the battle says of its Combatant (state, the map's own copy):
                       take_facts(), settle(); walking; shoot_at(), strike(), throw_at(), take_hit(), each playing out
                       what was already decided; carries(tag);
                       stunned -> stun_changed; be_pushed(), be_slammed(), reel() (a hammer's push, a stun, as seen);
                       model (its CharacterModel) and the calls that only show things on it: aim_at(), ready_strike(),
                       ready_throw(), stand_easy(), celebrate(), dodge(), recover(), lean_out() / lean_back() (out
                       of its cover, while a shot sees it there); aim_point() (a target's eye, lean() further out
                       while it leans); step_out() / step_back() (its figure alone, beside its cover while a shot
                       taken from there is lined up); head() (where its figure has it); set_see_through();
                       hurt (every hit that takes health, where it landed and how: for Blood); hit_from,
                       hit_blasted, hit_at, hit_sweep (the last hit: the way the figure falls or breaks apart);
                       is_up(), is_down(); go_down(), get_up(), rise(), die() (Docs/DYING.md);
                       hunkered (HunkerDownAction; until a move, a fall or its next start_turn()) -> hunker_changed;
                       rounds (its gun's magazine; one off in shoot_at()) -> rounds_changed,
                       magazine_size(), has_magazine(), can_fire(), can_reload(), reload_cost(), reload() (full at
                       the clip's seat); is_wounded(), use_medkit()
                       (the heal seen at the clip's apply; itself too),
                       attend() (turned to an ally a medkit is lined up on; at itself, looking down);
                       point_out(), be_marked() (Mark; marks -> mark_changed); devote() (a Devotion);
                       set_cut_away(), set_fogged(): not drawn nor clicked on while either hides it
  PlayerSquad.gd       puts a unit on the map for each the battle tells of, an enemy's under an EnemyStance;
                       members + selection; drops the dead
  SquadStart.gd        @tool Marker3D: where a member of a side's squad (side 0 or 1) starts; draws its tile and number
                       in the editor
  TurnManager.gd       plays what the battle tells, one message at a time and in order (_play_next()), attacks by
                       _play_filmed() (the CameraDirector told before and after); the end-turn hold,
                       the camera on the enemy; the banner, Coins.sweep(), the survivors' skill gold called over their
                       heads, the battle report (_show_report(), after a forfeit too) and Campaign.end_battle(), and
                       settle_battle() as its map goes, however it does
  Reactions.gd         plays every walk (walk()), moving it itself (_advance()); the reaction window: slow motion, its
                       seconds counted down, the walk stopped where it would run out, number prompts (or a click on
                       one), asking for reaction fire; the gamepad's focus on one prompt (_focus: A fires it, LB / RB move it);
                       part_seen(), skip() (an enemy's walk is watched only where the squad sees it: Docs/FOG.md); first
                       (its FirstFire)
  CameraRig.gd         orbiting tactical camera; the player's moves ease, the game's glide as XCOM 2's do
                       (Glide): focus_on(), bring_into_view(), follow() (a walk not in view), frame() /
                       release_frame() (reactions, an enemy's shot: bring_all_into_view()); is_in_view() /
                       will_be_in_view(); _make_room() (further back than the zoom for whoever stands high up);
                       pan_to() (the cursor's stick steps); the right stick; held (another camera has the view: it
                       goes on, deaf to the player); camera() (its own, whichever has the view)
  Camera/              the view down among the units, for show (Docs/ACTION_CAMERA.md, its scripts in full)
    CameraDirector.gd  map node: the second camera, and when it has the view (is_close(), changed): line_up_shot() /
                       line_up_strike() / let_go(); roll() ... wrap() round an attack; skip(); static targeting, often
    CameraScout.gd     finds it a place, the best of several, or null: the tactical view stays
    CameraShot.gd      a view; SlowMotion.gd: static run_at(), unslowed(delta) (real seconds, for a match's clocks)
  Battlefield.gd       Battle.tscn's root: lays its ground out as it enters the tree; static next (Docs/PLOTS.md)
  Settings.gd          autoload: player_name, last_address, resolution, fullscreen, targeting_camera, action_cameras,
                       blood, area_lights, set_volume()
  SaveFolder.gd        path_to() whatever is saved: save/, hidden, by an exported game's exe; else user://
  MatchCode.gd         a code to join a match by: make(), clean(); unused until Epic's services (Docs/MULTIPLAYER.md)
  InputDevice.gd       autoload InputDevices (first of them): static gamepad, the device touched last, and changed;
                       use_gamepad() (hides the mouse), watch(); points_with_cursor() (the gamepad, or the arrow
                       keys: arrows, use_arrows()); static menu_up (a menu over a battle still running)
  Campaign.gd          autoload: state that outlives a scene; rosters, roster (the open one) and its inventory and
                       gold; create_roster(), open_roster(), delete_roster(), save(); dismiss(), equip() / unequip(), learn(), take_class(), hire(), buy(),
                       sell() (each refused in battle, and saved); write_lore(), recolor() (saved within 2 s); in_mission; client (the match being played) and the
                       server of one run here; FACTIONS, enemy_faction (a probe's); start_battle(map, chosen, fog), host_match(), join_match(), rejoin_match(),
                       leave_match(), battle_on() (a map's own battle); squad(count) (who fights: those chosen),
                       SQUAD_SIZE; _record() (what the battle says happened, on to the roster): lose() (killed in
                       battle); forfeit_battle(),
                       end_battle(), leave_battle() (forfeits one undecided), settle_battle() (heals everyone by half and saves),
                       claim_battle() (won because the server never came back)
  Audio/               everything heard (Docs/SOUND.md)
    Sounds.gd          static calls, no autoload: play(cue), play_at(cue, point), play_music(), surround(), voice_of(),
                       run_at() (slow motion's); hears every button and tab by itself; sounded (each cue as it starts, for probes)
    SoundCues.gd       the table of cues: loudness, pitch, how many at once; its files are found by name
    SoundBuses.gd      the volumes, a bus each, and the music dropping under loud effects
    BattleSound.gd     map node: the battle's music and ambience, by its time of day
  Battle/              the rules and the one true state of a battle, no scene or screen in it (Docs/MULTIPLAYER.md,
                       its scripts and Net/'s in a line each)
    Battle.gd          order() checks and carries out what a player asks, rolls, plays the computer's sides, keeps
                       turns and their clock; _tell(): the one place that tells each side what happened
    Combatant.gd       a unit to the rules: tile, health, actions, rounds, stats, gear; take_damage(), heal();
                       shield(), raise_shield(), is_behind_shield(); armor_value() (less shredded), damage_from(blow), damage_range(blow),
                       stunned; ability_level(), ability_amount() (its skills'); free_moves, moves_left(), spend_moves();
                       can_bladestorm(), can_parry(), can_charge(), slips_overwatch(), spend_reaction(); throw_range(),
                       throws_left(); all_out, doubling
    Blow.gd            one hit about to land: damage, spread, added, piercing, blunt, doubled, critical, half; of_shot(), of_strike(), of_graze(),
                       of_blast(); least(), most(), rolled(rng), words(),
                       worth(shield_up): every hit, and every panel saying what one would do, goes by it (Docs/MELEE.md)
    Board.gd           tiles and pathfinding over a level's LevelRules, on a walking graph kept from load (redone round
                       what breaks: Docs/LEVELS.md); edges: has_edge(), stepped over a level high (vaults_along());
                       is_line_clear(), cast() (by_voxel: through the voxels of pieces that wear away, for rounds;
                       every_block too: of every piece, for blood; RayHit.voxel / piece / on_edge; passing: pieces
                       passed by); bring_down() (what falls with a broken piece); fog (whether they fight in it)
    BattleTerrain.gd   breaks and wears the battle's own level, its coins too -> Toll (what went, and wear's seed)
    ReactionWatch.gd   who has yet to say whether they react to a walk, on which tiles: its triggers and where it stops
    VoxelWear.gd       which voxels a bite, crater or break takes, the same for the battle and every map showing it
    BattleMap.gd       a map's level, SquadStarts and placed units, read without opening it
  Net/                 matches: MatchServer (seats, lobby, passing orders and messages, waiting for the dropped),
                       MatchClient (a player's end), Link, LocalLink and PeerLink, PeerHub, Transport (addresses),
                       Wire, SquadWire, Lingering, DedicatedServer
  Combat/
    CombatGrid.gd      the map's Board, by the same rules as the battle's, and its places: is_solid(), cast(), ...;
                       cast_seen() and pick_tile() (passing what is
                       cut away from the view), shows(unit) (not hidden by the fog of war),
                       show_floor_of() (the floor changed to show units given the focus, as the tactical_rig sees them),
                       show_shot() (both ends of a shot as it is fired),
                       terrain_struck, blast() -> terrain_blasted, fly() ->
                       round_flown (every round's line, for the loose models it tears through); voxels
    LineOfSight.gd     cover, step-out, find_shots() -> Shot (where it is fired from, where the target is
                       seen: its own tile or one it leans out to), watched_tiles() (Docs/SHOOTING.md); the fog of
                       war's rule: sees(), is_revealed(target, side), known_obstacles() (Docs/FOG.md); help_near() (what somebody
                       within NEAR tiles gives), can_treat(), could_shoot()
    FogOfWar.gd        map node: the fog as its player sees it: who is shown, what ground is lit; bring_out() /
                       let_back() (whoever attacks, while it plays out); lift(); seen_more (kept by the server
                       for whoever comes back) (Docs/FOG.md)
    FogCells.gd        the ground's fog as a 3D texture, a texel a cell, that the shaders dim by; what was ever seen
    HitChance.gd       the to-hit sum (Estimate + Term; odds, one for each round of a burst: BURST, BURST_LEAST):
                       for_shot(), for_strike() (melee), hunker_penalty(); critical, rule_out() (sure to miss); roll()
    Striking.gd        what a strike does to more than its target's health: cleaved(), pushed_to() (Docs/MELEE.md)
    Ballistics.gd      where a round goes: hits along the sight line, XCOM 2 misses -> Path
    Throwing.gd        RANGE; plan() -> Throw (the arc, blocked or not), throws_for(unit); the blast's cells and
                       whom it catches (Docs/GRENADES.md)
    ThrownGrenade.gd   a grenade in flight along a Throw's arc, for show; in GROUP, for the glass it passes through (a medkit
                       tossed is one too, out of it)
    Explosion.gd       a grenade going off, for show
    ShieldReactions.gd Reactions' child: stops an attack as it lands for shields to be raised against it, the
                       player's by the same prompts, and has it go on (Docs/SHIELDS.md)
    FirstFire.gd       Reactions' child: whether to fire at somebody about to shoot, throw, heal or strike before they
                       do, by the same prompts; plays that shot, and what is called off for it (Docs/SHOOTING.md, "Firing first")
    ShootAgain.gd      Reactions' child: whether to shoot again after a miss (Second Barrel; Docs/SHOOTING.md)
    Assist.gd          who could shoot at a target as well as the unit asking, and at what odds: the panel's and the battle's
    MuzzleFlash.gd     a gun's flash as it fires, under its Muzzle marker, for show; frees itself
    BattleReport.gd    what a battle came to for a side, a Fighter each: a tally kept by the Battle and sent as it ends,
                       for the BattleReportScreen (Docs/MENUS.md)
    Playback.gd        shows one thing the battle tells: a shot, strike, throw, heal, reload, stance; brings whoever
                       has a part in an attack out of the fog for it
    EnemyStance.gd     what an enemy is seen to be doing, in words over it
    Coins.gd           map node: shows the coins the battle rolls, by tile (stacked), drops a tile's when its ground
                       goes, takes up those a unit walks over; count(), sweep()
    Coin.gd            one coin as it is seen (Items/Coin2.vox, as drawn): spins, bobs, pops in, drop_to(),
                       take(); for show
    Cutaway.gd         map node: hides what rests on what the level has cut away from the view (units, loose
                       pieces, falling blocks, coins; debris through VoxelDebris.hides) (Docs/CUTAWAY.md)
    TimeOfDay.gd       map node: the battle's time of day (Period), rolled on its own generator, half by day and a
                       quarter each at dusk and at night (static forced); dusk's and night's sky, sun and glow, on
                       copies; the voxel_glow global (Docs/LIGHTS.md)
    Lamps.gd           map node: at dusk and at night a light for each piece whose voxels glow, omni or (static
                       area_lights) area; dims and goes out as the piece wears and breaks (Docs/LIGHTS.md)
    ShotPlayback.gd    every shot as it is seen: aim, step out, shoot_at(), back, the CameraDirector told as it goes
    Tracer.gd          a round in the air as seen from close to; for show
    Weapon.gd          Item: damage, environment_damage, crit_chance, armor_piercing; a melee weapon's strike (actions),
                       strike_bonus, graze, puncture, cleave, shred, push, blunt, and rules() (their words);
                       two_handed (nobody carries two without Giant's Grip); additional_attack_actions (more for each attack after a
                       turn's first with it); shoot (actions a shot takes), rounds (5 for a machine gun),
                       aim_drop and damage_drop (off every 4 tiles), damage_at(), reach(); hold (how a figure holds
                       it); magazine (shots, 0 for none) and reload (actions), for a
                       gun; has_magazine(); stateless, the rounds left are the unit's
    TileHighlights.gd  named layers of coloured squares; an on_top layer (the cursor) over every other
    TileCursor.gd      the gamepad's pointer in combat, owned by ActionController: a tile the left stick steps
                       (screen-relative, 8 ways, repeating), or the arrow keys (4 ways, press()), its `cursor` layer
                       and a bobbing marker; snap_to(), current(), moved
    TileGrid.gd        map node: the optional tile grid (G, or the System tab), drawn by the level's shader;
                       static shown, set_shown(), toggle()
  AI/                  what the computer's units decide (Docs/ENEMY_AI.md, its scripts in full)
    EnemyAI.gd         Resource base; TacticalAI.gd, the one in use, whose TacticalThought.gd plans a turn
    AIAction.gd        an order, as a player's; Behaviors/ and Considerations/, the pieces a plan is made of
    Tactics.gd         shared queries, static is_next_to(); Intel.gd, what a side knows of its enemies
  Level/               combat maps as levels of voxel pieces (Docs/LEVELS.md, its scripts in full)
    VoxelLevel.gd      @tool map node (Level, Scenery): builds rules, volume and renderer; place() / remove();
                       cutaway_heights, cut_away() -> cut_changed, is_cut_away(), reveal(), is_under_building(),
                       show_whole() (uncut while the view is close) (Docs/CUTAWAY.md)
    LevelCutaway.gd    what a cut takes away from the view: the pieces, and where things are over them
    LevelData.gd       Resource: pieces in order, each a kind, a slot (a middle, an edge or a corner), a turn
    PieceKind.gd       Resource: a kind of piece; PieceBrush.gd, PieceLibrary.gd (Blocks/Pieces.tres);
                       LampLight.gd (a kind's lamp, overriding MagicaVoxel's Emission and Power: Docs/LIGHTS.md)
    LevelRules.gd      what the rules see: the solid pieces standing in each cell and across each edge;
                       those on corners and windows kept apart, for what holds pieces up alone
    VoxelVolume.gd     every voxel, 32^3 chunks, glass and voxels casting no lamp's shadow kept apart, glowing
                       voxels counted; ChunkMesher.gd (faces by shape, none hidden; glass meshed apart,
                       Docs/GLASS.md, and voxels casting no lamp's shadow, Docs/LIGHTS.md)
    LevelRenderer.gd   draws the volume a chunk at a time, collision a trimesh a chunk; cut() (pieces cut away
                       from the view, their shadows still cast); use_fine_shadows() (area lights' shadows from
                       copies cut fine, Docs/LIGHTS.md); SceneryRenderer.gd
    LevelImport.gd     a GridMap as a LevelData; LevelEditing.gd (what an editor click does)
    BattleLayout.gd    which plot and parcels a battle is on: roll(), facts(), lay(); MapSet.gd (those there are:
                       Resources/Maps/), Plot.gd, Parcel.gd, ParcelSlot.gd (@tool, their scenes) (Docs/PLOTS.md)
  Terrain/             breaking and wearing pieces, and debris (Docs/DESTRUCTION.md, its scripts in full)
    TerrainDestruction.gd  breaks struck and blasted pieces, drops what they held and units left on nothing;
                           block_broken; make_piece() / pieces_in(); break_figure() (a dying unit's figure)
    Destruction.gd         Resource base: how a kind of block comes apart, shatter(); coin_chance
    ScriptedDestruction.gd pieces cut in advance, swapped in and left to fall or blasted apart; wear
    FallingBlock.gd        a block whose support broke, falling whole until it lands
    Blast.gd               a burst from a point
    VoxelDestruction.gd    Destruction: a block that wears away a few voxels at a time
    VoxelShape.gd          one model's voxels, read from its .vox (Docs/VOXELS.md)
    VoxelModel.gd          a voxel model as drawn, a node under its MeshInstance3D (Docs/VOXELS.md)
    VoxelTerrain.gd        shows the level's wear, VoxelWear's to work out, and wears the loose models (tear()); shatters
                           glass (shatter(), shatter_along(), shatter_near(), shatter_passing(): Docs/GLASS.md)
    VoxelBody.gd           a loose model as a body (a crate's piece, dropped gear)
    VoxelDebris.gd         every voxel broken off: lumps as PhysicsServer bodies with no nodes, drawn by MultiMeshes
    KnockedOff.gd          the chunks knocked off a figure that went down, and their flight back to it (Docs/DYING.md)
    GlassShards.gd         every shard of broken glass: MultiMesh instances, no bodies, falling and lying for good
                           (Docs/GLASS.md); VoxelGlass / VoxelGlassShine.gdshader a pane's two passes, GlassShard /
                           GlassShardShine.gdshader a shard's, Voxels.gdshaderinc what the voxel shaders share;
                           FogOfWar.gdshaderinc how the fog of war dims anything, PlainColor.gdshader whatever is in
                           plain colours of its own (VoxelModel.plain_material(): debris, crates' boards)
    SceneryGround.gd       the scenery's ground plane (Docs/LEVELS.md)
  Blood/               wounds, drops, stains and pools, all for show (Docs/BLOOD.md, its scripts in full)
    Blood.gd           map node: on every Unit.hurt wounds the figure and sprays drops; static enabled
    BloodFlow.gd       blood running over voxel faces, cheapest first
  Items/
    Item.gd            Resource base: display_name, description, icon,
                       tags / has_tag() (GUN, GRENADE, MELEE, MEDKIT, SHIELD, SNIPER), model (its prop scene); Weapon, Armor,
                       BattleItem extend it
    Armor.gd           the Armor slot's kind: armor_value, the wearer's Armor; move_penalty and later_move_penalty, tiles
                       off every move or all but a turn's first; move_words() (Docs/ROSTER.md, "Armor")
    Shield.gd          Weapon (for its slot; no attack): raised_defense, hunker_anywhere (Docs/SHIELDS.md)
    BattleItem.gd      grenades, medkits: name and description; a kind's subclass says what it does
    Grenade.gd         BattleItem: damage, blast_size (odd, tiles across), environment_damage, blast_force; never used up, each
                       thrown once a battle (Combatant.grenades_used)
    Medkit.gd          BattleItem: heal (4); never used up, each usable once a battle (Combatant.medkits_used)
    ItemStack.gd       an item and how many
    Inventory.gd       stacks in display order; stacks_of(kind), count_of, take, add; emits changed
  Characters/          the rigged figures units wear, and how it is baked (Docs/ANIMATIONS.md; its scripts in full in 18)
    CharacterModel.gd  the figure's runtime (Character_Bigger.tscn's root): its AnimationTree, facing, hops, gear in its
                       sockets, leaning out, the calls that only show things; break_apart(); tint / paint()
    FigureColors.gd    which colours a figure's model wears, to recolour
    FigureVoxels.gd    a figure's voxels, read from its .vox at run time: body, posed bones, pick_wound(), crumble()
    AimModifier.gd     SkeletonModifier3D: bends spine + chest to aim up or down, turns the head to look;
                       HangModifier.gd, after it: a beard, hanging and swaying; StirModifier.gd: the Chosen's
                       stalk, tentacle and claw
    Postures.gd        map node: idle figures kneel behind low cover / brace at high, facing their nearest foe
    BakeCharacter.gd   tool: a .vox -> Scenes/<model>.tscn (skeleton, skinned body, sockets, animations)
    VoxelRig.gd        the humanoid skeleton, each model's layout (LAYOUTS by .vox), per-bone mesher
    HumanoidAnimations.gd  every animation, authored as IK poses in code, and the AnimationNodeBlendTree
    PreviewAnimations.gd   tool: renders clips to images, and a contact sheet of them
  Roster/              who the characters are (Docs/ROSTER.md, its scripts in full; their trees, Docs/SKILLS.md)
    Character.gd       Resource: who someone is: name, colour, stats and total(stat), skills learned, wounds,
                       experience, equipment slots; take_class(), can_change_class(); ability_level(); hire_cost and hire() (a unit type's: a copy), unit_type
    Roster.gd          characters in display order; its name, faction, inventory, gold, id
    Faction.gd         Resource: name, description, recruits (the unit types it can hire), teaches (its FactionTree)
    Livery.gd          the colours a player gave a roster's or a character's models, by place; FactionPalette.gd (their names)
    RosterStore.gd     rosters to and from disk, a JSON file each (Docs/MENUS.md)
    FactionTree.gd     SkillSource: what a faction teaches all of its; UnitTree.gd, what one unit type can learn
    CharacterClass.gd  SkillSource: what someone trained as, and a line on it; one tree, as Main Class or Multi-Class
  Skills/              skills, their levels and effects, the trees placing them (Docs/SKILLS.md, its scripts in full)
    Skill.gd           Resource: one ability and its levels (at most MOST_LEVELS, 5); shared by every tree placing it
    SkillLevel.gd      Resource: one level of a skill: its words and its effects
    SkillEffect.gd     Resource base: one thing a level gives; bonus_to(stat), gold_after_combat(), gives_ability(), when_taken()
    StatBonus.gd       SkillEffect: amount added to one stat
    CombatGold.gd      SkillEffect: amount of gold for the party after a combat, if up at its end
    AbilityGrant.gd    SkillEffect: an ability by its name, for the rules and actions to ask for (ability_level());
                       AbilityBonus.gd one in amounts (ability_amount()); Abilities.gd their names, a constant each
    SkillPointGrant.gd SkillEffect: amount of skill points handed over as the level is taken
    SkillTreeNode.gd   a place in a tree: id, skill, cell, requires
    SkillTree.gd       Resource: nodes; find(), extent(), is_open()
    SkillSource.gd     Resource base for whatever gives a character a tree: display_name, tree
  Actions/             UnitAction base (required_tag, is_granted; icon, describe(), why_not() for the bar; uses_left() (the count on its button),
                       takes_click_on() (a left click on a squad member as its target, not a selection); has_button /
                       confirm() (nothing to point at: a button over the bar); on an enemy lined_up(), odds(), pick(),
                       first; goes_back_on(), stays_up(), pointer_changed(); for the gamepad confirm_hint(),
                       cycles_targets(), cursor_moved()) + ActionController (choose(), go_back(), the tile cursor,
                       the prompts, pointed_tile(), the number keys, the second of each action made by_weapon, the d-pad's next / previous action) +
                       Move/Shoot/Overwatch,
                       Strike (melee, at an adjacent enemy, or with Charge one it can get next to), ThrowGrenade (at a tile in reach),
                       HunkerDown (in cover only, one action; hunkered until a move or the player's next turn),
                       Reload (a gun with a magazine; dimmed while full; the gun's reload in actions),
                       Stabilize (an ally down beside the unit; no button else; Docs/DYING.md),
                       UseMedkit (a wounded or downed ally next to the unit, or itself, lined up as Strike; once a battle per
                       medkit; supplier(): its own first, then a squad member's beside it, _sources()),
                       Mark (an enemy it could shoot at; Docs/HUD.md, "Marking"),
                       Aim (its shots likelier to hit until it moves; AimBadge.gd on its card),
                       Unleash (a ShootAction that empties the magazine), AllOutAttack (AllOutBadge.gd),
                       and the factions' (Docs/FACTIONS.md): Lend and NameDebt (both a ReachAction), Inspire, Devotion (choices(), in the caption)
  UI/                  every HUD widget, built in code
    TabbedMenu.gd      base CanvasLayer for full-window tab menus: dim, styled tabs, open() / close() pause the tree;
                       LB / RB tabs, LT / RT sub-tabs (_sub_tabs()), the gamepad's prompts in the strip under
                       the frame (_gamepad_hints(), _accept_hint() over gamepad_hint(focused))
    MainMenu/          the main menu (Docs/MENUS.md)
      MainMenu.gd      TabbedMenu, the main scene: the trail of pages, Back / Esc / B
      NamePage, HomePage, RosterListPage, FactionPage, SquadPage, HostPage, JoinPage, RejoinPage, SettingsPage.gd
      FogSwitch.gd     the button on the host's page (and the join page of whoever leads) turning the fog of war off
      CharactersTab, HireTab, ShopTab, LoreTab.gd   the open roster's tabs
      RecolorPage.gd   its models' colours or one character's: SwatchButtons, a ColorEditor (ColorSlider)
    MenuStyle.gd       the menus' colours, boxes and buttons; MenuDialog.gd (a question over a TabbedMenu:
                       show_dialog()); LoadingWheel.gd
    TextEntry.gd       a line typed in, by a real keyboard or the gamepad's: the only kind of one-line box to use;
                       TextArea.gd, the same for paragraphs; LoreBox.gd, one for a roster's or a character's lore
    OnScreenKeyboard.gd the gamepad's keyboard, a TextEntry's or a TextArea's child, given every pad event while up (Docs/GAMEPAD.md)
    HoldButton.gd      a button held for 2 seconds; PurchaseBar.gd (a message, the gold and one, for Hire and Shop)
    BattleHud.gd       the HUD layer itself: what of it shows in which view (PUT_AWAY: gone while filming) (Docs/HUD.md)
    AttackPanel.gd     an attack lined up: odds and their terms, damage, the button that makes it; owned by ShotOverlay.gd,
                       which draws the reticle, the target's name and health, tracers, results, a throw's arc
    ConfirmButton.gd   the gold button that goes ahead (attacks; over the bar, Overwatch, Hunker Down, Aim, Reload)
    AssistList.gd      on that panel: who could assist the shot; FactionBadges.gd (over a card) and GrudgeBadge.gd: what factions' skills
                       have going on with a unit
    TargetRow.gd       HUD node: a TargetHead.gd with its odds for each enemy the unit selected could attack
    SoldierPanel.gd    HUD node: whoever is lining an attack up, in place of the squad's cards
    HealthBars.gd      HUD node: health over the hurt, the stunned and whoever is pointed at (HealthPips.gd draws a row,
                       StunBadge.gd the gold star and MarkBadge.gd the violet ring, on a card too; DyingPips.gd and WeakenedBadge.gd, Docs/DYING.md); FreeMoveBadge.gd (a card's green arrowheads, and
                       the COLOR of every tile reached for nothing)
    EndTurnButton.gd   HUD node: End Turn, held, for the mouse
    ActionBar.gd       HUD node: an ActionButton (icon, number) an action; ActionCaption.gd, over it: name, words, why
                       not, a button (Docs/HUD.md)
    UnitInfoPrompt.gd  HUD node: offers Additional Info (F / Y) on whoever is pointed at; opens a UnitInfoScreen.gd
                       (TabbedMenu; static showing) of UnitStatsPage, UnitGearPage and SkillsPage (Docs/HUD.md)
    KeyCap.gd          a key drawn as a cap, named from the input map; ScrollPage.gd (a page to read, scrolling)
    MatchStatus.gd     a battle with another player: the turn's last seconds, who is waited for
    ReactionNotice.gd  at the top while a reaction window is open: that the player, or another, is choosing, and for how long
    AmmoIndicator.gd   HUD node, bottom-right: the selected squad member's magazine (Docs/AMMO.md)
    FloorSelector.gd   HUD node, left edge: the map's floors as a stack of sheets (UI/floor_top.svg,
                       UI/floor_level.svg); a click, PageUp / PageDown or the d-pad cuts the level away (Docs/CUTAWAY.md)
    ButtonGlyph.gd     a gamepad button drawn from shapes (the font has none): A / B / X / Y, LB ... RT, LS / RS,
                       L3 / R3, View, Menu, the d-pad's arms; draw_glyph() on any canvas; any height (24 unless said)
    ControlHints.gd    a panel of [buttons, words] rows, a column or a row, shown only with the gamepad; compact
                       (smaller, no box) for the menus' row
    PauseMenu.gd       autoload TabbedMenu, the menu over a battle (Campaign, Roster, Inventory, Controls, Sound, System)
    SoundTab.gd        the volumes, a VolumeSlider.gd each, which the Settings page shares
    ControlsTab.gd     SubTabs: every control, keyboard's or controller's, opening on the one in use (Docs/HUD.md)
    BattleReportScreen.gd TabbedMenu over a finished battle: a row a squad member, and the gold (Docs/MENUS.md)
    CampaignTab.gd     the tab it opens on: the party's gold
    CharacterBrowser.gd strip of CharacterButtons across the top; under it SubTabs of CharacterPages
    RosterTab.gd       the pause menu's CharacterBrowser of Campaign.roster
    CharacterPage.gd   base for Details / Equipment / Skills / LorePage: show_character() -> _refresh()
    DetailsPage.gd     the character's stats, a name / value list; their figure, as equipped (FigurePreview.gd); experience
    EquipmentPage.gd   SlotButtons along the top; an ItemBrowser under them to equip into the selected slot
    SlotButton.gd      a slot's name and what is in it
    SkillsPage.gd      a column per tree, a SkillTreeView each, the trees scrolling under their headings; learns a
                       node once it is held (Docs/SKILLS.md)
    SkillTreeView.gd   one SkillSource's tree: a SkillButton on each node's cell, elbow links to what each requires
    SkillButton.gd     a node: a circle styled locked / available / learned, a ring for each take left
    ClassPicker.gd     the classes to choose from, in a class's column of the Skills page; CLASSES, every one there is
    SkillTooltip.gd    the panel beside a node: the skill's name, flavor, the level taken and the next
    Portrait.gd        whoever the UI means: their own figure's head, photographed by
                       PortraitStudio.gd in their colours (Docs/MENUS.md); FigureScenes.gd loads figures
    CharacterButton.gd a Portrait with the name under it
    SubTabs.gd         the underlined second-level tab row
    InventoryTab.gd    SubTabs: Weapons, Armor, Battle Items, each an ItemBrowser; follows inventory.changed
    ItemBrowser.gd     split view: grid of ItemSquares left, selected item's name + description right;
                       optional action button (Equip), also Enter / double-click on a square; item_activated
    ItemSquare.gd      icon (or name without one), count badge above 1; selected when focused
    FocusChain.gd      left / right through a run of buttons, stopping at the ends
    SystemTab.gd       its last tab: Return to Game, Tile Grid on / off, the two cameras, Save / Load (not yet),
                       Forfeit Match, Exit to Desktop
```

Art beside the scripts: `vcom/Characters/` holds the figure's `.vox` (`Character_Bigger.vox`, a copy
of `MagicaVoxel/CharacterInspiration/`'s) and what `BakeCharacter.gd` makes of it (`Character_BiggerBody.res`,
the skinned mesh; `Character_BiggerAnimations.res`, the animation library), `vcom/Items/` the props'
`.vox` (copies of `MagicaVoxel/`'s), and `vcom/Scenes/Props/` a scene
for each prop: its mesh, placed so the grip is on the scene's origin, with markers where it fires from
and where it is held. `vcom/Blocks/` holds the level pieces' `.vox` and `Pieces.tres` (every kind and
brush), `vcom/Levels/` each map's pieces, and `vcom/addons/level_editor/` the level editor, a Godot
editor plugin (`LevelEditorPlugin.gd`, its panel `LevelEditorDock.gd`, `LevelCursor.gd`;
`Docs/LEVEL_EDITOR.md`). `vcom/Audio/` holds every sound file. `vcom/UI/` holds the HUD's few pictures: the ticks and the floor selector's
two sheets, white SVGs it tints (`Docs/CUTAWAY.md`, "The art").

## Architecture

**A battle is decided in one place and shown in another** (`Docs/MULTIPLAYER.md`: read it before touching
a rule, an action or anything that plays out). The `Battle` (`Scripts/Battle/`) holds the one true state
of a fight, on its own copy of the level: it checks what a player asks (`order()`), rolls, settles it at
once, plays the computer's sides, and tells each side what came of it (`_tell()`). It runs in a
`MatchServer`, in the same game for a battle against the computer, in the host's for one between two
players, or in none (`Scenes/DedicatedServer.tscn`): nothing in `Scripts/Battle/` or `Scripts/Net/` may
name an autoload with a screen behind it (`Campaign`, `Settings`, `PauseMenu`) or read a map's nodes.
The map decides nothing. Its actions send orders, and `TurnManager` plays each message the `MatchClient`
brings, in order, through `Reactions` (walks) and `Playback` (the rest). So a new rule goes in `Battle`,
`Combatant`, `Board` or `BattleTerrain`, with a message for what came of it; what a map's own code works
out (a move's range, a shot's odds, a reaction's prompts) it works out by those same scripts, on the same
ground, and the battle refuses whatever does not match, or was given in another turn. **Raise `MatchServer.VERSION` when a rule or a
message changes.** Each player is told as much of the other's units as of their own, seen or not: the fog of war is each
player's own game's to show.

**A battle is fought in the fog of war, unless whoever sets it up turns it off, and the rules ask one
question of it** (`Docs/FOG.md`: read it before touching sight, who is shown, or anything drawn on the map).
A side has revealed to it whoever one of its units sees: within `sight_range` (20) of its tile, with a clear
line, as a shot's. `LineOfSight.is_revealed(target, side)` says so, always true with `Board.fog` false, and
`find_shot()` asks it, so **everyone has Squadsight**: any unit may shoot anyone revealed to its side that
it has a clear line to itself, at any range, in a reaction too. Nothing else in the rules, an action or the
AI has an `if fog`. On the map the `FogOfWar` node asks the same question and hides whoever is not seen
(`Unit.set_fogged()`; ask `CombatGrid.shows(unit)`), and the ground nobody sees is dimmed, darker where
nobody has been yet, by every shader that draws the map, from a texture of its cells (`FogCells`,
`FogOfWar.gdshaderinc`; Godot's own materials would shine out of it). A path goes round only those seen, and
stops short of anyone else it meets. Whoever has a part in an attack is shown while it plays out and then
hidden again; an enemy's walk is watched only where it is seen; whatever else an enemy does in the fog takes
no time, and the camera never goes to anyone the player is not shown. The switch is `FogSwitch`, on by
default; the way it takes is `MatchServer.fog`, or `Campaign.start_battle(map, chosen, fog)` against the
computer. Whoever comes back to a match, after a dropped line or a crash, has all the ground their squad had
seen: the server keeps it for each seat, and the battle adds what a walk cut short had yet to show.

**Actions are nodes.** `ActionController` takes its `UnitAction` children as the actions offered on
the action bar; `ActionBar` builds one button per child. The first child is the default activated on
selection. Add an action by writing a `UnitAction` subclass and adding it as a child in the scene —
no UI code changes needed. Its button is only its `icon`; `describe()` and `why_not()` are the words over the
bar (`Docs/HUD.md`). One with nobody and nowhere to point at sets `has_button`, or the mouse alone could not take it.

An action gets `begin(unit)` / `end()` / `handle_input(event)` / `is_available(unit)`, sets
`controller.busy = true` while it plays out, and emits `completed` when done. The controller then
re-`begin`s it if it is still available and `stays_up()` (an attack with the targeting camera on does not: back
to the default), or drops it. Something that is not the player's doing playing out on
their own turn sets `controller.interrupted`, which puts the active action away until it is over; ask
`controller.is_closed()` whether the player can do anything. If the unit that took it is no longer the one
selected (it fell to its own grenade and the selection moved on while the action was busy), the new
selection gets the default action instead. Confirmed, an action only awaits
`controller.carry_out(order)`, which sends the order to the battle and returns once what came of it has
been played, or false if the battle would not have it.

**An action can need an item** (or an ability a skill gives: `required_ability`, `Docs/SKILLS.md`). `UnitAction.required_tag`, set in the action's `_init()` beside its
`display_name`, names an `Item` tag the unit must carry for it to have the action at all
(`is_granted(unit)`, which reads `Unit.carries(tag)`): Shoot, Overwatch and Reload need `Item.GUN`
(Reload, overriding `is_granted`, a gun with a magazine as well), Strike `Item.MELEE`, Throw Grenade
`Item.GRENADE`, Use Medkit `Item.MEDKIT` (overriding `is_granted`, or a squad member next to the unit with a
medkit use left: see `Docs/MEDKIT.md`), and Move and Hunker Down, with none, are every unit's. That is a different test from
`is_available`: an action the unit lacks has no button on the bar (the bar shrinks and re-centres),
where one it cannot take right now is dimmed; `ActionController.activate()` checks both. The first
child, the default, must need nothing. What a unit carries is `Unit.equipment`, copied from its
character's slots as it enters the map (see Squad units below), and never changes mid-battle: with every
grenade thrown, Throw Grenade is only dimmed. The bar asks `is_granted` on every `changed`. Use Medkit is the one grant that
also follows where the unit stands, which a move (and its `changed`) brings. The computer's units carry a
`Loadout`; the harness's just a `weapon`, `Rifle.tres` when the scene sets none.

**A unit with two weapons to choose between has a button for each** (the user's, 2026-12-29: `Docs/HUD.md`, "The
action bar"). Shoot, Overwatch and Reload, and Strike with two unlike melee weapons, set `UnitAction.by_weapon`, and
the controller puts a second of each beside the first (`which` 1), granted only with a second weapon. So such an
action asks everything of its own gun, `can_fire(which)`, never of `unit.weapon`, which is only the one in hand
(`Combatant.drawn`: the last used); its order says which (`gun`, `blade`), and the battle checks it. Every gun has its
own magazine (`Combatant.loads`), and changing costs nothing. A new weapon needs an `action_icon`.

**A shot or a strike is lined up, confirmed, then settled as it is fired.** `ShootAction` lines up a target
`LineOfSight.find_shots()` finds, seen over the shooter's shoulder (`Docs/ACTION_CAMERA.md`), and works out its odds
once (`HitChance.for_shot()`: a chance for each round the gun fires); Enter / Space, a click on the target or its head in the row, or the panel's button
takes the shot, a click on another target only lines that one up, so nothing is ever taken at odds the
player has not been shown, and a right-click, Esc or B goes back. `StrikeAction` is laid out the same way at arm's length: its targets are the
enemies next to the unit who are up, as `Tactics.is_next_to()` has it, its odds `HitChance.for_strike()`, what
it does the weapon's rules' to say (next), seen to land at the swing's `impact`, touching no
terrain. The order carries the odds shown. `Battle._fire()` finds the shot again, spends a round, and for each round
the gun fires (five for a machine gun) rolls and asks `Ballistics` for its `Path` (the sight line for a hit; for a miss, XCOM 2's placement round the
target or on its cover, traced with `Board.cast()`), and takes the damage off and breaks what is struck
there and then. `ShotPlayback` shows it, every shot alike: `Unit.shoot_at(shot, outcome, grid, fired, landing)`
has the figure take aim and fire, a round every `Weapon.pace`, and only as each one's tracer lands shows the target
hit and any terrain struck (`terrain_struck`). It is a coroutine: always `await` it. A target is also seen on a tile
it could lean out to (XCOM 2's rule: `LineOfSight.lean_tiles()`), tried only when no firing position sees
its own tile; such a shot has `Shot.leaning` and `Shot.seen_at`, keeps the target's own cover, and is flown,
hit and missed where it leans, and the target's figure leans out there for it (`Unit.lean_out()`) while the
unit stays on its tile. The shooter's figure steps out as the shot is lined up (`Unit.step_out()`), its unit
still on its tile too. `Docs/SHOOTING.md` has the rest: read it before touching
sight, shots or strikes.

**Every hit is a `Blow`, and a melee weapon is its numbers and rules** (`Docs/MELEE.md`: read it before touching damage,
armor, a melee weapon or anything a strike does). A `Blow` holds how hard one hit comes down, the AP it goes through
armor by, and whether it is critical; the battle, the attack panel and the shield prompt make it by the same static
methods, and `Combatant.damage_from(blow)` says what it takes. How much it does is
rolled only as it lands (`Blow.rolled()`, in `Battle._hit()`), so until then everything shown is a range, `damage_range(blow)`. Swords graze and Puncture, axes Cleave and Shred, hammers
Push and are Blunt: each a property of `Weapon`, none a question of which weapon it is, so a new one is a `.tres` with a
`hold`. `Battle._swing()` works out a whole strike, everyone it reaches and where it pushes them (`Striking`), and
`_land_swing()` settles it. Any hit may be critical (`Weapon.crit_chance`), rolled once it has hit, for half as much
again; a melee one stuns. A strike may also come of a skill (`Docs/MELEE.md`, "Strikes that skills give"): **Bladestorm**, a
reaction at an enemy walking next to its unit, always ready; **Parry**, which ignores a melee hit and strikes back; and
**Charge**, a free move first. All are made by `Battle._strike()`, and since one order may then lead to several strikes, a message
with `goes_on` says another is to come: the order is answered at the last.

**Attacks are seen from close to by a second camera, and only for show** (`Docs/ACTION_CAMERA.md`: read it before
touching what an attack looks like, or anything that waits on one). `CameraDirector`, a node in each combat map, has
the view over the shoulder of whoever lines up a shot or a strike, and on every kill (anybody downed) and a quarter of the other
attacks as they play out (`often`, a setting), told of each as it goes by whoever plays it (`roll()`, `open_...()`,
`before_trigger()`, `landing()`, `wrap()`). `CameraRig` goes on out of sight meanwhile, deaf to the player (`held`), so
the view comes back to where it should be. `CameraScout` finds every view, checking it against the level's voxels and
the units shown, and where none is clear says null: **the tactical view then stays.** How an attack opens is rolled
before it is seen and never by what comes of it, or the camera would give a kill away. Ask `director.is_close()`
before taking the mouse, or anything else, to be over the map; put what only the tactical view should show on
`CameraDirector.TACTICAL_LAYER`; and count anything of a match in `SlowMotion.unslowed(delta)`, since kills and
reaction shots play in slow motion (`Engine.time_scale`) in one player's game alone.

**A throw is planned, then flown.** `ThrowGrenadeAction` aims at the tile under the pointer
(`ActionController.pointed_tile()`, the tile cursor's with the gamepad) and throws there on a click
with either button, Enter / Space or A; `begin()` plans every throw the unit can make
(`Throwing.throws_for()`) and tints them, and the tile under the pointer shows its arc and whom the
blast would catch, of those the player is shown. A `Throwing.Throw` is a parabola from over the thrower's head to the target tile's
lower cell, cut into pieces each cast through the grid with `CombatGrid.cast()`; the first solid cell
any piece meets blocks it, and its constants (`RELEASE_HEIGHT`, `ARC_RISE`, `ARC_MIN_HEIGHT`,
`TRACE_STEP`) decide what a throw gets over, so check them with a probe if they change.
`Battle._order_throw()` plans the throw again, spends a use of the grenade (one a battle, more with Bandolier; none is ever lost) and settles the blast: `take_damage()`
on everyone `Throwing.caught()` names, then the cube's cells (`BattleTerrain.blast()`).
`Unit.throw_at()` shows it: the grenade leaves the hand at the throw's `release`, and the blast lands as
it arrives. `Docs/GRENADES.md` has the rest.

**A medkit heals an ally next to the unit, or the unit itself, once a battle for each one carried,
and the squad members beside its carrier can draw on its uses** (more HP, more uses and a longer reach with a Support's
skills, its carrier's or those of whoever is healed: `Combatant.medkit_skill()`). `Medkit.tres` is a `Medkit`
(`BattleItem`, tagged `medkit`, `heal` 4), so it goes in an item slot and gives `UseMedkitAction`,
laid out as `StrikeAction`: its targets are the wounded and downed allies next to the unit, nearest first, then
the unit itself if it is wounded, and it costs `Battle.MEDKIT_COST` (1). It is never used up, as no
grenade is: what a battle spends is counted in `Combatant.medkits_used`. Whose use is spent is
`UseMedkitAction.supplier(unit, target)`: the unit's own first, else a squad
member's next to it, up or down (`_sources()`), which is why `is_granted()` overrides the tag test.
`Battle._order_medkit()` is the single place one is used (`Combatant.heal()`, never above `max_health`),
the heal seen to land at the clip's `apply`. Its targets being squad members, the action takes a left
click on one it offers (`UnitAction.takes_click_on()`), which would otherwise select them.
`Docs/MEDKIT.md` has the rest: read it before touching the medkit.

**Somebody with no health left goes down, and is dead only once their dying value is over `Character.DYING_LIMIT` (5)**
(`Docs/DYING.md`: read it before touching anything that asks whether a unit is there, can act or can be hit). A `Combatant` is
`is_up()`, `is_down()` or `is_dead()`, and new code nearly always wants `is_up()`: `board.combatants` and the unit groups keep the
downed. `Battle._bring_down()` puts them down and `_bring_up()` gets them up, by `StabilizeAction` (1 action, 1 health) or a medkit.
`TurnManager` plays the deaths a turn's start brings. A figure going down has chunks knocked off it
(`FigureVoxels.knock_off()`), leaving holes; as it is brought up they fly back (`KnockedOff`) and it is whole. After every battle
everyone on the roster gets half their health back (`Character.heal_after_battle()`), and `wounds` and `dying` go into the next.

**Hunkering down is a state on the unit that one term of the hit chance reads.** `HunkerDownAction`
(every unit's, for `Battle.HUNKER_COST`, 1, and available only in cover:
`HunkerDownAction.is_in_cover()`) sets `hunkered`, and while it holds `HitChance.for_shot()` adds
a **Hunkered** term of `-HitChance.HUNKER` (20) just after **Cover**, whenever `Shot.cover` is not
`NONE` (`HitChance.hunker_penalty()`). Moving ends it, a fall too: `Battle` clears it wherever a unit's
tile changes, and `Combatant.start_turn()` clears it as well, so short of a move it lasts until its
side's next turn. On the map `Unit.start_walk()` shows it ended for every walk but one that keeps its
facing, which is only ever a step out of cover to shoot and back. `Docs/HUNKER.md` has the
rest: what the action shows and does, the figure ducking and the card's badge, its gaps and what was
decided without asking the user.

**Overwatch may stop somebody before they shoot, throw, use a medkit or strike** (the skill Hair Trigger; `Docs/SHOOTING.md`, "Firing first":
read it before adding anything one unit does to another). `Battle` makes each of those a `Deed` and gives it to `_about_to()`, reactions
and the shot that interrupts one too, so they stack. With anybody on overwatch who may fire first it tells `about` and waits for `interrupt` or `pass`;
then it does it, at the odds ordered, or tells `undone` if it cannot be done any more, which costs nothing. Nothing is paid or rolled before that.
Ask `_is_waiting()`, never `_walk` or `_held` alone, whether the battle can go on. On the map `FirstFire` plays all of it.

**A shield is raised as a hit is about to land, and the battle holds the attack for it** (`Docs/SHIELDS.md`: read it
before touching shields, or how any hit lands). A `Shield` goes in a weapon slot and gives a reaction, Raise Shield:
`Battle` rolls an attack, and where a hit lands on someone who may raise one (`_may_raise()`), `_hold()`s it, telling it
with `held`; every player asked says `raise`, `parry` (a melee hit, with the skill) or `take`, in 5 seconds, and `landed` tells the rest. Raised, its defense
counts against that hit and all others till the turn ends. The computer's raise at once, with nothing held. On the map
whoever plays an attack awaits `ShieldReactions.meet()` a moment before it lands, which slows everything, asks, and puts
what came of it into the message being played. The figure has the shield on its left arm, or its back while that hand is
wanted. So **anything new that can hit goes through `_hold()`**, and `Battle` takes no other order meanwhile.

**A gun counts its rounds, and the unit holds them.** A `Weapon` has a `magazine` (shots, 5 for the
Rifle, a machine gun's burst being one; 0 for a gun that never runs dry) and a `reload` (actions, 1 for the Rifle); the weapon stays a
stateless shared resource, and the rounds left are `Combatant.loads`, a number a gun (`rounds`, the one in hand), filled as the battle begins, so
every battle starts full and nothing is kept on the character. `Battle._fire()` takes one off for every
shot, and nothing lines a shot up without a round: `can_fire()` is asked by Shoot, Overwatch, `Reactions`
and the AI. `ReloadAction` (a gun with a magazine; dimmed while it is full) plays
`Unit.reload()`, which fills it at the clip's `seat`. Enemies reload too. `AmmoIndicator`, a HUD node in each map, draws the magazine of the selected squad member's gun in
use. `Docs/AMMO.md` has the rest.

**Highlights are named layers.** `TileHighlights.set_layer(name, {tile: Color}, fill)` — each caller
owns a layer, last set draws on top. Current layers: `selected`, `move`, `move_path`,
`shoot_step_out`, `strike_push`, `overwatch`, `throw_range`, `throw_blast`, and the gamepad's `cursor`, set
`on_top` so it stays over every layer set after it. A colour's alpha dims a square's fill and
border together, which is how `throw_range` stays faint.

**The tile grid is drawn by the level's shader, and off until the player turns it on.** A faint darkening along every block boundary on the ground, tops and
walls, drawn by `Voxels.gdshader` on the voxels of each kind with `PieceKind.tile_grid` (the
grass), worn or not. The lines answer to the global shader uniform `tile_grid` (`project.godot`'s
`[shader_globals]`), which only `TileGrid.set_shown()` / `toggle()` set; `TileGrid.shown` is static,
so the choice holds from battle to battle until the game closes, and is never read back from the
RenderingServer. `G` (`toggle_grid`) toggles it in combat, as does **Tile Grid** on the System tab
anywhere, which the pause menu relabels as it opens. A style that changes the level's look has to
carry the grid with it.

**The HUD is written in code, not scenes.** Widgets build their children in `_init()` and style
themselves with `StyleBoxFlat` overrides. Follow that rather than adding `.tscn` files for UI. One that should be
gone while an attack is filmed needs its path in `BattleHud.PUT_AWAY` (`Docs/HUD.md`).

**The pause menu is an autoload, `PauseMenu`**, so any scene gets it free. Being ahead of the scene in the tree, it sees `_unhandled_input` last:
Esc (`pause_menu`, bound to the same key as `cancel_action`) opens it only once nothing in the
scene has taken Esc to cancel something. Anything that cancels on Esc must mark the event handled,
or the menu opens on the same press. On the gamepad the two are apart: `Menu` is `pause_menu`, `B`
is `cancel_action`, and the open menu closes on either. Opening sets `get_tree().paused`; the menu alone runs
`PROCESS_MODE_ALWAYS`. **Over a battle with another player nothing is paused**
(`TabbedMenu._stops_game()`): the server may be in this very game. `InputDevice.menu_up` is set instead,
the menu takes every key in `_shortcut_input()`, and whatever polls input for the battle must ask
`menu_up` first. A tab is any `Control` added to `PauseMenu.tabs`, titled by its node name. The menu
refills its tabs from `Campaign` each time it opens (`_refresh()`), so it never holds state of its own.

Its frame is `TabbedMenu`, a base for any full-window tab menu, which `MainMenu` is too.
Down from a menu's tabs goes to the open tab's `focus_selection()` when it has one. A menu that lives in
a scene would see Esc (`cancel_action`) and the gamepad's `Menu` before the pause menu does, and must
take them; being `PROCESS_MODE_ALWAYS`, it must also open on nothing while the tree is paused.

**The gamepad plays everything, and the screen says how.** `InputDevice` (the autoload
`InputDevices`, first of the four so it is there when the pause menu's widgets ready) watches every
event in `_input`, paused or not, and sets the static `InputDevice.gamepad` to whichever device was
touched last; it hides the mouse while the gamepad is in use and emits `changed`
(`InputDevice.watch()` connects to it). Being last to see `_input`, it never sees an event another
`_input` handled, so new gamepad handling goes in `_unhandled_input`. The layout is an Xbox
controller's, bound in `project.godot` beside the keys. Where the mouse points, the gamepad has a
pointer of its own: in combat the `TileCursor` the left stick steps, which actions read through
`ActionController.pointed_tile()` (the mouse's tile without the pad) and hear of through
`cursor_moved()`. The arrow keys step the same cursor, for playing without a mouse, so what the player points
at is the cursor's whenever `InputDevice.points_with_cursor()`. Switching device begins the active action
again, so it starts from the new pointer, but for one with somebody lined up, who stays so (`pointer_changed()`). Over
a shoulder there is no cursor. The prompts are `ControlHints` panels of `ButtonGlyph`s and
words, shown only with the gamepad: A's words come from the active action's `confirm_hint()` in
combat, and from the focused control's `gamepad_hint(focused)`, or the first ancestor's that says
something, in a menu. Text is typed on an `OnScreenKeyboard`, which every `TextEntry` and `TextArea` opens for itself
and which has every button while it is up. `Docs/GAMEPAD.md` has the rest: read it before touching input.

**The game opens on the main menu, and battles are fought from it.** `Scenes/MainMenu.tscn`
(`MainMenu`, a `TabbedMenu`) asks for the player's name the first time, then offers Rejoin Match (while
there is one to go back to), Host Match, Join Match, Roster Management, Settings and Exit Game, each but
the last a page or two built in code (`Scripts/UI/MainMenu/`) and shown by `_go()`, with a trail to go
back along. `Campaign.rosters` are the player's, `roster` the one open; hiring, dismissing, the shop,
equipping, learning, renaming and deleting a roster go through `Campaign`, which refuses whatever would
change who fights or with what in a battle (`Campaign.in_mission`, true while a `TurnManager` is in the
tree) and saves the roster after each (`RosterStore`: a JSON file each, by `SaveFolder`, naming
resources by path, so never move or rename a faction, recruit, item or skill source).
`Campaign.start_battle()`, `host_match()` and `join_match()` begin a match, whose map opens as its server
says it has begun; once `TurnManager` has announced the result, it shows the battle report
(`BattleReportScreen`, from the `BattleReport` the battle kept: any new way a battle pays gold has to be
put in it), and once that is closed `Campaign.end_battle()` goes back to the menu. **Forfeit Match** stops
the battle at once, unpaid, and shows the report too. However a battle's map goes,
`Campaign.settle_battle()` heals everyone on the roster by half and saves, so losses always stay. A map opened on its own is
fought by `StartingRoster.tres`, never saved, and stays open. The `Settings` autoload saves the player's
name, window, **Targeting Camera**, **Action Cameras** (these two on the System tab too), **Blood** and **Lamp
Lights**. Adding a page, a unit type or something to sell, and the
user's decisions, are in `Docs/MENUS.md`: read it before touching any of this.

**Squad units are roster characters, put on the map for each battle; items are shared resources and the
inventory is state.** A `Character` is who someone is between battles,
a copy of the unit type they were hired as, on a roster. `Campaign.roster` is the open one; a map opened
on its own has a copy of `Resources/StartingRoster.tres`, never saved. Unlike an `Item`, a character is
state and changes in play, so `RosterStore` writes and reads whatever is theirs. A combat map has no squad of its own:
the battle puts a `Combatant` on each of a side's `SquadStart` markers for the characters
`Campaign.squad()` sends (those chosen for the battle), in roster order, and `PlayerSquad` a
`Scenes/SquadUnit.tscn` on the map for each. The `Combatant`
takes its character's name, colour and stats once, as the battle begins, each through
`Character.total(stat)` (their own, plus what their skills add and what their armor does to Move; its Armor is a stat apart): the
rules read it, never the character. What happens in battle goes back as each message arrives, before it
is seen, in `Campaign._record()`: health to `Character.wounds`, `dying`, a death off the roster (`Campaign.lose()`, their gear back to the inventory),
gold into the roster's; in a battle with another player it is saved then too, so closing the game undoes
nothing. Experience only goes up through `Character.gain_experience()`, every 100 a skill point. A battle
gives it through `Battle._earn()`, at once: 1 for a hit, 10 for a kill, its hit included and once a battle for each enemy, 1 for an item
used, 50 for being up at the end (every way there is, `Docs/ROSTER.md`, "Experience": keep its table and `README.md`'s whole).
`Battle._end()` also pays the gold the survivors' skills find. An `Item` (`Weapon`, `Armor`, `BattleItem`) is a stateless `.tres`, the same
`Rifle.tres` for every unit and the inventory, whose `tags` say what sort of thing it is; how many the
party holds is `Campaign.inventory`, the open roster's. Every item is in the inventory or in one of a character's six
slots, never both, so equipment changes only through `Campaign.equip()` / `unequip()`, which refuse
during a battle (`Campaign.in_mission`). `Docs/ROSTER.md` has the rest: the stats a unit takes and how
to add one, wounds and deaths, experience and the gold a battle pays, the slots and which item a unit
uses, items and the inventory, the Roster tab, how to probe them and their gaps. Read it before
touching characters, equipment or items.

**Every unit wears a rigged voxel figure, only for show**: its unit type's (`Character.figure`, put on by `Unit.wear()`; each of the
twelve has one, in colours of its own, which players change, `Docs/MENUS.md`, "Recolouring"), or with none this one. A unit's `Model` child is an instance of
`Scenes/Character_Bigger.tscn`, which
`Scripts/Characters/BakeCharacter.gd` makes from `Characters/Character_Bigger.vox`, with its skinned
mesh and its animation library (the two `.res` beside the model). The user drew it to stand out in a
busy battle and had it replace the first figure (`BaseCharacter.vox`) on 2026-11-04: a 9x8x8 head on
a torso and limbs three voxels deep, 28 tall, its joints down the middle of the limbs at z -0.5;
whatever a pose keeps clear of the head is placed by the head's box (`HumanoidAnimations._head_box`),
and a hunkered figure kneels at the back of its tile and keeps its head down, so nothing of it
enters the cover in front. After editing the `.vox`, the rig
(`VoxelRig`: rigid, one bone per voxel, a layout per model in `VoxelRig.LAYOUTS`) or the animations
(`HumanoidAnimations`: all 281 written as IK poses in code, a stance for each gun's `Weapon.hold`, a blow for each
melee weapon's), bake again (Verification has the command),
and never edit the scene or its `.res` by hand or in the editor. `CharacterModel` plays the clips
through one `AnimationTree`, whose tree resource every figure shares, so it sets only
`parameters/...`; most of what it plays it reads off its unit each frame (running while
`Unit.is_moving()`, facing the way it goes, hopping a level), and the rest the unit asks for through
calls that do nothing without a figure (`aim_at()`, `ready_strike()`, `ready_throw()`, `reload()`,
`use_medkit()`, `lean_out()`, `celebrate()` and the rest). Clips carry the moments the game waits on
as metadata (`impact`, `release`, `swap`, `seat`, `take` / `apply` / `stow`, a lean's `reach`). Gear
hangs in the figure's sockets (`CharacterModel.equip()`): each item's `Item.model`, a scene whose
origin is where the hand grips it, a gun's `Muzzle` and `Foregrip` markers on it. Each unit paints its
figure one flat colour (`CharacterModel.tint`), its character's `color` or the computer's enemies' slate
grey: keep every unit's colour off red, on which blood barely shows. Another player's units keep their
own colours, their stance in words over them (`EnemyStance`). As a unit dies, not as it goes down,
`TerrainDestruction.break_figure()` breaks its figure into lumps of `VoxelDebris`, knocked the way the
killing blow went, and drops its gear whole as pieces that wear; both stay for the battle, debris like
any other (decided with the user, in place of the ragdolls the dead were). `Docs/ANIMATIONS.md` has all of
it: the rig, every clip and its moments, the tree, the runtime and its calls, the sockets and props,
breaking apart, recipes for adding more, how to bake, preview and drive them, the figure's gotchas and
its gaps. Read it before touching the figure.

**Skills are data: a skill's levels, placed in a tree, give effects.** A `Skill`
(`Resources/Skills/`) is a stateless `.tres` like an `Item`, with a `SkillLevel` for each time it can
be taken (`Skill.takes()`, at most `Skill.MOST_LEVELS`, 5), each with its words and its `effects`. A
`SkillTree` places skills as `SkillTreeNode`s (an `id` unique in its tree, a `cell` on the tree's
grid, the ids it `requires`), so a tree's shape is only where its nodes sit and what they require,
and belongs to a `SkillSource`: a `FactionTree`, a `UnitTree` or a `CharacterClass`. A `Character`
has their faction's, their unit type's and up to two classes (`Character.TREES`). A node's `id` is what a character's progress keys on, in saves too, so never rename one once
in play.

**There are three factions, the Freemen, the Dwarven Guilds and the Dark Ones, of four unit types each** (the user's, 2026-12-30;
`Docs/FACTIONS.md`: read it before touching any of it, or a stat's sum). A `Faction` teaches everyone of its the same tree, and
a unit type, a `Character` in `Resources/Recruits/`, has a tree of its own; the computer fields one of each type of a faction
drawn at random, with their stats and no skills. What their skills add to an attack is never a sum worked out
where it is needed: `HitChance.accuracy_parts()` and `evasion_parts()`, `Blow.added_to_shot()` and `strength_of()`, and
`Combatant.defense_parts(blow)` give it as named parts, for the panel, the prompts and the battle alike, so put anything new in those.
Freemen ask others to shoot after them (`Assist`), dwarves hold Grudge Marks against enemies, and Dark Ones take
up one Devotion a battle, with which some have an aura.

**A class is the player's to choose, and to change until a skill of it is learned** (the user's, 2026-12-29).
There are four, Scout, Support, Sharpshooter and Heavy (`Resources/Classes/`; their trees filled 2026-12-30:
`Docs/SKILLS.md`), each one base skill and three paths of three. The Main
Class is chosen on the Skills page (`ClassPicker`); once a skill of it is learned it is theirs for good and the
Multi-Class opens, by the same rule, any class but the first. `Character.can_change_class()` and `take_class()` are the
one place that is worked out, `Campaign.take_class()` what a page calls, and `SquadWire` turns away a squad whose
classes could not have been come to so (`has_fair_classes()`).

What a character has learned is theirs, like their wounds: `Character.learned`, the node ids of each
tree keyed by its `SkillSource`, once for each time taken. It only changes through
`Character.learn()`, one skill point a take, which refuses unless `can_learn()`; a requirement is met
by taking the node once. The Skills page learns through `Campaign.learn()`, which refuses first
during a mission, since a unit copies its stats as the map loads. A character has the effects of
every level taken (`Character.skill_effects()`), so a level holds only what it adds, and an effect is
a `SkillEffect` subclass of one of two sorts. One lasts while the level is had, and nothing is
applied or stored for it: the rules ask the effects when they need an answer, `bonus_to(stat)`
(`StatBonus`) through `Character.total(stat)`, which everything wanting a character's stat reads, and
`gold_after_combat()` (`CombatGold`) through `Character.combat_gold()`, which
`Battle._end()` asks of those still standing. An ability, an action or a rule bent, is an `AbilityGrant` naming it:
an action names it in `UnitAction.required_ability`, and the rules ask `Combatant.ability_level()`, or `ability_amount()` of
one that comes in amounts (`AbilityBonus`), by its constant in `Abilities`. The other happens once,
as `learn()` takes the level: `when_taken(character)` (`SkillPointGrant`). A new skill of a kind of
effect that exists is only its `.tres` and its node in a tree; a new kind is a `SkillEffect`
subclass and, if neither sort fits, a new method on the base class and a call where the rules need
it.

`Docs/SKILLS.md` has the rest: each skill in the four classes' trees and what it gives, filling a class's tree and giving an
ability step by step, the Skills page
(`SkillsPage`, `SkillTreeView`, `SkillButton`: its columns and their scrolling, links and rings,
holding a node to learn it, the selection and the arrow keys), the `SkillTooltip`, the skills' gaps
and what was decided with the user. Read it before touching skills, trees or the Skills page.

**Node wiring is `@export var *_path: NodePath` + `get_node_or_null` + `push_error`.** Keep that
pattern. Something optional (like `ShotOverlay` in `ShootAction` and `TurnManager`) errors but
carries on behind `if x != null`; something essential bails.

**Enemy AI is a `Resource` that only decides, and gives orders as a player does** (`Docs/ENEMY_AI.md`: read it before touching it, or what
enemies carry). `Battle._play_computer()` has a unit's `ai` think over each thing it does, a little a tick, and puts
the `AIAction` it comes to through `_act()`. It knows only what its side sees and remembers (`Intel`), never an
unseen enemy's `position`. What it can do is a list of `AIBehavior`s, what it thinks of in choosing a place one of
`AIConsideration`s, and how it weighs them a `Temperament`'s numbers, so a new trick is one script and a new kind of enemy a `.tres`. AI
resources are shared, so stateless. Each unit type's AI and loadouts are its `EnemyType` (`Resources/Enemies/`).

**Every walk is played by `Reactions.walk()`, and nobody is ever waited on for more than
`Battle.REACTION_SECONDS` (5) a trigger** (`Docs/MULTIPLAYER.md`, "Reactions": read it before touching
any of this). The battle tells a walk whole as it starts, with a `ReactionWatch`: who may react to it on
which tile (an id below zero would strike it, with Bladestorm). Both players' games open the same windows from it: the walk drops to `Battle.SLOW`, and stops
just short of leaving the sight of anyone who has yet to say, or of ending there, until they have or their
time is up. `walk()` holds the tween `Unit.start_walk()` gives it at speed 0 and moves it itself, a frame at a
time (`_advance()`), looking again on every tile it comes to, so no slow frame can carry it over a window.
Firing sends `react` with how far along the walk is, passing, or running out of time, `pass`; whoever's
unit is walking goes no further than the watch lets it until the battle has said what came of it. A
`ReactionNotice` counts the seconds down on both screens. It lets the camera go once the window
stays shut or the walk ends (`Docs/CAMERA.md`). Nothing about a window goes by whose turn
it is. `ShieldReactions` and `FirstFire` open windows of their own, by the same prompts, notice and seconds. The walker's figure runs at whatever speed it is
moved, so it slows with the window and freezes mid-stride while held, and nothing here has to tell it.

**A combat map is a level of voxel pieces, painted in the level editor.** Its `Level` node
(`VoxelLevel`, `@tool`) holds a `LevelData` (`Levels/<Map>.tres`: every piece placed, in order, as a
kind, a slot and a turn) and the `PieceLibrary` every map shares (`Blocks/Pieces.tres`: the kinds, each
a 16³ `.vox` model at 0.0625 with its destruction, and the brushes). A slot is the middle of a cell,
where a block stood, the edge between two cells side by side, where a fence or a wall stands, or the
corner where four cells meet, where a post stands, only decoration to the fight. As
the map loads, the level stamps every piece into one grid of voxels (`VoxelVolume`, 32³ chunks, a
later piece winning voxel by voxel), draws it a chunk at a time with every hidden face left out,
across chunks too, its colours from a texture (`LevelRenderer`: TestMap's battlefield is 269k
triangles), gives it collision over the frames after (whatever puts debris
somewhere asks `ensure_collision()` first), and gives the rules `LevelRules`: the solid pieces
standing in each cell and across each edge, whole until they break, which a `Board` reads (the map's
through `CombatGrid`, its `level_path`; the battle's own from `BattleMap`). Nothing in the rules reads a
voxel but a round's trace. The editor is a Godot editor plugin (`addons/level_editor/`): select a `Level`
and paint from the panel beside the 3D view, its keys its own while a level is selected. `Docs/LEVELS.md`
has all of the level, and `Docs/LEVEL_EDITOR.md` all of the editor; read them before touching either.

**Every battle's ground is a plot with parcels laid in it, drawn at random** (the user's, 2027-01-01; `Docs/PLOTS.md`: read it
before touching this or painting either). A `Plot` is a battlefield 44 by 60 with its corridors, its ring of trees, six starts a side
and eight gaps, each a `ParcelSlot`; a `Parcel` is 13 by 10. `MatchServer` rolls a `BattleLayout`, `start` tells it (`layout`), and the
battle and each game `lay()` the same level, to the last piece: so nothing in there may draw on chance. `Battle.tscn` is all the rest of a
battle, and `TestMap.tscn` inherits it: a new HUD node or action goes there alone. On a plot's outermost tiles, paint nothing
that can be climbed: units would leave the map over the trees.

**Breakable blocks are data.** `BattleTerrain` breaks or wears the struck piece (`RayHit.piece`) on the
battle's level as its kind says: its `PieceKind.destruction`, a `Destruction` resource. A kind with none
never breaks. What went is a `Toll`, the pieces broken and the seed wear was worked out from, and
`TerrainDestruction` (a node in each map) does the same to the map's level as `terrain_struck` brings it.
The two must stay the same to the last voxel: whatever takes voxels out of a level goes in `VoxelWear`,
drawing only on the seed it is given. A breaking piece leaves the rules at once, then its destruction's
`shatter(site, at, hit, motion)` plays out what is left under the `TerrainDestruction` node, `at` being
where the level drew its model (`VoxelLevel.frame_of()` times the kind's `model_transform`).

It listens to `terrain_blasted` too (`CombatGrid.blast()`, a grenade going off): every breakable piece
in the blast's cells, or across an edge with a side in them, breaks, from the top down, so each is
blasted apart where it stands rather
than first falling on to the one below it (blocks stacked above the blast still fall, as usual). It
passes no `hit`, so the pieces get no knock from a round; instead, once they are let go a physics step
later, `Blast.burst()` throws every loose piece inside the blast (new and old, not a `FallingBlock`)
from the grenade's centre with its `blast_force`, on top of the crate's own burst.

**Stacks fall, then break.** Every breakable piece stacked on a broken one, up to the first that
cannot break, and every edge or corner piece left with nothing under it, leaves the rules in
the same moment but does not break yet: it becomes a `FallingBlock` (a mesh of what is left of its
voxels, and collision, as heavy as its destruction's `mass`) that drops
straight down its column and breaks where it lands, calling `shatter` with a `Destruction.Motion`
so its pieces carry on its fall. A unit left standing on nothing drops (`Unit.drop_to`) through the
rubble, and `TerrainDestruction.Collapse` lets it pass through the pieces the falling blocks leave
later too (`Unit.pass_through`). When a falling block has landed, and how a slot between two columns
holds a wreck, are `Docs/DESTRUCTION.md`'s ("Stacks falling").

**Coins are rolled as blocks break and go by tiles.** `BattleTerrain` rolls the `coin_chance` of every
block that breaks (0 unless set; `BrightCrate1.tres` has 0.25), and says in its `Toll` which tile each
coin ends up on, once everything has fallen. The battle takes the coins on every tile a player's unit
walks over, steps out to or drops on to: each is `Battle.COIN_GOLD` (1) in that side's purse, and
`Campaign` puts it in the roster's gold as the message arrives, so it is kept whatever comes of the
battle. `Coins`, a node in each combat map, shows them: a `Coin` appears as its block is seen to break
(`TerrainDestruction.block_broken`), floating with its centre at the top of its cell,
`Coins.STACK_STEP` over any already there; every frame the coins of any tile whose ground has gone drop to
`CombatGrid.tile_under()`, and those on the `tile_at()` of a unit that takes them go, with "+N Gold"
over a squad member's eye (`ShotOverlay.flash_pickup()`). That call, unlike
`flash_results()`, replaces nothing: each pickup fades on its own time, so a shot's damage is never
lost to it. `sweep()`, on a win, takes up every pile, calling
each over it. The `Coin` node is only for show (how it is drawn:
`Docs/DESTRUCTION.md`, "Coins"); `Coins.STACK_STEP` (0.7) must stay more than its height plus its
bob, or a stack's coins touch.

**A breakable block is one of two kinds, and adding either is a recipe.** A `ScriptedDestruction`
breaks a block whole into pieces cut in advance, which collapse or, with **Blast** ticked and a
`DestructOrigin` marker in the pieces scene, burst apart (`Blast.burst()`); a `VoxelDestruction`
(the grass, the trees, the fence, the wall) wears a block away a few voxels at a time. Either is a
`.tres` in `Resources/Destruction/`, its kind's `destruction` in `Pieces.tres`, and its art must be
imported from a `.vox` at Scale 0.0625, the blocks' scale. `Docs/DESTRUCTION.md` has both recipes
step by step, how wear works in full and its gaps; read it before touching either. What the rest of
the code has to know of wear:

- **Wear is the level's voxels; the rules see whole pieces.** A bite or a crater takes voxels out of
  the `VoxelVolume`, one grid across pieces and chunks, and the level draws what is left (a bite at
  once, a blast's chunks over the next frames); `LevelRules` keeps the piece, so sight, cover, paths,
  throws, coins and units see it whole, however little is left.
- **A round takes a bite, a blast blows a crater** (`VoxelWear.chip()`, `crater()`), and what is
  cut loose drops (across pieces). A piece left with less than `collapse_below`
  (half) of its voxels, or cut through under something it holds up (`holds_up()`), breaks as a crate
  does: out of the rules at once, `block_broken`, stacks and edges above fall, units drop, and its
  hole gets a ragged rim (`roughen_hole()`); what it lays bare inside the ground is recoloured as
  earth (`VoxelVolume.lay_bare()`), so no block's outline shows. The bottom layer never breaks, and is only worn
  `FLOOR_DEPTH` (4) voxels deep, since a unit stands at the top of its block whatever is left of it.
- **Rounds are traced voxel by voxel** (`CombatGrid.cast(..., by_voxel)`, which of the rules only
  `Ballistics` passes); sight, throws and clicks stop at whole cells and edges. Blood passes
  `every_block` as well, which traces every piece so; rounds never do.
- **What breaks off is `VoxelDebris`:** each lump a body straight on the `PhysicsServer3D`, no node,
  drawn by MultiMeshes, which is why `Unit.pass_through()` and `drop_to()` take body RIDs; past
  `VoxelDebris.MOST` (20,000) bodies, those at rest furthest from the camera's focus are stilled.
- **A broken crate's pieces wear away as well, as loose models** (`VoxelBody`, its
  `ScriptedDestruction`'s `wear`), from the first round's line (`CombatGrid.fly()` ->
  `round_flown` -> `VoxelTerrain.tear()`) or crater to reach them. A loose model blocks nothing.
- **It is deterministic.** Which voxels go, and so which pieces break, comes from the `Toll`'s seed, one
  number a round or blast off the battle's own generator, so every map showing it wears the same and a
  seeded fight replays exactly. Everything only for show (how lumps fly, wearing a loose
  model) draws on `VoxelTerrain`'s own generator (`_show`).

**Every voxel model is drawn and recoloured one way** (`Docs/VOXELS.md`, the user's call): faces
merged by shape alone (`ChunkMesher`), each pixel its voxel's colour, read by one shader
(`Voxels.gdshader`; glass by two of its own, below) from a texture of the voxels' palette places, 255
blood's. The level is drawn so a chunk at a time; every other model by a `VoxelModel` under its
`MeshInstance3D` (a figure, a prop, a crate's board, a part cut off, a block falling whole), sharing
its shape's mesh, texture and material until it changes. Coins and a grenade in flight stay the
importer's.

**Glass is a colour MagicaVoxel draws as glass, drawn apart and only for show; a window is seen,
shot, thrown and vaulted through** (the user's, 2026-10-27). A palette entry whose material is Glass
flags its place glass (`VoxelShape.FLAG_GLASS`, its Transparency the clarity, in the flags' top
bits), and a voxel stays glass whatever colour it is given (`VoxelShape.glass_rows`, a chunk's
`glass_x` / `glass_z`), so blood on glass is opaque red on the pane. `ChunkMesher.faces()` meshes it
apart: any other face shows through glass, a face of glass only against nothing. Every drawer makes it
a second surface named `glass` (`VoxelModel.GLASS_SURFACE`), drawn in two passes: what is behind
multiplied by its colour (`VoxelGlass.gdshader`), then its shine added after every pane's tint
(`VoxelGlassShine.gdshader`, `render_priority` 1), so no two panes ever sort wrong; it casts no
shadow, and the sun falls through. A kind marked `PieceKind.window` is decoration to the fight as a
piece on a corner is: seen, shot, thrown and clicked through, no cover itself (the piece under it,
its sill, is), and vaulted through over its sill, every vault now needing only the level above the
low piece open (`Board._crossing()`). A pane shatters whole, all its piece's glass at once, when a
round's line crosses it, a unit or a grenade in flight passes it, a blast goes off within
`VoxelTerrain.GLASS_BLAST_REACH` (3) cells, or any of its glass is worn away; glass holds nothing up,
and its shards (`GlassShards`, no bodies, their own generator) fall and lie for good. `Docs/GLASS.md`
has it all: the drawing and why, the rules, shattering and the shards, the window piece
(`SimpleWindow1`, its brush, `make_windows.py`), the importer's fixes, what it costs, how to probe it,
its gaps and what was decided without asking. Read it before touching glass, a window or the voxel
shaders.

**Lamps light battles at dusk and at night, and only for show** (the user's, 2026-10-27; `Docs/LIGHTS.md`: read it before
touching lights, the time of day or the voxel shader's glow). Every battle rolls its time of day (`Battle.hour`), which its maps'
`TimeOfDay` show: by day half the time, as the map was made, at dusk and at night a quarter each (`TimeOfDay.forced` pins it, for
probes and harnesses), on copies of its environment and sky, with the global shader uniform `voxel_glow` at 1, which only it sets. A
colour MagicaVoxel draws with the Emit material then glows (`VoxelShape.glow_flags()`), and `Lamps` gives every level piece
whose glowing voxels have a Power (`VoxelShape.powers`) one light at their middle, in their colour, unless the kind's `PieceKind.lamp`
(a `LampLight`) overrides it: an `OmniLight3D` or, with `Lamps.area_lights` (static, the Settings page's **Lamp Lights**, which
like **Blood** only changes between battles), an `AreaLight3D`, whose shadows come from copies of the level cut fine round
it (`LevelRenderer.use_fine_shadows()`). Glowing voxels, and those of the colours in `PieceKind.shadowless_colors` (the street
lamp's lantern posts), are meshed apart and left out of every lamp's shadow map, never the sun's or the moon's. A light dims with the
glowing voxels its piece has left (`VoxelVolume.glow_counts`) and goes out as it leaves the rules. The street lamp
(`MagicaVoxel/Lamps/`, three stacked corner pieces and a brush) stands twice in TestMap.

**Blood recolours voxels, and is only for show.**
`Unit.take_hit()` emits `hurt(taken, from, at, blasted, sweep)` for every hit that takes health
(none for one armor stops), before the unit can go down or die of it. `Blood`, a node in each combat map
after `Coins`, connects to every unit as it readies and does the rest: it wounds the figure and
sprays drops, each a voxel under gravity in one MultiMesh, which stain the first voxel they meet and
run from there (`BloodFlow`), and a pool spreads where anyone goes down or dies. A stain is the voxel's
colour (`VoxelVolume.recolor(voxel, BLOOD)` on the level, `VoxelModel.recolor()` on any other model:
the user's choice of texture writes over overlays), a unit of blood for each face it turns red, and
goes wherever the voxel goes, handed on only when a model becomes others (a crate's pieces,
`carry_blood()`; a board cut in two). A hit is drawn landing on the body, not at the eye, where the round still flies:
`CharacterModel.pick_wound()` picks where, kept in `Ballistics.Path.wound`, which the tracer is drawn
to and `take_hit()` passes on as `at`.

**Blood** on the main menu's Settings page turns it all off: `Blood.enabled`, a static the `Settings`
autoload sets and saves, changed only between battles (only the main menu has it) and read by each
map's `Blood` once, in `_ready`. Off, every figure still reads
its rig, which draws it and which a shot draws its tracer on to, but `Blood` stops.
`Blood` must not name `Campaign` or `Settings`, or no probe could name `Blood` (see Gotchas). And blood never looks for coins: a drop flies straight through one, and no coin is ever
stained. Keep it so.

`Docs/BLOOD.md` has the rest, with what was decided with the user (so not to be "fixed") and what a new block,
destruction or material needs for blood to stain it. Read it before touching blood, or anything that turns one voxel model into
others.

**Sound is played by name, from anywhere, and is only for show** (`Docs/SOUND.md`: read it before adding a
file, a cue or anything that makes a noise). `Sounds.play(cue)` and `play_at(cue, point)` are static and name no
autoload; `SoundCues` says how loud each cue is, and its files are whatever `Audio/<bus>/<cue>_1.ogg` and on
there are. An item or a block says what family it sounds like (`Weapon.sound`, `Armor.sound`,
`Destruction.sound`). What a unit does is heard through `Unit._sound()`, silent while the fog of war hides it.
Every file is public domain (CC0 or the Public Domain Mark), and none goes in without its row, with its source, in
`Docs/SOUND.md`.

**Physics is only for debris, the dead's included.** Layers: 1 terrain, 2 unit clicks
(`Unit.PICK_LAYER`), 3 debris, 4 unit bodies (`Unit.BODY_LAYER`), 5 pieces
(`TerrainDestruction.PIECE_LAYER`: debris that is a body with a node of its own, a broken block's
pieces and the parts cut from them, and dropped gear, which are on 3 as well; nothing collides with 5,
it is only searched). Blood's drops are no bodies: they find debris with a ray on 3 and meet figures
by their voxels, never by a unit's bodies; nor are shards of glass (`GlassShards`, `Docs/GLASS.md`).
A dead unit's lumps and gear are debris among debris. The level collides as a trimesh a chunk on
layer 1 (`LevelRenderer`). Debris stays live for good and sleeps when still; the rules never look at
it. **Pieces are found by the physics, never by walking
the scene:** every piece is made by `TerrainDestruction.make_piece()`, on `PIECE_LAYER` and in the
`PIECES` group, and whatever looks for pieces in a box asks `pieces_in()`, a shape query. Each unit's
frictionless capsule shoves debris aside, and a `FallingBlock` never collides with units.
`Docs/DESTRUCTION.md`, "The physics of debris", has the rest (what each body is, what it costs,
Jolt's raised limits, its traps); read it before touching debris's bodies.

**Scenery around a combat map is a second level, only drawn.** The rules, the camera and the
destruction read only the `Level`: the battlefield and the ring of trees walling it in. The forest beyond that
ring is a sibling `VoxelLevel`, `Scenery` (`scenery` ticked), out to 75 tiles past the battlefield: no rules, no
collision, nothing breaks or stains it. Put scenery there, never in `Level`. 75 is the standard depth: anything that
lets the camera see further (zoom, framing distance, pitch, FOV, window, `pan_margin`) needs it deepened. How it is
kept cheap is `Docs/LEVELS.md`'s ("Scenery").

**The view can be cut away to see inside buildings, and only the view** (`Docs/CUTAWAY.md`: read it before touching the
floor selector or anything a cut hides). A kind marked `PieceKind.cutaway` (the walls, windows, gables and roofs) is a building
piece, and a map's `Level` lists the heights it can be cut away from (`VoxelLevel.cutaway_heights`, cell y), each a floor on the
`FloorSelector`: a click on one, `PageUp` / `PageDown` or the d-pad's up / down, which do nothing else, calls
`VoxelLevel.cut_away(height)`. The building pieces from there up, and whatever rests on them, are then drawn only as shadows
(`LevelCutaway`, `LevelRenderer.cut()`), the collision staying whole; the map's `Cutaway` node hides whatever stands over them, and
the pointer passes them (`cast_seen()`). While the view is down among the units nothing is cut (`show_whole()`). Every combat
map has both nodes. **The game changes the floor as it gives a unit its focus**, so that it is seen, through
`CombatGrid.show_floor_of(feet)`, or `show_shot()` for both ends of a shot: whatever brings the view to a unit has to call it.

## Conventions

- `##` doc comments on every class and non-obvious method, written in plain prose explaining *why*,
  not restating the signature.
- `&"name"` StringNames for groups and input actions; `^"path"` NodePaths.
- Nullable returns use `Variant` with a `null` check (`find_shot`, `current_shot`, `pick_tile`), so
  callers need an explicit type annotation to unpack them.
- Units are in group `units` plus `players` or `enemies`.
- Every key, click and hold the player can use is in `README.md`'s Controls, under Menus (every
  `TabbedMenu`) or Combat, and every gamepad button under Gamepad. A new input
  action, a new use of an existing one, or a widget that reads keys or clicks itself gets a row
  there and in the pause menu's `ControlsTab`, and a gamepad binding: the game must stay playable with the pad alone,
  and a battle with the mouse alone or the keyboard alone too, with what each button
  does on screen (a `confirm_hint()`, a `gamepad_hint()`, or a row in the prompts that list the rest).
- A line the player types is a `TextEntry`, never a plain `LineEdit`, and paragraphs a `TextArea`, never a plain `TextEdit`, so the gamepad can type it; what
  cannot be undone asks first, with a `MenuDialog` (`TabbedMenu.show_dialog()`).

## Combat rules that must not drift

- **The battle decides, and only the battle** (`Scripts/Battle/`). Nothing on the map rolls, hurts,
  breaks, pays or moves anyone by its own say: it sends an order and shows what it is told. An order is
  checked as if its sender might be cheating or behind, and refused with a reason, never half done.
- **Everything about an opponent's unit is told and may be shown**: stats, gear, skills, rounds, actions,
  experience (the user's, 2026-12-28, reversing 2026-12-27's), as long as the unit is one the player is
  shown. `Battle._tell()` stays the one place that tells a player anything, for a server that holds back
  what they do not see, later. Their characters are copies, to look at: never put one on a roster or write
  to it, and only their own side is sent a character's `uid` (`Docs/MULTIPLAYER.md`).
- **Nothing about a match waits on one player for good:** every wait on a game playing something out, a
  reaction or a dropped line has a limit the server keeps (`Docs/MULTIPLAYER.md`).
- A unit fills **two cells** (`CombatGrid.UNIT_HEIGHT`) and sights from the centre of the upper one
  (`LineOfSight.EYE_HEIGHT`). This is what makes 1-cell blocks half cover (never blocks sight) and
  2-cell blocks full cover (blocks it).
- **A piece on the edge between two cells is cover to both sides of it**, half or, with more of it a
  level up, full (`LineOfSight.cover_at()`); it **blocks a sight line crossing that edge at its level**
  (one through a corner only if blocked whichever way round it went), a throw's arc and a whole
  cast; and a unit **steps over it only if it is a level high or less**, as it climbs a level,
  never diagonally past it and never leaning out through it. Vaulting it needs only the level above
  it open, across the edge and in both columns (the user's, 2026-10-27: `Board._crossing()`).
  Like a block, it is whole until it breaks (`LevelRules`). A window is the exception (below).
- **A piece on a corner, where four cells meet, is decoration to the fight**, whatever its kind: no
  sight line, step, cover, lean, throw, click or round meets it (the user's, 2026-10-27).
  `LevelRules` keeps solid ones apart, which `is_solid()` and `has_edge()` never read, and
  `Board._stops_rounds()` passes their voxels. Only what holds pieces up sees it: it stands on
  its four cells, the four edges or the corner below, holds up the corner above and an edge piece
  resting on it by an end, falls when nothing is under it, and breaks in a blast with any of its
  cells inside (`Docs/LEVELS.md`, "Corners").
- **A window is decoration to the fight, and its glass only for show** (the user's, 2026-10-27). A
  piece of a kind with `PieceKind.window`, wherever it stands, is no cell or edge to the fight: sight
  lines, shots, throws and clicks pass it, it gives no cover (the piece under it, its sill, does),
  and a unit vaults through it over its sill. As a corner's, only what holds pieces up sees it
  (`LevelRules.pieces_at()`, `has_slot()`). A round traced voxel by voxel meets its frame and passes
  its glass; blood meets glass. Nothing in the rules reads glass, whole or shattered, nor its shards,
  which draw on their own generator (`Docs/GLASS.md`).
- **Step-out requires cover.** A unit in the open fires from its own tile only.
- **Nobody is shot, struck or reacted to who is not revealed to the attacker's side, and a player is shown
  exactly those who are** (`LineOfSight.is_revealed()`, the one place it is asked), but for whoever has a
  part in an attack, while it plays out. Nobody stays revealed for having fired.
- **`sight_range` limits who is found, never who is shot** (the user's, 2026-12-28: Squadsight for everyone, no
  limit on range but a gun's own, below). With no fog it counts for nothing.
- **What distance does to a shot is its gun's to say, and where it leaves no damage there is no shot** (the user's,
  2026-12-28): `Weapon.aim_drop` off the hit chance and `damage_drop` off the damage for every whole 4 tiles, from
  `Shot.from`. From `Weapon.reach()` on, `find_shot()` finds nothing, so nothing offers, watches for or takes one.
  Only the drop counts, never the target's armor or defense.
- **A machine gun fires five rounds a shot** (the user's, 2026-12-28), rolled one by one: the first at the shot's
  chance, the second at 25 less, the rest at 50 less, none under 10 (`HitChance.BURST`, `BURST_LEAST`; a burst's
  alone). It spends one of the magazine, costs its actions once, and fires all five whoever falls. What skills add to
  its damage is for the first alone (the user's, 2027-01-01: `Blow.of_shot()`'s `is_later`).
- **A unit that walks into someone its side does not see stops on the tile before them**, and pays for a walk
  that long, in whole actions as ever. Nothing it is shown first, a path or a tile, gives them away.
- **A target is seen on its own tile, or on a tile it could lean out to** (`LineOfSight.lean_tiles()`, the
  same tiles it could step out to shoot from), as in XCOM 2, so sight runs both ways: with the same sight
  range `sees(a, b)` is `sees(b, a)`, and with no fog `find_shot(a, b)` finds a shot exactly when
  `find_shot(b, a)` does, both guns reaching. Its lean tiles are only tried when no firing position sees its own tile, so they
  add shots and never change one. A target in the open has none.
- **A reaction never sees its target leaning.** `Reactions` finds its shots with `leans` false, and
  `watched_tiles()` counts a tile only if someone standing on it would be seen there: the target is
  on the move.
- **Flanked ≠ uncovered.** `Shot.flanked` is true only when the target has cover that does not face
  the shot. A target in the open is "In the Open" and gets no flanking bonus.
- Everything about a shot — cover, height, distance — is measured from `Shot.from`, the tile the
  shot is *taken* from, which may be a step-out tile, to `Shot.target_tile`, the tile the target
  stands on, wherever it is seen: a target caught leaning out keeps its cover. Only the sight line,
  and so the round's path, runs to `Shot.seen_at`.
- **Hit chance is computed once**, when the shot is lined up (`ShootAction._estimate`), and that is
  what gets rolled. Do not recompute at fire time. A reaction's shot is lined up each time the enemy
  reaches a new tile (`Reactions._find_offers`); its prompt shows that estimate and firing rolls it.
- **Going down is a kill, to every rule and skill** (the user's, 2026-12-31): Clean Kill and Hit and Run work each time, but its experience and gold are paid
  once a battle for each enemy (`Battle._paid_for`). A side with nobody up has lost.
- **Nothing is aimed at anybody down, nor hurts them**; no hit takes more health than there is. They see nothing, have no aura, help nobody and block
  nothing; a unit may walk over them and not stop there (`Reach.can_stop()`). Next to them, their medkits can be used.
- **`dying` goes up by 1 on going down and at each start of their side's turn while down, and to 0 only at full health.** Whoever is brought up has 1 action,
  and no reactions till their next turn. All of it is the same for the computer's units.
- **Weakened is for whoever goes into a battle dying, and for all of it**, healed or not: 15 off Aim, Melee Accuracy and Evasion (`Combatant.weakened_by()`).
- **Nobody who is up has a hole in their figure**, and no figure shows that its character came in dying (the user's).
- **Armor is balanced by its price, not by how it works** (the user's, 2027-01-01).
- **Armor and Defense both come off every hit, down to 0**, in `Combatant.take_damage(blow)`, which every hit goes
  through and which returns what was taken; the called result (`Ballistics.Outcome.damage()`, all its rounds') is that,
  not the weapon's damage. Neither touches the hit chance. Anything added to a hit's damage,
  such as a strike's `strength`, goes on to its `Blow`, so they always come off last.
- **Damage is rolled in `Battle._hit()` alone, as the hit lands, for everyone it lands on apart** (the user's, 2026-12-29): any
  whole number from `Weapon.spread` (`Grenade.spread`) under the weapon's damage to as much over it, each as likely, a roll
  under 1 counting as 1. It is the weapon's own damage that is rolled: Strength, the rules, a critical hit and halves come
  after. Every round of a burst, everyone in a blast and everyone cleaved has a roll of their own. Nobody is told it
  before the hit lands, a player asked to raise a shield neither: they are shown the least and the most.
- **Armor is what is worn and Defense all the rest, and nothing mixes them** (the user's, 2026-12-29). Armor Piercing goes
  through Armor and an axe shreds it till the battle ends; Defense, from skills and raised shields, neither touches.
  "Wearing armor", to Puncture and Blunt, is having any equipped, though all of it be shredded.
- **A critical hit is rolled after the hit, does half again as much before armor, and only in melee stuns.** The other way to be
  stunned is Stopping Power's: one roll an attack for each it hits, a burst's or a strike's, never a grenade's. Both stun everyone an
  axe cleaves through too (the user's, 2026-12-30: `Battle._stun()`). Being stunned is one action off the next turn, however often. All halves round down (`Docs/MELEE.md` has the order of it all).
- **A push is no walk**: nobody reacts to it, it goes one tile, never up, and does +2 instead where it cannot
  (`Board.shove()`, the battle's and the preview's alike). It ends hunkering, and a fall by it does no damage.
- **A move is an action spent walking, and only `Combatant` says how far one goes**: `move_tiles()`, `tiles_for()` and
  `moves_for()`, for the reach shown, the battle's check and charge, and the AI alike. Never work it out from
  `move_range`: Half-Plate takes a tile off every move after a turn's first (`Combatant.moves` counts them), so a walk of
  several actions is several moves however it is cut up. Full-Plate's tile is off `move_range` already
  (`Docs/ROSTER.md`, "Armor"). Mobility adds to the first alone. A move may be free (`free_moves`, for a kill with Hit and
  Run): ask `moves_left()`, not `actions`, whether anybody can walk, and pay with `spend_moves()`.
- **"Enemies they can see", to a skill, is by that character's own eyes** (`LineOfSight.enemies_seen()`), never their side's,
  from where they are as the attack is made; and the Scout's middle path is for guns alone (the user's, 2026-12-30).
- **A mark is on the enemy, for a side** (`Combatant.marks`; the user's, 2026-12-30): all of that side's shots and strikes gain by it,
  to hit and critical, until its own next turn begins, whether or not whoever placed it is up. One that a shot places (Tracer Rounds)
  is there before the shot, and in the odds shown for it.
- **Two who could give the same help give the better of the two, never both** (the user's): marks, and what
  `LineOfSight.help_near()` finds within 4 tiles for overwatch shots, whoever shoots counting as near themself.
- **Nothing is rolled at odds not shown, a sure miss included**: the first overwatch shot a turn at someone with Lightning
  Reflexes is offered at 0%, with its name (the user's, 2026-12-30).
- **A Guardian's Never Lowered shield is always raised**, but for All Out Attack: ask `keeps_shield_up()` wherever one comes down.
- **What an attack costs is only ever `Combatant.shoot_cost()` or `strike_cost()`**: the first of a turn with a weapon its
  plain cost, every other its `additional_attack_actions` more (the user's, 2026-12-29: 1 for the Rifle, the Shotgun, the Sniper Rifle
  and every melee weapon but the heavy ones, whose is 2, 0 for the rest), each weapon counted apart in `fired` / `struck`. Reactions are not counted (`Docs/SHOOTING.md`, "Guns").
  A Sharpshooter's first shot of a turn, with any gun, may cost 0 (Quickdraw), so **ask `actions >= shoot_cost()`, never `actions > 0`**, whether one can be
  taken; the turn does not end by itself while anyone has such a shot, and overwatch gives it up (the user's).
- **Nobody carries two two-handed weapons** (`Weapon.two_handed`; the user's, 2026-12-29) but with the Heavy's Giant's Grip, two melee ones first and then
  any; a shield or a one-handed weapon goes beside one. `Character.two_hander_barring()` is the only place it is worked out, and
  whatever equips anyone asks it (`Docs/ROSTER.md`, "Equipment").
- `Battle._fire()` is the single place a shot is resolved.
  The player's shots, the enemy AI's and reaction fire all go through it; keep it that way so they cannot
  diverge. `Battle._order_strike()` (`_swing()`, `_land_swing()`) is the same for a melee strike,
  `_order_throw()` for a grenade, `_order_medkit()` for a medkit and `_order_stabilize()` for that. `Unit`'s methods of like names
  only show what came of it.
- **A medkit is never rolled, never used up, and heals only its user or an ally in reach** (`LineOfSight.can_treat()`: next to it
  or, with Long Toss, as far as the skill says and seen by its own eyes), to at most
  their `max_health`: `Combatant.heal_with()`, through `Combatant.heal()`. **Each skill for medkits counts once, the better of its carrier's and
  the healed's, never the user's as such** (the user's, 2026-12-30: `Combatant.medkit_skill()`). Its carrier has one use a battle for
  each medkit it carries, or as many as Well Stocked says for that target (`Combatant.medkits_used`, all unused as the battle begins). Its user is its carrier, or a squad member standing next to the carrier, as
  `Tactics.is_next_to()` has it, drawing on the carrier's uses once it has none of its own: a use is
  spent from whoever's medkit it is, and the user's action pays. It is offered
  (`UseMedkitAction.is_available()`) only with a use to draw on, an action left and someone wounded or down to
  treat: the user itself, or an ally in the user's reach.
- **A throw is never rolled, and a blocked arc is never thrown.** Only its damage is. Unlike XCOM 2, where a grenade goes
  off wherever its arc meets something, an arc that meets anything solid before its target cannot be
  thrown (`Throwing.Throw.is_clear()`), so the blast always goes off where the preview showed it.
  Units never block an arc. Its range is the thrower's `Combatant.throw_range()` across the ground, as sight range is
  measured: `Throwing.RANGE` and what Strong Arm adds, never the constant alone.
- **No item is ever used up** (the user's, 2026-12-30): a grenade is thrown and a medkit used so many times a battle, counted on the
  `Combatant`, and both are there for the next.
- **Unleash fires every round there is, each shot an attack of its own** (the user's): at the odds first shown, though its target fall, through `Battle._fire()`
  and `_about_to()` one after another, for 3 actions paid before the first, once a battle (`Combatant.unleashed`; `Docs/SHOOTING.md`, "Emptying the magazine").
- **Whoever is `all_out` has nothing to protect them** till their next turn (the user's): no Armor, Defense, Evasion, cover, shield or hunkering. So ask
  `armor_value()`, `defense_value()`, `HitChance.evasion_of()` and `can_raise_shield()`, never the stats. `doubling`, their strikes twice as hard, ends with their own turn.
- **The blast is what the preview shows**, but for anyone in the fog of war, whom the preview says nothing
  of. `Throwing.caught()` and `blast_cells()` say whom a blast hurts and what it breaks, for the preview and
  the blast alike: a cube `Grenade.blast_size` cells on a side centred on the target tile's lower cell;
  anyone with either cell inside is caught, friend, foe and thrower, and nothing inside it shelters them.
  Its damage goes through `take_damage()`, so armor and defense come off as from a shot.
- **Hunkering down adds to cover, never stands in for it.** `HitChance.HUNKER` comes off a shot only
  while the target is `hunkered` and `Shot.cover` is not `NONE`, worked out as the shot is lined up
  like every other term. The Tower Shield is the exception, by giving the cover too: hunkered with one, a unit is in
  full cover from every side, anywhere, and never flanked. It lasts until the unit moves (any walk but a step out to shoot and back,
  or a fall) or its next `start_turn()`, for the squad the start of the player's turn, and is only
  ever taken in cover, or behind a Tower Shield. Two skills take it by themselves as the turn ends (`Battle._dig_in()`).
- **Taking aim lasts until the unit is moved, and over turns** (the user's "until they move"). Whatever moves a unit calls
  `Combatant.lose_footing()`, which ends it and hunkering alike.
- **A strike's odds are the shot's sum with Melee Accuracy for Aim**: `HitChance.for_strike()`,
  Melee Accuracy, the weapon's `strike_bonus`, − Evasion. Cover, flanking, height and distance count for nothing in melee for now,
  and a strike is a reaction only by Bladestorm or Parry, at full odds, with no `REACTION_PENALTY` (the user's). Like a shot's, they are computed once, when the target is lined
  up (`StrikeAction._estimate`), and that is what gets rolled.
- **Where a round goes is decided once, after the roll, when it is fired** (XCOM 2's order), by
  `Ballistics`, and nothing recomputes it: the tracer draws that path and the terrain it ends on is
  what `terrain_struck` reports. One path per shot, as in XCOM 2.
- **A hit flies the sight line**, eye to eye, so it never touches terrain. Only misses strike it.
  The far eye is the one over `Shot.seen_at`: a target caught leaning out is hit, and missed, where
  it leans to.
- **Stray rounds never wound anyone and never pass through a unit**, the target included, except a
  unit standing in the line of fire itself, which every round passes through since units never block
  sight. A miss never stops on terrain more than `Ballistics.SHORT_OF_TARGET` short of the target.
  A leaning target is kept clear of both where it stands and where it leans.
- **Damage and terrain strikes are seen to land when the round does**, inside `Unit.shoot_at()`, though
  the battle has settled them as the shot was ordered.
- **A broken block leaves the map's rules the moment the round strikes it**, before any debris moves, so
  sight, cover and paths never wait on physics, and so does every breakable piece stacked on it and
  every edge piece left on nothing, though it is still to be seen falling. Debris, and a falling block, is for show: nothing in the
  rules reads it.
- **A block that wears away is a whole block to the rules until it is worn past standing**: below
  `collapse_below` of its voxels, or cut through under something it holds up, decided as the round
  or blast lands, when it leaves the rules as any broken block does. How worn it looks never changes
  sight, cover, paths or throws, and the bottom layer never leaves them.
- **Rounds alone are traced voxel by voxel**, and only through pieces that wear away
  (`CombatGrid.cast(..., by_voxel)`): a miss strikes the voxel it meets, or flies on through the
  empty part of the cell, between a fence's rails, through glass and through a piece on a corner.
  Sight lines, throw arcs and clicks read whole cells and edges.
- **Rounds tear through loose models and fly on.** Where a round goes is still decided against the
  grid alone; `round_flown` reports its line only once it has landed, and the loose models along it
  lose voxels. No loose model, nor any lump, ever stops a round or shelters anyone.
- **A reaction is fired with the gun overwatch was taken with.**
- **Every shot spends one of its own gun's magazine, in `Battle._fire()`,** hit or miss, the
  squad's, the enemies' and reaction fire alike, and nothing offers a shot (Shoot, Overwatch, a
  reaction prompt, the AI) unless `Unit.can_fire()`. A reload fills the magazine, costs
  the gun's `Weapon.reload` in actions, and is never offered with the magazine full. Every battle
  starts with every magazine full.
- **A raised shield is defense, for the rest of the turn it is raised in**, whosever turn, the hit it was raised against
  included (the user's, 2026-12-29). It takes one of the unit's reactions, is only ever the player's call, against a hit that
  lands and is not sure to down them all the same, and is worked out nowhere but in `Combatant`.
- **An assist is an overwatch shot nobody is on overwatch for**, after the asker's, in the order picked, by the asker's skills, and its reaction and
  round are spent though the target be down (the user's). So a shot may have nobody for a target when it is played.
- **Whoever misses with Second Barrel is asked whether to shoot again**, at full odds, for a reaction and a round; never by itself (the user's).
- **"Sure to hit" is 100 for the first round alone**: a burst's others lose theirs from it, and Lightning Reflexes still beats it (`Estimate.guarantee()`).
- **An ally is never the unit itself**, Inspire's included (the user's), and "visible", in a skill, is by its own eyes; "unlimited" still
  needs a clear line. Being lent an action only fills up what a turn starts with.
- **Auras are live, never kept**: asked by where everybody is as odds, damage or a walk's reach are worked out (`LineOfSight.fear_on()`, `is_sapped()`,
  `is_dragged()`). Fear takes no Evasion under 0. A Devotion is one a battle, till it ends.
- **Grudge Marks are on the enemy, for a side, till the battle ends, without limit**, and are not a Support's marks. An attack's are given once it is
  over: 1 for a hit on somebody who holds it against them, 2 for a critical, stopped by armor or not (`Battle._give_grudges()`).
- **What counts once an attack** (Fed by Pain, Refuse to Die) goes by `Combatant.attack_over()`, never by hits: a burst is one.
- **Reactions are Pathfinder's:** `Combatant.reactions`, one per unit or two with Vigilant (`reactions_per_turn()`, the one place to add
  more), refilled in `start_turn()` and spent only by `spend_reaction()`. Overwatch spends all
  remaining actions, at least a first shot's (`overwatch_cost()`), to hold them, and lasts until the last is gone, two shots at one
  walk if wanted (the user's). Its shot takes `HitChance.reaction_penalty()` (15, less near a Support) via `for_shot(..., reaction = true)`.
- **The computer plays by a player's orders**, odds included, and is refused as a player is. Its units have one shield at most between them, no Tower Shield (the user's).
- **Reactions are the player's call, never automatic**, against the computer and another player alike. The computer's fire with no window.
  Only an enemy *walking* in sight, or next to someone with Bladestorm, opens a window (not leaning out to shoot), on either player's turn;
  and, for whoever has Hair Trigger, one about to do what `Combatant.TRIGGERS` lists, a reaction of theirs included, and **before** it is done: down them
  and it never is (the user's, 2026-12-30).
- **A kill gives back an action or a reaction only through `Battle._reward_kill()`** (Clean Kill), never past what a turn starts with, and
  a reaction with the overwatch it was spent from.
- **Keen Eye is points off the cover's penalty**, Hunkered included, at most all of it; High Ground and Plunging Fire are for
  sniper rifles alone (`Item.SNIPER`; the user's).
- **A side is at most six** (`MatchServer.MOST_IN_SQUAD`; the user's). Keys `1`-`6` follow `PlayerSquad.members`, which is the squad
  panel's order; `7` `8` `9` `-` `=` Backspace are the same units' second choice.
- **Two units are never on one tile**, whatever knocks somebody about in the middle of a walk: a walker stops short of
  anyone sent on to the rest of their way (`Battle._stop_walk_short_of()`, `walk_ends`).
- **Every trigger gives `Battle.REACTION_SECONDS` to choose, all of them and no more** (the user's,
  2026-12-28). It is the one place that is set. One clock for everyone with a shot, back to the full time
  when someone new gets one and, after a reaction, for whoever is left. A walk never leaves the sight of anyone
  who has yet to say, nor ends there: it stops until they have (`ReactionWatch.stops_at()`). Running out of
  time is `0`: whoever let it go by is not asked again while they go on seeing that walk, but is if it leaves
  their sight and comes back, and at the next one.
- Units never block line of sight. Only terrain does.
- **The cameras are only for show** (`Docs/ACTION_CAMERA.md`). Nothing in the rules reads where the view is, what is
  filmed or how slowly it plays; a match's clocks run in real seconds through slow motion; whether an attack is
  filmed from its start never depends on how it goes; and nobody hidden by the fog of war is looked at, avoided or
  faded by a camera. A shooter seen stepping out as a shot is lined up is still on its own tile.
- **Cutting the view away is only for show.** A piece cut away from the view is whole to the rules:
  it blocks sight, rounds and throws, gives cover, holds up what is on it and can be shot and worn;
  a unit hidden on it sees, shoots and is shot as ever. Only the pointer (`CombatGrid.cast_seen()`)
  passes what is cut away; sight, shots, throws and blood use `cast()`, which meets every piece.
- **A coin is on a tile, and only a player's squad takes it.** Whether a coin is there, and who takes it,
  is `BattleTerrain`'s tiles, never the `Coin` node; the computer's units pass coins by, and either
  player's take them. Its gold
  is the roster's the moment it is taken, not at the end, and a win pays for the rest.
- **Lights and the time of day are only for show** (the user's, 2026-10-27). Nothing in the rules
  reads a light, a glow, which voxels cast a lamp's shadow, or the time of day: sight, cover, paths,
  rolls and throws are the same lit or dark, by day or at night, and both players see the same hour;
  a lamp is a corner piece, decoration to the fight.
- **Lore is the player's own** (`Roster.lore`, `Character.lore`; `Docs/MENUS.md`): nothing in the rules reads it, and no opponent is sent it.
- **So are their models' colours** (`livery`), which opponents are sent. They go by places in a faction's palette, in saves too: never move one.
- **Sound is only for show, and tells nothing the player is not shown** (`Docs/SOUND.md`). Nothing in the
  rules reads it, it draws on its own generator, and nobody hidden by the fog of war is heard.
- **Blood is only for show.** Nothing in the rules reads it: wounds, drops, stains and pools change no
  sight, cover, path or roll, and everything random in them draws on `Blood`'s or the figure's own
  generator, so two players' screens differ in it. Where a hit is drawn
  landing (`Path.wound`) is presentational, as the muzzle is: the round still flies eye to eye.
- **A unit's figure is only for show.** Nothing in the rules reads `Unit.model`, its pose, facing,
  hop or what it breaks into: sight, shots and blasts take a unit as its tile and two cells, and a dead
  one's lumps and gear are debris, in no group, scattered on `TerrainDestruction`'s own generator.
  The figure decides only *when* a few things are seen, never what: a shot is
  fired once the gun is up and its target, if the shot sees it leaning out, has leaned out, a strike
  lands at the swing's impact, a grenade leaves at the throw's release, a magazine is full at the
  reload's seat and a medkit heals at its apply. The battle has settled it all already, and a unit with no
  figure plays the same, at once. A figure leaning out of its
  cover is one of those things: the unit is on its own tile throughout, and whether it is seen
  leaning was `LineOfSight`'s to say, from the tiles alone.

## Verification

This project is verified by **running Godot headless and looking at rendered frames**, not by
reasoning about the code. Godot is at
`C:\Program Files\Godot\Godot_v4.7-stable_win64_console.exe` (use the `_console` build so stdout is
captured). Run from `vcom/`.

```bash
G="/c/Program Files/Godot/Godot_v4.7-stable_win64_console.exe"

# Rosters and settings are kept in user://: keep the player's own out of every run.
export APPDATA="$(cygpath -w /abs/path/scratch)"

# Does the main scene (the main menu) load without errors? A battle: add res://Scenes/Battle.tscn.
"$G" --headless --path . --quit-after 120

# Render real frames, then Read a PNG. --headless CANNOT render; omit it.
"$G" --path . --quit-after 150 --write-movie out/f.png --resolution 1280x720 res://Scenes/TestMap.tscn

# Drive logic or inspect state: a SceneTree subclass with _initialize() + await process_frame.
"$G" --headless --path . --script /abs/path/probe.gd

# Run a specific scene
"$G" --path . res://Scenes/LineOfSightTest.tscn
```

Probe scripts belong in the scratchpad directory, not the repo. To render a scene in a particular
state, write a temporary `res://_probe/Probe.tscn` + `.gd` that instantiates the map and drives it,
render, then **delete `_probe/`**. A combat map's time of day is rolled as it loads, so a probe that
renders one, or compares frames between runs, sets `TimeOfDay.forced` (and `Lamps.area_lights`) first
(`Docs/LIGHTS.md`, "Probing it"). Attacks are lined up over a shoulder, and some of them filmed: one that means to
see them from above, or times them, sets `CameraDirector.targeting` to false and `CameraDirector.often` to `NEVER`.

`Scenes/LineOfSightTest.tscn` is the harness for the sight and shot rules, always without the fog of war (it
has no `FogOfWar` node; `Docs/FOG.md` has how to probe that). Four sight lanes: open, half cover, step-out
around a pillar, and a wall that can only be leaned around from the north. Three shot lanes: a target in the
open with a crate backstop behind it, a low crate wall running under the line of fire into the target's half
cover, and a squad member standing right behind the target. Its crates break, so a probe that shoots there
changes the lanes as it goes. Prefer adding a lane there over reasoning about geometry in your head. Its
lanes for a target seen leaning out, and how to watch such a shot, are `Docs/SHOOTING.md`'s.

Physics runs headless, and with `--fixed-fps 60` every physics step is exactly 1/60 s, so debris
can be tested without rendering: break a block with `terrain.break_block(cell)` (or `break_piece()`),
then wait on `physics_frame`. To wear a piece that wears away, get the hit from
`grid.cast(origin, direction, distance, true)` so it lands on a voxel (`hit.voxel`, `hit.piece`), then
`grid.strike(hit, 5)`; a blast is `grid.blast(origin, cells, 10, 1.0)`. `level.volume.counts[piece]`
says how much of a piece is left, and `voxel_debris.count()` how many lumps there are. Seed the global generator first and the
same wear comes out every run. To tear loose models, break a crate (`terrain.break_block(cell)`), let
its pieces settle, and fly a round through them with `grid.fly(from, to, 5)`; `voxels.loose_count()`
says how many have been taken on, `voxels._loose` maps each body to its `VoxelBody`, and
`voxels._wearable` holds the pieces still waiting to be (`_model_of(body)` takes one on).

All of that changes only the map, as showing something would: the battle's own state is
`Campaign._server.battle` (its `board.combatants`, `board.volume`, `sides`), and a fight goes on only
through orders (`Campaign.client.order({...})`, or the actions). Set something up in both, or before the map
loads. A battle between two players is probed as `Docs/MULTIPLAYER.md` has it, and whether the map and the
battle still agree, turn by turn, is the check to run after changing a rule.

How to probe a subsystem split out into `Docs/` is in its file, under "Probing it", where it has one; a death,
`Docs/ANIMATIONS.md` (14.5).

The enemy's turn is played out by ending the player's (`TurnManager.end_player_turn()`); its AI is probed as `Docs/ENEMY_AI.md` has it. Ammo is probed as `Docs/AMMO.md` has it.

A `--script` probe's scene is not ready during `_initialize()`: its nodes' `_ready` runs once the
main loop starts, so await a frame after `root.add_child()` before reading anything `_ready` sets up.

The figure is checked the same way, by its frames. Bake it after any change to its `.vox`, its rig
or its animations' scripts:

```bash
# Rebuild Scenes/Character_Bigger.tscn, its mesh and its animations from the .vox (a few seconds).
"$G" --headless --path . --script res://Scripts/Characters/BakeCharacter.gd
```

`Docs/ANIMATIONS.md` has the command that renders its clips to images (section 1) and how to check an
animation (14). In a map, drive the actions themselves (`controller.activate()`, then
`ShootAction._fire()`, `StrikeAction._strike()`, `ThrowGrenadeAction._aim(tile)` +
`_throw_lined_up()`, `MoveAction._move_to()`) and capture frames as they play: that tests the timing
too. The camera rig's `_pivot`, `_yaw`, `_zoom` and `view_pitch` can be set directly to frame a
close-up.

## Gotchas

**New `class_name` scripts do not resolve until you import.** Creating a `.gd` outside the editor
leaves it out of the global class cache, and every script referencing it fails with
`Could not find type "X"`. Run `--headless --path . --import` once after adding one.

**`_unhandled_input` runs in reverse tree order.** `ActionController` sits after `PlayerSquad` in
`Battle.tscn`, which is the only reason the active action can swallow `Tab` before the squad
cycles. Do not reorder those nodes.

**`get_tree().create_timer()` ignores the pause unless told not to.** Its `process_always` defaults
to true, so an enemy's pause between actions or a round in flight would run out behind the pause
menu and the turn would carry on. Game timers pass `false` as the second argument. Tweens bound to
a node, physics, and `_process` all stop with the tree; `await process_frame` does not, so a
polling loop keeps spinning (harmless while what it polls is paused).

**A `Control` stopped by the pause never hears the mouse let go.** A button held as the pause menu opened is still
pressed when it closes, whatever the mouse did in between: End Turn, held with the mouse, ended the turn by itself.
Whatever acts by being held lets go at `NOTIFICATION_PAUSED`, and while `InputDevice.menu_up`, which says a menu is
open over a battle that goes on (`Docs/HUD.md`).

**A script's `_init()` does not run its parent script's `_init()`.** Call `super()` first, as
`InventoryTab` does to get `SubTabs`' styling; without it the tabs silently fall back to the default
theme.

**A `Button` ignores a script's `_get_minimum_size()`.** Its native sizing replaces the hook, and a
button does not lay out its children, so a button built from child controls (`CharacterButton`)
sets `custom_minimum_size` from them, again on their `minimum_size_changed`: in `_init()` a label has
no font yet and measures nothing.

**A unit's tween dies with it, without finishing.** `create_tween()` binds to the node, so a unit
freed mid-walk leaves `await tween.finished` hanging forever. Anything that can down or kill a walker on the
way (a reaction) must poll instead, as `Reactions.walk()` does. A tween is still
`is_valid()` on the frame it finishes, so `is_running()` is the test for "still going".

**`is_action_pressed` ignores extra modifiers but honours required ones.** `Shift+Tab` matches both
`next_target` and `previous_target`, so `previous_target` must be tested **first** (see
`ShootAction.handle_input` and `PlayerSquad._unhandled_input`). `Ctrl+Tab` still matches
`next_target`, so a held Ctrl is safe to bind.

**A held key does not re-trigger `is_action_pressed`.** Real behaviour, and desirable — you cannot
hold `Enter` to machine-gun. When scripting input in a probe, send press *and* release or the second
press does nothing.

**`Vector2i` has no `dot()`.** Multiply the components out.

**`.tscn` `load_steps` must be bumped** when you add `ext_resource`/`sub_resource` entries by hand
(it is total resources + 1).

**Do not hand-write `Transform3D` or `project.godot` input events.** The text
serialization order is not the constructor order. Have Godot print `var_to_str(...)`, or build the
scene with a script and `PackedScene.pack()` + `ResourceSaver.save()`. When packing, every node must
have `owner` set to the root, recursively, or it is silently dropped; clear `scene_file_path` for a
standalone copy. But set it only on the nodes you add: re-saving an instantiated scene with every
descendant owned also saves the children HUD widgets build in `_init()` (the target panel, the
banner's label), which then get built twice, and reshuffles resource ids. To add to an existing
scene, generate it that way and splice just the new blocks into the original text.

**`CombatGrid.cast()` never cuts a corner; `is_line_clear()` does.** A sight line slips between two
blocks that meet at a corner, a ray does not. Use `is_line_clear` for who can see whom and `cast` for
where something lands; a hit follows the sight line and is never cast.

**Headless quirks:** the dummy renderer logs a spurious `Parameter "material" is null` for
`StandardMaterial3D` overrides, and the viewport mouse position is pinned at `(0,0)` while the
window reports focus. Mouse button events pushed with `Viewport.push_input` never reach the GUI
there either (keys do), so a probe that clicks buttons has to run in a window, with `--write-movie`
to see it. There `root.push_input(event, true)`, a mouse button event at a point in the viewport's
own coordinates (`Camera3D.unproject_position()`, or a control's `get_global_rect()`), clicks units
on the map and HUD buttons alike and leaves the player's cursor where it is; `Input.warp_mouse()` and
`Input.parse_input_event()` do too, moving the real cursor, and `Input.get_current_cursor_shape()`
reads the cursor. Turn off the actions' `_process` first (they follow the real cursor) and the
camera's `edge_pan_enabled`. On a software renderer (a cloud container's, under `xvfb-run`), setting
the root viewport's `scaling_3d_scale` low, and turning off the environment's SSAO and SSIL, makes
such a run several times faster. A headless window is square until its `size` is set, so set it before asking
what the camera has in view.

**A windowed probe hears the player's own mouse and keys**, and any press skips an attack being filmed. Events a
script makes have the same `device` as the real ones (16 a keyboard's, 32 a mouse's), so mark its own (`set_meta()`)
and have a node of its own, last under the root, swallow the rest in `_input`, or shut them out
(`Docs/MENUS.md`, "Probing it"). A mouse event pushed into the root window clicks what is under it but
`get_viewport().get_mouse_position()` goes on giving the real mouse.

**Slow motion is `Engine.time_scale`, so `delta`, timers, tweens and physics all slow**, and a wait of so many frames
does not. Use `SlowMotion.run_at()`, never the time scale itself, and `SlowMotion.unslowed(delta)` for real seconds;
a probe hurrying everything along sets `Engine.time_scale` before the map loads and is left its own hurry.

**Debris's bodies have traps of their own, Jolt's and Godot's**: a body synced to physics left behind
as its parent moves, a kinematic body grinding thin pieces into what is under them, a board balancing
for good on a round top, contact found only within 2 cm, anything cut exactly as wide as a gap wedging
there, bodies made on the `PhysicsServer3D` outliving their node, `get_collision_exceptions()` failing
on freed bodies, and Jolt's limits on bodies, contacts and pairs. `Docs/DESTRUCTION.md`, "Its traps"
under "The physics of debris", has each and what was done about it; read it before touching debris's
bodies. One is a rule for every map: new debris is held a physics step while the level's collision
catches up ahead of it, so keep `Level` before `TerrainDestruction`, or a bite's lumps start out
inside the voxels they were.

**A `PackedColorArray` shader uniform arrives converted to linear.** The level's palette drew
everything far too dark that way; `VoxelModel.palette_entries()` passes a `PackedVector4Array`, which
arrives as it is. And `VIEWPORT_SIZE` is no size in a sun's shadow pass: `Voxels.gdshader` grows
faces by a fraction of a pixel only in perspective, a fixed 0.2 mm in the shadow.

**A texture made by a headless run has nothing to save.** The dummy renderer keeps no texture's data:
saved, a `Texture2DArray` a `--headless` script made has no layers and fails to load (`img.is_null()`).

**A packed array is passed by reference.** A `PackedByteArray` read off an object, out of a
dictionary or passed to a function is the same array, not a copy, so writing into it writes into the
original. A `VoxelShape`'s `voxels` and `rows` are shared by every block and model of its kind, which
is why a `VoxelModel` `duplicate()`s them before it changes anything. `LevelRules.pieces_in()` and
`pieces_across()` hand out the rules' own arrays: duplicate one before breaking pieces while going
through it. A cast is the exception: `(held[key] as PackedVector3Array).append_array(more)` appends to
a copy, which is lost. Assign it to a typed variable first, or keep packed arrays in a typed array
(`Array[PackedVector3Array]`, whose `[i]` is the array itself), as `VoxelRig.make_mesh()` does.

**The MagicaVoxel addon's `.import` files must stay in git.** Its `plugin.gd` preloads
`framed_mesh_instance.png`, and the editor starts plugins before it scans for files to import, so on
a checkout without that PNG's `.import` file the plugin fails to load: no `.vox` importer, no block,
figure or prop imported, and a map that renders almost nothing. The addon came with a `.gitignore`
of its own ignoring `*.import`, which left every fresh checkout (a new clone or git worktree)
needing a second `--import`, to find the PNG the first had imported. That `.gitignore` is gone and
the addon's three `.import` files are committed, so one `--headless --path . --import` imports
everything; an update of the addon must not bring the `.gitignore` back. The first import of a
fresh checkout still logs four errors, and they are expected: as the autoloads compile, before the
plugin starts, `Campaign.gd`'s preloads of the starting roster and inventory reach `Rifle2.vox` (the
roster's rifles) and `StickGrenade.vox` (the inventory's grenades). The scan imports both a moment
later, and the next run logs none.

**Probe runs in parallel can log `Jolt Physics job system exceeded the maximum number of jobs`.**
That is several Godot processes fighting over the CPU, not the scene; it does not appear run alone.

**The game's font has no arrows and no shapes.** Open Sans SemiBold, the default, draws `←`, `▲` or
`⏵` as nothing at all, so a gamepad button is drawn from shapes and its letters (`ButtonGlyph`), and
anything else that wants a symbol has to draw it too.

**`Control.reset_size()` keeps the top-left corner, whatever the grow direction.** A panel anchored
to the bottom right and growing up and left grows off the screen after one. `ControlHints._collapse()`
shrinks the offsets to the edge it grows from instead, and lets the minimum size grow it back the
right way.

**A `TabbedMenu` subclass that handles `_unhandled_input` must call `super(event)` first**, and stop
if the event was handled: the base reads the gamepad's tab and sub-tab buttons there, and a GDScript
override replaces the base's method rather than adding to it.

**A static method on a `class_name` script must not share a name with a `Script` method.** Called on
the class (`AIAction.reload()`), the name reaches the class's own `Script` object first, so
`Script.reload()` ran and returned an error code where an action was wanted ("Trying to return a value
of type int"). That is why the constructor is `AIAction.reload_gun()`; keep clear of `reload`, `new`,
`get_class` and the rest of `Script`'s and `Resource`'s methods. Instance methods (`Unit.reload()`) are fine.

**An enum must not share a name with a native class.** `TimeOfDay`'s `enum Time` failed to parse
("The member "Time" shadows a native class"), taking every script that names it with it; it is
`Period`.

**Two `RefCounted` objects joined by a lambda are never freed.** A `MatchServer` holds its `Battle`; a
lambda connected to one of the battle's signals holds the server back, and both leaked at exit. A
connected method holds nothing: between `RefCounted`s, connect methods.

**`RenderingServer.global_shader_parameter_get()` works only in the editor.** At run time it returns
null (Godot refuses it there), so a global shader uniform (`tile_grid`, `voxel_glow`, the fog of war's
four) is never read back: keep its value beside whatever sets it, as `TileGrid.shown` does, and check its
effect by frames.

**A map leaves the tree only from `Campaign._process()`** (`leave_battle()`). `change_scene_to_file()` takes
the old scene out of the tree at once and frees it as the frame ends, so called from a key press it is
there, out of the tree, for the next `process_frame`: every coroutine on it waiting for that carries on,
and `get_tree()` is null.

**`process_frame` is emitted before the frame's `_process`.** A probe that changes something and
awaits one `process_frame` reads the result before any node's `_process` has seen the change (a
lamp's dimming, say): await two.

**An area light's shadow map is a paraboloid Godot warps each corner into**, the face between drawn
straight, so a big face near the light lands in the wrong place in the map; and a material's
`PROJECTION_MATRIX` in that pass is the depth correction alone, neither perspective nor a sun's
orthographic. `Docs/LIGHTS.md` has what the voxel shader and the level do about both.

**A lambda captures a local variable's value, not the variable.** A probe's `var done := false` set
to true inside a lambda it awaits never changes outside it, so a wait on it times out. Share a
dictionary (`var turn := {"done": false}`) and set its key instead.

**A script error does not end a `--script` run.** Godot sits idle after it until killed, so give
scripted runs a `timeout`.

**A `--script` run may crash as it quits** (exit code 139, nothing printed, after its last line), in up to a third of runs once a battle's turns
have been played. It is only the probe's: the same turns played from a scene and quit as the game quits ended cleanly 120 times of 120
(2026-12-30). Go by what the probe printed, never by its exit code, and check a real crash from a scene.

**A `--script` probe cannot name a class that names an autoload.** Its typed references are compiled
before the autoloads' names exist, so typing a variable as `PlayerSquad` (which calls `Campaign`), or
anything that reaches it (`ActionController`, every `UnitAction`, `ActionButton`, `Coins`), fails with
`Identifier not found: Campaign`. Leave those variables untyped and use string literals for their
constants; `Unit`, `CombatGrid` and `Throwing` are safe, and have to stay so: `FogOfWar`, which the grid
names, holds the map's `Coins` as a plain `Node` for it. The autoloads themselves are there at run
time (`root.get_node("Campaign")`).

**`get_meta(name, null)` errors when there is no such metadata.** A null default counts as none, so
the call fails rather than returning null. Ask `has_meta()` first, as `VoxelModel.take_over()` does.

**The headless renderer keeps no MultiMesh instance data.** `get_instance_color()` reads black there
whatever was set, so whether a lump is blood red can only be checked in a window.

**A typed loop variable fails on a freed object before any check.** `for unit: Unit in units` stops
with `Trying to assign invalid previously freed instance` the moment it reaches one that has died, so
the `is_instance_valid()` inside the loop never runs. Loop untyped and check first, as
`CharacterModel.gear()` does; a probe that keeps a list of units across a fight needs the same.

**Map coordinates:** floor blocks sit at `y=0` and walkable tiles at `y=1` in every map.
`CombatGrid.tile_position(tile)` is the floor surface (where units stand);
`CombatGrid.cell_center(cell)` is the middle of a cell (used for eye positions).

**`LineOfSightTest.tscn`'s units were placed by a throwaway script**, not in the repo; its level is
`Levels/LineOfSightTest.tres`, painted like any other (its edge lanes added by another script). Edit
the scene and the level directly, or write a fresh generator.

**The figure has gotchas of its own**: its scene and both `.res` are made by the bake (edit the
scripts, never them), an `AnimationTree`'s `tree_root` is shared by every figure (set only
`parameters/...`), `Vector2.UP` is screen up, a rotation key must be on the same side as the one
before it, its sockets exist only once it is ready, and a destruction preloaded anywhere
`CharacterModel` reaches breaks every script after it. `Docs/ANIMATIONS.md`, section 16, has each with its
fix.

**A typed array parameter refuses a plain array literal from untyped code.** A `--script` probe that
passes `[]` to `CharacterModel.equip()`'s `Array[Item]`, or a literal list of points to
`Unit.walk()`, fails at run time; declare the array typed (`var points: Array[Vector3] = [...]`) first.

## Known gaps

- Players find each other by address, which across the internet needs the host's router to forward a port;
  joining by code waits for Epic's services, put off by the user (`Docs/MULTIPLAYER.md`).

The gaps of each subsystem split out into `Docs/` are in its file, under "Known gaps"
(`Docs/ANIMATIONS.md`, section 15); the rest are here.

- A shared `Weapon` resource must stay stateless: per-unit state goes on the unit, as the rounds left
  in its magazine do (`Combatant.rounds`), not on the weapon.
- Crates break whole on any strike or blast, however weak: only blocks that wear away read
  `Weapon.environment_damage` and `Grenade.environment_damage`.
- A unit stands at the top of its tile however worn the block under it is, so it floats over a crater:
  up to 4 voxels on the bottom layer, deeper on a raised block. Tile highlights float with it.
- A worn block gives full cover until it breaks, however holed it looks; nothing reads partial wear.
  A voxel counts as held once the search from it passes `VoxelTerrain.HOLD_SEARCH` voxels, so a big
  overhang cut loose far from what holds it stays up.
- Voxels are read from the `.vox` files at `res://` on ready: `addons/vox_export/` packs them into an
  export (a preset's include filter cannot).
- Only crates leave coins, each worth 1 gold; enemies drop nothing. A coin in a cell with no ground
  anywhere below it, or under a block that cannot break, floats there out of reach until a win
  sweeps it up. A collapsed stack's coins can sit half buried in its boards. Combat has no gold
  readout: the "+N Gold" calls are all it shows.
- The tile grid is drawn on the grass only (`PieceKind.tile_grid`), not on crate tops a unit can stand
  on nor on a block falling whole, and its choice is not saved: every launch starts with it off.
