# HRADOV '91

Open-world free roam in a fictional Czech/Slovak city in the wild early 1990s.
Godot **4.7.2-stable** (standard build) · GDScript · GUT **9.7.1** (vendored in `addons/gut/`).

Every texture and mesh is generated in code: there are no image, model or sound files.

## Run

```bash
godot --path .        # play
```

## Test

```bash
tools/test.sh                          # unit tests
tools/test.sh res://tests/integration  # scene-level tests
```

## Controls

On foot: WASD move · Shift sprint · Alt walk · Space jump · mouse look (click the game to capture it)

In a car: E get in / out (from either door) · W throttle · S brake, then reverse · A/D steer ·
Space handbrake

Any time: Esc pause · F12 screenshot (saved to `user://`, i.e. `~/.local/share/godot/app_userdata/Hradov 91/`)

## Rules

- **No asset files.** Textures come from `scripts/gfx/tex_gen.gd`, meshes from code. Do not add
  `.png`, `.glb`, `.wav` or similar files.
- **Everything fictional.** No real brands, places, people or other games' names, maps or characters.
- Design: `docs/superpowers/specs/2026-10-23-hradov91-design.md` · Roadmap:
  `docs/superpowers/plans/2026-10-23-hradov91-roadmap.md`
