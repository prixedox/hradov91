# HRADOV '91: task list

Open work as of 2026-11-23, grouped into big areas, each broken down into small, single-commit
tasks. Within an area the tasks are roughly in priority order. The campaign loop picks from
here; `campaign-loop.md` remains the log of what was done. Tick a box when its commit lands. Each
area has a detailed plan (linked in the table) with the steps, files, tests and open
questions for every task.

## Overview

Since 2026-11-28 the areas below are worked in the order set by the full-scale plan,
[full-scale](2026-11-28-full-scale.md), which grows the game toward a large open world.


| # | Area | Why it matters | Size | Plan |
|---|---|---|---|---|
| A | Stability and test health | A flaky soak hides real regressions | small | [a-stability](2026-11-23-a-stability.md) |
| B | Gates only Martin can close | Phase 1 and M6 stay formally open until played | Martin's time | [b-gates](2026-11-23-b-gates.md) |
| C | Wire up what the engine already gives | Features are built but not reachable in the game | small | [c-engine-wiring](2026-11-23-c-engine-wiring.md) |
| D | A living city | The research's top theme: the world reacts and goes on without you | medium | [d-living-city](2026-11-23-d-living-city.md) |
| E | Story and missions | 14 missions are playable; pacing and replay value are next | medium | [e-story](2026-11-23-e-story.md) |
| F | Economy and things to buy | Money piles up with little to spend it on | medium | [f-economy](2026-11-23-f-economy.md) |
| G | Sound | Cheap wins in feel | small | [g-sound](2026-11-23-g-sound.md) |
| H | Look and performance | M6 frame-rate gate missed on the laptop | medium | [h-look-performance](2026-11-23-h-look-performance.md) |
| I | Phase 3: the bigger map | Countryside, border, new vehicles, gangs | large | [i-bigger-map](2026-11-23-i-bigger-map.md) |

## A. Stability and test health

- [x] Trace the intermittent soak stall: about 1 run in 6, a traffic car stands still 31 s,
      blocked by nothing, about 480 s in. Catch it with the DBG soak (holding,
      right-of-way, yield, passing) and fix the cause, in the engine if it is traffic.
- [x] Silence the headless `Parameter "material" is null` noise from GUT autofree in the car
      tests (19 per run): find which material the dummy renderer is asked about.
- [x] Fix the 13 orphan nodes in `test_title_screen.gd` (a VBoxContainer or GridContainer is
      left behind per test).
- [x] Audit all Czech lines (remarks, chats, story, radio, HUD) for real people, brands and
      events, under the "everything fictional" rule. The remarks were fixed on 2026-11-23.
- [x] Camera slips under shop awnings, which have no collision (known since 2026-10-29).
- [x] `Player.teleport()` resumed after the player is freed at the end of
      `test_respawn_loads_home_first` (found 2026-11-23).
- [x] Orphans left by `test_unload_then_reload_same_nodes` (5143) and
      `test_an_ally_rides_along_and_gets_out` (1) (found 2026-11-23).
- [x] `test_story_act_two.gd` fails when act three's tests ran first in the same process
      (found 2026-11-24).

## B. Gates only Martin can close

- [ ] Play the game for 30 minutes and say whether it is a fun toy (Phase 1 exit gate).
- [ ] Walk and drive Družba and confirm that nothing visibly changes except far blocks
      crossfading (M6 exit gate).
- [ ] Try first person (V) with guns, aiming and a cutscene, and say whether it should be
      the default view.

## C. Wire up what the engine already gives

- [x] A graphics quality option (`Settings.quality`, `GraphicsQuality.apply`) in the pause menu
      settings, saved in `settings.cfg`.
- [x] Show the problems list from `Settings` (bad or missing values) once at boot.
- [x] ~~Lock-on aiming (`FollowCamera.lock_on`) for the pistols~~: skipped 2026-11-28, no gamepad
      support; forced lock-on on a mouse is disliked. Revisit with gamepad support.
- [x] ~~Use `FollowCamera.chase` for the vigilante and police-chase street events~~: dropped
      2026-11-28, the render check read no better than the plain car camera.
- [ ] (Deferred to G, per its plan) Register Hradov's own sounds and textures with the new `SoundBank`, `Sfx` and
      `TexCache` registries instead of the engine's defaults, where the game adds any.
- [ ] (Waiting on the engine) Once engine-9b turns outfits into a registry, revisit the clothes shop (see F).

## D. A living city

- [x] Passers-by remember Pavel: whoever he hit or robbed recognises him for a while (a
      line, crossing the street, calling the police).
- [ ] Witnesses: a crime seen by a passer-by is reported after a delay, unless Pavel stops
      them.
- [ ] More chats (12+ exchanges), some tied to the clock (morning queue for rolls, evening
      pub talk) and the weather.
- [ ] Daily routines: people head to the tram stop in the morning and the pub at night, and
      the streets empty after midnight.
- [ ] Rain: people open umbrellas or hurry; fewer on the streets.
- [ ] Street events: a flat tyre (a jack and a driver), a shoplifter running from the
      Večerka, a road-rage fight between two drivers.
- [ ] Police respond to street events on their own if Pavel ignores them (a patrol arrives
      at a brawl).

## E. Story and missions

- [ ] Playthrough pass for pacing: time each mission, list the ones over 8 minutes or with
      long drives, and shorten them.
- [ ] Difficulty pass: note how many attempts each mission takes in the playthrough test and
      soften the spikes.
- [ ] Mid-mission checkpoints for the longest missions (retry from the last stage).
- [ ] Optional side objectives (a bonus for no wanted stars, or for a clean car) with a
      score on the chapter card.
- [ ] Side missions from story characters between chapters (Brko's errands, Lenka's
      favours), unlocked by progress.
- [ ] Post-game: something to do after KONEC (the businesses grow; racketeer crews return).

## F. Economy and things to buy

- [ ] The clothes shop (blocked: outfits share the face's seed; wait for the outfit registry).
- [ ] The businesses can be robbed by racketeers unless Pavel defends them: a reason to
      come back.
- [ ] Buy a garage: keep one car of your own that survives saving.
- [ ] Upgrades at the paint shop: armour plating, a faster engine.
- [ ] A money sink with a payoff: bribe the police to drop a star.

## G. Sound

- [ ] Doppler on passing cars and the siren.
- [ ] Spoken grunts and short barks for remarks and chats (synthesised, no files), so they
      are heard, not only read.
- [ ] Footsteps that change with the surface (cobbles, grass, metal in the steelworks).
- [ ] More radio: a third station (talk, news of the privatisation), and news that
      reacts to what Pavel did.

## H. Look and performance

- [ ] Re-run the M6 bench on a cool machine and decide the frame-rate gate.
- [x] Use the graphics quality setting (C) to drop shadows and far detail on weak GPUs: the
      first boot probes the machine and picks the level (2026-11-28).
- [ ] Graphics pass on the industrial zone (the steelworks at night, sparks, the furnace
      glow).
- [ ] Remark labels: scale them with distance so far ones stay legible, or fade them out.

## I. Phase 3: the bigger map

- [ ] Design note: the countryside ring and the border crossing, the size (about 6 × 6 km)
      and what is in it.
- [ ] Streaming actors (pedestrians, traffic, police) by cell, needed once the map passes
      about 1 km per district.
- [ ] Motorbikes (a fictional 1950s-style "Pérák"), then trucks.
- [ ] The river and boats.
- [ ] Gang territories with fictional crews (local racketeers, a post-Soviet crew, a
      Balkan crew) and gang wars.
- [x] Weapons past twelve, toward a roster of 30 (2026-11-28).
