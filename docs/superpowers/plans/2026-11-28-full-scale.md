# Full scale: growing Hradov to a large open world

**Goal:** grow HRADOV '91 into an open world of the size and depth of the big 2000s
crime sandboxes: several towns and countryside, a long story, a busy population and many
things to do. The benchmark is scale only. Everything stays original: a fictional
Czech region in 1991, its own towns, people, cars and story. Nothing is copied from any
existing game.

Started 2026-11-28 at Martin's request ("until game in size of gta san andreas"). This
plan sits above areas C–I in `tasks.md`: it orders them and adds what they leave out.

## Where we are (2026-11-28) and where we are going

| Measure | Now | Target |
|---|---|---|
| Map | 1.2 × 0.4 km, one town (0.5 km²) | about 6 × 6 km (36 km²): three towns, villages, countryside |
| Districts | Družba, old town, industrial zone | 12+ districts over three towns, plus countryside areas |
| Pedestrians on screen | 32 global | 80–120 near the player, streamed per cell |
| Traffic | 9 cars | 40–60 near the player, streamed per cell |
| Car kinds | 3 | 40+ (generated variants of fictional models), plus bikes, trucks, buses, boats |
| Weapons | 12 | 30 |
| Story missions | 14 in 3 acts | 70–100 over 3 towns, plus side stories |
| Side activities | taxi, vigilante, stunts, turf, businesses, street events | plus races, smuggling, courier, gyms/skills, property, gang wars, collectibles |
| Textures | procedural (TexGen) | a procedural texture library per material and per town style |
| Graphics | day/night, crossfade LOD | weather, LOD tiers, quality settings, far-terrain impostors |

## Rules for the whole plan

- Everything is built in code, as now: no imported assets, no sound files.
- The game must stay playable and both suites green after every step. Each step is one or
  a few commits, with tests, and a line in `campaign-loop.md`.
- Engine work (streaming, vehicles, population) goes to the engine sessions; Hradov does
  its part and pulls.
- Performance before size: no new district goes in until the frame budget (H1) holds with
  it. The laptop (Intel UHD 620) is the floor.
- Martin's gates (area B) stay open and are asked for at each phase end, but do not block
  the code work.

## Phase S1: foundations that scale (areas C, H, I2)

Without these, a bigger map runs too slowly or is empty.

1. **S1.1** Area C: wire the graphics quality option, the settings problems list,
   lock-on aiming, chase camera, and the SoundBank/Sfx/TexCache registries.
2. **S1.2** Pull the engine traffic update (09338d4, crossings become junctions) and fix
   `test_traffic_stops` and `test_story_act_two`.
3. **S1.3** Area H1–H2: re-run the M6 bench and set a frame budget per cell (draw calls,
   triangles, actors). Quality setting drops shadows and far detail.
4. **S1.4** Streaming actors (I2): pedestrians and traffic belong to cells near the player;
   counts set by density per district, not by global constants. Police dispatch from
   loaded cell edges. Engine work with Hradov tests.
5. **S1.5** Raise densities to 80 pedestrians and 30 cars around the player, within the
   budget; measure and record.
6. **S1.6** A world-map screen (pause menu) and a radar that scales to a large map, with
   waypoints.

Exit: the current town at full density, at budget on the laptop.

## Phase S2: the region (design, then the land)

1. **S2.1** Design note `docs/superpowers/specs/2026-11-28-region.md` (replaces I1): the
   region map at 6 × 6 km.
   - Hradov (the current town, grown): estates, old town, industry, the river.
   - A second town, a spa and garrison town in the hills, with a former Soviet barracks.
   - A third town, a border town with a crossing, a market and smugglers.
   - Countryside: villages, fields, a reservoir, forest roads, a quarry, a motorway
     fragment.
   - The district list, cells, road network, rail line, and what each place offers.
   Martin approves it, or I proceed on it with a note if he has not answered after a phase.
2. **S2.2** Terrain: a heightmap generator (hills, river valley) with streamed terrain
   chunks and LOD. Roads follow the terrain.
3. **S2.3** The regional road network: a road graph between towns (highway, country
   roads), with the lane graph and traffic on it.
4. **S2.4** Countryside builders: fields, hedges, forests (instanced trees with impostors),
   farm buildings, villages from a village builder.
5. **S2.5** Hradov grown: new districts to fill the town to about 2 × 2 km (a river
   front, a station quarter, a garden-allotments belt, a stadium).
6. **S2.6** The second town, district by district.
7. **S2.7** The third town and the border crossing.
8. **S2.8** The rail line and a train you can ride between towns (fast travel with a
   reason).

Exit: you can drive from one end of the region to the other at budget.

## Phase S3: vehicles and weapons

1. **S3.1** Car variety: a parametric car generator that makes 40+ fictional models from
   body, era and class parameters (saloons, estates, vans, pickups, a limousine, a sports
   car, police, ambulance, fire engine, taxi).
2. **S3.2** Motorbikes (I3), then trucks and buses (a bus route through town).
3. **S3.3** Boats on the river and reservoir (I4).
4. **S3.4** A light plane or crop-duster at a country airfield (stretch).
5. **S3.5** Weapons to 30 (I6), with dealer stock and pickups across the region.

## Phase S4: a living region (area D, G at scale)

1. **S4.1** Area D: memory, witnesses, chats, daily routines, rain, more street events,
   police responding on their own.
2. **S4.2** Per-district populations: looks, outfits and behaviour per district (farmers,
   soldiers, traders, spa guests).
3. **S4.3** Gangs and territories (I5) across the region, with gang wars.
4. **S4.4** Sound (area G) and regional radio: three stations, news that reacts.
5. **S4.5** Weather: rain, fog, storms; seasons are out of scope.

## Phase S5: story and activities at scale (areas E, F)

1. **S5.1** Story design note: the full campaign over three towns, about 70–100 missions
   in chapters, with the current 14 as the first chapters.
2. **S5.2** Mission tooling: checkpoints, scoring, side objectives (area E); a mission
   editor in data so missions are cheap to write.
3. **S5.3** Write the chapters town by town, each tested by the playthrough test.
4. **S5.4** Activities: races (street, rally on forest roads), smuggling runs, courier
   jobs, a skill system (driving, shooting, stamina), property and businesses (area F),
   collectibles across the region.
5. **S5.5** Economy (area F) at scale: garages, upgrades, bribes, clothes.

## Phase S6: looks at scale (area H)

1. **S6.1** Procedural texture library: brick, plaster, panel concrete, asphalt, cobbles,
   grass, soil, roof tiles, each with variants by town style and wear.
2. **S6.2** LOD tiers for buildings and props, far-town impostors and a distant skyline
   per town.
3. **S6.3** Lighting: street lights at night, interiors lit through windows, the
   steelworks glow, fog and rain.
4. **S6.4** Performance pass over the whole region on the laptop.

## How the loop works this plan

- One step at a time, in order. A step is done when its tests are in, both suites are
  green, its box is ticked here and it has a line in `campaign-loop.md`.
- Big steps get their own detailed plan before code, as the milestones did.
- When a step needs Martin (a design approval, a play verdict), ask, then go on with the
  next step that does not depend on the answer.

## Checklist

- [x] S1.1 Area C wired (C1, C2 done; C3, C4 skipped; C5 waits for G, C6 for the engine)
- [x] S1.2 Engine traffic pull, two tests fixed
- [x] S1.3 Frame budget per cell
- [x] S1.4 Streaming actors (engine pool round the player, density by place, refill after a jump)
- [ ] S1.5 Densities raised
- [x] S1.6 World map and scaling radar
- [x] S2.1 Region design note (`specs/2026-11-28-region.md`, draft awaiting Martin)
- [x] S2.2 Terrain (engine TerrainShape; tested in `Region`)
- [ ] S2.3 Regional roads
- [x] S2.4 Countryside builders (forests, fields, hedges, `Village`)
- [ ] S2.5 Hradov grown
- [ ] S2.6 Second town
- [ ] S2.7 Third town and border
- [ ] S2.8 Rail line
- [ ] S3.1 Car generator, 40+ models (catalogue in; traffic waits on the engine)
- [ ] S3.2 Motorbikes, trucks, buses
- [ ] S3.3 Boats
- [ ] S3.4 Plane (stretch)
- [x] S3.5 Weapons to 30 (pickups of the new ones wait on the engine)
- [ ] S4.1 Area D
- [ ] S4.2 District populations
- [ ] S4.3 Gangs and territories
- [ ] S4.4 Sound and radio
- [ ] S4.5 Weather
- [ ] S5.1 Story design note
- [ ] S5.2 Mission tooling
- [ ] S5.3 Chapters written
- [ ] S5.4 Activities
- [ ] S5.5 Economy
- [ ] S6.1 Texture library
- [ ] S6.2 LOD and impostors
- [ ] S6.3 Lighting
- [ ] S6.4 Performance pass
