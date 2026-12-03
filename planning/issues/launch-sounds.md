## Summary

The game is silent apart from music until the 23 sound effects in <code>assets/sfx</code> are uploaded to Roblox and their ids are in <code>src/ReplicatedStorage/Wings/SoundIds.lua</code>.

## Tasks

- [ ] Upload the <code>.ogg</code> files (Studio Asset Manager > Bulk Import, or <code>assets/sfx/upload\_sounds.py</code> with an Open Cloud API key)
- [ ] Respect the upload limit: 100 a month with an ID-verified account, 10 in total otherwise; follow the priority order in <code>assets/sfx/README.md</code>
- [ ] Commit the generated <code>SoundIds.lua</code>
- [ ] Rebuild <code>PlusOneWings.rbxlx</code>

## Acceptance criteria

- Training, flapping, coins, unlocks, hatching, races and UI clicks play their sounds in Studio
- The Settings toggle mutes and unmutes sound effects
