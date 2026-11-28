extends SceneTree
## Frame-time bench for world streaming: drives the camera along the city's avenue (or,
## with --tiles=n, across n x n copies of Družba) for 60 s and prints the average fps,
## the worst frame, the peak cell count, and the peak draw calls and triangles in a frame
## (the per-cell budget, which unlike fps does not depend on what else the machine runs).
## Run windowed: godot --path . --resolution 1600x900 -s tools/bench_streaming.gd [-- --tiles=3 --quality=low]

const SECONDS := 60.0
const WARMUP := 1.0
const SPEED := 20.0

var _main: Main
## 0 drives the real city.
var _tiles := 0
var _path: Array[Vector3] = []
var _t := 0.0
var _frames := 0
var _worst_ms := 0.0
var _measured := 0.0
var _peak_cells := 0
var _last_usec := 0
var _peak_draws := 0
var _peak_triangles := 0
var _quality := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tiles="):
			_tiles = int(arg.trim_prefix("--tiles="))
		elif arg.begins_with("--quality="):
			_quality = arg.trim_prefix("--quality=")
	if _tiles < 0:
		push_error("bench_streaming: --tiles must be 0 (the city) or more, got %d" % _tiles)
		quit(1)
		return
	# Never touch the player's own save or settings.
	OS.set_environment("HRADOV91_SAVE_PATH", "user://bench_save.json")
	OS.set_environment("HRADOV91_SETTINGS_PATH", "user://bench_settings.cfg")
	if _quality != "":
		var levels := {low = Settings.Quality.LOW, medium = Settings.Quality.MEDIUM, high = Settings.Quality.HIGH}
		if not levels.has(_quality):
			push_error("bench_streaming: --quality must be low, medium or high, got '%s'" % _quality)
			quit(1)
			return
		var s := Settings.new()
		s.quality = levels[_quality]
		var err := s.save("user://bench_settings.cfg")
		if err != OK:
			push_error("bench_streaming: could not write the bench settings: %s" % error_string(err))
			quit(1)
			return
	_main = load("res://scenes/main.tscn").instantiate()
	var n := _tiles
	if n > 0:
		_main.layout_factory = func() -> EstateLayout: return TiledEstate.build(n)
	root.add_child(_main)
	_last_usec = Time.get_ticks_usec()


func _start() -> void:
	# Along the middle row's service road (the city's avenue), edge to edge and back.
	var z := TiledEstate.TILE * (_tiles / 2) + 200.0
	var size: float = _main.layout.size.x
	_path = [Vector3(25, 0, z), Vector3(size - 25, 0, z)]
	_main.player.set_physics_process(false)


func _process(delta: float) -> bool:
	if _path.is_empty():
		_start()
	var now := Time.get_ticks_usec()
	var frame_ms := (now - _last_usec) / 1000.0
	_last_usec = now
	_t += delta
	var span := _path[0].distance_to(_path[1])
	var along := fmod(_t * SPEED, span * 2.0)
	var pos := _path[0].lerp(_path[1], (along if along <= span else span * 2.0 - along) / span)
	_main.player.global_position = pos + Vector3.UP
	if _t > WARMUP:
		_frames += 1
		_measured += frame_ms / 1000.0
		_worst_ms = maxf(_worst_ms, frame_ms)
		_peak_cells = maxi(_peak_cells, _main.streamer.loaded_cells().size())
		_peak_draws = maxi(_peak_draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		_peak_triangles = maxi(_peak_triangles, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	if _t >= SECONDS + WARMUP:
		print("bench_streaming tiles=%d quality=%s: avg %.1f fps, worst frame %.1f ms, peak loaded cells %d, peak draw calls %d, peak triangles %d" % [
			_tiles, _quality if _quality != "" else "saved", _frames / _measured, _worst_ms, _peak_cells, _peak_draws, _peak_triangles])
		return true
	return false
