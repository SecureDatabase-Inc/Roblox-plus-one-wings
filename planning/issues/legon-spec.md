## Summary

Write the design spec for the University of Ghana campus world before any code is written, so the map, gameplay and art tasks build the same thing.

## Tasks

- [ ] Choose the landmarks and their rough layout on a 840-stud-wide island (the world bubble radius is 420 studs). Suggested: Main Gate, Balme Library, the Great Hall, JQB (Job 600), Commonwealth Hall, Legon Hall, Akuafo Hall, Volta Hall, the Central Cafeteria and the sports stadium
- [ ] Sketch a top-down layout (image or ASCII) with the spawn point, training pad, egg stand, race gate, home portal and feather spots
- [ ] Pick the palette (<code>ground</code>, <code>rock</code>, <code>accent</code>, <code>sky</code>, <code>fog</code>) and a music track from the Roblox audio library
- [ ] Propose the unlock cost, the training pad multiplier and the race reward scaling, in line with worlds 1 to 8
- [ ] Commit the spec as <code>docs/worlds/legon.md</code> and link it here

## Acceptance criteria

- The spec is reviewed and approved in the pull request before the map task starts
- Every landmark has a name, a footprint in studs and a position relative to the world origin

## Notes

Keep the landmarks recognisable but simple: they are built from parts in code, not imported meshes.
