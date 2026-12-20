# Kapri: teleport + telekinesis combat

Kapri barely moves. He blinks, points, and everything around him obeys.
21 hand-keyed R15 animations, purple distortion VFX, and server-side
abilities that are timed off markers inside the animations.

## Where everything goes in Roblox Studio

| Explorer location | Type | What it does |
|---|---|---|
| `ReplicatedStorage.Kapri.Config` | ModuleScript | Keybinds, cooldowns, ranges, damage, colours, **animation ID placeholders** |
| `ReplicatedStorage.Kapri.AnimationData` | ModuleScript | The keyframe poses for every animation (edit these to change how a move looks) |
| `ReplicatedStorage.Kapri.AnimationLibrary` | ModuleScript | Turns AnimationData into priorities, lengths, markers and KeyframeSequences |
| `ReplicatedStorage.Kapri.AnimationController` | ModuleScript | Loads tracks on the Animator, one action slot, fades, priorities |
| `ReplicatedStorage.Kapri.Effects` | ModuleScript | All VFX (blinks, afterimages, aura, shockwaves, crush, barrier, explosion, camera shake) |
| `ReplicatedStorage.Kapri.Remotes.Ability` / `.Effect` | RemoteEvents | Client → server requests / server → clients effects |
| `ServerScriptService.KapriServer` | Script | Cooldowns, validation, target picking, barrier defense |
| `ServerScriptService.KapriServer.Abilities` | ModuleScript | What every move does, step by step, waiting on animation markers |
| `ServerScriptService.KapriServer.Blink` | ModuleScript | Teleport movement (safe ground spots, vanish/appear, hide, hover) |
| `ServerScriptService.KapriServer.Telekinesis` | ModuleScript | Suspending, moving and throwing bodies (AlignPosition) |
| `ServerScriptService.KapriServer.HitService` | ModuleScript | Hit detection and damage only |
| `ServerScriptService.KapriServer.PowerAura` | ModuleScript | Power that builds with every ability and fades at rest (tune in `Config.Power`) |
| `ReplicatedStorage.Kapri.PowerAuraFX` | ModuleScript | Draws the power aura: white-violet arcs whipping around him, sparks, glow |
| `ServerScriptService.KapriTrainingDummies` | Script | Test dummies (delete when you have real enemies) |
| `StarterPlayer.StarterPlayerScripts.KapriClient` | LocalScript | Input, plays animations instantly, plays effects, keybind HUD |
| `ServerStorage.KapriAnimations` | KeyframeSequences | The 18 animations, ready to upload |

Animation, hit detection and damage are separate: the client only plays
animations and effects, `HitService` only finds and damages targets, and
`Abilities` glues them together using the animation's markers
(`Vanish`, `Appear`, `Hit`, `Lift`, `Slam`, `Throw`, `Crush`, `Launch`, `Explode`, `End`).

## Setup

Already installed in the place. To install into another place, paste
`KapriInstaller.lua` into **View > Command Bar** and press Enter.

## Testing

Press **Play**. Aim with the mouse cursor (otherwise the nearest enemy is used).
The red **Sparring Dummy** walks up and punches, so you can test Barrier.

| Key | Move | Key | Move |
|---|---|---|---|
| Q | Teleport Dash, spammable, 45-85 studs the way you face (air: Air Teleport) | Z | Telekinetic Grab |
| E | Behind-the-Back Teleport | 1 | Telekinetic Slam |
| R | Teleport Strike | 2 | Telekinetic Throw |
| F | Void Rend: blink them to you, explosive punch, catch them in the sky, crush | 3 | Object Manipulation (rock barrage) |
| X | Phantom Execution: 5 blink strikes, vanish, finishing drop from above | 4 | Force Push |
| | | 5 | Force Crush |
| C | Skybreaker: fling up, midair roundhouse, blink above, spike down | 6 | Floating Combo |
| | | B (hold) | Telekinetic Barrier |
| G | Phantom Orbit (blink around a suspended enemy) | H | Reverse Pull (pull in, blink behind, launch) |
| Y | Singularity (lift everyone, blink between, explode) | | |

## Before publishing: upload the animations

Animations built at runtime only work in Studio. For a live game:
1. In `ServerStorage.KapriAnimations`, right-click each KeyframeSequence > **Save to Roblox**
   (or load it in the Animation Editor on an R15 rig and Publish).
2. Paste each ID into `Config.AnimationIds` (e.g. `TeleportStrike = "rbxassetid://123..."`).

## Priorities

Action: dash, air teleport, grab. Action2: strikes, telekinesis, combos.
Action3: barrier. Action4: Void Rend, Singularity.
Starting a move fades the previous one out over the new move's fade-in, so tracks never stack.
