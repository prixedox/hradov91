class_name TurfFights
extends Node
## Side work: racketeer crews hang out at a few spots round town, each under a red beacon.
## Walking into one on foot starts a gunfight, a small generated mission: put the whole
## crew down within the time limit and their takings are yours. A cleared spot stays
## quiet for a while, then a new crew moves in.

const ID := &"turf"
const COLOR := Color(0.9, 0.18, 0.12)
const START_RADIUS := 3.0
const LIMIT_S := 150.0
## shortcut: cooldowns run on play time and are not saved; a reload brings every crew back.
const COOLDOWN_S := 600.0
## The crew stands this far out from the beacon, facing it.
const RING := Vector2(9.0, 15.0)
const CREW: Array[StringName] = [&"vypalnik", &"vypalnik2", &"vypalnik3", &"vypalnik4"]

## Each spot: where it is, how many in the crew, their guns in turn, and the pay.
var spots: Array[Dictionary] = []
var _main: Main
var _markers: Array[MissionMarker] = []
var _quiet_s: Array[float] = []
var _active := -1
## The spot the player stood on last tick, or -1: only stepping in starts a fight, so
## one never springs on a player left standing there by a story mission.
var _standing := -1
var _rng := RandomNumberGenerator.new()


## `sites` are {at: Vector3, crew: int, weapons: Array[StringName], pay: int}.
func setup(main: Main, sites: Array[Dictionary]) -> void:
	name = "TurfFights"
	_main = main
	spots = sites
	_rng.seed = 1992
	for s in spots:
		var m := MissionMarker.new(COLOR)
		m.position = s.at
		add_child(m)
		_markers.append(m)
		_quiet_s.append(0.0)
	_main.missions.completed.connect(_on_completed)
	_main.missions.failed.connect(_on_failed)


## Beacons of the crews waiting now, for the radar.
func waiting() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in spots.size():
		if _markers[i].visible:
			out.append(spots[i].at)
	return out


func _physics_process(delta: float) -> void:
	var busy := _main.missions.is_running()
	for i in spots.size():
		_quiet_s[i] = maxf(_quiet_s[i] - delta, 0.0)
		_markers[i].visible = not busy and _quiet_s[i] == 0.0
	var player := _main.player
	var was := _standing
	_standing = _spot_under(player.global_position)
	if busy or player.is_driving() or player.health.is_dead():
		return
	if _standing != -1 and _standing != was and _quiet_s[_standing] == 0.0:
		_active = _standing
		_main.missions.start(fight_at(_active))


func _spot_under(pos: Vector3) -> int:
	for i in spots.size():
		var s: Vector3 = spots[i].at
		if Vector2(pos.x, pos.z).distance_to(Vector2(s.x, s.z)) <= START_RADIUS:
			return i
	return -1


## The gunfight at spot `i`: a mission Dictionary for the runner.
func fight_at(i: int) -> Dictionary:
	var s: Dictionary = spots[i]
	var steps: Array[Dictionary] = []
	var turn := _rng.randf() * TAU
	for k in s.crew:
		var angle: float = turn + TAU * k / s.crew
		var out := Vector3(sin(angle), 0, cos(angle)) * _rng.randf_range(RING.x, RING.y)
		steps.append({type = &"spawn", id = StringName("v%d" % k), who = CREW[k % CREW.size()],
			at = s.at + out, facing = atan2(out.x, out.z), tag = &"crew", armed = true,
			weapon = s.weapons[k % s.weapons.size()]})
	steps.append({type = &"defeat", tag = &"crew", limit = LIMIT_S, text = "Výpalníci: vyřiď celou partu."})
	steps.append({type = &"pay", amount = s.pay})
	return {id = ID, title = "", start = s.at, steps = steps}


func _on_completed(id: StringName, _choices: Dictionary) -> void:
	if id != ID:
		return
	_main.hud.flash_message("Kasa výpalníků: %d Kčs" % spots[_active].pay, 3.0)
	Sfx.ui(&"till")
	_quiet_s[_active] = COOLDOWN_S
	_active = -1


func _on_failed(id: StringName, why: String) -> void:
	if id != ID:
		return
	_main.hud.flash_message("Výpalníci: " + why, 3.0)
	_active = -1
