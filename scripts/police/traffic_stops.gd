class_name TrafficStops
extends Node
## The patrol car in the traffic minds the speed limit, as players of the genre's slower
## classics remember fondly: race past it and it puts the siren on. Stop within a few
## seconds and pay a small fine on the spot; drive on and the police want you.

## Faster than this (m/s, about 80 km/h) within sight of the patrol is speeding.
const LIMIT := 22.0
const SEEN_WITHIN := 30.0
## Seconds to stop once the siren goes, and how slow counts as stopped.
const STOP_WITHIN_S := 8.0
const STOPPED := 1.0
const FINE := 100
## After a stop, ticket or not, the patrol leaves the player be for this long.
const QUIET_S := 60.0

## The patrol car that hands out tickets; set by main from the traffic.
var patrol: Car
var _main: Main
var _stop_s := -1.0
var _quiet_s := 0.0


func setup(main: Main, patrol_car: Car) -> void:
	name = "TrafficStops"
	_main = main
	patrol = patrol_car


## True from the siren until the player stops or drives off.
func is_pulling_over() -> bool:
	return _stop_s >= 0.0


func _physics_process(delta: float) -> void:
	_quiet_s = maxf(_quiet_s - delta, 0.0)
	if not is_instance_valid(patrol) or patrol.is_wrecked() or patrol.has_meta("stolen"):
		_stop_s = -1.0
		return
	var car := _main.seat.car
	if is_pulling_over():
		_follow_stop(delta, car)
		return
	if car == null or _quiet_s > 0.0 or _main.wanted.stars > 0 or _main.missions.is_running():
		return
	if car.linear_velocity.length() > LIMIT and car.global_position.distance_to(patrol.global_position) <= SEEN_WITHIN:
		_stop_s = 0.0
		patrol.siren = true
		_main.hud.flash_message("Policie: Zastav! Překročil jsi rychlost.", 3.0)


func _follow_stop(delta: float, car: Car) -> void:
	_stop_s += delta
	if car != null and car.linear_velocity.length() < STOPPED:
		_main.wallet.penalise(FINE)
		_main.hud.flash_message("Pokuta za rychlost: −%d Kčs. Jeď opatrně." % FINE, 3.0)
		_end_stop()
	elif car == null or _stop_s > STOP_WITHIN_S:
		# Out of the car or still going: either way the police take it as running away.
		_main.crime_log.report(Wanted.Crime.EVADING, _main.player.global_position)
		_end_stop()


func _end_stop() -> void:
	_stop_s = -1.0
	_quiet_s = QUIET_S
	patrol.siren = false
