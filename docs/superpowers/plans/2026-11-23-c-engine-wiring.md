# C. Wire up what the engine already gives: detailed plan

**Goal:** every engine feature pulled since 2026-11-23 that makes sense for Hradov is
reachable in the game. Area C in `tasks.md`. Engine code stays untouched here; anything
missing goes to engine-9b.

## C1. Graphics quality in the pause menu

The engine has `Settings.quality` (`Quality.LOW`/`MEDIUM`/`HIGH`, read and written by
`Settings.load`/`save`) and `GraphicsQuality.apply(quality, viewport, environment, sun)`
with the presets in `GraphicsQuality.LEVELS`.

1. `pause_menu.gd`: add an "Obraz" row with an OptionButton (Nízká / Střední / Vysoká),
   next to the fullscreen toggle. Copy how `_fullscreen` is built and saved.
2. On change, set `_settings.quality`, call `GraphicsQuality.apply` with the main viewport,
   the WorldEnvironment's environment and the sun, then save as the other rows do.
3. `main.gd`: apply the loaded quality once at boot, after the environment and sun exist.
   The pause menu needs the environment and sun handed to its `setup`, or a callable from
   main that does the apply.
4. Test: set LOW through the menu, check that the sun's shadow is off (or whatever LOW sets
   in `LEVELS`) and that `settings.cfg` says LOW, then reload.
5. Render-check LOW and HIGH side by side.

## C2. Settings problems at boot

`Settings.problems` lists the values in `settings.cfg` that were bad or missing and were
kept at their defaults.

1. After `settings.load`, if `problems` is not empty, show one HUD message: "Nastavení:
   některé hodnoty byly neplatné, použity výchozí." Also `push_warning` each problem with its
   key, for whoever reads the log.
2. Test: write a settings file with a bad sensitivity, boot, and check the message and that
   the default is used.

## C3. Lock-on aiming

The camera has `FollowCamera.lock_on(target)` and `release_lock()`.

1. When RMB aims a hitscan weapon, find the nearest hostile that is alive, visible and
   within 25 m, in a 20° cone round the view. Hostiles are officers when wanted, armed
   mission actors, and anyone fighting Pavel. Call `lock_on`.
2. Release on RMB up, or when the target dies or leaves the cone.
3. A tap of Tab while aiming moves the lock to the next target.
4. Tests:
   - aim near an armed actor and check the camera locks on;
   - kill the target and check the lock is released;
   - an innocent passer-by is never locked.
5. Watch the research angle: players in the genre like lock-on for gamepads and dislike it
   when it is forced on a mouse. Make it a setting (on by default only on a gamepad), or
   skip it if there is no gamepad support.

**Outcome (2026-11-28):** skipped. Hradov has no gamepad support, so step 5 applies.

## C4. The chase camera for events

The camera has `FollowCamera.chase(vehicle, height, arm_length)`.

1. Try it in the police-chase street event and the vigilante jobs: while Pavel drives
   during them, frame wider (higher, longer arm).
2. Keep it only if a render check reads better. Otherwise drop the task and note why.

**Outcome (2026-11-28):** dropped. Wider framing shrank the chased cars and read no
better; `chase` also takes mouse look away.

## C5. Registries

The engine has `Sfx.register` and `Sfx.register_footing`, plus `SoundBank`, `TexCache` and
`CarSpecs` register functions.

1. List the sounds and textures that are Hradov's own (the car radio stations, the
   till sound, the story stings) and are now built into the engine's tables, if any.
2. Move each to a `register` call at boot in the game. The engine keeps only generic
   content.
3. This is mostly a tidy-up. Do it only when a G (sound) task touches those files anyway.

## C6. Outfits registry and the clothes shop

The engine will make outfits a registry. When the engine pull lands, see F1.
