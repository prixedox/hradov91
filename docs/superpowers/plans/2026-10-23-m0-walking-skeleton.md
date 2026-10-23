# DEVADESÁTKY M0 — Walking Skeleton Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Walk around Sídliště Družba, a 1990s panel estate built entirely in code with procedural textures, in third person.

**Architecture:** Pure `RefCounted` classes hold everything testable without a scene: texture generation (`TexGen`), the estate layout as data (`EstateLayout`) and on-foot movement math (`FootMotor`). Scene-level builders turn the layout into meshes and colliders; a `CharacterBody3D` player reads input relative to a `SpringArm3D` follow camera. `main.gd` assembles world, environment, player and pause menu.

**Tech Stack:** Godot 4.7.2-stable (standard build), GDScript, GUT 9.7.1.

**Spec:** `docs/superpowers/specs/2026-10-23-devadesatky-design.md` · **Roadmap:** `docs/superpowers/plans/2026-10-23-devadesatky-roadmap.md`

## Global Constraints

- Godot `4.7.2-stable` at `~/.local/bin/godot`; GUT `v9.7.1` vendored at `addons/gut/` (copy from `../fps/addons/gut/`).
- `physics/common/physics_ticks_per_second = 60`; tests run with `--fixed-fps 60`.
- Units are metres. Gravity 19.6 m/s² (2 g, arcade feel). Player capsule height 1.8, radius 0.35. Walk 1.8 m/s, run 4.6 m/s, sprint 7.2 m/s, ground accel 30 m/s², ground decel 40 m/s², air control 0.3, jump speed 6.0 m/s.
- Collision layers: 1 `world`, 2 `bodies`, 3 `vehicles`, 4 `hitboxes` (bits 1, 2, 4, 8).
- Estate bounds: 400 × 400 m, origin at the south-west corner, Y up, ground at y = 0. Kerbs 0.12 m high. Panel floor height 2.8 m.
- **No asset files:** nothing under `assets/`; no `.png`, `.jpg`, `.glb`, `.obj`, `.wav`, `.ogg` anywhere in the repo except vendored GUT icons. All textures come from `TexGen`, all meshes from code.
- Textures are deterministic per `(kind, seed)` and 64–256 px; filtering `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`, repeat on.
- All names are fictional; no real brands, places or people (spec anti-goals).
- Fail loudly: validators return `""` or a message naming what failed, the input, and the fix. Callers `push_error` and abort.
- GUT fails a test on any `push_error`, engine error or warning (same as `fps`); deliberate errors are claimed with `assert_push_error`.
- Commit messages are plain prose with no Claude attribution or `Co-Authored-By` lines (user's global rule).

## Review Focus

1. **Kerbs and small steps** (0.12 m kerb, building entrance steps): the player must walk up them without jumping and never stick. Pinned in Task 6 (`test_walks_up_kerb`).
2. **Camera against walls**: when the player backs into a panel block the camera must not show the inside or the far side. Pinned in Task 7 (`test_camera_pulls_in_at_wall`).
3. **Map edges**: the player must not walk or jump off the 400 m estate into the void. Pinned in Task 5 (`test_boundary_blocks_player`).
4. **Window focus loss / Esc**: the game pauses, frees the mouse and stops the player moving. Pinned in Task 8 (`test_focus_loss_pauses`).
5. **Load cost of procedural textures**: identical `(kind, seed)` must be generated once, not per mesh. Pinned in Task 2 (`test_cache_returns_same_instance`).

## File Structure

```
project.godot                  # settings, layers, autoload
.gitignore                     # .godot/, *.import (none expected), export/
README.md                      # run/test, controls, pinned versions
addons/gut/                    # vendored GUT 9.7.1
tools/test.sh                  # import + run a GUT dir headless (port of ../fps/tools/test.sh, --fixed-fps 60)
scenes/main.tscn               # Node3D root + main.gd
scripts/
  main.gd                      # builds environment, world, player, camera, pause menu
  core/input_setup.gd          # autoload: registers input actions on physical keys
  core/layers.gd               # Layers: collision bit constants
  gfx/tex_gen.gd               # TexGen: pure procedural Image generators
  gfx/tex_cache.gd             # TexCache: (kind, seed) -> ImageTexture / StandardMaterial3D
  world/estate_layout.gd       # EstateLayout: blocks, roads, props, spawn, as data + validate()
  world/estate_druzba.gd       # EstateDruzba: the concrete Sídliště Družba layout
  world/mesh_kit.gd            # MeshKit: box/prism ArrayMesh helpers with UV scaling + vertex AO
  world/building_builder.gd    # BuildingBuilder: panel blocks, shops, garages, chimney
  world/ground_builder.gd      # GroundBuilder: grass, roads, kerbs, paths, parking, tram track
  world/prop_builder.gd        # PropBuilder: climbing frame, carpet beater, bench, lamp, tree, kiosk
  world/world_builder.gd       # WorldBuilder: layout -> Node3D (calls the three builders + boundary)
  actor/foot_motor.gd          # FootMotor: pure on-foot velocity math
  actor/player.gd              # Player: CharacterBody3D + body mesh, reads input
  actor/body_mesh.gd           # BodyMesh: low-poly person from boxes, tracksuit texture
  camera/follow_camera.gd      # FollowCamera: yaw/pitch pivot + SpringArm3D + Camera3D
  ui/pause_menu.gd             # PauseMenu: Esc / focus loss, resume / quit
tests/
  unit/test_tex_gen.gd
  unit/test_tex_cache.gd
  unit/test_estate_layout.gd
  unit/test_foot_motor.gd
  integration/test_world.gd
  integration/test_player.gd
  integration/test_camera.gd
  integration/test_main.gd
```

---

### Task 1: Project scaffold and test harness

**Files:**
- Create: `project.godot`, `.gitignore`, `README.md`, `tools/test.sh`, `addons/gut/` (copy), `scripts/core/layers.gd`, `scripts/core/input_setup.gd`, `scenes/main.tscn`, `scripts/main.gd` (empty `Node3D` script for now)
- Test: `tests/unit/test_smoke.gd`

**Interfaces:**
- Produces: `Layers.WORLD = 1`, `Layers.BODIES = 2`, `Layers.VEHICLES = 4`, `Layers.HITBOXES = 8`. Input actions `move_forward/back/left/right` (W/S/A/D), `sprint` (Shift), `walk` (Alt), `jump` (Space), `pause` (Esc), registered on physical keys by the `InputSetup` autoload.

- [ ] **Step 1:** Write `tests/unit/test_smoke.gd`: `test_layers_are_distinct_bits` asserts the four constants are 1, 2, 4, 8; `test_input_actions_exist` asserts `InputMap.has_action(a)` for every action above.
- [ ] **Step 2:** Run `tools/test.sh` — expected FAIL (no `Layers`, no actions). Write `tools/test.sh` first by copying `../fps/tools/test.sh` and changing `--fixed-fps 64` to `60`.
- [ ] **Step 3:** Create `project.godot` (name "Devadesatky", main scene, autoload `InputSetup`, layer names, physics ticks 60, physics interpolation on, window 1600×900), `layers.gd`, `input_setup.gd`, `main.tscn`.
- [ ] **Step 4:** Run `tools/test.sh` — expected PASS, 2 tests.
- [ ] **Step 5:** Commit "Scaffold the Godot project with a headless GUT harness".

### Task 2: Procedural textures and cache

**Files:**
- Create: `scripts/gfx/tex_gen.gd`, `scripts/gfx/tex_cache.gd`
- Test: `tests/unit/test_tex_gen.gd`, `tests/unit/test_tex_cache.gd`

**Interfaces:**
- Produces: static `TexGen.make(kind: StringName, seed: int) -> Image` for kinds `&"panel_facade"` (256×256, one tile = 2 floors × 2 window bays: grey slab grid, dark window rectangles with random curtain colour, balcony bands, rust/water streaks), `&"panel_side"` (blank gable wall with slab joints), `&"asphalt"`, `&"pavement"` (square tiles), `&"concrete"`, `&"grass"`, `&"brick"`, `&"garage_door"` (ribbed, painted, rusty), `&"tracksuit"` (base colour + stripes), `&"bark"`, `&"leaves"`, `&"shop_sign"` (seed picks one of `["VEČERKA", "TRAFIKA", "NONSTOP", "HERNA"]`, drawn as blocky pixel letters). Unknown kind → `push_error("TexGen.make: unknown kind '<kind>', expected one of <list>")` and return `null`.
- Produces: `TexCache.texture(kind: StringName, seed: int) -> ImageTexture` and `TexCache.material(kind: StringName, seed: int, uv_scale: Vector3 = Vector3.ONE) -> StandardMaterial3D` (vertex colour as albedo multiply on, roughness 0.9). Static dictionaries; `TexCache.generated_count() -> int` and `TexCache.clear()` for tests.

- [ ] **Step 1:** Write `test_tex_gen.gd`:
  - `test_same_seed_same_pixels`: for every kind, `make(k, 7).get_data() == make(k, 7).get_data()`.
  - `test_different_seed_differs`: `make(&"panel_facade", 1).get_data() != make(&"panel_facade", 2).get_data()`.
  - `test_sizes_in_range`: every image is square, width in [64, 256], power of two.
  - `test_facade_has_dark_windows`: mean luminance of the window rectangle at a known position (computed from the same layout constants the generator exports, `TexGen.FACADE_WINDOW_RECT`) is below 0.35, and the slab area above it is above 0.45.
  - `test_unknown_kind_errors`: `assert_null(TexGen.make(&"nope", 0))` and `assert_push_error("unknown kind 'nope'")`.
- [ ] **Step 2:** Run `tools/test.sh` — expected FAIL.
- [ ] **Step 3:** Implement `TexGen` with a `RandomNumberGenerator` seeded per call (`rng.seed = hash([kind, seed])`) and `Image.create(...)`/`set_pixel`/`fill_rect`; value-noise helper for grain and stains; generate mipmaps.
- [ ] **Step 4:** Write `test_tex_cache.gd`: `test_cache_returns_same_instance` (two `texture(&"asphalt", 3)` calls return the identical object and `generated_count()` is 1); `test_material_uses_texture` (albedo texture is the cached one, `uv1_scale` equals the passed scale).
- [ ] **Step 5:** Implement `TexCache`; run `tools/test.sh` — expected PASS.
- [ ] **Step 6:** Commit "Generate all surface textures procedurally and cache them by kind and seed".

### Task 3: Estate layout as data, with validation

**Files:**
- Create: `scripts/world/estate_layout.gd`, `scripts/world/estate_druzba.gd`
- Test: `tests/unit/test_estate_layout.gd`

**Interfaces:**
- Produces: `EstateLayout` with `size: Vector2` (400, 400), `blocks: Array[Dictionary]` (`{rect: Rect2, floors: int, entrances: int, seed: int}`, rect in XZ metres), `buildings: Array[Dictionary]` (`{kind: StringName, rect: Rect2, height: float, seed: int}` for `&"shop"`, `&"pub"`, `&"herna"`, `&"boiler_house"`, `&"garage_row"`), `roads: Array[Dictionary]` (`{from: Vector2, to: Vector2, width: float}`, axis-aligned), `paths` (same shape, pavements/footpaths), `parking: Array[Rect2]`, `props: Array[Dictionary]` (`{kind: StringName, pos: Vector2, rot: float, seed: int}` for `&"climbing_frame"`, `&"carpet_beater"`, `&"bench"`, `&"lamp"`, `&"tree"`, `&"kiosk"`, `&"tram_stop"`), `tram_track: Dictionary` (`{from, to}`), `spawn: Vector3`, `chimney: Vector2`.
- Produces: `EstateLayout.validate() -> String` — checks: every footprint inside `size` with a 4 m margin; no block/building overlaps another or any road (roads tested as `Rect2` grown by half-width + 1 m); every prop outside every footprint and road; `spawn` outside footprints and roads; floors in [4, 13]. Message names the offending item by index and kind.
- Produces: `static EstateDruzba.build() -> EstateLayout` — a ring road around the estate, two inner service roads, 5 blocks (two long 12-floor slabs, two 8-floor, one 13-floor point block), the shop, pub, herna and kiosk near the tram stop on the ring road, a 12-unit garage row on the north, the boiler house with chimney in the middle, a playground with 2 climbing frames, 3 carpet beaters, benches, ~60 trees, lamps every 30 m along roads, 3 parking lots. Spawn next to the entrance of block 0 (the player's home).

- [ ] **Step 1:** Write tests: `test_druzba_validates` (`EstateDruzba.build().validate() == ""`); `test_overlap_detected` (two overlapping blocks → message contains `"block 1 overlaps block 0"`); `test_block_on_road_detected`; `test_outside_bounds_detected`; `test_prop_inside_building_detected`; `test_floors_out_of_range_detected`; `test_druzba_has_required_places` (exactly one of each of shop/pub/herna/boiler_house, ≥ 1 garage_row, kiosk and tram_stop props, ≥ 40 trees).
- [ ] **Step 2:** Run — expected FAIL.
- [ ] **Step 3:** Implement `EstateLayout` and `EstateDruzba`.
- [ ] **Step 4:** Run — expected PASS.
- [ ] **Step 5:** Commit "Describe Sídliště Družba as validated layout data".

### Task 4: Mesh kit and building builder

**Files:**
- Create: `scripts/world/mesh_kit.gd`, `scripts/world/building_builder.gd`
- Test: `tests/integration/test_world.gd` (first tests)

**Interfaces:**
- Produces: `MeshKit.box(size: Vector3, uv_per_metre: Vector2, ao: bool = true) -> ArrayMesh` — UVs in world metres × `uv_per_metre` so textures tile at a fixed physical size; when `ao`, bottom vertices get colour 0.6, top 1.0. `MeshKit.prism(...)` is not needed in M0 (YAGNI).
- Produces: `BuildingBuilder.block(spec: Dictionary) -> StaticBody3D` — box mesh `rect.size × floors * 2.8`, `panel_facade` material on long faces with UV scale so one tile = 2 floors × 2 bays (bay 3.6 m), `panel_side` on gables, flat roof with a parapet and a lift-motor box, entrance canopies (one per `entrances`), `BoxShape3D` collider on layer `WORLD`. `BuildingBuilder.building(spec: Dictionary) -> StaticBody3D` for the small kinds (shop/pub/herna get a `shop_sign` quad over the door; `garage_row` gets `garage_door` faces; `boiler_house` gets a 40 m cylinder chimney at `layout.chimney`).

- [ ] **Step 1:** Write `test_block_dimensions` (built block's AABB height = floors × 2.8 ± 0.5, footprint matches rect) and `test_block_collides` (a ray from 50 m above the block's centre hits at y ≈ roof height on layer 1).
- [ ] **Step 2:** Run — FAIL. Step 3: implement. Step 4: run — PASS.
- [ ] **Step 5:** Commit "Build panel blocks and small buildings from code".

### Task 5: Ground, props, boundary and WorldBuilder

**Files:**
- Create: `scripts/world/ground_builder.gd`, `scripts/world/prop_builder.gd`, `scripts/world/world_builder.gd`
- Modify: `tests/integration/test_world.gd`

**Interfaces:**
- Consumes: `EstateLayout`, `BuildingBuilder`, `MeshKit`, `TexCache`.
- Produces: `WorldBuilder.build(layout: EstateLayout) -> Node3D` — calls `layout.validate()` and `push_error`s + returns `null` on a non-empty message; children `Ground`, `Buildings`, `Props`, `Boundary`. Ground: one grass plane collider, roads as `asphalt` slabs at y = 0, pavements as `pavement` slabs raised 0.12 m with a 0.12 m kerb collider (box), parking `asphalt`, tram track as two rail boxes on a `concrete` bed. Props: low-poly meshes from boxes/cylinders; trees = bark cylinder + 2–3 `leaves` low-poly spheres, colliders only on trunks, frames, lamps and kiosk. Boundary: four invisible `StaticBody3D` walls 30 m high at the bounds.

- [ ] **Step 1:** Add `test_druzba_builds` (`WorldBuilder.build(EstateDruzba.build())` is non-null, has ≥ 5 `StaticBody3D` blocks under `Buildings`); `test_invalid_layout_fails_loudly` (overlapping layout → null + `assert_push_error("overlaps")`); `test_ground_under_spawn` (ray down from spawn + 2 m hits within 0.3 m of spawn.y); `test_boundary_blocks_player` (a `CharacterBody3D` capsule placed 2 m inside the west edge moving west at 7.2 m/s for 2 s ends with x ≥ 0).
- [ ] **Step 2:** Run — FAIL. Step 3: implement. Step 4: run — PASS.
- [ ] **Step 5:** Commit "Lay out ground, kerbs, props and map bounds for the estate".

### Task 6: On-foot movement and the player

**Files:**
- Create: `scripts/actor/foot_motor.gd`, `scripts/actor/body_mesh.gd`, `scripts/actor/player.gd`
- Test: `tests/unit/test_foot_motor.gd`, `tests/integration/test_player.gd`

**Interfaces:**
- Produces: `FootMotor.step(vel: Vector3, wish_dir: Vector3, gait: int, on_floor: bool, jump: bool, dt: float) -> Vector3` with `FootMotor.Gait { WALK, RUN, SPRINT }` and the constants from Global Constraints. Horizontal velocity moves toward `wish_dir * speed(gait)` at accel (or decel when `wish_dir` is zero); in the air, accel × 0.3; gravity always; `jump` only when `on_floor` sets `vel.y = 6.0`.
- Produces: `Player` (`CharacterBody3D`, layer `BODIES`, mask `WORLD`), `@export var camera_yaw_source: Node3D`, `func set_input_enabled(on: bool)`, `floor_snap_length = 0.3`, `floor_max_angle = 50°`. Input: wish direction from move actions rotated by the camera yaw; gait RUN by default, `sprint` → SPRINT, `walk` → WALK. Body turns smoothly to face movement. Step-up: before `move_and_slide`, if a forward `test_move` is blocked and the same move from 0.35 m higher is free, raise the body 0.35 m and let floor snap settle it. `BodyMesh.build(seed: int) -> Node3D`: head, torso, arms, legs from boxes; `tracksuit` material; a simple procedural walk swing driven by `set_speed(m_s: float)`.

- [ ] **Step 1:** Unit tests: `test_reaches_run_speed` (from rest, 60 steps of 1/60 s toward +X → horizontal speed 4.6 ± 0.05); `test_stops_when_no_input` (from 4.6 m/s, 30 steps → 0); `test_sprint_faster_than_run`; `test_jump_only_on_floor`; `test_air_control_reduced` (velocity change in air ≈ 0.3× ground).
- [ ] **Step 2:** Run — FAIL. Step 3: implement `FootMotor`. Step 4: run — PASS.
- [ ] **Step 5:** Integration tests (world from `EstateDruzba`, player at spawn, input faked via `Input.action_press`): `test_walks_forward` (2 s of `move_forward` → moved ≥ 7 m); `test_walks_up_kerb` (player 1 m from a kerb, walk into it 1.5 s → y ≥ 0.1 and horizontal progress ≥ 2 m); `test_cannot_enter_block` (walk into a block wall 3 s → stays outside its rect); `test_stays_on_ground` (60 s random walk with sprint and jumps → y never below -0.5).
- [ ] **Step 6:** Run — FAIL. Step 7: implement `Player` and `BodyMesh`. Step 8: run — PASS.
- [ ] **Step 9:** Commit "Add a third-person player that walks, runs, sprints, jumps and climbs kerbs".

### Task 7: Follow camera

**Files:**
- Create: `scripts/camera/follow_camera.gd`
- Test: `tests/integration/test_camera.gd`

**Interfaces:**
- Produces: `FollowCamera` (`Node3D`) with `func follow(target: Node3D)`, `yaw: float`, `pitch: float` (clamped −60°..+35°), mouse look `relative × 0.0025 × sensitivity` radians, a `SpringArm3D` length 4.5 m at 1.6 m above the target, collision mask `WORLD`, sphere shape radius 0.25, a `Camera3D` with vertical FOV 70°. Position follows the target with smoothing `1 - exp(-12 dt)`. `Player.camera_yaw_source` is the camera's yaw pivot.

- [ ] **Step 1:** Write `test_camera_pulls_in_at_wall` (player 1 m in front of a block wall, camera yaw pointing the arm into the wall → camera distance to player < 1.5 m and the camera point is outside the block rect); `test_pitch_clamped` (feed huge mouse motion → pitch within limits); `test_move_relative_to_camera` (camera yaw 90°, press forward 1 s → player moved along the camera's forward vector).
- [ ] **Step 2:** Run — FAIL. Step 3: implement. Step 4: run — PASS.
- [ ] **Step 5:** Commit "Follow the player with a wall-aware spring-arm camera".

### Task 8: Main scene, environment and pause

**Files:**
- Modify: `scripts/main.gd`, `scenes/main.tscn`
- Create: `scripts/ui/pause_menu.gd`
- Test: `tests/integration/test_main.gd`

**Interfaces:**
- Consumes: everything above.
- Produces: `main.gd` builds: `WorldEnvironment` (`ProceduralSkyMaterial` hazy late-afternoon, sky top `#7d93a8`, horizon `#c9c2b0`, depth fog density 0.004 tinted grey-brown), a `DirectionalLight3D` sun at 35° elevation with shadows, `WorldBuilder.build(EstateDruzba.build())`, the `Player` at `layout.spawn`, the `FollowCamera`, the `PauseMenu`. Mouse captured on start and on click. `PauseMenu`: `pause` action or `NOTIFICATION_APPLICATION_FOCUS_OUT` → `get_tree().paused = true`, mouse visible, Resume / Quit buttons; resume recaptures the mouse.

- [ ] **Step 1:** Write `test_main_boots` (instantiate `main.tscn`, wait 1 simulated s, no errors, player within 0.5 m of spawn); `test_focus_loss_pauses` (send focus-out notification → tree paused, player position unchanged after 1 s of `move_forward`); `test_resume_unpauses`; `test_soak_walk` (scripted 120 s wander alternating directions, sprint and jumps → player never below y = −0.5, never outside bounds, no errors).
- [ ] **Step 2:** Run `tools/test.sh res://tests/integration` — FAIL. Step 3: implement. Step 4: run unit + integration — PASS.
- [ ] **Step 5:** Manual check: run `godot --path .`, walk the estate, take 3 screenshots (F12 bound in `main.gd` to `get_viewport().get_texture().get_image().save_png("user://shot_N.png")`) of the blocks, the playground and the shops. Look at them; fix anything that does not read as a 1990s panel estate.
- [ ] **Step 6:** README: run/test commands, controls, pinned versions, "no asset files" rule. Commit "Assemble the estate, environment, player, camera and pause menu".

## M0 exit gate

All unit and integration tests green; the manual walk shows no clipping, falling out or sticking; the user has walked the estate.
