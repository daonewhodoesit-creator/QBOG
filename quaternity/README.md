# QUATERNITY

Anime-inspired supernatural fighting game for Roblox, built around Kapri, Amani, Khalil and Jeremiah.

**Status: Phase 2 (Combat).** Working now:

- Phase 1: title screen, character select, spawning and respawning, sprint, double jump, ground and air dash,
  HUD, settings, touch and gamepad controls, movement anti-cheat.
- Phase 2: a different fighting style for each character with light chains, launchers, air combos, slams and heavies;
  blocking, perfect blocks and guard breaks; dodging; stun and knockback; animations, impact effects and sounds;
  three training dummies in the middle of the plaza.
- All four characters are dressed like the book cover, with lightning surging around them and the shrine gems.

Not built yet: signature abilities on their own keys (free teleport, flight, soul form, transformation) are Phase 3, then arenas, the open world,
awakenings with saved progress, and polish.

## Try it (2 minutes)

1. Open `build/Quaternity.rbxl` in Roblox Studio.
2. Press **Play**, then **PLAY**, pick a character and press **FIGHT AS ...**.
3. To test multiplayer: **Test** tab, choose **Server & Clients** with 2 players, press **Start**.

To add it to a place you already have, open `build/QuaternityInstaller.lua`, copy all of it, paste it into
**View > Command Bar** and press Enter. Running it again updates the scripts and keeps your map.
Don't install it into **kapritest**: Kapri's test scripts also use Q and set walk speed. They join in Phase 3.

| Action | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Sprint | Shift (hold) | L3 | SPRINT (tap on/off) |
| Dash, also in the air | Q | B | DASH |
| Light attack | Click, or hold for the whole chain | X | ATTACK |
| Launcher | Hold Space on the chain's last hit | Hold A | Tap jump on the last hit |
| Heavy attack | R | Y | HEAVY |
| Block | F (hold) | LB | BLOCK (hold) |
| Double jump | Space twice | A twice | Jump twice |
| Characters / Settings | M / N | Select / – | Buttons, top right |

### What to check in Studio

- [ ] The menu camera circles the plaza, and all four cards show.
- [ ] Each character spawns on a pad with the right aura colour and health (Kapri 100, Amani 90, Khalil 95, Jeremiah 120).
- [ ] Amani builds up to a much higher speed than anyone else in the long lane.
- [ ] The rising steps need a double jump, and the platforms at the top need a dash.
- [ ] Settings > Reset Character shows the 3 second timer, then respawns the same character.
- [ ] Holding click on the grey dummy lands the whole chain. Holding Space near the end launches it, and clicking on continues in the air.
- [ ] The blue dummy blocks from every side. Enough hits, or Jeremiah's heavy, break its guard.
- [ ] The red dummy fights back. Pressing F just before it hits gives a perfect block, different for each character.
- [ ] With 2 players, hits, blocks and knockback look right on both screens.
- [ ] With 2 players, each sees the other's aura, trail and dash burst.
- [ ] In the Device Emulator with a phone selected, ATTACK, HEAVY, BLOCK, DASH and SPRINT sit clear of the jump button.
- [ ] The Output window has no red errors and no "moved too far" warnings during normal play.

## 1. Explorer hierarchy

```
Workspace
└─ QuaternityWorld (Model)                 the starter plaza, edit freely
   ├─ SpawnPoints (Folder)                 any SpawnLocation in here is used
   ├─ KapriShrine, AmaniShrine, ...
   └─ MovementCourse
ReplicatedStorage
└─ Quaternity (Folder)                     read by server and client
   ├─ GameConfig (ModuleScript)            game-wide numbers
   ├─ Network (ModuleScript)               the list of every remote
   ├─ Signal (ModuleScript)                events between modules
   ├─ Characters (ModuleScript)            character registry
   │  └─ Kapri, Amani, Khalil, Jeremiah    one ModuleScript each: stats, colours, outfit
   ├─ CombatConfig (ModuleScript)          combat rules shared by everyone
   ├─ Styles (ModuleScript)                fighting style registry
   │  └─ Kapri, Amani, Khalil, Jeremiah    every attack: damage, timing, reach, poses
   ├─ Poses (ModuleScript)                 hand-made animation poses
   ├─ Push (ModuleScript)                  dashes, lunges and knockback
   ├─ Blink (ModuleScript)                 where teleport and streak attacks land
   └─ Remotes (Folder)                     created when the game starts
ServerScriptService
└─ QuaternityServer (Script)               starts the services
   ├─ RateLimiter (ModuleScript)
   ├─ WorldBuilder (ModuleScript)          builds the starter plaza
   ├─ Outfits (ModuleScript)               dresses each character
   ├─ Hitbox (ModuleScript)                who an attack reaches
   └─ Services (Folder of ModuleScripts)
      ├─ WorldService                      map and spawn points
      ├─ SessionService                    per-player state
      ├─ MovementService                   dash approval, anti-cheat
      ├─ CombatService                     every combat rule
      ├─ SpawnService                      spawn, stats, respawn
      ├─ CharacterService                  character requests
      └─ DummyService                      training dummies
StarterPlayer > StarterPlayerScripts
└─ QuaternityClient (LocalScript)          starts the controllers
   ├─ Settings (ModuleScript)
   ├─ Controllers (Folder of ModuleScripts)
   │  └─ InputController, MovementController, CameraController, EffectsController,
   │     AnimationController, CombatController, UIController
   ├─ Effects (Folder of ModuleScripts)
   │  └─ EnergyAura, CombatEffects, Sounds
   └─ UI (Folder of ModuleScripts)
      └─ Theme, MainMenu, CharacterSelect, SettingsMenu, HUD
```

Files in `src/` follow the same layout. `init.server.lua`, `init.client.lua` and `init.lua` are the code of the
Script, LocalScript or ModuleScript named after their folder.

Where later systems go: abilities, awakenings, data and matchmaking each become a module in `Services`,
with a matching controller where the client needs one. Add the name to `START_ORDER` in the Script or LocalScript.

## 2. Systems and how they talk

```
CLIENT                                          SERVER
InputController ── Dash, Sprint ──► MovementController ── MoveAction ──► MovementService
      │                                   │                                 │ approves, then
      │ Characters, Settings              ▼ Moved                           ▼ MoveEffect
      ▼                        Camera + EffectsController ◄──────── other players' clients
UIController ─────────────── SelectCharacter ──────────► CharacterService ─► SpawnService
      ▲                                                                          │
      └────────────── Player attributes ◄──────────────── SessionService ◄───────┘
```

| Remote | Type | Direction | What the server checks |
|---|---|---|---|
| `SelectCharacter` | RemoteFunction | client to server | rate, that the character exists, player state, 5 s switch cooldown |
| `MoveAction` | RemoteEvent | client to server | known action, player alive, cooldown per action |
| `CombatAction` | RemoteEvent | client to server | rate, player alive, not stunned, not mid-attack, heavy cooldown. The client says "light", "heavy" or "block" and who it is aiming at; the server checks that target's distance and line of sight, and decides every hit itself |
| `CombatEvent` | RemoteEvent | server to client | swings, hit results, knockback and blinks to show |
| `MoveEffect` | UnreliableRemoteEvent | server to client | cosmetic only, sent to players within 250 studs |

The server shares state through attributes on the Player: `SpawnState`, `CharacterId` and `RespawnAt`. Clients can
read them, but changing one locally never reaches the server.

**Who is in charge of movement.** Roblox simulates a player's body on their own device, so dashes and jumps happen
instantly there. The server gives each player a travel budget based on their character's top speed, adds to it for
approved dashes, and pulls anyone back who overspends it. Lunges and knockback add to the same
budget through `MovementService.allow`.

**How a hit is decided.** Your attack animation starts at once on your screen. The server starts the same move, and when
its hit time comes it checks who is in reach, using positions it recorded itself (rewound by your ping, up to 0.25 s) and
making sure no wall is between you. It then applies damage, stun and knockback, and tells nearby players what to show.

### Fighting styles

Each combo is built from that character's powers and how they fight in the book.

| | Light chain | Air | Heavy | Perfect block |
|---|---|---|---|---|
| Kapri | Teleports around them hitting face, back, ribs and legs, then teleports both of them into the sky and carries on up there | Teleport kick, teleports them across the sky and crushes them from a distance, does both again the other way, then throws them into the distance | Lifts everyone and every loose object within 28 studs, slams it all down and pins it there | Freezes the attacker in midair |
| Amani | Hits from every side, runs them to another part of the map and does it again there, three times over (28 hits), then a barrage and a release of all his kinetic energy | Four hits from four sides, axe kick | Rush straight through, hitting 3 times | Slips behind the attacker |
| Khalil | Two hooks, a knee, then tears the soul out of their body (heals 4) and flies up to fight it | Hits the soul from every side, a 5-hit barrage, then blasts it back down into the body | Soul bomb that splits into 5 homing pieces shared between everyone in front | Absorbs the hit and heals 10 |
| Jeremiah | Two wide claw swipes, a punch into a force field that bounces them back, then both fists from above | Two claws, then smashes them down | Grabs, lifts and slams: can't be flinched, breaks guards | Force field bursts and throws everyone back |

- Keep holding attack: Kapri's and Khalil's ground combos lead straight into their air combos. Hits on a pulled-out soul hurt its owner, and it goes back when the combo ends.
- Amani's hits store kinetic energy (his body lights up). His last ground hit, last air hit and heavy spend it for up to 6 extra damage.
- Kapri's heavy moves any anchored part tagged `Liftable`, on each player's screen only, and puts it back exactly. The plaza's crates, rocks and barrels have the tag; add it to your own.
- Teleports and streaks only reach a blind spot when the target is already stunned. A raised guard is met head on, so blocking works.
- Raising your guard turns you to the nearest fighter. Blocking stops hits from the front (Kapri's raised hand and Jeremiah's force field cover every side) but drains the white guard bar. An empty guard breaks.
- Dashing dodges attacks for 0.22 s and drops your block.
- Knockdowns give 1.1 s of protection, and 16 hits in a row (32 against Amani's small, fast ones) always frees the victim, so no combo is endless.
- To change an attack, edit `Styles/<Name>`. To change a rule for everyone, edit `CombatConfig`.

## 3. Install order

The place file and the installer do this for you. By hand, create them in this order, because each group uses the ones above it:

1. `ReplicatedStorage.Quaternity`: GameConfig, CombatConfig, Signal, Network, Push, Blink, Poses, Characters and Styles, then the four
   characters inside each of those last two.
2. `QuaternityServer` (Script), then inside it RateLimiter, WorldBuilder, Outfits, Hitbox and the `Services` folder:
   SessionService, WorldService, MovementService, CombatService, SpawnService, CharacterService, DummyService.
3. `QuaternityClient` (LocalScript), then inside it Settings, `Effects`, `Controllers` and `UI`.
4. Properties: `Players.CharacterAutoLoads` off, `StarterPlayer.EnableMouseLockOption` off (Shift is sprint),
   `Workspace.FallenPartsDestroyHeight` at -120, and
   `StarterPlayer.LuaCharacterController` set to `Legacy`. Roblox is rolling out a new character controller;
   this movement is written for the Humanoid one.

## 4. Character selection and spawning

`Menu → Spawning → Alive → Dead → Spawning → Alive ...`

- Nobody spawns until they pick, so `CharacterAutoLoads` is off and `SpawnService` loads every character.
- Several players can be the same character. With four characters, locking them would cap a server at four players.
- Players spawn on the pad furthest from everyone else, with 3 seconds of Roblox's spawn protection.
- Dying or falling off the map respawns the same character after 3 seconds.
- Changing character respawns you, with a 5 second cooldown so it can't be used to heal over and over.
- If Roblox fails to load a character, the server tries 3 times, then returns the player to the menu.

| | Walk | Sprint | Jump height | Air jumps | Dash | Feel |
|---|---|---|---|---|---|---|
| Kapri | 16 | 27 | 7.5 | 1 | 19 studs, 0.9 s | Shortest, sharpest dash |
| Amani | 20 | 56 | 8 | 1 | 28 studs, 0.55 s | Builds momentum, 2 air dashes |
| Khalil | 16 | 28 | 10 | 2 | 25 studs, 1 s | Floats highest, 2 air dashes |
| Jeremiah | 16 | 30 | 8.5 | 1 | 35 studs, 1.25 s | Long heavy lunge |

Change these in `Characters/<Name>`. Real flight and Kapri's teleport are Phase 3.

## 5. Assets still needed

Nothing here blocks playing; each has a stand-in.

| Asset | Stand-in now | How to add the real one |
|---|---|---|
| Character looks | Public hair, clothes and faces from the Roblox catalog, by id, chosen to match the book cover, with serious faces | Change the ids in `Characters/<Name>`, or put a `HumanoidDescription` named after the character in a `ServerStorage.QuaternityOutfits` folder |
| Combat animations | Hand-made poses in `Poses`, blended by code; nothing to upload | Edit the poses, or replace them with uploaded animations in Phase 7 |
| Sprint and dash animations | Roblox's default run | Phase 3 |
| Sound effects | Sounds that ship with Roblox, pitched and layered | Change the ids in `Effects/Sounds` |
| Character ability effects | None yet | Phase 3 |
| Central City map | The starter plaza | Phase 5 |

## For developers

- `rojo serve` syncs `src/` into Studio.
- `lune run tools/build` rebuilds both files in `build/`. Run it after any change to `src/`.
- `lune run tests/run` runs the real scripts against a stand-in for Roblox, and `lune run tests/installer` checks the
  installer. They check logic, property names and value types. They can't check physics, looks or real networking.
