## Summary

Add **World 9 "Legon"**: the University of Ghana campus rebuilt as a flyable sky island, with its real landmarks, its own egg and pets, a race through the campus and campus quests. This epic tracks the work; each task below is its own issue.

**Owner:** co-developer (assign this epic and its tasks once they have joined the SecureDatabase-Inc organization).

## Tasks

{{CHECKLIST}}

## Definition of done

- [ ] Every task above is closed through a reviewed pull request
- [ ] <code>luacheck src</code> is clean and <code>lua5.1 tools/mock/run.lua src</code> passes in CI
- [ ] World 9 can be unlocked, teleported to, trained in, raced in and saved/loaded
- [ ] Map part budget for the new world is respected (see the performance task)
- [ ] Playtested in Roblox Studio on PC and on a phone-sized window
- [ ] README "What's in it" table updated

## References

- Existing worlds: <code>src/ReplicatedStorage/Wings/Config.lua</code> (<code>C.Worlds</code>) and <code>src/ServerScriptService/Services/Map.lua</code> (<code>buildWorld</code>)
- Earlier University of Ghana campus work in Roblox (Christmas at Legon, Gift Hunt): https://github.com/Maxorleans55/ug-legon/pull/6, including <code>tools/roblox-campus-data.py</code>
