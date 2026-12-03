## Summary

Build the campus island and its landmarks in <code>Map.lua</code>, using the same procedural part-building approach as the other worlds.

## Tasks

- [ ] Add a <code>legon</code> theme branch to <code>buildWorld</code> in <code>src/ServerScriptService/Services/Map.lua</code>
- [ ] Build each landmark from the spec as a small helper function (for example <code>balmeLibrary(origin)</code>), with a <code>BillboardGui</code> name label
- [ ] Place the standard pieces: spawn, training pad (<code>Pad</code> attribute), egg stand (<code>Egg</code>), race gate (<code>RaceGate</code>), home portal (<code>Portal</code>) and feathers (<code>FeatherId</code>, <code>World</code>)
- [ ] Mark walkable tops with the <code>Ground</code> attribute so landing and raycasts work
- [ ] Reuse the campus layout data from the earlier Christmas at Legon Roblox work where it helps (ug-legon PR #6)

## Acceptance criteria

- The island renders with every landmark from the spec and nothing floats or clips
- Players can land on every rooftop and walk the main paths
- The world stays inside the part budget from the performance issue

## Depends on

The design spec issue and the config issue.
