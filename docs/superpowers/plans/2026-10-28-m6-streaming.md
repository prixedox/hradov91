# HRADOV '91 M6 — World Streaming Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The world is cut into 256 m cells. Cells near the player are built, and cells far from the player are freed. Far panel blocks are drawn as cheap impostors, and small props fade out with distance. The second district (M7) can then be added without the whole city being built at boot.

**Architecture:**
- `WorldCells` is pure. It maps XZ points to cells, measures how far a cell is from the player, and indexes a layout's blocks, buildings and props by cell.
- `WorldBuilder.build_cell(layout, cell)` builds the static detail whose anchor lies in one cell. `WorldBuilder.build_streamed(layout)` builds everything that stays loaded: ground, boundary, cars, pickups, and a `Far` layer of block impostors. The streamer goes beside them.
- `WorldStreamer` (a `Node`) loads and frees cells around a target. It builds item by item under a per-frame time budget, so loading never hitches.
- `WorldBuilder.build(layout)` stays as it is, building the whole world at once, for tests and tools.
- Distance detail uses Godot's `visibility_range_*` on `GeometryInstance3D`, with no generated mesh LODs. The boxes are already low-poly, so the saving comes from hiding detail, not from simplifying it.

**Tech Stack:** Godot 4.7.2-stable, GDScript, GUT 9.7.1.

**Spec:** `docs/superpowers/specs/2026-10-23-hradov91-design.md` ("world streaming for scale"; "Left to the builder: the point at which world streaming must be introduced, no later than the second district") · **Roadmap:** `docs/superpowers/plans/2026-10-23-hradov91-roadmap.md` (M6 row)

## Global Constraints

- All of M0–M5's constraints still hold, including no asset files and simulated physics time in tests.
- **Cells**
  - Cells are 256 m squares in layout XZ metres, and cell `(0, 0)` covers `[0, 256) × [0, 256)`. Cells outside the layout's `size` are never produced.
  - A block, building or prop belongs to the cell that holds its anchor. For a block or building the anchor is `rect.get_center()`; for a prop it is `pos`.
  - Node names keep the global layout index (`Block3`, `Tree17`, and so on), so a reloaded cell has the same names.
- **Distances** are measured on the ground plane (XZ), from the streaming target to the nearest point of a cell's rect.
  - `LOAD_RADIUS` is 300 m: cells within it are wanted.
  - `UNLOAD_RADIUS` is 360 m: cells beyond it are freed. Between the two, a cell keeps its state, which gives hysteresis.
  - `BUILD_BUDGET_USEC` is 3000: queued items are built until 3 ms of a physics frame has gone. At least one item is always built per frame, so a slow item cannot stall the queue.
- **Detail ranges** are measured from the camera by Godot, and all fades use `VISIBILITY_RANGE_FADE_SELF` with a 20 m margin.
  - The detailed block body, roof, lift motor and entrances are visible to 250 m (`DETAIL_RANGE`).
  - Impostors are visible from 250 m outwards.
  - Small props (lamp, bench, carpet beater, climbing frame) are visible to 120 m (`SMALL_PROP_RANGE`).
  - Trees, kiosks and tram stops are visible to 300 m (`LARGE_PROP_RANGE`).
  - `DETAIL_RANGE` plus the fade margin must stay below `LOAD_RADIUS`, so a block is never inside detail range while its cell is still unloaded. Assert this with a `const` check in `WorldStreamer._ready`.
- **Impostors**
  - There is one per panel block: a single `MeshInstance3D` box the size of the block, with no roof clutter, no entrances and no collision.
  - The facade and gable faces use the same materials as the detailed block, so lit windows show on impostors at night.
  - Small buildings (shop, pub, herna, garage row, boiler house) get no impostor, because fog hides them at 250 m. The chimney stays in its cell.
- **Materials**
  - `BuildingBuilder.facade_material(seed)` and `BuildingBuilder.gable_material(seed)` are cached per seed.
  - Rebuilding a cell must not add new `NightLights` entries.
- **What stays loaded (rulings, record them in the roadmap):**
  - Ground stays one node per district. It is 400 m and cheap, and NPCs need it under them everywhere.
  - Cars, pickups, pedestrians, traffic and police stay global, because the actors walk and drive on graphs that avoid buildings. Streaming actors moves to M7 if districts together pass about 1 km.
- **Teleports** (boot, respawn, busted, loading a save) call `streamer.load_now(xz)` before the player is moved. It builds every wanted cell synchronously.

## Review Focus

1. **Driving fast across cells.** No block inside `DETAIL_RANGE` of the camera may be missing, so there is no hole and no impostor-only block up close. Pinned in Task 4 (`test_fast_drive_never_shows_a_hole`): a car-speed target moves at 40 m/s across a 3 × 3 tiled estate.
2. **Respawn or busted into a far cell.** The player never lands where geometry is missing. Pinned in Task 5 (`test_respawn_loads_home_first`).
3. **Reloading a cell.** The node count, the `NightLights` count and the cached textures do not grow, and there are no duplicate names. Pinned in Task 3 (`test_reload_does_not_grow_night_lights`) and Task 4 (`test_unload_then_reload_same_nodes`).
4. **Standing on a cell border.** Neither cell thrashes between loaded and freed. Pinned in Task 4 (`test_border_does_not_thrash`): the target sits on the line between cells and moves back and forth by 2 m for 300 frames, and there are no unloads.
5. **Unloading while something references a cell.** An item freed while still in the build queue must not be built into a freed cell. Pinned in Task 4 (`test_leaving_mid_build_cancels_queue`).

## File Structure

```
scripts/world/world_cells.gd       # WorldCells: cell math and per-cell index of a layout (pure)
scripts/world/world_builder.gd     # + build_cell, build_streamed, impostors
scripts/world/building_builder.gd  # + facade_material/gable_material caches, detail ranges, impostor(spec)
scripts/world/prop_builder.gd      # + visibility ranges per kind
scripts/world/world_streamer.gd    # WorldStreamer: load/unload around a target under a frame budget
scripts/main.gd                    # uses build_streamed + streamer; load_now on teleports
tests/support/tiled_estate.gd      # TiledEstate.build(n): n × n copies of Družba, for big-world tests
tools/bench_streaming.gd           # scripted drive across a tiled world, prints frame times
tests/unit/test_world_cells.gd
tests/integration/test_streaming.gd, test_world.gd (+ cases)
```

---

### Task 1: WorldCells (pure) and TiledEstate

**Produces:**
- `WorldCells` (`RefCounted`, static only):
  - `const SIZE := 256.0`
  - `cell_of(xz: Vector2) -> Vector2i`
  - `cell_rect(cell: Vector2i) -> Rect2`
  - `distance_to_cell(xz: Vector2, cell: Vector2i) -> float`: 0 inside the cell.
  - `cells_within(xz: Vector2, radius: float, layout_size: Vector2) -> Array[Vector2i]`
  - `index(layout: EstateLayout) -> Dictionary`: maps `Vector2i` to `{blocks: Array[int], buildings: Array[int], props: Array[int]}`, using the anchor rule from the constraints.
- `TiledEstate.build(n: int) -> EstateLayout`: n × n copies of `EstateDruzba.build()` offset by 400 m each, with `size = Vector2(400 * n, 400 * n)`, the spawn at the centre copy's spawn, and per-copy seeds offset by `copy_index * 1000`. It must pass `validate()`.

- [ ] Write the tests:
  - `test_cell_of_and_rect`: `(255.9, 0)` is in `(0, 0)` and `(256, 0)` is in `(1, 0)`.
  - `test_distance_to_cell`: 0 inside, 44 from `(300, 100)` to cell `(0, 0)`.
  - `test_cells_within_clamped_to_layout`: from `(10, 10)` with radius 300 in a 400 m layout, the result is exactly the four cells `(0,0) (1,0) (0,1) (1,1)`, and no negative cell ever appears.
  - `test_index_covers_every_item_once`: on Družba, the union of every cell's lists equals all the indices, with no duplicates.
  - `test_tiled_estate_validates`: `TiledEstate.build(3).validate() == ""` and it has 9 × Družba's block count.
- [ ] Run them and expect FAIL. Implement. Run again and expect PASS. Commit "Cut the world into 256 m cells".

### Task 2: Detail ranges and impostors

**Produces:**
- `BuildingBuilder.facade_material(seed: int) -> StandardMaterial3D` and `gable_material(seed: int) -> StandardMaterial3D`, cached in a static dictionary. The lit-window setup and the `NightLights.register` call move into `facade_material`. `BuildingBuilder.clear_cache()` is called where `NightLights.clear()` already is.
- `BuildingBuilder.block` sets `visibility_range_end = DETAIL_RANGE` and a 20 m fade on every `GeometryInstance3D` it makes.
- `BuildingBuilder.impostor(spec: Dictionary) -> MeshInstance3D`, named `Impostor`, sized and placed like the block, with `visibility_range_begin = DETAIL_RANGE`, the same margin and fade, and shadows off.
- `PropBuilder.build` sets each prop's ranges by kind (`SMALL_PROP_RANGE` or `LARGE_PROP_RANGE`).

- [ ] Write the tests:
  - `test_block_detail_hides_beyond_detail_range`: every `GeometryInstance3D` under a built block has `visibility_range_end == BuildingBuilder.DETAIL_RANGE`.
  - `test_impostor_matches_block_and_shares_materials`: same AABB size within 0.01 m, and the facade surface material is the same instance as the block's.
  - `test_prop_ranges_by_kind`: a lamp gets 120 and a tree 300.
  - `test_facade_material_cached`: two calls with the same seed return the same object, and `NightLights.count()` rises by one only.
- [ ] Run them and expect FAIL. Implement. Run again and expect PASS (M5's `test_facade_glows_only_through_window_mask` must stay green). Commit "Fade out far detail and stand impostors in for far blocks".

### Task 3: Cell and streamed world builders

**Produces:**
- `WorldBuilder.build_cell(layout: EstateLayout, cell: Vector2i, index: Dictionary) -> Node3D`, named `Cell_x_y`, holding the blocks, buildings and props of that cell with their global-index names. It reuses the same per-item code as `build`; extract `_block_node(layout, i)`, `_building_node(layout, i)` and `_prop_node(layout, i)`, and have `build` call them as well.
- `WorldBuilder.build_streamed(layout: EstateLayout) -> Node3D`, named `World`, with children `Ground`, `Far` (one impostor per block, named `Impostor<i>`), `Cars`, `Pickups`, `Boundary` and an empty `Cells`. It returns null after `push_error` when the layout does not validate, as `build` does.

- [ ] Write the tests:
  - `test_cells_rebuild_the_whole_world`: building every cell of Družba gives the same set of node names, block positions and prop positions as `build`'s `Buildings` and `Props`.
  - `test_streamed_world_has_far_layer_and_no_detail`: `Far` has one child per block, and `Cells` is empty.
  - `test_reload_does_not_grow_night_lights`: building cell `(0, 0)`, freeing it and building it again leaves `NightLights.count()` and `TexCache.generated_count()` unchanged after the first build.
- [ ] Run them and expect FAIL. Implement. Run again and expect PASS, with every existing `test_world.gd` case still green. Commit "Build the world one cell at a time".

### Task 4: WorldStreamer

**Produces:** `WorldStreamer` (`Node`) with:
- `setup(layout: EstateLayout, cells_parent: Node3D, target: Node3D)`
- `load_now(xz: Vector2)`: synchronously finishes every wanted cell around `xz`.
- `is_loaded(cell: Vector2i) -> bool`: true only when the cell's queue has drained.
- `loaded_cells() -> Array[Vector2i]`
- `signal cell_loaded(cell: Vector2i)` and `signal cell_unloaded(cell: Vector2i)`.

Each physics frame it:
- reads the target's XZ;
- queues items for wanted cells that are not loaded or queued, nearest cell first;
- frees cells beyond `UNLOAD_RADIUS` and drops their queued items;
- builds queued items until `BUILD_BUDGET_USEC` is spent, with at least one per frame.

A cell's node is added to `cells_parent` when its first item is built.

- [ ] Write the tests (in `tests/integration/test_streaming.gd`, on `TiledEstate.build(3)`):
  - `test_load_now_loads_wanted_cells_only`: from the centre, every cell within 300 m is loaded and none beyond 360 m is.
  - `test_moving_away_unloads`: the target moves 800 m, and after 120 physics frames the old cells are gone and the new ones are loaded.
  - `test_build_is_spread_over_frames`: after a 800 m jump without `load_now`, at least one wanted cell is still not loaded after the first physics frame, and all of them are loaded within 120 frames.
  - `test_fast_drive_never_shows_a_hole`: the target crosses the tiled world at 40 m/s. Every physics frame, every block whose anchor is within `DETAIL_RANGE + 20` of the target sits in a loaded cell.
  - `test_border_does_not_thrash`
  - `test_leaving_mid_build_cancels_queue`: jump, run one frame, jump back far, and run 60 frames. There are no errors, and every child of `cells_parent` is a wanted cell.
  - `test_unload_then_reload_same_nodes`: the same child names come back, and `NightLights.count()` is unchanged.
- [ ] Run them and expect FAIL. Implement. Run again and expect PASS. Commit "Stream cells in and out around the player".

### Task 5: Wire streaming into main, bench, gate

- `main.gd` builds with `build_streamed` and adds a `WorldStreamer` whose target is the `FollowCamera`, because it follows the player on foot and the car while driving. `main.gd` gets `var layout_factory: Callable = EstateDruzba.build`, which the bench sets before adding main to the tree. `WorldStreamer.unload_all()` frees every cell and the queue; tests and the bench use it. `main.gd` calls `streamer.load_now(layout.spawn)` before placing the player at boot, and `load_now(home)` in `_send_home` before the teleport.
- `tools/bench_streaming.gd` is a `SceneTree` script run with `godot --path . -s tools/bench_streaming.gd [--tiles=N]`. It boots `main.tscn` with `layout_factory` returning `TiledEstate.build(N)`, drives a scripted path across it for 60 s, and prints the average fps, the worst frame in ms, and the peak `loaded_cells().size()`. Put the run command in the README.

- [ ] Write the tests:
  - `test_main_streams`: after boot, `main.streamer.is_loaded(WorldCells.cell_of(spawn xz))`, and `main.world.get_node("Far").get_child_count()` equals the layout's block count.
  - `test_respawn_loads_home_first`: call `main.streamer.unload_all()`, then kill the player. On the first physics frame that the player is back at home, the cell of `layout.spawn` is loaded.
  - Run the soak again. It must stay green.
- [ ] Run `tools/bench_streaming.gd` with `--tiles=1` and `--tiles=3` on this machine (Intel UHD 620, 1600 × 900). Gate: the 3 × 3 world averages at least 90 % of the 1 × 1 fps, and no frame in either run exceeds 50 ms after the first second. Record both numbers in the roadmap.
- [ ] Render stills from inside Družba and from the edge of a 3 × 3 tiled world looking across it, at noon and at night. Check that impostors read as blocks, the crossfade at 250 m does not pop badly, and lit windows show on impostors. Fix anything that looks wrong.
- [ ] Update the README and the roadmap (M6 rulings: ground per district, actors global until M7). Commit "Stream the world so the city can grow".

## M6 exit gate

All tests are green, the bench gate holds, and the user walks and drives Družba with no visible change except far blocks crossfading.
