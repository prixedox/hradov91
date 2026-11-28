class_name Grudges
extends Node
## Townspeople remember Pavel. Whoever he hits, or points a gun at, holds it against him for
## a while; meeting him again, they say so, and then the tough ones go for him while the
## rest back off, and someone he hit calls the police. Players of the genre ask for exactly
## this: a town that remembers what you did to it.

## How long a grudge lasts: five game hours.
const LAST_S := 300.0
## Pavel this close, and in sight, sets it off.
const MEET_M := 10.0
const CHECK_EVERY_S := 0.5
const LINES := {
	&"hit": ["To je on! Ten, co mě praštil!", "Ty! Na tebe nezapomenu!", "Zase ty? Volám policajty!"],
	&"threatened": ["To je ten s tou bouchačkou!", "Pozor, to je on, ten s pistolí!", "Ten mě chtěl zastřelit!"],
}

var _main: Main
## Pedestrian -> {what: StringName, left_s: float}.
var _held := {}
var _check_s := 0.0


func setup(main: Main) -> void:
	name = "Grudges"
	_main = main
	main.arsenal.fired.connect(_on_fired)
	main.remarks.spoke.connect(_on_spoke)


## Remembers that Pavel did `what` (&"hit" or &"threatened") to `p`; a hit outweighs a threat.
func hold(p: Pedestrian, what: StringName) -> void:
	if _held.has(p) and _held[p].what == &"hit":
		what = &"hit"
	_held[p] = {what = what, left_s = LAST_S}


func holds(p: Pedestrian) -> bool:
	return _held.has(p)


func _on_fired(_id: StringName, result: Dictionary) -> void:
	var hit: Variant = result.get("hit")
	if hit is Pedestrian and not (hit as Pedestrian).is_dead():
		hold(hit, &"hit")


func _on_spoke(p: Pedestrian, cause: Remarks.Cause) -> void:
	if cause == Remarks.Cause.GUN:
		hold(p, &"threatened")


func _physics_process(delta: float) -> void:
	for p: Pedestrian in _held.keys():
		_held[p].left_s -= delta
		if not is_instance_valid(p) or p.is_dead() or _held[p].left_s <= 0.0:
			_held.erase(p)
	_check_s -= delta
	if _check_s > 0.0:
		return
	_check_s = CHECK_EVERY_S
	var player := _main.player
	if player.health.is_dead():
		return
	for p: Pedestrian in _held.keys():
		if p.is_down() or p.is_fighting() or p.global_position.distance_to(player.global_position) > MEET_M:
			continue
		if p.can_see(player, MEET_M, PI / 2.0):
			_react(p, _held[p].what)


## One reaction per grudge: a line, then a fight or a retreat (and a call after a hit).
func _react(p: Pedestrian, what: StringName) -> void:
	_held.erase(p)
	var pool: Array = LINES[what]
	_main.remarks.say(p, pool[randi() % pool.size()])
	var player := _main.player
	if p.tough:
		p.attack(player)
		return
	p.flee_from(player.global_position)
	# A call mid-mission would bring the police into a story scene that did not ask for them.
	if what == &"hit" and not _main.missions.is_running():
		_main.crime_log.report(Wanted.Crime.ASSAULT, player.global_position)
