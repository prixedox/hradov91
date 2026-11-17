class_name StreetEvents
extends Node3D
## Things that happen in town without the player: now and then, somewhere near but not
## on top of them, a mugger jumps a passer-by and runs off with the wallet. Stop him (put
## him down or beat him) and the wallet's cash is yours; let him go and he is gone.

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

## The mugger now loose, or null.
var mugger: Pedestrian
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


## Where the loose mugger is, for the radar: one point or none.
func alerts() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if is_instance_valid(mugger):
		out.append(mugger.global_position)
	return out


func _physics_process(delta: float) -> void:
	if is_instance_valid(mugger):
		_follow_mugger(delta)
		return
	mugger = null
	if _main.missions.is_running() or _main.wanted.stars > 0 or _main.player.health.is_dead():
		return
	_next_s -= delta
	if _next_s <= 0.0:
		_next_s = _rng.randf_range(EVERY_S.x, EVERY_S.y)
		start_mugging()


## A mugger jumps someone near the player; false when nobody suitable is about.
func start_mugging() -> bool:
	var victim := _pick_victim()
	if victim == null:
		return false
	var walk := _main.walk_graph
	var node := walk.nearest(Vector2(victim.global_position.x, victim.global_position.z))
	mugger = Pedestrian.spawn(walk, node, _rng.randi())
	mugger.name = "Mugger"
	add_child(mugger)
	mugger.global_position = victim.global_position + victim.global_basis.x * 1.2 + Vector3.UP * 0.05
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
