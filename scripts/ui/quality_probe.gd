class_name QualityProbe
extends Node
## On a first boot, times a few seconds of frames at HIGH (behind the title screen) and
## says which quality level this machine can hold.

signal measured(fps: float)

const WARMUP_S := 0.5
const MEASURE_S := 3.0
## Average fps at HIGH below which MEDIUM, then LOW, is picked.
const HIGH_FPS := 40.0
const MEDIUM_FPS := 25.0

var _elapsed_s := 0.0
var _frames := 0
var _start_usec := 0


static func pick(fps_at_high: float) -> Settings.Quality:
	if fps_at_high >= HIGH_FPS:
		return Settings.Quality.HIGH
	if fps_at_high >= MEDIUM_FPS:
		return Settings.Quality.MEDIUM
	return Settings.Quality.LOW


func _init() -> void:
	name = "QualityProbe"
	process_mode = Node.PROCESS_MODE_ALWAYS


# Frames counted over wall-clock time, which is what the player sees.
func _process(delta: float) -> void:
	_elapsed_s += delta
	if _elapsed_s < WARMUP_S:
		return
	if _start_usec == 0:
		_start_usec = Time.get_ticks_usec()
		return
	_frames += 1
	var spent_s := (Time.get_ticks_usec() - _start_usec) / 1_000_000.0
	if spent_s >= MEASURE_S:
		measured.emit(_frames / spent_s)
		queue_free()
