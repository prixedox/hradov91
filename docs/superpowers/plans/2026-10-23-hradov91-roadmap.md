# HRADOV '91 Roadmap (master plan)

> **For agentic workers:** this is the milestone roadmap. Each milestone gets its own detailed
> plan at `docs/superpowers/plans/YYYY-MM-DD-mN-<name>.md`, written just before it starts
> (superpowers:writing-plans, from the spec section cited). Do not start M(n+1) before M(n)'s
> exit gate passes. M0's detailed plan is `2026-10-23-m0-walking-skeleton.md`.

**Spec:** `docs/superpowers/specs/2026-10-23-hradov91-design.md`

## Phase 1 — Sídliště Družba vertical slice (the first prototype)

**Status:** M0–M5 built and all tests green. Phase 1 closes when the user has played the M5
slice for 30 minutes and calls it a fun toy.

| # | Milestone | Delivers | Exit gate |
|---|---|---|---|
| M0 | Walking skeleton | Godot project, test harness, procedural texture library, the estate built in code (blocks, roads, garages, playground, shops, chimney, trees), third-person on-foot player, follow camera, pause | Walk the whole estate without clipping, falling out or getting stuck; all tests green; the user has walked it and says the place reads as a 1990s estate |
| M1 | Cars | Three fictional period cars built in code (rear-engine sedan "Lidovka", boxy hatchback "Hranatka", two-stroke "Dvoutaktka"), `VehicleBody3D` arcade handling, enter/steal/exit, chase camera, parked cars around the estate, simple damage (smoke, then wreck) | Drive every road; cars never tunnel through kerbs or buildings; enter/exit from both sides works |
| M2 | Life | Pedestrians on pavement waypoints (procedural tracksuits, coats, mullets), ambient traffic on a lane graph that stops for obstacles, the player can be pulled out of / pull NPCs out of cars | 10-minute headless soak: no stuck traffic jam lasting > 30 s, no NPC leaves the walkable area |
| M3 | Combat | Fists, baseball bat, "Pistole 75" (fictional service pistol); health and armour; NPC flee/fight reactions; death and respawn at the player's flat with a money penalty | Melee and pistol hit-registration tests green; respawn always lands at home with clean state |
| M4 | Police | Wanted level 1–2 stars from crimes (assault, car theft, shooting, killing); white-and-green police cars dispatched from the edge; officers chase on foot and arrest/shoot; stars decay out of sight | Soak: police reach the player at any point of the map within 60 s; escaping line-of-sight clears 1 star in 30 s |
| M5 | Slice polish | Day/night cycle with lit windows, HUD (health, armour, money, wanted stars, weapon/ammo, clock), minimap from the layout data, save/load at home, settings (mouse sensitivity; **ruling:** volume is out of scope until the game has audio. Audio has since been added, with a master volume slider) | The user plays 30 minutes and calls it a fun toy |

## Phase 2 — The city opens up

- **M6 World streaming:** chunked world (256 m cells), load/unload by distance, LOD meshes and
  impostors for far blocks. Must land before the second district.
  - **Status:** built on branch `m6-streaming` (plan `2026-10-28-m6-streaming.md`), all unit and
    integration tests green. Stills at noon and night checked: impostors read as blocks and keep
    their lit windows, the 250 m crossfade does not pop.
  - **Bench (Intel UHD 620, 1600 × 900, mains power):** 1 × 1 about 54 fps, 3 × 3 about 44 fps
    (82 %), worst frame after the first second 47–54 ms. The gate (90 %, no frame over 50 ms) is
    not met; the laptop throttles at 75–90 °C and runs swing by up to 2×. **Ruling (user):** frame
    rate is set aside for now; revisit on a quiet, cool machine.
  - **Bench 2026-11-28 (whole city, other sessions loading the CPU, 77 °C):** LOW 27 fps,
    539 draw calls; MEDIUM 15 fps, 1210; HIGH 11 fps, 1359. Shadows more than double the draw
    calls. The fps figures are pessimistic; the cool-machine run is still owed. Each cell
    now has a budget (`FrameBudget`, a test checks every cell) and the first boot picks
    the quality level from a 3-second probe.
  - **Rulings:** ground stays one node per district; cars, pickups, pedestrians, traffic and
    police stay global, and streaming actors moves to M7 if districts together pass about 1 km.
  - **Exit gate still open:** the user walks and drives Družba with no visible change except
    far blocks crossfading.
- **M7 Second and third districts:** the old town (cobbles, tram lines, baroque fronts made
  procedurally) and the industrial zone (steelworks, rail yard).
- **M8 Weapons ×12:** knife, crowbar, sawn-off shotgun, "Vosa" (fictional machine pistol),
  "Samopal 58" (fictional assault rifle), Soviet-style pistol and rifle variants, Molotov,
  hand grenade. A data-driven weapon table so the roster scales to 30+.
  - **Status:** twelve built on branch `campaign`: fists, knife, bat, crowbar, Pistole P91, Pistole Sokol, the sawn-off,
    the Vosa, the Samopal 58, the Opakovačka bolt-action rifle, the Molotov (zápalná láhev)
    and the grenade. Keys 1–6 pick a weapon group, so the roster can grow past nine.
- **M9 Economy and shops:** money from street jobs, a gun dealer in a garage, corner shop food
  (health), clothes shop, a mechanic (respray loses the stars, as in the genre).
  - **Status:** built on branch `campaign`, except the clothes shop:
    - taxi fares from the station rank;
    - the gun dealer by the Družba garages;
    - the Večerka snack window;
    - Bureš's paint shop;
    - racketeer crews to fight for their takings at three spots;
    - vigilante chases in a stolen patrol car;
    - four stunt-jump ramps.

## Phase 3 — Toward full scale

- The whole of Hradov plus countryside and the border (target about 6 × 6 km), trains and trams,
  boats on the river, weather, a procedural radio, gang territories (fictional gangs: local
  racketeers, a post-Soviet crew, a Balkan crew), the 30+ weapon roster, motorbikes and trucks.
- Story and missions come after free roam feels complete, through a separate design.
