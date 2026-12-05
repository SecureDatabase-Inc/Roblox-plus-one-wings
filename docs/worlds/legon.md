# World 9 — University of Ghana (Legon)

**Status:** Design proposal. **Not approved. Not implemented.**
**Owner:** NANAOBENG1234
**Tracking:** [Issue #1 — Design spec: campus layout, landmarks and art direction](https://github.com/SecureDatabase-Inc/Roblox-plus-one-wings/issues/1)

This document is the design specification for World 9 "Legon", the University of Ghana campus
world. It is the deliverable required by Issue #1 before any map, config, gameplay or art task starts.
No source file, place file, Roblox asset, branch behaviour or project-board record was changed to
create it.

Term legend:

- **Verified** — confirmed in the current source, configuration or test suite.
- **Proposed** — a design recommendation that needs the project lead's approval.
- **Approximate** — estimated from reference material or geometric reasoning, not surveyed.
- **Unresolved** — an open question or approval item.

## A. World overview

### A.1 Identity

| Field | Proposed value |
|---|---|
| World ID | 9 |
| World key | legon |
| Display name | University of Ghana |
| World origin | <code>Vector3.new(24000, 440, 0)</code> |
| World bubble radius | 420 studs |
| Unlock cost | 1000000000 coins (proposed) |
| Training pad multiplier | 256 (proposed) |
| Campus egg | ID 10, price 4000000000 coins (proposed) |
| Race | Nine ordered rings, campus route (proposed) |
| Exclusive reward | Wing 17, Legon Wings (proposed) |
| Music key | legon (proposed) |

The origin follows the existing per-world spacing. World 8 is <code>Vector3.new(21000, 400, 0)</code>,
so the next world is <code>Vector3.new(24000, 440, 0)</code>. This is **Verified** in
<code>src/ReplicatedStorage/Wings/Config.lua</code>.

### A.2 Verified source behaviour that World 9 will extend

The following behaviours are **Verified** today and do not need redesign:

- <code>C.Worlds</code> holds worlds with IDs 1 through 8.
- Each world entry carries <code>cost</code>, <code>pad</code>, <code>ground</code>,
  <code>rock</code>, <code>accent</code>, <code>sky</code>, <code>fog</code> and
  <code>music</code>.
- <code>C.WorldRadius = 420</code>.
- <code>Game.inWorld</code> accepts a horizontal distance strictly below 420 and a height between
  <code>origin.Y - 260</code> and <code>origin.Y + 520</code>.
- <code>Data.validate</code> accepts worlds through <code>Util.WorldById</code>.
- <code>Race</code> validates saved race best times per world.
- <code>Game.teleport</code> and <code>UnlockWorld</code> are generic over world IDs.
- <code>UI:draw_worlds</code> loops <code>Config.Worlds</code>, so a registered World 9 will render a
  ninth card. The issue text's tenth-card wording is inconsistent with the current UI; see Section L.
- <code>Map.build</code> builds every registered world from code and stores per-world spawn, pad,
  egg, portal, race-start and ring tables.

### A.3 Progression role

World 9 is the final content world of the current roadmap. It keeps the same core loop — train, gain
Wing Power, evolve wings, fly, collect feathers, race, earn coins, hatch pets, rebirth — and adds a
landmark-driven social and collection layer.

Its intended role is a:

1. Collection world — a campus egg and three campus pets.
2. Landmark world — ten named landmarks, each credited once per player.
3. Race world — a campus race with nine ordered rings.
4. Reward world — an exclusive wing earned by visiting every landmark.
5. Presentation world — a flyable campus atmosphere with its own palette and music.

No new server-authoritative mechanic is required beyond the existing training, flight, race, save and
quest systems.

### A.4 Relationship to worlds 1 to 8

World 9 is sequential. A save must own World 8 before it can own World 9. The unlock check, training
pad multiplier, feather scaling, race reward scaling and flight behaviour all follow the same
formulas already used by worlds 1 to 8.

## B. Island dimensions and coordinate system

### B.1 Coordinate convention

For World 9 the design uses the local convention already established by the map and game services:

- +X is east, -X is west, -Z is north, +Z is south, +Y is up.
- Local positions are origin-relative; a world position is <code>origin + Vector3.new(x, y, z)</code>.
- Local y = 0 is the island surface at world height <code>origin.Y = 440</code>.

So the Main Gate plaza is at local (0, 0, 350).

### B.2 The 840-stud island

Issue 1 asks for a campus island about 840 studs wide. The World 9 bubble radius is 420 studs.

The design interprets "840-stud-wide" as a **visual island diameter of 840 studs**, i.e. a circular
island with radius 420. A square of 840 by 840 studs cannot fit inside a 420-radius bubble without
corners at 594 studs, so the island must be circular or otherwise inset.

Proposed numbers:

| Value | Proposed value | Notes |
|---|---:|---|
| Visual island radius | 420 studs | Includes a non-walkable rocky rim. |
| Walkable ground radius | 392 studs | 840 visual diameter, 784 walkable diameter. |
| Landmark footprint envelope | 384 studs | Maximum landmark corner distance. |
| Race ring centre radius | 375 studs | 16-stud ring radius, envelope 391. |
| Hard server boundary | 420 | Strict <code>420</code> rejection. |
| Minimum safe walkable inset | 28 studs | Below the hard boundary. |
| Flight ceiling | 960 | <code>origin.Y + 520</code>. |
| Flight floor | 180 | <code>origin.Y - 260</code>. |

The 28-stud inset is measured from the walkable ground edge at 392 to the hard boundary at 420. All
interactive and walkable parts stay inside the 392-stud radius and all landmark footprints stay inside
the 384-stud envelope.

This is a **Proposed** interpretation and requires approval.

### B.3 Safe placement rules

1. Walkable land is marked with the <code>Ground</code> attribute inside the 392-stud radius.
2. No landmark footprint corner exceeds 384 studs.
3. No race ring centre exceeds 376 studs, so the ring edge stays below 392.
4. Ground-level feathers stay inside 380 studs.
5. Air-level feathers and race rings stay within 350 to 385 studs.
6. Spawn, training pad, egg stand, home portal, race start and race finish stay within 320 studs.
7. The rocky rim between 392 and 420 is visual only and is not walkable or interactive.

### B.4 Vertical envelope

| Layer | Local Y | Notes |
|---|---:|---|
| Island surface | 0 | World height 440. |
| Buildings | 18 to 44 | Above the surface. |
| Race rings | 35 to 85 | Above landmark heights. |
| Spawn and pads | 0 to 30 | Pads and spawn markers. |

The flight envelope is 180 to 960, so all proposed content is well inside the allowed range.

## C. Campus landmarks

### C.1 Landmark table

Stable keys use lower-case snake case and are the canonical identifiers for persistence, quests, wings
and markers.

| # | Stable key | Display name | Footprint | Centre | Height | Visit anchor | Radius | Confidence |
|---:|---|---|---:|---:|---:|---:|---:|---|
| 1 | main_gate | Main Gate | 130 x 22 | 0, +350 | 22 | 0, +330 | 24 | Approximate |
| 2 | balme_library | Balme Library | 150 x 70 | 0, +40 | 30, dome 38 | 0, +82 | 30 | Reference proportion |
| 3 | great_hall | Great Hall | 110 x 80 | -250, +20 | 38, tower 44 | -250, +65 | 28 | Approximate composite |
| 4 | jqb | JQB (Job 600) | 65 x 50 | 150, +45 | 26 | 150, +72 | 24 | Approximate |
| 5 | commonwealth_hall | Commonwealth Hall | 110 x 75 | 240, -140 | 40 | 240, -100 | 26 | Approximate |
| 6 | legon_hall | Legon Hall | 120 x 85 | -190, +210 | 28 | -190, +255 | 28 | Approximate composite |
| 7 | akuafo_hall | Akuafo Hall | 110 x 80 | 190, +210 | 26 | 190, +255 | 28 | Approximate composite |
| 8 | volta_hall | Volta Hall | 85 x 60 | -150, -150 | 24 | -150, -118 | 24 | Reference point |
| 9 | central_cafeteria | Central Cafeteria | 75 x 50 | 75, +125 | 18 | 75, +152 | 22 | Reference footprint |
| 10 | sports_stadium | Sports Stadium | 200 x 120 | 0, -310 | 30 | 0, -250 | 40 | Approximate |

All dimensions are in studs. Heights are above the island surface.

### C.2 Landmark details

#### main_gate — Main Gate

- Footprint: 130 east-west by 22 north-south studs.
- Position: local (0, 0, 350).
- Height: 22 studs.
- Visual identity: two square gatehouses, a central arch, low walls, blue-and-gold trim, an overhead
  sign, palm placement.
- Confidence: **Approximate**. No named entry exists in the reference material.

#### balme_library — Balme Library

- Footprint: 150 x 70 studs, preserving the reference ratio.
- Position: local (0, 0, 40).
- Height: 30 studs, central dome at 38.
- Visual identity: long horizontal block, colonnade, dome, cream walls, green roof.
- Confidence: **Reference proportion** from OpenStreetMap footprint data; scale is stylized.

#### great_hall — Great Hall

- Footprint: 110 x 80 studs, approximate composite.
- Position: local (-250, 0, 20).
- Height: 38 studs, clock tower at 44.
- Visual identity: main hall, arched entrance, forecourt, tower, pitched roof.
- Confidence: **Approximate composite**.

#### jqb — JQB (Job 600)

- Footprint: 65 x 50 studs.
- Position: local (150, 0, 45).
- Height: 26 studs.
- Visual identity: compact modern block, flat roof, vertical fins, glass, signage.
- Confidence: **Approximate**.

#### commonwealth_hall — Commonwealth Hall

- Footprint: 110 x 75 studs.
- Position: local (240, 0, -140).
- Height: 40 studs, central tower.
- Visual identity: long wings, tower, courtyard, terracotta or red roof accent.
- Confidence: **Approximate**.

#### legon_hall — Legon Hall

- Footprint: 120 x 85 studs, approximate composite of several blocks.
- Position: local (-190, 0, 210).
- Height: 28 studs.
- Visual identity: courtyard block, archways, green roofs, white and cream walls.
- Confidence: **Approximate composite**.

#### akuafo_hall — Akuafo Hall

- Footprint: 110 x 80 studs, approximate composite.
- Position: local (190, 0, 210).
- Height: 26 studs.
- Visual identity: courtyard block, gold ochre accents, courtyard, pitched roof.
- Confidence: **Approximate composite**.

#### volta_hall — Volta Hall

- Footprint: 85 x 60 studs.
- Position: local (-150, 0, -150).
- Height: 24 studs.
- Visual identity: hall, pitched roof, blue accents, courtyard.
- Confidence: **Reference point**.

#### central_cafeteria — Central Cafeteria

- Footprint: 75 x 50 studs; reference footprint 55.7 x 37.2 metres, stylized.
- Position: local (75, 0, 125).
- Height: 18 studs.
- Visual identity: low wide servery building, outdoor seating, warm accent.
- Confidence: **Reference footprint**, stylized.

#### sports_stadium — Sports Stadium

- Footprint: 200 x 120 studs.
- Position: local (0, 0, -310).
- Height: 30 studs.
- Visual identity: oval bowl, field, stands, floodlights.
- Confidence: **Approximate**.

### C.3 Gameplay purposes

| Landmark | Visit purpose | Race relationship | Collection role |
|---|---|---:|---|
| main_gate | Arrival plaza credit | Race ring 1 start approach | Feather zone |
| balme_library | Library visit credit | Race finish line | Feather zone, air feather |
| great_hall | Hall visit credit | Race ring 7 near | Feather zone |
| jqb | Building visit credit | Race rings 3 and 8 | Feather zone |
| commonwealth_hall | Hall visit credit | Race rings 4 and 6 | Feather zone |
| legon_hall | Hall visit credit | Race ring 8 | Feather zone |
| akuafo_hall | Hall visit credit | Race rings 2 and 9 | Feather zone |
| volta_hall | Hall visit credit | Race ring 6 | Feather zone |
| central_cafeteria | Social hub visit credit | Adjacent to rings 3 and 9 | Feather zone |
| sports_stadium | Stadium visit credit | Race ring 5 | Feather zone |

### C.4 Reference material and licensing note

The inspected reference is Maxorleans55/ug-legon pull request 6, branch roblox-gift-hunt. Its
Roblox gift-hunt work includes campus data derived from OpenStreetMap and AWS Terrain Tiles, and its
repository declares no license metadata.

The design uses that work only as a **reference** for relative placement, proportions and landmark
identification. It does not copy source code, terrain or building assets. The OpenStreetMap-derived data
carries attribution obligations under the Open Database License.

## D. Top-down campus layout

### D.1 ASCII layout

The following diagram is a readable schematic. It is **not to scale** and is for orientation only. The
authoritative coordinates are the tables in Sections B and C.

~~~text
NORTH  -Z

              x:      -420      -300      -180       0          +180        +300        +420
           +------------------------------------------------------------------+
  -420      |                          [ sports_stadium ]                    |
           |                                                                  |
  -310      |                                                              |
  -200      |   [ volta_hall ]                     [ commonwealth_hall ]   |
           |              (race ring 6)                                       (race ring 4)
  -100      |          \============= north cross walk ================/
           |    [ great_hall ]       [ balme_library ]      [ jqb ]   (race ring 7) (race ring 9 FINISH) (race ring 3)
            |                  [ central_cafeteria ]
            |      [ legon_hall ]            [ akuafo_hall ]        HALL CROSS WALK
            |                 (race ring 2)                          (race ring 8)
            |                          [ race start ]         (race ring 1)
            |                                 [ spawn ]
            |               [ home_portal ]    [ race start ]
            |                               [ main_gate ]
  +250      |      [ egg ]      [ pad ]
  +300      |    [ home_portal ]  [ race start ]
  +339      |             [ main_gate ]
  +360      +------------------------------------------------------------------+
SOUTH  +Z
~~~

Legend:

| Symbol | Meaning |
|---|---|
| [ landmark_key ] | Landmark footprint, schematic. |
| (race ring N) | Race ring N. |
| north cross walk | Cross path between Volta and Commonwealth. |
| hall cross walk | Cross path between the halls. |
| [ race start ], [ spawn ], [ pad ], [ egg ], [ home_portal ], [ main_gate ] | Infrastructure. |

The schematic omits feather clusters for clarity; they are listed in Section E.

### D.2 Paths and navigation

Proposed main paths:

1. Main drive south: local (0, 0, +90) to (0, 0, +339), width 24.
2. Library loop west: local (-95, 0, -20) to (-95, 0, +90), width 16.
3. Library loop east: local (+95, 0, -20) to (+95, 0, +90), width 16.
4. Main drive north: local (0, 0, -250) to (0, 0, -20), width 24.
5. Hall cross walk: local (-130, 0, +158) to (+135, 0, +158), width 12.
6. North cross walk: local (-107, 0, -95) to (+185, 0, -95), width 12.

The library loop passes west and east of Balme Library so the main drive does not cross the library.
The cross walks stay clear of building footprints.

### D.3 Object placement

| Object | Local position | Notes |
|---|---:|---|
| Spawn | (0, 1, 270) | World spawn for World 9. |
| Training pad | (-90, 0, 250) | <code>Pad</code> radius 12.5, multiplier 256. |
| Egg stand | (90, 0, 250) | <code>Egg</code> id 10. |
| Home portal | (-60, 0, 300) | <code>Portal</code> target world 1. |
| Race start | (0, 0, 300) | <code>RaceGate</code>, join radius 9. |
| Race finish / ring 9 | (0, 50, 90) | Balme Library forecourt. |
| Main Gate | (0, 0, 350) | Arrive here. |

All infrastructure stays inside the safe radius and does not overlap another landmark footprint.

### D.4 Layout coherence

The design keeps the following clearances:

- Spawn at (0, 270) is south of the race start at (0, 300).
- Race start and Main Gate are separated by 50 studs.
- Training pad and egg stand at z = 250 are clear of the spawn and race start.
- Home portal at x = -60, z = 300 is clear of the race start arch at x = 0, z = 300.
- Main Gate at z = 350 is clear of the spawn and race start.

## E. Gameplay infrastructure

### E.1 Spawn and arrival

- World 9 spawns at local (0, 1, 270).
- Arrival credit at the Main Gate is at local (0, 330) with radius 24.
- The player then travels north along the main drive toward Balme Library.

### E.2 Training pad

- Local (-90, 0, 250).
- <code>Pad</code> attribute set to the proposed multiplier 256.
- <code>Ground</code> attribute set.
- Marker ring and label "Training Pad".

### E.3 Egg stand

- Local (90, 0, 250).
- <code>Egg</code> attribute id 10.
- <code>Game</code> egg proximity check uses radius 24, so the stand is reachable at its 5-stud
  radius.

### E.4 Home portal

- Local (-60, 0, 300).
- <code>Portal</code> attribute target world 1.
- Marker disc and ring with target 1.

### E.5 Race start and finish

- Race start arch at local (0, 0, 300).
- Race start ring is (0, 35, 250).
- Finish ring is (0, 50, 90).

### E.6 Race rings

| Ring | Centre | Pass area | Notes |
|---:|---|---|---|
| 1 | (0, 35, 250) | Main gate area | Start approach. |
| 2 | (190, 55, 210) | Akuafo Hall area | First major turn. |
| 3 | (150, 50, 80) | JQB and cafeteria area | East cross leg. |
| 4 | (240, 65, -140) | Commonwealth Hall area | East hall. |
| 5 | (0, 85, -330) | Sports Stadium | Over the stadium. |
| 6 | (-150, 60, -150) | Volta Hall area | West leg. |
| 7 | (-250, 60, 20) | Great Hall area | Tower approach. |
| 8 | (-190, 55, 210) | Legon Hall area | Courtyard. |
| 9 | (0, 50, 90) | Balme Library forecourt | Finish. |

Ring spacing is at least 136 studs between consecutive ring centres, which is 8.5 times the 16-stud
ring radius. The route is flyable within the existing 120-second limit.

### E.7 Feathers

Twenty-six feathers are proposed. Proposed zones:

| Zone | Count | Representative local positions |
|---|---:|---|
| Main gate and plaza | 4 | (-45, 320), (45, 320), (-55, 285), (55, 285) |
| Main drive and library | 4 | (-40, 185), (40, 185), (-35, 115), (35, 115) |
| West halls | 4 | (-300, 150), (-275, 80), (-255, -80), (-175, 125) |
| East halls | 4 | (300, 150), (275, 80), (275, -80), (175, 125) |
| Stadium and north | 4 | (-145, -255), (145, -255), (-120, -200), (120, -200) |
| Perimeter | 3 | (-345, -80), (345, -80), (0, -380) |
| Rooftops and air | 3 | (0, 40, 45), (-250, 20, 50), (240, -140, 50) |

The air feathers use higher local y values and are intended for flight paths.

### E.8 Server-authoritative integration

World 9 follows the existing design:

- Clients send requests through the server-rated <code>Action</code> remote.
- The server validates and rate-limits.
- The server owns the landmark visit set, quest progress, wings, rewards and saves.

Landmark visits must be detected server-side from player position and must not rely on client events.

## F. Visual direction

### F.1 Palette

| Token | Proposed value | Notes |
|---|---:|---|
| ground | 6FAE4B | Campus lawn. |
| rock | 8C6F4E | Earth stone. |
| accent | FF831F | Brand orange, used for the core accent. |
| sky | 8FD3FF | Day sky. |
| fog | D9EEFF | Light haze. |

Supporting building colours: cream, terracotta, slate blue, campus green, campus gold, brick red and
white. Secondary gold F2B51D is used for elite and finish elements.

### F.2 Buildings and lighting

Buildings use procedural parts, not imported meshes, initially. Landmark distinction is expressed
through roof shape, massing, tower presence, colour family and signage.

Lighting uses the existing <code>Visuals.world</code> fields, so World 9 only needs a registered world
row with the proposed <code>sky</code> and <code>fog</code> values.

### F.3 Music

Music uses the proposed legon key. A dedicated Roblox audio-library track has not been verified; the
proposal is to initially reuse the already-registered golden track asset
rbxassetid://1843404009 until a real campus-specific track is approved.

See Section L for the open music approval item.

## G. Future 3D asset and character compatibility

The design must allow replacement of blockout geometry with real models without gameplay rewrite.

Requirements:

1. **Stable IDs** for worlds, landmarks, eggs, pets, wings and races.
2. **Gameplay state separated from appearance.** Saves and checks use IDs and counts, not model
   references.
3. **Reusable model interfaces.** Each landmark model should expose a stable landmark identifier, a
   visit anchor and a visit radius.
4. **Replaceable visuals.** The map builder should read from a landmark descriptor; future meshes or
   models should satisfy the same descriptor.
5. **Consistent interaction points.** The interaction anchor is the visit anchor, not a floating part
   name.
6. **Rig and animation compatibility.** Wings attach to <code>UpperTorso</code> or <code>Torso</code>
   through a weld at a fixed offset; pet models must keep the same primary-part contract.
7. **Configuration-driven gameplay.** Costs, multipliers, drop chances and radii live in
   configuration; the visual layer must not hardcode gameplay numbers.

No final character art style is prescribed.

## H. Performance and part budget

### H.1 Budget

The proposed World 9 part budget is **at most 900 parts**.

| Category | Proposed parts |
|---|---:|
| Island and terrain | 50 |
| Ten landmarks | 330 |
| Roads and paths | 40 |
| Trees and environmental decoration | 80 |
| Race infrastructure | 180 |
| Training, egg, portal and spawn | 50 |
| Labels and interaction markers | 15 |
| Feathers | 26 |
| Performance reserve | 129 |
| **Total** | **900** |

The race line uses 18 parts per ring, so nine rings use 162 parts; the remaining race parts are the
start gate, start marker and labels.

The performance reserve is intentionally not spent during the initial design. The budget ceiling is 900.

### H.2 Measurement

- <code>Map.partCount</code> currently counts all <code>BasePart</code> descendants of the map.
- Issue 7 proposes a per-world part counter.
- The mock suite currently checks the whole-map count against 9000.

This document does not implement those checks; it records the requirement that World 9 must stay at or
below 900.

## I. Progression and economy proposals

All numbers below are **Proposed** and require project-lead approval.

### I.1 Comparison with World 8

| Value | World 8 | World 9 proposal |
|---|---:|---:|
| Unlock cost | 150000000 coins | 1000000000 coins |
| Training pad | 128 | 256 |
| Egg price | 700000000 coins | 4000000000 coins |
| Egg drops | 70 / 27 / 3 | 70 / 26 / 4 |
| Campus pets | IDs 22 to 24 | IDs 25 to 27 |
| Race first-place coins | 115200 base | 230400 base |

World 9 proposals scale the existing formulas rather than introducing new ones.

### I.2 Pet proposals

| ID | Name | Shape | Rarity | Bonus | Drop |
|---:|---|---|---|---:|---:|
| 25 | Balme Owl | bird | Legendary | coins 120 | 70 |
| 26 | Legon Lion | cat | Mythical | power 220 | 26 |
| 27 | Commonwealth Dragon | dragon | Divine | power 420 | 4 |

Shiny chance stays at 1 / 40. Inventory limit stays at 60.

### I.3 Race reward scaling

Existing formula:

~~~text
reward.coins * world.pad * 300 * (1 + rebirths) * coinMultiplier
~~~

With pad 256, first place proposes a base of 230400 coins, double World 8. Gems and all
multiplicative stacks remain as they are.

## J. Landmark visits, quests and Legon Wings

### J.1 Landmark visit rules

- Each landmark can be credited once per player.
- Credit is server-side, based on proximity to the visit anchor.
- Credit persists across sessions.
- A client event cannot claim a visit.

### J.2 Persistence proposal

Proposed shape:

1. A per-player landmark set, for example a set of stable keys.
2. A derived numeric count for quests and wings.

This proposal requires adding the set to save handling and the numeric count to stats. <code>Data.encode</code>
already serialises top-level profile keys, so no format change is strictly required, but
<code>Data.validate</code> must restore the set explicitly.

### J.3 Quest proposal

Proposed landmark quest text:

~~~text
Visit %s campus landmarks
~~~

with base 10, growth 1, and a one-shot flag.

The quest must not become impossible through repeat-target growth.

### J.4 Legon Wings proposal

Proposed wing:

| Field | Proposed value |
|---|---|
| ID | 17 |
| Name | Legon Wings |
| Rarity | Mythical |
| Condition | Visit all ten campus landmarks |
| Wing Power multiplier | 60 |
| Flight speed | 52 |
| Style | feather |
| Size | 2.0 |
| Colours | Campus blue, gold, white |

Auto-equip follows the existing stronger-wing rule. A guaranteed equip would be a special case and is
not proposed here.

## K. Race design

World 9 has a point-to-point campus race.

- Start: race start arch at local (0, 0, 300).
- Finish: ring 9 at Balme Library forecourt, local (0, 50, 90).
- Direction: south to north, then west to east across the campus.
- Completion: within 120 seconds at Feather Wings speed.

The proposed straight-line race length is about 1700 studs, within the existing limit with margin.

Leaderboard behaviour: the current global leaderboard submits only world 1. World 9 should keep its
saved best time in the per-world save. A separate leaderboard is an open decision.

## L. Open questions and approvals

Decisions that require the project lead or maintainer:

1. The proposed island interpretation.
2. The landmark measurements and approximate placements.
3. The palette and art direction.
4. The music choice and permission.
5. The unlock cost, pad multiplier and egg price.
6. The pet names, bonuses and drop distribution.
7. The race leaderboard approach.
8. The landmark visit anchor.
9. The quest shape.
10. The Legon Wings definition.
11. The UI card wording.
12. The OpenStreetMap attribution requirements.

No final art direction has been chosen in this phase. No final balance decision has been made.

## Validation and handoff

The specification was written after read-only inspection of the current source, configuration, services,
mock suite and reference campus work.

The design distinguishes:

- **Verified** current behaviour.
- **Proposed** design.
- **Approximate** reference data.
- **Unresolved** approval items.

The next step after this design specification is the pull request that closes Issue 1, followed by
review. Issues 2 through 9 and epic 16 remain outside the scope of this phase.
