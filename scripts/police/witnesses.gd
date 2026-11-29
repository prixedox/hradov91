class_name Witnesses
extends Node
## The police learn of a crime from people, not by magic. A punch, a killing or a carjacking
## that nobody saw goes unreported. If someone saw it, they run off and call it in
## WITNESS_S later, unless Pavel knocks them down or scares them out of it first. Gunfire
## is heard: anyone within earshot calls at once. With the police already after him, or an
## officer close by, everything counts at once. Story missions raise stars on their own and
## never come through here. The victim of a punch always knows, and a carjacked driver is
## the witness to their own car.

const SEEN_M := 30.0
const HEARD_M := 60.0
const POLICE_SEE_M := 40.0
## Someone this close to where an assault happened is its victim.
const VICTIM_M := 0.6
const WITNESS_S := 8.0
## Crimes that need a witness; the rest (evading, harming officers, their cars) the police
## see for themselves. A carjacking's witness is its driver, handed over by call_in.
const WITNESSED: Array[Wanted.Crime] = [Wanted.Crime.ASSAULT, Wanted.Crime.MURDER, Wanted.Crime.CARJACK]

var _main: Main
## [{kind, witness: Pedestrian, left_s}], the calls on their way.
var _calls: Array[Dictionary] = []


func setup(main: Main) -> void:
	name = "Witnesses"
	_main = main
	main.crime_log.crime.connect(on_crime)
	main.remarks.spoke.connect(_on_spoke)
	main.seat.carjacked.connect(func(_car: Car, driver: Pedestrian) -> void: call_in(Wanted.Crime.CARJACK, driver))


## Where the witnesses running to call the police are, for the radar.
func spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for c: Dictionary in _calls:
		out.append(c.witness.global_position)
	return out


func is_calling(p: Pedestrian) -> bool:
	return _calls.any(func(c: Dictionary) -> bool: return c.witness == p)


func on_crime(kind: Wanted.Crime, at: Vector3) -> void:
	if _main.wanted.stars > 0 or _police_see(at) or not (kind in WITNESSED or kind == Wanted.Crime.GUNFIRE):
		_main.wanted.report(kind)
		return
	if kind == Wanted.Crime.GUNFIRE:
		if _anyone_within(at, HEARD_M):
			_main.wanted.report(kind)
		return
	if kind == Wanted.Crime.CARJACK:
		return
	var witness := _witness(at)
	if witness != null:
		call_in(kind, witness)


## `witness` saw Pavel do `kind` and runs off to call the police.
func call_in(kind: Wanted.Crime, witness: Pedestrian) -> void:
	if _main.wanted.stars > 0:
		_main.wanted.report(kind)
		return
	for c: Dictionary in _calls:
		if c.witness == witness:
			# A second crime seen by the same caller is told in the same call, the worse one.
			if Wanted.STARS[kind] > Wanted.STARS[c.kind]:
				c.kind = kind
			return
	witness.flee_from(_main.player.global_position)
	_calls.append({kind = kind, witness = witness, left_s = WITNESS_S})


func _physics_process(delta: float) -> void:
	for c: Dictionary in _calls.duplicate():
		var w: Pedestrian = c.witness
		if not is_instance_valid(w) or w.is_dead() or w.is_down():
			_calls.erase(c)
			continue
		c.left_s -= delta
		if c.left_s <= 0.0:
			_calls.erase(c)
			_main.wanted.report(c.kind)


## A gun pointed at a witness ends the call: they would rather not get involved.
func _on_spoke(p: Pedestrian, cause: Remarks.Cause) -> void:
	if cause == Remarks.Cause.GUN:
		_calls = _calls.filter(func(c: Dictionary) -> bool: return c.witness != p)


## The nearest townsperson within SEEN_M of `at` who can see Pavel, or null.
func _witness(at: Vector3) -> Pedestrian:
	var best: Pedestrian = null
	var best_d := SEEN_M
	for p: Pedestrian in _main.population.pedestrians:
		# A killing is reported before its victim is marked dead, so ask their health.
		if not is_instance_valid(p) or p.health.is_dead() or p.is_down() or Population.is_parked(p):
			continue
		var d := p.global_position.distance_to(at)
		if d <= best_d and (d <= VICTIM_M or p.can_see(_main.player, SEEN_M, PI * 0.6)):
			best = p
			best_d = d
	return best


func _anyone_within(at: Vector3, metres: float) -> bool:
	return _main.population.pedestrians.any(func(p: Pedestrian) -> bool:
		return is_instance_valid(p) and not p.is_dead() and not Population.is_parked(p) and p.global_position.distance_to(at) <= metres)


func _police_see(at: Vector3) -> bool:
	if _main.police == null:
		return false
	for unit: Dictionary in _main.police.units:
		for o: Officer in unit.officers:
			if is_instance_valid(o) and o.global_position.distance_to(at) <= POLICE_SEE_M:
				return true
		if is_instance_valid(unit.car) and unit.car.global_position.distance_to(at) <= POLICE_SEE_M:
			return true
	# The patrol on its rounds in the traffic sees too.
	for car: Car in _main.population.traffic:
		if is_instance_valid(car) and car.has_meta("police") and not Population.is_parked(car) and car.global_position.distance_to(at) <= POLICE_SEE_M:
			return true
	return false
