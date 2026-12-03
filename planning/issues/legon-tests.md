## Summary

Extend the mock-engine play-through (<code>tools/mock/run.lua</code>) to cover world 9 so CI protects it.

## Tasks

- [ ] Unlock world 9 from a save that owns world 8, and check it can't be skipped
- [ ] Teleport to world 9 and check the character stays inside its bubble
- [ ] Hatch from the Legon egg at the stand
- [ ] Run a race in world 9 to the finish
- [ ] Count a landmark visit and unlock Legon Wings

## Acceptance criteria

- <code>lua5.1 tools/mock/run.lua src</code> passes locally and in GitHub Actions with the new checks
