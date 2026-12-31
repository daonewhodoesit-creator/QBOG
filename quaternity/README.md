# QUATERNITY

Anime-inspired supernatural fighting game for Roblox, built around Kapri, Amani, Khalil and Jeremiah.

**Status: Phase 1 (Foundation).** Working now: title screen, character select, spawning and respawning,
sprint, double jump, ground and air dash, HUD, settings, touch and gamepad controls, movement anti-cheat.
There is no combat yet; that is Phase 2.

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
| Double jump | Space twice | A twice | Jump twice |
| Characters / Settings | M / N | Select / – | Buttons, top right |

### What to check in Studio

- [ ] The menu camera circles the plaza, and all four cards show.
- [ ] Each character spawns on a pad with the right aura colour and health (Kapri 100, Amani 90, Khalil 95, Jeremiah 120).
- [ ] Amani builds up to a much higher speed than anyone else in the long lane.
- [ ] The rising steps need a double jump, and the platforms at the top need a dash.
- [ ] Settings > Reset Character shows the 3 second timer, then respawns the same character.
- [ ] With 2 players, each sees the other's aura, trail and dash burst.
- [ ] In the Device Emulator with a phone selected, DASH and SPRINT sit clear of the jump button.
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
   │  └─ Kapri, Amani, Khalil, Jeremiah    one ModuleScript each
   └─ Remotes (Folder)                     created when the game starts
ServerScriptService
└─ QuaternityServer (Script)               starts the services
   ├─ RateLimiter (ModuleScript)
   ├─ WorldBuilder (ModuleScript)          builds the starter plaza
   └─ Services (Folder of ModuleScripts)
      ├─ WorldService                      map and spawn points
      ├─ SessionService                    per-player state
      ├─ MovementService                   dash approval, anti-cheat
      ├─ SpawnService                      spawn, stats, respawn
      └─ CharacterService                  character requests
StarterPlayer > StarterPlayerScripts
└─ QuaternityClient (LocalScript)          starts the controllers
   ├─ Settings (ModuleScript)
   ├─ Controllers (Folder of ModuleScripts)
   │  └─ InputController, MovementController, CameraController, EffectsController, UIController
   └─ UI (Folder of ModuleScripts)
      └─ Theme, MainMenu, CharacterSelect, SettingsMenu, HUD
```

Files in `src/` follow the same layout. `init.server.lua`, `init.client.lua` and `init.lua` are the code of the
Script, LocalScript or ModuleScript named after their folder.

Where later systems go: combat, abilities, awakenings, data and matchmaking each become a module in `Services`,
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
| `MoveEffect` | UnreliableRemoteEvent | server to client | cosmetic only, sent to players within 250 studs |

The server shares state through attributes on the Player: `SpawnState`, `CharacterId` and `RespawnAt`. Clients can
read them, but changing one locally never reaches the server.

**Who is in charge of movement.** Roblox simulates a player's body on their own device, so dashes and jumps happen
instantly there. The server gives each player a travel budget based on their character's top speed, adds to it for
approved dashes, and pulls anyone back who overspends it. Teleports and knockback in later phases call
`MovementService.allow` to add to the same budget.

## 3. Install order

The place file and the installer do this for you. By hand, create them in this order, because each group uses the ones above it:

1. `ReplicatedStorage.Quaternity`: GameConfig, Signal, Network, Characters, then the four characters inside it.
2. `QuaternityServer` (Script), then inside it RateLimiter, WorldBuilder and the `Services` folder:
   SessionService, WorldService, MovementService, SpawnService, CharacterService.
3. `QuaternityClient` (LocalScript), then inside it Settings, `Controllers`, and `UI`.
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
| Character looks | The player's own avatar plus their aura | Put a `HumanoidDescription` named `Kapri`, `Amani`, `Khalil` or `Jeremiah` in a `ServerStorage.QuaternityOutfits` folder |
| Sprint and dash animations | Roblox's default run | Phase 2 adds the animation system |
| Sound effects | Roblox's default footsteps and jumps | Phase 7 adds the audio system |
| Final auras | Built-in smoke and spark textures in each colour | Phase 3. Kapri gets his existing dark purple arcs |
| Central City map | The starter plaza | Phase 5 |

## For developers

- `rojo serve` syncs `src/` into Studio.
- `lune run tools/build` rebuilds both files in `build/`. Run it after any change to `src/`.
- `lune run tests/run` runs the real scripts against a stand-in for Roblox, and `lune run tests/installer` checks the
  installer. They check logic, property names and value types. They can't check physics, looks or real networking.
