# Server plan

A handoff for moving match hosting and player data on to a server that anyone can set up from a clone of this
repo. Written 2027-01-01, against commit `76ad6882` plus the uncommitted export work (`SaveFolder.gd`,
`addons/vox_export/`, `export_presets.cfg`). Nothing in it is built yet.

Read `CLAUDE.md` and `Docs/MULTIPLAYER.md` first, and `Docs/FOG.md` before phase 6. Sections:

1. [What we are building](#1-what-we-are-building)
2. [Decisions](#2-decisions)
3. [What was measured](#3-what-was-measured)
4. [Design](#4-design)
5. [Phases](#5-phases)
6. [Hosting steps](#6-hosting-steps)
7. [Testing](#7-testing)
8. [Risks and open points](#8-risks-and-open-points)

## 1. What we are building

- **A server that is always on**, holding every player's account and rosters, and running many battles at once.
  With nobody playing it should use almost no CPU and about 120 MB.
- **A game client that plays on it**: sign in, manage rosters, open or join a game, challenge someone, or fight
  the computer. Playing offline stays as it is now, apart from the server.
- **One command to set a server up** from any clone of the repo, and one to update it. Each server builds its own
  client and offers it on its own web page, so a modded server hands out the matching modded game.

Done means: on a fresh $12 Ubuntu server, someone who knows nothing about Godot runs one command, answers a few
questions, and within about 15 minutes (a target, not measured) a friend can download the game from a web page, make an account and play.

## 2. Decisions

### The user's (2027-01-01)

| Question | Decision |
|---|---|
| Playing without a server | Kept, and separate. Local rosters never go on a server. Battles with server rosters, those against the computer too, run on the server |
| Sign-in | Name and password, an account per server. The owner resets forgotten passwords; no email |
| Who can make an account | Anyone, by default. So sign-up limits and bans are needed from the first day |
| Where builds happen | Both on the server and on the owner's PC, by the same build script |
| Finding games | Both a list of open games (with an optional password) and challenging whoever is online |
| Existing rosters | Not brought over. Everyone starts fresh on a server |
| Fog of war cheating | Fixed before launch: the server stops telling a player about enemies their squad does not see |
| Hosting | AWS Lightsail first, with a short page of steps for Google Cloud and DigitalOcean too |
| Repo | Public. The same repo is kept and its history wiped, to start fresh from one commit (phase 0) |
| Licence | MIT, for everything in the repo, art included |
| Other people's art | Anything we may not redistribute, or that would need attribution or an exception from our licence, is removed in the same step |
| Campaigns | Later, in a plan of their own. This one only leaves room for them |
| How many battles at once | No fixed number. The server's free memory decides, and whoever there is no room for waits in a queue. Room is kept for battles between two players. Adding servers automatically is left for later, but allowed for (4.4) |
| Playing in a browser | After release, as an extra beside the Windows download ("After release", section 5) |
| Updating during battles | No new battles start, players are told, and the server restarts once the last battle ends or after a limit. The owner can force it |
| Running a server day to day | Inside the game, on a page for admins. Updates are still a command |
| Domain name | Optional. An IP address is enough to start; a domain can be added later with one command |
| Idle cost | The server runs all the time but uses as little as possible when nobody is playing |

### Made in writing this, for the user to overrule

- **Each battle runs in a process of its own**, started by a small "hub". This replaces the single process
  suggested earlier in conversation; section 3 says why.
- One sign-in at a time per account (a new one replaces the old) and one battle at a time per account.
- A roster does not change until its battle ends. If a battle's process crashes, the battle never happened.
- How much room is kept for battles between two players: always enough for two more of them (4.4).
- Against the computer online there is no pausing, as in any online battle. A solo battle is given up after 30
  minutes with no orders, or 15 minutes after its player disconnects.
- An update waits at most 60 minutes for battles to end.
- Up to 10 rosters an account; a server holds at most 500 accounts (a setting).
- No chat, so there is little to moderate: only names.
- Windows clients only at release, as now.

## 3. What was measured

Measured 2027-01-01 with Godot 4.7-stable. Linux figures are from Ubuntu 20.04 under WSL on the user's PC
(16 threads), which is several times faster than a cheap rented CPU. **Nothing has been run on a real
rented server yet.**

| What | Result |
|---|---|
| Idle server, Linux release build | **about 121 MB**, 0 to 0.6% of a core (135 MB with the client's autoloads loaded) |
| One battle's process, ready to play | 2.3 to 2.6 s after it is started, 295 to 315 MB, part of it shared with the others |
| Hub and four battles together | **about 675 MB** of system memory; CPU near 0 while waiting for orders |
| The same four battles in one process | **about 965 MB, still held after the battles had ended** (680 MB at best with `MALLOC_ARENA_MAX=1`) |
| A player's order | about 6 ms on average; a grenade up to 120 ms |
| A decision by the computer | about 100 ms, up to 350 ms; about 1.3 s of CPU a turn |
| Data sent | about 23 KB a turn, both players together |
| First import of a fresh clone, Linux | about 20 s, **peak 830 MB of memory** |
| Exporting the server, and the client | about 15 s each |
| Windows client | 197 MB, 78 MB zipped |
| Downloads the build needs | Godot for Linux 72 MB, export templates 1.28 GB, of which two files (175 MB) are kept |
| Shallow clone | about 340 MB |

What these settled, and what a builder would otherwise trip over:

- **A process for each battle.** One process for everything keeps the memory of its busiest moment, which breaks
  the idle requirement. Separate ones give it all back, cannot freeze or crash each other, use every core, and
  need no threads. They also leave `MatchServer` and `Battle` nearly as they are, one match each.
- **Do not use Godot's "Export as dedicated server" mode that strips visuals.** It replaces meshes with
  placeholders, and the rules find a piece's voxels by its mesh (`VoxelShape`), so battles come out broken, with
  only errors in the log to show it. The preset in 4.9 keeps everything and works.
- **The Linux server and Windows client agree.** `MatchServer.build()` gave the same number on both, and four
  seeded battlefields had the same voxel counts.
- **An exported game ignores a scene given on the command line** ("compiled without support for path
  overrides"). The server's scene is chosen by feature instead (4.9).
- **Exported Linux builds hold back what they print** when it goes to a file or the journal. Turn on
  `application/run/flush_stdout_on_print`.
- **Encrypted ENet works with a certificate of the server's own.** A client given that certificate connected in
  about half a second; one given another was refused. Godot logged `p_mutex->mutex is null` on closing these
  lines; it did no harm in the test, but look into it.
- **Hashing passwords in GDScript is fast enough**: 400,000 HMAC-SHA256 a second.
- **A `.vox` file is not brought into an export by a preset's include filter.** `addons/vox_export/` does it.

## 4. Design

### 4.1 The pieces

```
 Player's PC                       The server (Ubuntu)
+----------------+   HTTPS 443    +--------------------------------------------+
| web browser    |--------------->| Caddy: download page, client zip,          |
|                |                |        server.json, status.json            |
+----------------+                |                                            |
| the game       |   UDP 27333    | Hub: accounts, rosters, open games,        |
|                |--------------->|      challenges, admin. Always running     |
|                |                |        | starts, one for each battle       |
|                |   UDP 27334+   |        v                                   |
|                |--------------->| Battle process: MatchServer + Battle       |
+----------------+                +--------------------------------------------+
                                   data: /var/lib/voxel (JSON files)
```

- **The hub** is a new headless scene. It never loads a battlefield. It holds the only copy of each account
  and roster that counts.
- **A battle process** is the same program started with other arguments. It runs one `MatchServer` with its
  squads already given, writes down what came of it, and exits.
- **Caddy** is a small web server that serves files and gets HTTPS certificates by itself. The hub is not a web
  server: it only writes `status.json` for the page to show.

Everything new that runs on the server goes in `vcom/Scripts/Server/`, and keeps the rule `Scripts/Battle/` and
`Scripts/Net/` have: no naming `Campaign`, `Settings`, `PauseMenu` or anything with a screen.

### 4.2 Roster rules, in one place

Today `Campaign` both decides roster changes (can they afford it, does the slot take it) and saves them. The server
has to make the same decisions, so they move out of it:

| New script | What moves there | Used by |
|---|---|---|
| `Roster/RosterKeeper.gd` | `create`, `hire`, `dismiss`, `buy`, `sell`, `equip`, `unequip`, `learn`, `take_class`, `rename`, `write_lore`, `recolor`, `lose`, `mend`: static, each given a `Roster`, each returning `""` or why not | `Campaign` offline, the hub online |
| `Battle/BattleLedger.gd` | What `Campaign._record()` and `settle_battle()` do with a battle's messages: wounds, dying, deaths, experience, gold | `Campaign` offline, the battle process online |
| `Battle/EnemyParty.gd` | `_enemies_for()` and `_field_faction()`: the computer's side | `Campaign` offline, the battle process online |

`Campaign` keeps its methods, so the pages that call it hardly change. It gets a `book`: `LocalBook` (today's
behaviour) or `ServerBook`. **Online, a change is made at once on the player's own copy by the same
`RosterKeeper`, and sent.** The hub makes it on the real one and answers. If it refuses, it sends the
roster whole and the game shows that instead. Two things wait for the answer, with the loading wheel, because the
server gives out their ids: creating a roster and hiring.

Every change carries the roster's `revision`, a number that goes up by one each time. One sent against an older
revision is refused and the roster sent again, so nothing is done twice after a dropped line.

### 4.3 What the game and the hub say to each other

The same `Link`, `PeerHub` and `Wire` as now, over an encrypted line (4.6).

| From the game | What for |
|---|---|
| `hello` | Build id. Refused with the download page's address if it is another build |
| `sign_up`, `sign_in`, `resume` | Name and password, or the session key kept from last time |
| `sign_out`, `change_password` | |
| `roster` | One change to a roster (4.2), with its revision |
| `open_game`, `close_game` | Roster, chosen squad, fog on or off, optional password |
| `join_game` | Which game, roster, squad, password |
| `challenge`, `accept`, `decline` | A player who is online. Lapses after 90 seconds |
| `fight_computer` | Roster, squad, fog |
| `leave_queue` | |
| `admin` | One thing off the admin page (4.8). Refused unless the account is an admin |

| From the hub | What for |
|---|---|
| `welcome` | The account, its rosters, whether it is an admin, a session key, and the battle it is in, if any |
| `refused` | Why, in words fit to show |
| `roster` | A roster whole, as it now stands |
| `lobby` | Open games and who is online (free, in a battle, or looking for a game). Sent when it changes, at most once a second |
| `challenged`, `challenge_over` | |
| `queued` | No room yet: the player's place in the queue. Sent again as it changes |
| `go_to_battle` | Address, port and seat token. The address is the hub's own for now, and may be another server's later |
| `battle_over` | The roster after it. The report comes from the battle itself |
| `notice` | Words from the server: an update coming, a kick, an announcement |

The squad for a game is named by character `uid`s, never sent whole: the hub has them. So `SquadWire`'s checks on
a squad from a stranger are not needed here; they stay for offline hosting.

### 4.4 A battle, from start to finish

1. Once there is room (below), the hub picks a free port, makes `battles/<id>/order.json` (each side's name, squad, token, the fog, whether
   one side is the computer's) and starts the process: `OS.create_process(exe, ["--headless", "--", "--battle=<id>"])`.
2. Both rosters are marked `fighting`, which locks them.
3. The battle process reads the order, listens, builds the ground and writes `ready`.
4. The hub sends each player `go_to_battle`. The game connects with its token, by the path
   `MatchClient.join_again()` already has for coming back to a seat. So **joining the first time and coming back
   after a dropped line are the same thing**.
5. The battle begins once both are there. If one has not come in 90 seconds it is called off, with no harm to
   either.
6. It plays as now. The process keeps a `BattleLedger` for each side, and as the battle ends writes
   `outcome.json` (beside it first, then renamed into place).
7. It stays until both players have left or two minutes have gone, for the report, then exits.
8. The hub sees `outcome.json`, puts it on both rosters, mends the living by half, saves them, unlocks them and
   deletes the folder.

**How many at once: as many as there is memory for.** There is no number to set. Before starting a battle the hub reads
`MemAvailable` from `/proc/meminfo` and takes off what battles still starting have yet to use. It starts this one only if what is
left covers:

| | |
|---|---|
| The battle itself | 300 MB to begin with, the most measured. After that, the most any battle on this server has used |
| A reserve never touched | 250 MB, for the hub, the web server and the system. Swap does not count as room |
| For a battle against the computer only | Room for two more battles as well, so that playing alone can never keep two players from meeting |

Otherwise the players go in a queue, are told their place in it, and can leave it. Battles between two players go first, then
by who came first. The queue is looked at again as each battle ends. Nobody's roster is locked while they wait. A player
has one place in it at most.

- **Ports** are the one other bound: 200 are set aside (UDP 27334 to 27533), far more than memory allows for.
- **The hub must never be what is killed** if memory runs out all the same: systemd gives it `OOMScoreAdjust=-500`, and each
  battle process raises its own to 500. A battle lost that way never happened, as below.
- **Estimates, to be replaced by the load test:** 5 battles on 2 GB, 11 on 4 GB, 24 on 8 GB. The CPU may give out first on a
  cheap server. So the hub also watches how late battles are in answering orders (each writes its slowest to its folder),
  and holds new ones back while that is over a second.
- A bigger server needs no change to anything: it has more memory, so it runs more.

**Adding servers automatically is not built, only left possible.** It would mean the hub asking the host for another server as it
fills, sending battles there, and deleting it once they end. It would need code for each host, a key that can spend the owner's
money with a hard cap on it, and a minute or more's notice for each new server. It may be worth it from about 50 battles
at once. Two things keep the way open: `go_to_battle` has an address as well as a port, and a battle process deals with the
hub only through its folder (`order.json`, `ready`, `outcome.json`), which could as well be sent over a network. Keep both so.

**If the process dies with no outcome, the battle never happened**: both rosters are unlocked as they were, and the
players told so. This replaces, online, both saving losses as they happen and `claim_battle()` (the win taken when
the host vanishes). Both exist because a player's own PC ran the battle. **A game online must never write a battle's
result to a roster that counts**; what it records is only for its own screens until `battle_over`.

**If the hub restarts, battles go on**: systemd is told to leave them (`KillMode=process`), and the hub takes them up
again from their folders as it starts.

Changes to `MatchServer` for this: seats filled in from an order rather than by `hello`; begin when everyone is here;
no leader, lobby, kick or fog message in this mode. In a process of its own it can also afford
`Battle.thinking_usec` of about 30 ms rather than 5, as it holds nobody else up.

**Against the computer**, the player is online like any other, so `is_online` is true: menus do not pause, and the
server's clock runs. `turn_seconds` stays 0 (no turn limit), which is why there is the limit on idleness. Check
every `is_online` in the code for meaning "there is another person", which will no longer be the same thing
(`FirstFire`, `ShieldReactions`, `ShootAgain`, `Reactions`, `TurnManager`).

### 4.5 Data

```
/var/lib/voxel/
  identity/            the server's key and certificate. Lose the key and every client must be downloaded again
  accounts/<id>.json   name, salt, password hash and its rounds, sessions, admin, banned until and why, last seen
  rosters/<account id>/<roster id>.json     as RosterStore writes them, with "revision" added
  battles/<id>/        order.json, ready, outcome.json: only while a battle is on
  bans.json            addresses
  backups/             one a night, 14 kept
```

- JSON files, as `RosterStore` already writes: beside it, then renamed. It is enough for hundreds of accounts, can be
  read and mended by hand, and needs nothing installed. `RosterStore` needs its folder passed in rather than fixed.
- **Room for campaigns:** every roster gets a `"campaign"` field, always `"main"` for now, and the hub asks for
  an account's rosters by campaign. Nothing else is built for them.
- **Mods and saved rosters:** `RosterStore` drops whatever a roster names that is gone, and the next save loses it for
  good. So an update always backs up first, then runs the new server with `--check-data`, which lists every roster
  that would lose something. The owner is asked before it goes on.

### 4.6 Security

Anyone can sign up, so the server is open to strangers from its first hour.

- **The line is encrypted** (DTLS) for the hub and every battle. Setup makes the server's key and certificate once;
  the certificate goes out with the client, which accepts no other.

  ```gdscript
  # Server, after create_server():
  peer.host.dtls_server_setup(TLSOptions.server(key, certificate))
  # Client, after create_client():
  peer.host.dtls_client_setup("voxel", TLSOptions.client(certificate))
  ```

- **Passwords** are kept only as PBKDF2-HMAC-SHA256 with a salt each, 600,000 rounds, the number of rounds stored beside
  them. That is a second or two, so it runs on a worker thread, two at a time at most, with a short queue. At least 8
  characters. The game keeps a session key, never the password. Say on the page not to reuse a password.
- **Limits:** 3 new accounts a day from one address; 5 wrong passwords in 15 minutes, for an account and for an address;
  a cap on messages a second for each line; packets no larger than `Wire.MOST_TO_SERVER`; a line with no sign-in is
  dropped after 30 seconds. The settings can close sign-ups or ask for an invite code.
- **Every message is checked as if made up**: types, lengths, ids that belong to that account. Keep `Wire`'s rule
  that no object is ever sent.
- **The programs run as a user of their own** (`voxel`) that can write only to `/var/lib/voxel` and the status
  file. It cannot write the client download, so breaking into the game server does not let anyone swap the download
  for malware. Releases and web files belong to root.
- **Nothing is ever downloaded into a running game** from a server: Godot resources can hold scripts. A new version
  is always a new download that the player chooses to run.

### 4.7 The fog, kept by the server

Now every player is told of every unit and their own game hides the unseen. `Battle._tell()` and `_tell_state()` are
the only places a player is told anything, which is what makes this possible.

**The rule:** a side is told of an enemy only while it is revealed (`LineOfSight.is_revealed()`), or has a part in an
attack being played out.

| What is told | How it changes |
|---|---|
| `start`, and coming back | Own units whole; of the enemy's, only those revealed. Not how many there are |
| `changed` | Own units and the revealed |
| New: `seen` | In any message: units that have just come into view, whole |
| New: `lost` | Ids no longer in view. The game takes them off its board |
| A walk by an enemy | Only the stretches it is seen on. A walk never seen is not told at all |
| `watch` in a walk | To the walker's player, only watchers they can see. To the watchers' player, only the tiles they see |
| A shot, strike, throw or medkit | Whoever has a part is added for that message, then `lost` again |
| Reloading, hunkering, overwatch and so on in the fog | Not told |
| Ground broken or worn, and coins | Always told. Both sides' voxels must match, or odds and paths would differ |
| `over` | Everyone, for the report and for the fog lifting |
| A refused order | Aimed at somebody unseen, the same words as at nobody at all |

- **Unit ids** are given out at random, or the numbers would say how many are missing.
- **The map must cope with units coming and going.** `PlayerSquad` makes every unit as the map opens, and about 40
  places go through `board.combatants`. On a player's map that list becomes own units and those in view. `FogOfWar`
  then hides nobody the server has already left out, but still lights the ground.
- **Odds must still match**, as the battle refuses any order whose odds are not its own. Auras (`fear_on()`,
  `is_sapped()`, `is_dragged()`) need a clear line, so whoever has one is nearly always revealed. Nearly: `sight_range`
  and an aura's reach are asked separately. Go through `HitChance`, `Blow`, `Combatant` and `LineOfSight` for anything
  that counts an enemy who may be unseen, and have the server send such an effect without saying whose it is.
- **A walk tells its walker what it will reveal on the way**, a few seconds early. The path cannot be changed once
  ordered, so this gives almost nothing away: accept it. For whoever is *reacting*, send the walk only as far as
  its next stop, and the rest with the `pace` that follows, or an altered game could see that a better shot is coming.
- **The computer's `Intel`** hears messages before they are cut down for a player. Keep it so.
- Offline battles go through the same code, which tests it on every battle anyone plays.

### 4.8 The client

**First page.** A game downloaded from a server has a `server.json` beside its `.exe` and shows **Play on \<name\>**
first, then **Play Offline**, which opens today's menu (Host and Join included), then Settings and Exit Game. With
no `server.json`, it offers **Add a Server**: an address, from which it fetches `https://<address>/server.json`. Same
build: it can play there. Another build: it says so and offers to open that server's download page.

**Online pages**, all built as the existing ones are (`Docs/MENUS.md`), all working with the gamepad alone:

- **Sign In / New Account.** Password boxes hide what is typed; `TextEntry` needs a way to. Tick to stay signed in.
- **Lobby.** Open games; who is online, each with **Challenge**; **Open a Game**, **Fight the Computer**, **Rosters**,
  **Account** (password, sign out) and, for admins, **Admin**.
- **Rosters.** Today's pages, by `ServerBook`.
- **A battle under way** is offered first, as Rejoin Match is now. The hub knows of it, so no ticket file is needed.
- **Losing the hub** while in the menus: a plain "Reconnecting", then back to signing in. In a battle it does not
  matter, as the battle has a line of its own.

**Admin page** (accounts marked as admins):

- Players: search, who is online, reset a password (shows a temporary one to pass on), rename, ban for a time or for
  good, by account or address, lift a ban. The owner alone makes other admins.
- Battles: a list, and end one (as if it never happened).
- Server: its name and message, sign-ups open / by invite / closed, battles and the queue, an announcement to everyone, memory
  and version, and **Restart When Battles End**.

The same few things exist as commands (4.10), for an owner who is locked out.

### 4.9 Building

One build script does everything, **`Server/build.gd`**, run by Godot itself so that it is the same on Linux and
Windows. Two thin wrappers fetch the right Godot and templates, check them against Godot's published SHA-512, and
run it: `Server/build.sh` and `Server/build.ps1`. `Server/godot-version.txt` pins the version (4.7-stable).

It does this:

1. Works out the **build id**: a hash of every file in `vcom/` but `.godot/`, text with its line endings made
   alike, so that the same source gives the same id on either system. Writes it to `vcom/build.json` with the commit.
2. Imports, then exports the Linux server and the Windows client.
3. Runs the new server with `--self-test`: it builds a battle on every plot and plays a few turns computer against
   computer. Any error in the log fails the build. This is what would catch a stripped mesh.
4. Zips the client, with `server.json`, `LICENSE` and the third-party notices, under one folder name.

**The build id replaces `MatchServer.build()` as the check for online play.** That covers the version and the maps
only, so a client with an edited `Rifle.tres` gets in today and has its shots refused in the middle of a battle. A
server run from the editor has the id `dev` and takes only `dev` clients.

**`server.json` is beside the `.exe`, not in the `.pck`**, so a new name, domain or certificate needs only a new zip.

```json
{"name": "My Server", "address": "play.example.com", "port": 27333,
 "certificate": "-----BEGIN CERTIFICATE-----...", "build": "3f9c...", "page": "https://play.example.com"}
```

The server's preset, added to `export_presets.cfg` (tested). Its `export_filter` must not be `customized` with
`strip`, which Godot suggests for a dedicated server: section 3.

```ini
[preset.1]
name="Linux Server"
platform="Linux"
runnable=true
dedicated_server=true
export_filter="all_resources"
script_export_mode=2

[preset.1.options]
binary_format/embed_pck=false
binary_format/architecture="x86_64"
```

And in `project.godot`, the scene a server opens on (tested), and its output written at once:

```ini
run/main_scene.dedicated_server="res://Scenes/Server.tscn"
run/flush_stdout_on_print=true
```

The client's autoloads still load on the server. Have `InputDevices`, `Settings`, `PauseMenu` and `Campaign` return
from `_ready()` at once when `OS.has_feature("dedicated_server")`: it costs 14 MB, and simply removing them leaves
scripts that do not compile. Without that, `Campaign` also goes looking for rosters beside the server's program.

### 4.10 Setting up and running a server

A new folder at the git root:

```
Server/
  setup.sh             the one command
  voxel                the owner's command, installed to /usr/local/bin
  build.gd, build.sh, build.ps1, godot-version.txt
  deploy.ps1, deploy.sh   build on the owner's PC and send it to the server
  templates/           Caddyfile, voxel.service, backup timer, server.cfg
  web/                 the download page: index.html, style.css
```

**Setup**, on a fresh Ubuntu server:

```bash
curl -fsSL https://raw.githubusercontent.com/<owner>/<repo>/master/Server/setup.sh | sudo bash -s -- --repo https://github.com/<owner>/<repo>
```

It asks for the server's name, a domain (Enter for none), and a name and password for the owner's account. Then it
installs git, unzip and Caddy; adds a 2 GB swap file if there is under 3 GB of memory (the import needs 830 MB); makes
the `voxel` user; clones; builds; makes the server's key; starts everything; and prints the page's address and
which ports to open. **Running it again must be safe**, mending whatever is missing. Every question can also be
given as an option, so it can run unattended.

```
/opt/voxel/repo               the clone
/opt/voxel/releases/<id>/     a server, its client zip, build.json. The last 3 are kept
/opt/voxel/current            a link to the one in use
/etc/voxel/server.cfg         the settings
/var/lib/voxel                the data (4.5)
/var/www/voxel                the page, zip, server.json, status.json
```

| Command | |
|---|---|
| `voxel status` | Version, memory and how many more battles it has room for, who is on, battles, the queue, whether the ports can be reached |
| `voxel update` | Pull, build, back up, check the data, wait for battles, switch. `--now` does not wait |
| `voxel rollback` | Back to the release before, with the data as backed up then if asked |
| `voxel repo <url> [branch]` | Build from another repo from now on: how a mod is put on a server |
| `voxel domain <name>` | Add or change the domain: HTTPS, `server.json`, the zip |
| `voxel backup`, `voxel restore <file>` | |
| `voxel admin <player>`, `voxel password <player>` | For an owner who is locked out |
| `voxel logs`, `voxel start`, `voxel stop`, `voxel uninstall` | `uninstall` keeps the data unless told otherwise |

**An update** builds first, at low priority, while people go on playing. A build that fails changes nothing. Only then
does the hub start no more battles, tell everyone, and wait.

**Building on a PC instead:** `Server\deploy.ps1 ubuntu@<address>` reads the server's `server.json`, builds what is
in the folder, uncommitted changes too, sends it over SSH and has `voxel` install it with the same backup, checks and
wait. Useful for trying a mod, or with a server too small to build on.

**The page** is one plain file: the server's name and message, a download button with size and version, how many are
playing (from `status.json`), how to get past Windows' warning about an unsigned program, the file's SHA-256, and links to
the licence, credits and the source this server was built from. With no domain, Let's Encrypt gives certificates
for plain IP addresses too, lasting six days and renewed automatically; Caddy has to be recent enough to ask for one.

**While idle** the hub looks for messages 10 times a second, and 30 while anyone is signed in. It writes
`status.json` only when something changes. There are no battle processes, and Caddy waits.

### 4.11 Making a mod and hosting it

What `Docs/MODDING.md` should walk someone through:

1. Fork the repo on GitHub and clone it. Change something small, such as a weapon's damage in `Resources/`.
2. Try it offline from the Godot editor.
3. Push, then `sudo voxel repo https://github.com/<you>/<fork>` on your server. Or `deploy.ps1`, with no push.
4. Players get the new game from your page. Their old one tells them so and has the link.
5. To take in later changes to the original: merge `upstream`, then `voxel update`.

With the warnings that matter: never rename or move a faction, recruit, item or skill source once people have rosters;
every player needs your version, as the game works out odds for itself; and **players are running a program you made,
so say who you are**.

## 5. Phases

Each ends with something that works and can be tested, and with offline play still working. Following the user's way
of working, each gets an extra pass of testing before the next is built on it.

### Phase 0: before anything

- [ ] Commit the work already in the working tree, so that the backup below has it.
- [ ] **Make room in `CLAUDE.md`**: it is 50 characters under its 150,000 limit. Move a subsystem out first.
- [ ] Remove other people's art, add the licence, then wipe the history, in that order, as follows.

**1. Remove what is not ours.** Every picture and model in the repo was gone through on 2027-01-01:

| Files | What to do |
|---|---|
| `MagicaVoxel/CharacterInspiration/Ex_Goblin.png`, `Ex_Ogre.png`, `Ex_Skeleton.png`, `Ex_Boy.vox`, `Ex_Girl.vox`, `Ex_ADAM.vox` | **Remove.** References collected from elsewhere, with no source or licence recorded. Nothing in the game uses them |
| `MagicaVoxel/CharacterInspiration/BaseCharacter.vox` | **Remove.** `Docs/ANIMATIONS.md` (13.8) says it came from `Ex_Boy.vox`, and over half its shape is the same. No longer in the game |
| `MagicaVoxel/CharacterInspiration/Ex_Dwarves.url` | Keep or remove: only a link, no art |
| `Icons/black/`, `Icons/white/` and the copies in `vcom/UI/` | Keep. From [nieobie's pack](https://nieobie.itch.io/free-icons), CC0: free to redistribute, with no attribution needed. Its maker moved it to CC0 during 2026. Ours are dated 2026-06-19 and the CC0 release is v1.4, 2026-06-20, so they look to be the same: download it again and compare, and use the new files if any differ |
| `vcom/Audio/` | Keep. All CC0 or Public Domain Mark, each with its source in `Docs/SOUND.md` |
| `vcom/addons/MagicaVoxel_Importer_with_Extensions/` | Keep, with its own `LICENSE`. Code, not art, and MIT already; the one thing here whose notice has to stay |
| Everything else in `MagicaVoxel/` and `vcom/` | Keep. Drawn for the game, and pictures of it |

**The user has to confirm two models**, as only they know how each was made:

- `Character_Bigger.vox`, the plain figure the game uses, is described as a bigger version of `BaseCharacter.vox`. If it
  was drawn afresh, keep it. If it was built up from `Ex_Boy.vox`, redraw it.
- The dwarves began from a picture of a painted miniature (`MagicaVoxel/Characters/GUIDE.md`, `DwarfC/`). The picture is not
  in the repo. Check that the finished dwarves do not copy that miniature's own design.

Then mend what mentions them: `CLAUDE.md` (Layout), `README.md` (the folder list), `Docs/ANIMATIONS.md` ("Inspirations",
13.8 and where it says `BaseCharacter.vox` is kept). `CLAUDE.md` and `Docs/LEVELS.md` also send the reader to
commit `1340af70` for what was removed: say that it is in the backup.

**2. Add the licence.** `LICENSE` at the root: the MIT text, for the whole repo, code and art. `THIRD_PARTY.md`: the
importer's notice, and the icons and sounds as public domain, a courtesy they do not ask for. Replace "Placeholder icons" in
`README.md`'s Credits with a line on the licence. The built client also needs the notices of Godot, its libraries and its
font (Godot gives them: `Engine.get_license_text()`, `get_copyright_info()`), which the build script writes into the zip.

**3. Wipe the history.** The user runs or approves this one: it cannot be undone on GitHub.

```bash
git clone --mirror . ../VoxelSkirmish-history.git    # the backup. Keep a second copy off this PC
git -C ../VoxelSkirmish-history.git fsck             # check it before going on
git config user.email "<GitHub noreply address>"     # GitHub: Settings, Emails
git checkout --orphan clean
git add -A
git status                                           # look: nothing from the table's "Remove" rows
git commit -m "VoxelSkirmish"
git branch -M clean master
git push --force origin master                       # master only, never --all or --mirror
```

- **The repo is public already**, so its old history can be read by anyone until this is done. Making it private in the
  meantime is worth considering.
- **A force push alone does not remove old commits from GitHub**: anyone with a commit's id may still open it. To be rid of
  them, delete the repo on GitHub and make it again with the same name before pushing, or ask GitHub Support to clear it. It
  had no stars, forks or issues on 2027-01-01, so deleting it loses nothing but its settings.
- **Old clones must not be pushed from again.** The local branches `Boundaries`, `SwayingMultiPartTrees`, `gemma4`, `map2` and
  `settlements` still hold the old history. Working on from a fresh clone is the safe way.
- **`VCOM` is public too, and has the same old commits**, with the reference art and the email addresses. Wiping this repo
  does not touch it (section 8).

**Done when** a fresh clone has one commit, `LICENSE`, and none of the removed files, and the game imports and runs from it.

### Phase 1: shared roster rules

- [ ] `RosterKeeper`, `BattleLedger`, `EnemyParty` out of `Campaign` (4.2), with no change in behaviour.
- [ ] `RosterStore` takes its folder; `revision` and `campaign` added, old files still read.
- **Done when** offline play, hosting and joining work as before, and a seeded battle leaves a roster's file the same
  before and after the change, but for the two new fields.

### Phase 2: battles in processes of their own

- [ ] `Scenes/Server.tscn`: hub or battle by its arguments. Autoloads return early on a server.
- [ ] `MatchServer` from an `order.json`, `outcome.json`, the no-show and idle limits, `--self-test`.
- [ ] The Linux preset, and a first `build.gd`. **Run it on a real Lightsail server now**, to replace section 3's
      guesses about a slow CPU.
- **Done when** two exported clients play a battle on a rented server from a handwritten order, as many run at once as memory allows, memory
  comes back after, and a killed process leaves no outcome.

### Phase 3: the hub

- [ ] Encrypted lines, accounts, sessions, limits, roster changes, data, nightly backups.
- [ ] Starting, watching and taking up battles again; the check for room and the queue; outcomes put on rosters.
- **Done when** a scripted client can sign up, hire, equip, fight and find its roster changed, and every bad message in
  section 7 is refused with nothing changed.

### Phase 4: the client online

- [ ] `ServerBook`, the first page, sign-in, lobby, rosters, open games, challenges, fighting the computer.
- [ ] `README.md`'s Controls and Rosters and Matches, and `ControlsTab`, for anything new to press.
- **Done when** two people can do everything from the menus, with the gamepad alone too, and an offline roster cannot
  reach a server by any route.

### Phase 5: setup, updates and the page

- [ ] Everything in 4.9 and 4.10, `Docs/HOSTING.md` (section 6) and `Docs/MODDING.md`.
- **Done when** a fresh server goes from nothing to a downloaded, playing client with one command; a modded fork does
  the same; an update waits for a battle; a broken build changes nothing; `rollback` and `restore` work.

### Phase 6: the fog, kept by the server

- [ ] 4.7, with the leak test in section 7 written first.
- **Done when** that test finds nothing over some hundreds of seeded battles, the two sides still agree each turn, and
  a battle looks no different to an honest player.

### Phase 7: admin page, then launch

- [ ] The admin page, draining from it, announcements.
- [ ] The full testing pass: section 7, all of it, on the real server.
- [ ] Domain, `Docs/SERVER.md` written and `CLAUDE.md`'s summary and rules brought up to date.
- **Done when** a few friends have played on it for a week with nothing lost.

Phases 5 and 6 do not depend on each other. **Do not give the address out widely before phase 6 is done**: the user
wants the fog fixed before launch.

### After release: playing in a browser

Not part of the launch, and nothing above waits on it. Tried on 2027-01-01 with a real web export of the game, in Chrome only:

| | Chrome | Windows |
|---|---|---|
| Download | about 50 MB with gzip | 78 MB zip |
| Opening a battle | the page frozen for about 15 to 30 s | about 5 s |
| Frames a second, RTX 3060 | 33 to 46 | 116 or more |
| Frames a second, integrated graphics | about 7 (which GPU Chrome used was not confirmed) | about 31 |

**The rules agree**: the same battlefields, the same odds for 2,578 shots, and 99 turns against a Windows player on one server with no
order refused (moves only). A build without threads did as well as one with, and needs no special headers.

- [ ] **Speed first**, as the rest is not worth doing without it: battle loading spread over frames, less scenery drawn. Measure on integrated
      graphics.
- [ ] A look of its own. Browsers get only Godot's Compatibility renderer: daylight washes out, ground in the fog goes black,
      lamps' light seemed to be missing, and there is no SSIL. `--rendering-method gl_compatibility` shows nearly the same on Windows.
- [ ] WebSockets beside ENet: a second `PeerHub` on the server, and `Transport.reach()` choosing by `OS.has_feature("web")`. Both worked in the
      test. `PeerHub.is_done()` and `be_patient()` know only ENet, and need their like for it.
- [ ] `wss://` through Caddy on port 443, to the hub and to each battle's port. Browsers refuse the server's own certificate, so this
      needs a domain, or a trusted certificate for the IP address.
- [ ] Online only, with no local rosters: a browser's saves are easily lost.
- [ ] What browsers do: a hidden tab stops the game, so reactions are missed; gamepads need HTTPS; sound and full screen need a
      click first; `keyboard_get_label_from_physical()` is not there (`KeyCap`).
- [ ] A web export in `build.gd`, a "Play in browser" button on the page, and a test in Firefox and Safari (Godot's docs warn of Safari).

## 6. Hosting steps

To become `Docs/HOSTING.md`. Ports everywhere: **TCP 80 and 443, UDP 27333 to 27533**, and TCP 22 for SSH. Prices are
US list prices looked up 2027-01-01, before tax.

**AWS Lightsail, $12 a month** (2 vCPU, 2 GB, 60 GB disk, 3 TB transfer)
1. Create instance: Linux, OS only, newest Ubuntu LTS, the $12 plan with a public IPv4.
2. Networking: attach a static IP, or the address changes when the server is stopped.
3. Networking, IPv4 firewall: add the ports above.
4. Connect using SSH (in the browser), and paste the setup command.

**DigitalOcean, $12 a month** (1 vCPU, 2 GB) **or $18** (2 vCPU)
1. Create a Droplet: newest Ubuntu LTS, Basic, Regular, 2 GB.
2. It has no firewall until you add one. If you do, allow the ports above.
3. Open the Droplet's console and paste the setup command.

**Google Cloud, about $16 to $18 a month** (e2-small, 2 GB, with an IPv4 address); about $6 to $8 if the $10 monthly credit
that comes with Google AI Pro turns out to cover it, which has not been confirmed
1. Compute Engine, Create instance: e2-small, newest Ubuntu LTS, 30 GB standard disk.
2. Networking: reserve a static external IP, and tick Allow HTTP and HTTPS.
3. VPC network, Firewall: a rule allowing UDP 27333-27533. This is the step people miss.
4. SSH (in the browser), and paste the setup command.

**A domain**, about $11 a year for a `.com`: make an A record pointing at the server's IP, then `sudo voxel domain
play.example.com`. On Cloudflare set the record to "DNS only": its proxy does not carry the game's traffic.

**Moving to another host:** `voxel backup`, set the new one up, `voxel restore`, move the domain. The backup holds the
server's key. Clients with a domain in their `server.json` then find the new server by themselves; those with an IP
address need a new download.

## 7. Testing

Besides each phase's own probes (`CLAUDE.md`, "Verification"; `Docs/MULTIPLAYER.md`, "Probing it"):

| Test | What it has to show |
|---|---|
| Two sides agree | At each `turn` the game's board matches the server's, for what that side may know. Re-run after phases 1, 2 and 6 |
| Leaks | A recorder on each line: no message names, places or counts an enemy not revealed at that moment |
| Junk | Random and cut-off packets, other people's ids, wrong types, huge numbers, orders out of turn, at hub and battle. Nothing changes, nothing crashes |
| Cheating with rosters | Buying with no gold, one item in two slots, changing a roster in battle, the same change sent twice, an old revision |
| Kills | Kill the battle, the hub, the client and the whole server at every step of 4.4. No roster is lost, stuck as `fighting`, or paid twice |
| Bad lines | One packet in ten lost, 60 to 140 ms each way, and blackouts, now with encryption |
| Load | 20 scripted players for an hour on the $12 server, starting battles until it will take no more: memory, CPU, slowest order, and how many it came to |
| Full | Far more battles asked for than fit, all at once. Nothing is killed, everyone is queued in order, two players always get in ahead of solo battles, and leaving the queue or dropping out of it frees the place |
| Idle | A day with nobody on. Memory flat, CPU under 1% |
| Setup | Fresh Ubuntu, both current LTS versions; run twice; run with no domain; run with the disk nearly full |
| Updates | With a battle on; with a build that fails; with a mod that removes an item somebody has |

## 8. Risks and open points

**For the user to decide**

(Settled 2027-01-01: the repo keeps its name and loses its history, and MIT covers everything. MIT lets anyone sell the game,
art included, and cannot be taken back from those who already have a copy.)

1. **What to do about `VCOM`.** It is the user's other public repo, and holds the same reference art and email addresses in its
   files and history. Make it private, or clean it as in phase 0. Until then, the clean-up here is only half done.
2. **The two models to confirm** in phase 0: `Character_Bigger.vox` and the dwarves.
3. **Signing the `.exe`.** Unsigned, Windows warns everyone who downloads it. About $10 a month from Microsoft; whether an
   individual can sign up was not confirmed. It only helps the official server.

**Technical**

- **The fog (phase 6) is the riskiest part.** It changes what a player's map holds, which much of the code takes for
  granted. Leave time for it.
- **A slow rented CPU** has not been tried. The worst cases to watch are a grenade (120 ms here) and the
  computer's decisions. Lightsail's 2 GB plan sustains only 20% of each vCPU and slows once its burst allowance is
  spent.
- **Battles against the computer use as much memory as any other**, so a few people playing alone can fill a small server.
  Hence the room kept for two players, and the queue. An owner who sees it often needs the next plan up.
- **Building on a 2 GB server while battles are on** will use swap. If it is felt by players, build on a PC.
- **Certificates for plain IP addresses** are new. Check that Caddy's packaged version can ask for one, and that
  Godot's own HTTPS accepts it. The game can always fall back on the certificate in its `server.json`.
- **The server's address is not hidden**, so it can be flooded. Ordinary for a small game; the hosts give basic protection.
- **Godot updates:** 4.7.2 is out. Moving is a deliberate step, for `godot-version.txt`, the editor and the bake together.

**Left out on purpose:** campaigns, public matchmaking across servers, spectators, chat, Linux and Mac clients, a browser version (after release), updating
the game by itself, battles that survive a restart of the whole machine, and moving offline rosters to a server.

**Docs to change as it is built:** `Docs/MULTIPLAYER.md` (the three parts, a line that drops, what is saved and when, "A
dedicated server"), `Docs/FOG.md` ("Nothing is kept from anyone's game" stops being true), `Docs/MENUS.md`, `README.md`
("Playing over the internet"), `CLAUDE.md`'s rules on both, and `todo.txt`'s first line.
