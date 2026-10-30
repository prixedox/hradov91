class_name Campaign
extends Node
## The story in order: puts a start marker at the next mission, hands the mission to the
## runner when the player walks into it, and moves on when it is won. `progress` is how
## many missions are done; it is what the save game keeps.

## Something to tell the player in big letters ("MISE SPLNĚNA" and so on).
signal announced(text: String)
## A story mission was won and `progress` has moved on.
signal advanced(progress: int)

const START_RADIUS := 2.5
## Shown when the last chapter is won; the city stays open to roam.
const THE_END := "KONEC\nHradov '91 — Kupóny"

var progress := 0
var missions: Array[Dictionary] = []

var _runner: MissionRunner
var _player: Player
var _world: Node3D
var _start_marker: MissionMarker


## `story` lists missions in play order; each has `id`, `title`, `start` (Vector3) and `steps`.
func setup(runner: MissionRunner, player: Player, world: Node3D, story: Array[Dictionary]) -> void:
	_runner = runner
	_player = player
	_world = world
	missions = story
	_runner.completed.connect(_on_completed)
	_runner.failed.connect(_on_failed)
	_show_start()


func next_mission() -> Dictionary:
	return missions[progress] if progress < missions.size() else {}


func is_finished() -> bool:
	return progress >= missions.size()


## Sets progress (e.g. from a save) and moves the start marker to match.
func set_progress(done: int) -> void:
	progress = clampi(done, 0, missions.size())
	_show_start()


func _physics_process(_delta: float) -> void:
	if _runner.is_running() or is_finished() or _player.is_driving():
		return
	var start: Vector3 = next_mission().start
	if Vector2(_player.global_position.x, _player.global_position.z).distance_to(Vector2(start.x, start.z)) <= START_RADIUS:
		_hide_start()
		var m := next_mission()
		announced.emit(m.title)
		_runner.start(m)


func _on_completed(_id: StringName) -> void:
	progress += 1
	announced.emit(THE_END if is_finished() else "MISE SPLNĚNA")
	_show_start()
	advanced.emit(progress)


func _on_failed(_id: StringName, why: String) -> void:
	announced.emit("MISE NEÚSPĚŠNÁ\n" + why)
	_show_start()


func _show_start() -> void:
	_hide_start()
	if is_finished() or _world == null:
		return
	_start_marker = MissionMarker.new()
	_world.add_child(_start_marker)
	_start_marker.global_position = next_mission().start


func _hide_start() -> void:
	if _start_marker:
		_start_marker.queue_free()
		_start_marker = null


## Where the next mission begins, for the radar; null while one runs or when the story is over.
func start_position() -> Variant:
	return _start_marker.global_position if _start_marker else null
