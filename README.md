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
