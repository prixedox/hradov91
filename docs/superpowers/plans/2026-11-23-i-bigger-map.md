# I. Phase 3, the bigger map: detailed plan

**Goal:** grow Hradov from 1.2 km across toward the roadmap's 6 × 6 km with countryside and
the border, and add the vehicles and gangs that go with it. Area I in `tasks.md`. This is
months of work, so the first step is a design note, and each later step gets its own
plan, as the milestones did.

## I1. Design note (first, before code)

Write `docs/superpowers/specs/YYYY-MM-DD-phase3-countryside.md`:
- the ring round town: fields, a village, the reservoir, a forest road;
- the border crossing with its queue and smugglers;
- the scale (how many km of road, where the cells are);
- what new activities each place brings: smuggling runs, rally on the forest road,
  fishing at the reservoir;
- how the story might extend (a second campaign, or side stories);
- the performance budget per cell, from H1.

Martin approves the note before any code.

## I2. Streaming the actors

The current ruling keeps pedestrians, traffic and police global, and moves them to
streaming once districts pass about 1 km.

1. Population works per cell: walkers and cars belong to the cells near the player and are
   recycled at the edge, as now but keyed by cell.
2. Police dispatch spawns from the loaded cells' edges.
3. This is engine work (Population, Streamer). Plan it with engine-9b.

## I3. Motorbikes, then trucks

1. A fictional 1950s-style motorbike, the "Pérák":
   - two-wheel arcade physics (lean into turns, a fall at a hard crash);
   - the rider is visible;
   - get on and off like a car.
   This is engine work (vehicle).
2. Trucks: slow and heavy, with a long chassis. A cargo truck for smuggling runs.

## I4. The river and boats

1. A river through the countryside with a water shader, built in code like everything
   else.
2. A small motorboat: buoyancy, steering. Used for a smuggling mission.

## I5. Gang territories

1. Three fictional crews: local racketeers (they already exist as `TurfFights`), a
   post-Soviet crew and a Balkan crew. Each has a look (outfits), weapons and a district.
2. On the radar, coloured territories. Fights at the borders. Taking turf earns daily
   income, as the businesses do.
3. Build it on `TurfFights`. Plan it once I1 sets where the districts are.

## I6. Weapons toward 30

1. Fill the weapon groups up to keys 1–6 with fictional variants: a revolver, a hunting
   shotgun, a sniper rifle, a light machine gun, brass knuckles, a machete.
2. Each is a `WeaponSpecs` entry plus a mesh. Add them with the gun dealer stock
   (`gun_dealer.gd`) and a pickup spot each.
3. Balance against E2 (no overpowered automatics in enemy hands).
