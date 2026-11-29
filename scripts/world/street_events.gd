class_name StreetEvents
extends Node3D
## Things that happen in town without the player, now and then and somewhere near:
## - a mugger jumps a passer-by and runs off with the wallet; stop him (put him down or
##   beat him) and the wallet's cash is yours, let him go and he is gone;
## - a patrol car with its siren on chases a stolen car through the streets; wreck the
##   thief's car and the police pay a reward;
## - a drunk picks a fight with a passer-by while the people round about stop to watch;
##   put the drunk down and the one he went for thanks you with a few crowns.

const EVERY_S := Vector2(70.0, 130.0)
## The victim is picked this far from the player.
const VICTIM_RANGE := Vector2(25.0, 70.0)
## The mugger hits for this long before he runs.
const ATTACK_S := 2.5
## A mugger beaten below this health gives up and drops the wallet.
const GIVE_UP_HP := 60.0
## He is gone once this far from the player, or after this long on the run.
const ESCAPE_M := 140.0
const ESCAPE_S := 45.0
const WALLET := Vector2i(80, 260)
const ALERT := "Přepadení! Chyť zloděje (červená tečka na radaru)."
## The stolen car starts this far from the player, the patrol car this far behind it.
const CHASE_RANGE := Vector2(60.0, 160.0)
const CHASE_GAP := 22.0
const CHASE_CLEAR := 12.0
## The chase is over past this distance from the player, or after this long.
const CHASE_GONE_M := 260.0
const CHASE_S := 90.0
const CHASE_REWARD := 300
const CHASE_ALERT := "Policie honí kradené auto! Rozbij ho a dostaneš odměnu."
## People this close to a brawl stop and watch it.
const ONLOOKER_M := 15.0
## The brawl is over after this long, or once either man is beaten below LOSER_HP.
const BRAWL_S := 25.0
const LOSER_HP := 40.0
## The drunk turns up this far from the one he goes for.
const BRAWL_GAP := 3.0
const CHEER_EVERY_S := 3.5
const THANKS := 120
const BRAWL_ALERT := "Rvačka na ulici! Srovnej toho opilce, nebo se dívej."
## A car broken down in its lane, smoking, its driver at the bonnet: stand there FIX_S to
## mend it for FIX_PAY. Players of the genre ask for road incidents such as blown engines.
const BREAKDOWN_RANGE := Vector2(30.0, 90.0)
const FIX_M := 1.6
const FIX_S := 3.0
const FIX_PAY := 80
## How far to the right of the broken car's centre line its driver waits: mid-pavement on the
## kerb side (traffic keeps right). At the kerb edge, a car queued behind the wreck at an angle
## still swept him with its sensor and waited for him forever.
const KERB_SIDE_M := 3.6
## How close to the line between the drunk and his mark someone is too close to stop and watch.
const IN_THE_WAY_M := 1.5
const BREAKDOWN_S := 90.0
const BREAKDOWN_ALERT := "Porouchané auto u silnice. Řidič by potřeboval pomoct."
const ASK := "Zase ten motor! Nerozumíte autům?"
const ROBBED := "Hej! To je moje auto!"

## The mugger now loose, or null.
var mugger: Pedestrian
## The stolen car and the patrol car after it, while a chase is on; else null.
var thief_car: Car
var police_car: Car
var _chase_s := 0.0
## The drunk who started a brawl and the man he went for, while it lasts; else null.
var drunk: Pedestrian
var brawler: Pedestrian
var _onlookers: Array[Pedestrian] = []
var _brawl_s := 0.0
var _cheer_s := 0.0
var _brawler_was_tough := false
## Whether the player has landed a blow or a shot on the drunk.
var _drunk_hit := false
var broken_car: Car
var stranded: Pedestrian
var _fix_s := 0.0
var _breakdown_s := 0.0
var _asked := false
var _main: Main
var _rng := RandomNumberGenerator.new()
var _next_s := 0.0
var _run_s := 0.0
var _wallet := 0


func setup(main: Main) -> void:
	name = "StreetEvents"
	_main = main
	_rng.seed = 1994
	_next_s = _rng.randf_range(EVERY_S.x, EVERY_S.y)
	main.arsenal.fired.connect(_on_fired)


func _on_fired(_weapon: StringName, result: Dictionary) -> void:
	if is_instance_valid(drunk) and result.get("hit") == drunk:
		_drunk_hit = true


## Where the loose mugger is, for the radar: one point or none.
func alerts() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if is_instance_valid(mugger):
		out.append(mugger.global_position)
	if is_instance_valid(drunk):
		out.append(drunk.global_position)
	if is_instance_valid(thief_car):
		out.append(thief_car.global_position)
	if is_instance_valid(broken_car):
		out.append(broken_car.global_position)
	return out


func is_busy() -> bool:
	return is_instance_valid(mugger) or is_instance_valid(thief_car) or is_instance_valid(drunk) or is_instance_valid(broken_car)


## The events the timer picks from, at even odds.
func events() -> Array[Callable]:
	return [start_mugging, start_police_chase, start_brawl, start_breakdown]


func _physics_process(delta: float) -> void:
	if is_instance_valid(mugger):
		_follow_mugger(delta)
	if is_instance_valid(thief_car):
		_follow_chase(delta)
	if is_instance_valid(drunk):
		_follow_brawl(delta)
	if is_instance_valid(broken_car):
		_follow_breakdown(delta)
	if is_busy():
		return
	mugger = null
	thief_car = null
	drunk = null
	broken_car = null
	if _main.missions.is_running() or _main.wanted.stars > 0 or _main.player.health.is_dead():
		return
	_next_s -= delta
	if _next_s <= 0.0:
		_next_s = _rng.randf_range(EVERY_S.x, EVERY_S.y)
		var pool := events()
		pool[_rng.randi() % pool.size()].call()


## A mugger jumps someone near the player; false when nobody suitable is about.
func start_mugging() -> bool:
	var victim := _pick_victim()
	if victim == null:
		return false
	var walk := _main.walk_graph
	var node := walk.nearest(Vector2(victim.global_position.x, victim.global_position.z))
	mugger = Pedestrian.spawn(walk, node, _rng.randi())
	mugger.name = "Mugger"
	# Placed before he enters the world: the walk node lies under the victim's feet, and a
	# body appearing there lifts the victim onto his head and carries him along.
	mugger.position = victim.global_position + victim.global_basis.x * 1.2 + Vector3.UP * 0.05
	add_child(mugger)
	mugger.attack(victim)
	_wallet = _rng.randi_range(WALLET.x, WALLET.y)
	_run_s = -ATTACK_S
	_main.hud.flash_message(ALERT, 4.0)
	return true


func _pick_victim() -> Pedestrian:
	var here := _main.player.global_position
	var fits: Array[Pedestrian] = []
	for p in _main.population.pedestrians:
		if not is_instance_valid(p) or p.is_dead() or p.is_down() or p.is_fighting() or p.hold:
			continue
		var d := Vector2(p.global_position.x - here.x, p.global_position.z - here.z).length()
		if d >= VICTIM_RANGE.x and d <= VICTIM_RANGE.y:
			fits.append(p)
	return fits[_rng.randi() % fits.size()] if not fits.is_empty() else null


func _follow_mugger(delta: float) -> void:
	_run_s += delta
	if mugger.is_dead() or mugger.health.hp < GIVE_UP_HP:
		_caught()
		return
	# Done hitting: he runs from wherever the player is.
	if _run_s >= 0.0 and mugger.is_fighting():
		mugger.attack(null)
		mugger.flee_from(_main.player.global_position)
	if _run_s >= 0.0 and not mugger.brain.is_fleeing() and not mugger.is_down():
		mugger.flee_from(_main.player.global_position)
	if _run_s > ESCAPE_S or mugger.global_position.distance_to(_main.player.global_position) > ESCAPE_M:
		_main.hud.flash_message("Zloděj utekl.", 2.5)
		_drop_mugger()


func _caught() -> void:
	_main.wallet.earn(_wallet)
	Sfx.ui(&"till")
	_main.hud.flash_message("Peněženka je tvoje: +%d Kčs" % _wallet, 3.0)
	if not mugger.is_dead():
		mugger.knock_down()
		# The dead are cleared by their own corpse timer; a beaten one goes the same way.
		get_tree().create_timer(Pedestrian.CORPSE_TIME, false, true).timeout.connect(mugger.queue_free)
	mugger = null


func _drop_mugger() -> void:
	mugger.queue_free()
	mugger = null


## A patrol car chases a stolen car near the player; false when no lane is clear for it.
func start_police_chase() -> bool:
	var cars := _main.world.get_node("Cars")
	var taken: Array[Vector3] = []
	for c in cars.get_children():
		if c is Car:
			taken.append(c.global_position)
	var spots := _main.lane_graph.open_spots(_main.player.global_position, CHASE_RANGE, taken, CHASE_CLEAR)
	if spots.is_empty():
		return false
	var spot: Dictionary = spots[_rng.randi() % spots.size()]
	var basis := Basis(Vector3.UP, spot.yaw)
	thief_car = CarBuilder.build(CarCatalogue.pick(_rng), _rng.randi())
	cars.add_child(thief_car)
	thief_car.global_transform = Transform3D(basis, spot.at + Vector3.UP * 0.3)
	thief_car.seat(BodyMesh.build(_rng.randi()), Car.LEFT)
	police_car = CarBuilder.build_police(_rng.randi())
	cars.add_child(police_car)
	# Behind the thief on the same lane: yaw 0 faces -Z, so behind is +Z turned by the yaw.
	police_car.global_transform = Transform3D(basis, spot.at + basis * Vector3(0, 0.3, CHASE_GAP))
	police_car.seat(BodyMesh.build_officer(_rng.randi()), Car.LEFT)
	police_car.siren = true
	StoryDriver.flee(thief_car, _main.lane_graph, police_car)
	StoryDriver.chase(police_car, _main.lane_graph, thief_car)
	_chase_s = 0.0
	_main.hud.flash_message(CHASE_ALERT, 4.0)
	return true


func _follow_chase(delta: float) -> void:
	_chase_s += delta
	if thief_car.is_wrecked():
		_main.wallet.earn(CHASE_REWARD)
		Sfx.ui(&"till")
		_main.hud.flash_message("Odměna od policie: +%d Kčs" % CHASE_REWARD, 3.0)
		_end_chase(false)
		return
	var far := thief_car.global_position.distance_to(_main.player.global_position) > CHASE_GONE_M
	if far or _chase_s > CHASE_S:
		_end_chase(true)


## Lets the chase go: the cars drive off and are cleared once nobody is in them, or at
## once when `clear_now` (they are far away or the time is up).
func _end_chase(clear_now: bool) -> void:
	for c: Car in [thief_car, police_car]:
		if not is_instance_valid(c) or c == _main.seat.car:
			continue
		if clear_now:
			c.queue_free()
		else:
			c.siren = false
			get_tree().create_timer(Pedestrian.CORPSE_TIME, false, true).timeout.connect(_clear_unless_driven.bind(c))
	thief_car = null
	police_car = null


func _clear_unless_driven(c: Car) -> void:
	if is_instance_valid(c) and c != _main.seat.car:
		c.queue_free()


## A drunk goes for a passer-by near the player and the people about stop to watch; false
## when nobody suitable is about.
func start_brawl() -> bool:
	var victim := _pick_victim()
	if victim == null:
		return false
	var walk := _main.walk_graph
	var node := walk.nearest(Vector2(victim.global_position.x, victim.global_position.z))
	var at := _clear_approach(victim, node)
	if not at.is_finite():
		return false
	drunk = Pedestrian.spawn(walk, node, _rng.randi())
	drunk.name = "Drunk"
	# He walks up from a few metres along the pavement, placed before he enters the world
	# for the same reason as the mugger.
	drunk.position = Vector3(at.x, drunk.position.y, at.y)
	add_child(drunk)
	brawler = victim
	_brawler_was_tough = victim.tough
	_drunk_hit = false
	# Both stand their ground; an ordinary passer-by would otherwise run at the first blow.
	# Only the drunk goes in; the other hits back once hit, as both rushing in at once
	# lets one step up onto the other's shoulders.
	drunk.tough = true
	brawler.tough = true
	drunk.attack(brawler)
	_onlookers.clear()
	for p in _main.population.pedestrians:
		if is_instance_valid(p) and p != brawler and not p.hold and not p.is_down() and not p.is_fighting() \
				and p.global_position.distance_to(brawler.global_position) <= ONLOOKER_M and not _in_the_way(p):
			p.hold = true
			p.onlooked = drunk
			_onlookers.append(p)
	_brawl_s = 0.0
	_cheer_s = 1.0
	_main.hud.flash_message(BRAWL_ALERT, 4.0)
	return true


## Where the drunk starts, BRAWL_GAP along the pavement from `victim` towards one of the
## neighbours of walk node `node`, with nobody standing in between; Vector2.INF when every way
## is taken. Someone waiting there behind the victim walled the two apart.
func _clear_approach(victim: Pedestrian, node: int) -> Vector2:
	var walk := _main.walk_graph
	var here := Vector2(victim.global_position.x, victim.global_position.z)
	for n: int in walk.neighbours[node]:
		var at := here + (walk.points[n] - here).normalized() * BRAWL_GAP
		var blocked := _main.population.pedestrians.any(func(p: Pedestrian) -> bool:
			if not is_instance_valid(p) or p == victim or Population.is_parked(p):
				return false
			var xz := Vector2(p.global_position.x, p.global_position.z)
			return xz.distance_to(Geometry2D.get_closest_point_to_segment(xz, here, at)) < IN_THE_WAY_M)
		if not blocked:
			return at
	return Vector2.INF


## Standing on the pavement between the drunk and the one he goes for: held there to watch,
## such a person walled the two apart and no blow ever landed. Those walk on instead.
func _in_the_way(p: Pedestrian) -> bool:
	var on_line := Geometry3D.get_closest_point_to_segment(p.global_position, drunk.global_position, brawler.global_position)
	return p.global_position.distance_to(on_line) < IN_THE_WAY_M


func _follow_brawl(delta: float) -> void:
	_brawl_s += delta
	if _drunk_hit and (drunk.is_dead() or drunk.health.hp < GIVE_UP_HP):
		_thanked()
		return
	_cheer_s -= delta
	if _cheer_s <= 0.0 and not _onlookers.is_empty():
		_cheer_s = CHEER_EVERY_S
		var who := _onlookers[_rng.randi() % _onlookers.size()]
		if is_instance_valid(who):
			_main.remarks.speak(who, Remarks.Cause.BRAWL)
	var beaten := drunk.health.hp < LOSER_HP or not is_instance_valid(brawler) or brawler.is_dead() or brawler.health.hp < LOSER_HP
	if beaten or _brawl_s > BRAWL_S:
		_end_brawl()


## The player put the drunk down: the man he went for pays his thanks.
func _thanked() -> void:
	_main.wallet.earn(THANKS)
	Sfx.ui(&"till")
	_main.hud.flash_message("„Díky, mladej!“ +%d Kčs" % THANKS, 3.0)
	_end_brawl()


## Stops the fight: the beaten one goes down, the drunk staggers off, the watchers move on.
func _end_brawl() -> void:
	for p in [drunk, brawler]:
		if is_instance_valid(p) and not p.is_dead():
			p.attack(null)
			if p.health.hp < LOSER_HP:
				p.knock_down()
	if is_instance_valid(brawler):
		brawler.tough = _brawler_was_tough
	for p in _onlookers:
		if is_instance_valid(p):
			p.hold = false
			p.onlooked = _main.player
	_onlookers.clear()
	if is_instance_valid(drunk) and not drunk.is_dead():
		drunk.flee_from(_main.player.global_position)
		get_tree().create_timer(Pedestrian.CORPSE_TIME, false, true).timeout.connect(drunk.queue_free)
	drunk = null
	brawler = null


## A car breaks down in its lane near the player, its driver waiting at the bonnet; false
## when there is no open stretch of road about.
func start_breakdown() -> bool:
	var cars := _main.world.get_node("Cars")
	var taken: Array[Vector3] = []
	for c in cars.get_children():
		if c is Car:
			taken.append(c.global_position)
	var spots := _main.lane_graph.open_spots(_main.player.global_position, BREAKDOWN_RANGE, taken, CHASE_CLEAR)
	if spots.is_empty():
		return false
	var spot: Dictionary = spots[_rng.randi() % spots.size()]
	broken_car = CarBuilder.build(CarCatalogue.pick(_rng), _rng.randi())
	cars.add_child(broken_car)
	broken_car.global_transform = Transform3D(Basis(Vector3.UP, spot.yaw), spot.at + Vector3.UP * 0.3)
	broken_car.smoke.emitting = true
	var walk := _main.walk_graph
	stranded = Pedestrian.spawn(walk, walk.nearest(Vector2(spot.at.x, spot.at.z)), _rng.randi())
	stranded.name = "Stranded"
	stranded.hold = true
	stranded.tough = false
	# Placed before entering the world, as the mugger is, and facing the engine.
	stranded.position = waiting_point() + Vector3.UP * 0.1
	add_child(stranded)
	stranded.onlooked = broken_car
	var to := bonnet_point() - stranded.global_position
	stranded.face(atan2(-to.x, -to.z))
	_fix_s = 0.0
	_breakdown_s = 0.0
	_asked = false
	_main.hud.flash_message(BREAKDOWN_ALERT, 4.0)
	return true


## Where to stand to work on the engine: just in front of the broken car.
func bonnet_point() -> Vector3:
	# A step out from the engine, which sits at the front or the back depending on the car.
	var axis := broken_car.global_basis.z
	var out := axis * signf(axis.dot(broken_car.smoke.global_position - broken_car.global_position))
	var at := broken_car.smoke.global_position + out * 1.2
	return Vector3(at.x, broken_car.global_position.y - 0.3, at.z)


## Where the driver waits: level with the engine but out at the kerb side, clear of the lane.
## Standing in the lane, he stopped every car that overtook the wreck and pulled back in.
func waiting_point() -> Vector3:
	var at := bonnet_point() + broken_car.global_basis.x * KERB_SIDE_M
	return Vector3(at.x, broken_car.global_position.y - 0.3, at.z)


func _follow_breakdown(delta: float) -> void:
	_breakdown_s += delta
	if _main.seat.car == broken_car:
		if _stranded_ok():
			_main.remarks.say(stranded, ROBBED)
			_main.witnesses.call_in(Wanted.Crime.CARJACK, stranded)
		_end_breakdown(false)
		return
	if not _stranded_ok() or broken_car.is_wrecked():
		_end_breakdown(false)
		return
	var player := _main.player
	var d := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(bonnet_point().x, bonnet_point().z))
	if not _asked and d < ONLOOKER_M:
		_asked = true
		_main.remarks.say(stranded, ASK)
	_fix_s = _fix_s + delta if d <= FIX_M and not player.is_driving() else 0.0
	if _fix_s >= FIX_S:
		_fixed()
		return
	var far := broken_car.global_position.distance_to(player.global_position) > CHASE_GONE_M
	if far or _breakdown_s > BREAKDOWN_S:
		_end_breakdown(true)


func _stranded_ok() -> bool:
	return is_instance_valid(stranded) and not (stranded.is_dead() or stranded.is_down() or stranded.is_fighting())


## Mended: the driver pays, gets in and drives off.
func _fixed() -> void:
	_main.wallet.earn(FIX_PAY)
	Sfx.ui(&"till")
	_main.hud.flash_message("„Zlatý ruce, mladej!“ +%d Kčs" % FIX_PAY, 3.0)
	broken_car.smoke.emitting = false
	stranded.queue_free()
	broken_car.seat(BodyMesh.build(_rng.randi()), Car.LEFT)
	StoryDriver.flee(broken_car, _main.lane_graph, _main.player)
	stranded = null
	_end_breakdown(false)


## Lets the breakdown go; the car and driver are cleared at once when `clear_now`, otherwise
## once out of the player's hands a while later.
func _end_breakdown(clear_now: bool) -> void:
	var c := broken_car
	broken_car = null
	if is_instance_valid(stranded):
		if clear_now:
			stranded.queue_free()
		else:
			stranded.hold = false
			stranded.onlooked = _main.player
			get_tree().create_timer(Pedestrian.CORPSE_TIME, false, true).timeout.connect(stranded.queue_free)
	stranded = null
	if c == _main.seat.car:
		return
	if clear_now:
		c.queue_free()
	else:
		get_tree().create_timer(Pedestrian.CORPSE_TIME, false, true).timeout.connect(_clear_unless_driven.bind(c))
