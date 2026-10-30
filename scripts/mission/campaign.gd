class_name Campaign
extends Node
## The story in order: puts a start marker at the next mission, hands the mission to the
## runner when the player walks into it, and moves on when it is won. `progress` is how
## many missions are done; it is what the save game keeps.

## Something to tell the player in big letters ("MISE SPLNĚNA" and so on).
signal announced(text: String)
## E will restart the failed mission for `seconds`.
signal retry_offered(seconds: float)
## A story mission was won and `progress` has moved on.
signal advanced(progress: int)

const START_RADIUS := 2.5
## Shown when the last chapter is won; the city stays open to roam.
const THE_END := "KONEC\nHradov '91 — Kupóny"
## Cards after the end, each shown for as long as an announcement lasts.
const CREDITS: Array[String] = [
	"Všechny postavy, firmy a místa\njsou smyšlené.",
	"Podobnost s devadesátými lety\nnení náhodná.",
	"Děkujeme, že jste s námi\njeli až do konce.",
]
const WON := "MISE SPLNĚNA"
## A failure is announced as this, a line break and why.
const FAILED := "MISE NEÚSPĚŠNÁ"
## After a failure E puts the player back on the start beacon for this long, so a retry
## does not mean driving across the city again.
const RETRY_S := 12.0

var progress := 0
## Story choices of won missions, {key: value} as StringNames; later missions read them.
var choices: Dictionary = {}
var missions: Array[Dictionary] = []

var _runner: MissionRunner
var _player: Player
var _world: Node3D
var _start_marker: MissionMarker
var _retry_s := 0.0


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


## Whether E means "try the failed mission again" right now.
func retry_pending() -> bool:
	return _retry_s > 0.0 and not _runner.is_running() and not _player.health.is_dead() and not _player.is_driving()


func _physics_process(delta: float) -> void:
	if retry_pending() and Input.is_action_just_pressed("use"):
		_retry_s = 0.0
		# Standing on the beacon starts the mission on the next tick, as walking in would.
		_player.teleport(next_mission().start + Vector3.UP * 0.1)
		return
	# The window waits out the trip home after a death, so it is as long either way.
	if not _player.health.is_dead():
		_retry_s = maxf(_retry_s - delta, 0.0)
	if _runner.is_running() or is_finished() or _player.is_driving():
		return
	var start: Vector3 = next_mission().start
	if Vector2(_player.global_position.x, _player.global_position.z).distance_to(Vector2(start.x, start.z)) <= START_RADIUS:
		_hide_start()
		var m := next_mission()
		announced.emit(m.title)
		_runner.start(m, choices)


func _on_completed(id: StringName, made: Dictionary) -> void:
	# Side work such as taxi fares runs on the same runner and is not a chapter.
	if id != next_mission().get("id"):
		return
	choices = made
	progress += 1
	announced.emit(THE_END if is_finished() else WON)
	_show_start()
	advanced.emit(progress)
	if is_finished():
		_roll_credits()


func _roll_credits() -> void:
	for card: String in CREDITS:
		await get_tree().create_timer(Cutscene.ANNOUNCE_S + 0.5).timeout
		if not is_inside_tree():
			return
		announced.emit(card)


func _on_failed(id: StringName, why: String) -> void:
	if id != next_mission().get("id"):
		return
	announced.emit(FAILED + "\n" + why)
	_show_start()
	_retry_s = RETRY_S
	retry_offered.emit(RETRY_S)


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
