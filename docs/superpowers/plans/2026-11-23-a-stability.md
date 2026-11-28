# A. Stability and test health: detailed plan

**Goal:** both suites stay green on every run, and the output has no noise that could hide a
real error. Area A in `tasks.md`.

**Done when:** the soak test passes 10 runs out of 10, and an integration run prints no
unexpected `ERROR:` lines and no orphans. Errors that a test provokes on purpose to check
the message (a bad layout, a bad save, a malformed mission) are expected.

## A1. The intermittent soak stall

About one soak run in six fails like this: "traffic Traffic0 standing still for 31 s at
(76, 0, 28) (479 s in), blocked by <null>". A mugging was active near that spot in a debug
run.

1. Rebuild the DBG soak in the scratchpad, as on 2026-11-23. When `standstill_s > 25`, print:
   - the car's `holding`, `_right_of_way`, `_yield_s`, `_passing`, `_backing_up` and
     `locks` state;
   - the cars within 15 m;
   - the pedestrians within 6 m, with `hold`, `is_down` and `is_fighting`;
   - whether the place is near `street_events` actors (the mugger, the drunk, the broken car).
2. Run 6 soaks in parallel and keep the logs of any that fail. While waiting, use a loop
   that does not match its own `pgrep` pattern; the waiter on 2026-11-23 matched itself and
   never ended.
3. Likely suspects:
   - the car stops for a pedestrian who stands still in the road: a mugging victim, or a
     brawl watcher with `hold`;
   - a `JunctionLocks` lock that is never released.
   The car is "blocked by nothing", so look at what makes `_wish` zero other than
   `blocked_by`.
4. Fix it where the cause is:
   - street events: never pick a victim or watcher standing on a lane;
   - engine traffic: send the cause to engine-9b with the log lines.
5. Prove it with a test that recreates the cause (a held pedestrian on a lane in front of
   a traffic car), then 10 soak runs.

## A2. Headless `Parameter "material" is null`

There are 19 per integration run, from GUT `autofree.free_all`, in car tests such as
`test_wall_stops_car_at_top_speed`. The dummy renderer is asked for the instance shader
parameters of a null material while a car is freed.

1. Get a stack with `--verbose` on one car test to find which node owns the null material.
   Candidates are a `GeometryInstance3D` with `material_override` set to null mid-free, or a
   skid mark mesh.
2. If it is an engine node, report it to engine-9b. If it is only a dummy-renderer quirk,
   say so in the test README instead of hiding it.

## A3. Orphans in `test_title_screen.gd`

There are 13 orphans per run: a VBoxContainer and a GridContainer per test, left behind by
the controls panel.

1. Find where `title_screen.gd` builds the Ovládání panel. It is probably built and never
   added to the tree when the test leaves before opening it.
2. Either free the panel in `_exit_tree`, or build it only when it is first opened.
3. Done when GUT reports 0 orphans for that file.

## A4. Fictional-names audit

Rule: "Everything fictional. No real brands, places, people or other games' names."

1. Grep all string literals in `scripts/` into one list (remarks, chats, story steps, HUD,
   radio, street events, title, credits).
2. Read it through for real people (politicians, sportspeople), brands (cars, shops,
   drinks), events, real companies and real places outside Hradov.
3. Replace each with a fictional or generic word. Keep the period tone ("ten západní fár",
   "ta reforma").
4. Add a unit test with a short denylist of names found once (Husák, Havel, Klaus,
   Mercedes, Tuzex, Barum, Škoda, Jawa…) that fails if any appears in a string in
   `scripts/`.

## A5. Camera under shop awnings

Awnings have no collision, so the camera's spring arm slips under them and shows the
inside.

1. Find the awning meshes in the building builder (engine) or the old-town fronts (game).
2. Give them a thin `StaticBody3D` box on a camera-only layer: the spring arm's mask, not
   the player's. That way Pavel still walks under them.
3. Render-check: stand under an awning with the camera pulled back.

## A6. `Player.teleport()` resumed after the player is gone

One integration run prints "Resumed function 'teleport()' after await, but class instance
is gone" (`player.gd:95–96`), at the end of `test_respawn_loads_home_first`. A test ends
while the respawn's teleport is still awaiting.

1. Read `Player.teleport` and `Main._send_home`: find the await that outlives the test.
2. If the game can free the player mid-teleport (quitting to title during a respawn),
   guard it in the engine with an `is_inside_tree()` check after the await. That fix goes
   to engine-9b.
3. If only the test ends too early, let it wait out the respawn before it finishes.
4. Done when the line is gone from an integration run.

## A7. The remaining orphans

After A3, two tests still leave orphans in a full integration run:
- `test_unload_then_reload_same_nodes`: 5143;
- `test_an_ally_rides_along_and_gets_out`: 1.

1. Run each test alone and print the orphan list (GUT names them).
2. For each one, decide whether it is a real leak or a node queued for freeing that the test
   ends before. A3's world cells were the second kind; one frame cleared them.
   - Queued: wait a frame at the end of the test.
   - Leaked: free the node where it is made. If that code is in the engine, the fix goes
     to engine-9b.
3. Done when a full integration run reports no orphans.

## A8. Act two fails after act three

Found 2026-11-24 in a full run on engine 3312efe: `test_the_captain_lets_the_witness_go`
times out waiting for Mareš to reach the rail yard. Engine-74 saw it too under load.

1. Reproduce it: on its own the file passes, even on a starved CPU core. With
   `test_story_act_three.gd` run first in the same process it fails every time.
2. Log Mareš's car. It spawned at y ≈ 1.1 on a police car and sat there with its wheels in
   the air. That car is the vigilante patrol car that `main.gd` parks for the player to take.
   It stands exactly on Mareš's spawn spot, `(hq.x + 8, AVENUE_Z + 2.5)`, although its comment
   says "the other side of the door". Whether his car lands on its roof or shoves it aside
   depends on tiny timing differences, so earlier tests in the process tip it.
3. Park the patrol car 18 m west of the door (`Main.PATROL_PARK_X`), clear of every story
   car on that kerb. Add a test that every story `spawn_car` stands more than 6 m from it;
   it fails on the old spot. (A first guess, clearing traffic off story spawn spots, was
   reverted: its own test showed a story car spawned on traffic only shoves it.)
4. Done when act three then act two passes, and the full suites are green.
