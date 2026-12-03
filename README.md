# +1 WINGS

A Roblox simulator: every tap is **+1 Wing Power**, your wings evolve as the number climbs, and you fly
through eight sky worlds, race other players through rings, hatch pets and rebirth for permanent bonuses.

Everything is code: the map, the wings, the pets and the UI are built by scripts, so the whole game lives in `src/`.

**Status:** v0.1.0 (core simulator) shipped. Next: **v0.2.0, the University of Ghana campus world** ([roadmap](docs/ROADMAP.md)).
Maintained by [SecureDatabase-Inc](https://github.com/SecureDatabase-Inc). Want to help? Read [CONTRIBUTING.md](CONTRIBUTING.md) and pick an issue from the current milestone.

## Play it

1. Download **`PlusOneWings.rbxlx`** from this repo (CI checks on every pull request that it matches `src/`).
2. Open it in Roblox Studio and press **Play**.
3. To save progress: *File > Publish to Roblox*, then *Game Settings > Security > Enable Studio Access to API Services*.

Controls: **TRAIN** button or **E** / gamepad **X** for +1 (hold to keep training). **F** / **Y** to fly, **Space** / **A** up,
**Q** or **Ctrl** / **B** down, and look where you want to go. Phones get on-screen up and down arrows.
Walk into shops, eggs and portals to use them.

## What's in it

| | |
|---|---|
| **Wings** | 16 wings, Common to Secret: 12 earned by Wing Power (Starter → Feather 100 → … → 50M), Phoenix at 3 rebirths, Void at 10, Dawn on daily day 7, Rainbow from a game pass. They attach to your back and flap: slow and folded when walking, fast in flight, a big beat on every +1. New wings auto-equip with a banner. |
| **Flying** | Unlocks with Feather Wings. Speed comes from your wings, upgrades and pets. Works on keyboard, gamepad and touch. |
| **Worlds** | Sky Haven, Green Valley, Golden Kingdom, Frozen Sky, Volcanic World, Shadow Realm, Celestial Heaven, Galaxy Dimension. Each has its own lighting, music, training pad (x1 to x128), egg, feathers and race. |
| **Races** | Stand on a world's race gate. 8 s lobby, 3-2-1-GO, 9 rings in order, live positions, rewards by place, best times on a leaderboard. |
| **Pets** | 24 pets from 9 eggs, 1 in 40 shiny (1.5x). Equip best, delete, slots grow with upgrades. Pets follow you. |
| **Progress** | 6 upgrades, rebirth (lose Wing Power and coins, keep everything else, +50% power each time), 3 quests at a time, 7-day daily rewards, gem boosts. |
| **UI** | Loading screen, menu, tutorial, Wing Power counter, coins/gems/rebirths, 10 menu panels, hatch animation, race HUD, victory screen, toasts, confirm dialogs. Scales to phone screens. |

## Safe by design

- The server decides everything. The client only asks (one `Action` remote) and draws what the server sends.
- Every action has its own rate limit; every argument is type and range checked.
- Flight speed is checked against what your wings allow; cheaters are pulled back. Players stay inside their world.
- Saving: session lock (no two servers on one save), autosave every 90 s, save on leave and shutdown,
  all saved data validated on load, and a failed load is **never** saved over your real data.
- Robux purchases are de-duplicated by receipt id.

## Before you publish

- **Sounds:** upload the sounds in `assets/sfx` (see its README). `upload_sounds.py` writes the ids straight into
  `src/ReplicatedStorage/Wings/SoundIds.lua`. Until then the game is silent apart from the music.
- **Game passes and products:** create them on the Creator Dashboard and put their ids in `Config.GamePasses` and
  `Config.Products`. Anything with `id = 0` shows "Not on sale yet" and can't be bought.
- **Music** uses tracks from the Roblox audio library (APM), already set in `Config.Music`.

## Working on it

```
luacheck src                                         # lint
lua5.1 tools/mock/run.lua src                        # play the whole game through a mock Roblox engine (78 checks)
python3 tools/build-place.py src PlusOneWings.rbxlx  # rebuild the place file (CI checks it is up to date)
```

Changes reach `main` only through reviewed pull requests with a green `ci` check: see [CONTRIBUTING.md](CONTRIBUTING.md).

Or sync live into Studio with [Rojo](https://rojo.space) using `default.project.json`.

| Folder | |
|---|---|
| `src/ReplicatedStorage/Wings` | `Config` (all balance numbers), `Util`, `WingBuilder`, `PetBuilder`, `SoundIds` |
| `src/ServerScriptService/Services` | `Net` (remotes, rate limits), `Data` (saving), `Map` (builds the worlds), `Game` (rules), `Race` |
| `src/StarterPlayer/StarterPlayerScripts` | `Client` plus `Controllers/` `UI`, `Kit`, `Flight`, `Visuals` |
| `tools/` | mock engine and play-through test, place builder |
| `assets/sfx` | 23 original sound effects and their generator |
| `planning` | Labels, milestones and planned issues as code, applied by `tools/github/bootstrap.ps1` |
