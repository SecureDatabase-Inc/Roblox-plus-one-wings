## Summary

Campus quests that send players to the landmarks, with an exclusive "Legon Wings" reward.

## Tasks

- [ ] Add a stat for landmark visits (server side, in <code>Game.lua</code>), counting a visit when a player enters a landmark's radius
- [ ] Add quests to <code>C.Quests</code> such as "Visit %s campus landmarks"
- [ ] Add "Legon Wings" to <code>C.Wings</code> (id 17) unlocked by visiting every landmark, with a <code>WingBuilder</code> style in the university colours
- [ ] Add a toast when a landmark is visited for the first time

## Acceptance criteria

- Visits are counted only by the server and only once per landmark per player
- Legon Wings unlock and auto-equip like other wings and survive a save/load
