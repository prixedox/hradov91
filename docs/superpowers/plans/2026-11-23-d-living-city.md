# D. A living city: detailed plan

**Goal:** the town reacts to Pavel and goes on without him. This is the theme players name
most in the research (rounds 3, 5 and 7). Area D in `tasks.md`.

Building blocks already in place:
- `Remarks`: lines over heads, chats between two walkers;
- `StreetEvents`: mugging, chase, brawl, breakdown; `events()` lists them;
- `Population`: 32 walkers and 9 traffic cars;
- `PedBrain`: walk graph, loiter, flee;
- `Weather`: `kind`, `rain`;
- `GameClock`;
- `CrimeLog.report(kind, at)`.

## D1. Passers-by remember Pavel

1. New game node `Grudges` (in `scripts/world/`): a pedestrian → {what, until_s} map.
2. Record:
   - hit by Pavel: hook `Pedestrian.take_damage` from the player through the existing
     `CrimeLog` report or `Arsenal.fired` hits;
   - robbed: a future mugging by Pavel;
   - bumped hard;
   - shot at.
   An entry lasts 5 game hours (300 s).
3. React when Pavel comes within 10 m of someone with a grudge:
   - a Remarks line ("To je on! Ten, co mě praštil!");
   - a tough one comes at him (`attack(player)`);
   - an ordinary one crosses away (`flee_from`) and, once a day, calls the police
     (`crime_log.report(ASSAULT)`) if Pavel was seen within the last minute.
4. Pedestrians get recycled by Population as Pavel moves. That is fine: forgetting is
   realistic.
5. Tests:
   - hit someone, walk away and come back: the line or the reaction plays;
   - after the time is up, nothing happens.

## D2. Witnesses

At present a crime is reported at once.

1. When `CrimeLog` would raise stars, find the passers-by who `can_see` Pavel within 30 m.
2. If there are none, there is no report (the crime went unseen).
3. If there are some, the nearest one runs (`flee_from`) and the report lands after 8 s.
   Knocking that witness down or scaring them off (aiming at them) before then cancels it.
4. The radar shows the fleeing witness as a white dot.
5. This changes the police balance, so check the story missions that rely on
   `wanted` steps: they report directly and must not go through witnesses.
6. Tests:
   - an unseen assault gives no stars;
   - a seen one gives stars after the delay;
   - a stopped witness gives none.

## D3. More chats, tied to time and weather

1. Grow `Remarks.CHATS` to 12–15 exchanges, all fictional (see A4).
2. Add tags:
   - `morning` (6–10): rolls, the tram, work;
   - `evening` (18–23): the pub, hockey;
   - `rain`: the weather, umbrellas.
   `start_chat` picks only exchanges whose tag fits the clock and the weather, or that
   have no tag.
3. Test: at 7:00 a tagged chat is from the morning pool or untagged.

## D4. Daily routines

1. Give each walker a home node and a day goal (work, shop, pub), picked by seed.
2. `PedBrain` gets a goal node:
   - mornings: from home to the tram stop or work;
   - evenings: to the pub;
   - after midnight: home, then despawn.
   This needs a path on the walk graph. Check whether `WalkGraph` has a route search;
   otherwise the brain walks greedily, which is fine at Hradov's size.
3. Fewer people out at night: Population keeps 32 by day and 10 after 23:00.
4. This is an engine area (Population, PedBrain): propose the API to engine-9b, and do the
   game side (goals per place) here.

## D5. Rain

1. When `Weather.rain > 0.5`:
   - walkers speed up to a brisk walk;
   - loiter chance drops;
   - a third of them have an umbrella prop (needs BodyMesh support: ask engine-9b);
   - Population density drops to 60 %.
2. Chats switch to the rain pool (D3).

## D6. More street events

Each event is one `start_*` function plus a `_follow_*` function in `StreetEvents`, added to
`events()` with one test. `street_events.gd` is 454 lines, so split each event into its own
small node under `scripts/world/events/`, with `StreetEvents` as the picker. Do the split
first, as its own commit.

1. **Flat tyre:** like the breakdown, but the car sits at the kerb, tilted, with a jack.
   Help by standing at the wheel for 5 s: 50 Kčs.
2. **Shoplifter:** someone runs from the Večerka with the shopkeeper shouting. Catch him
   (knock down): 60 Kčs and a "Díky!". He gets away after 30 s.
3. **Road rage:** two traffic cars stop; the drivers get out and fight (reuse the brawl
   with two drivers). Separating them pays nothing but stops the jam.

## D7. Police answer street events

1. If Pavel ignores a brawl or mugging for 20 s, a patrol car arrives
   (`PoliceDispatch` with a target that is not Pavel). This needs an engine hook: "send a
   unit to a point". Ask engine-9b.
2. The officers knock down the drunk or chase the mugger. Pavel can still take the reward
   if he is first.
