class_name Remarks
extends Node
## Townspeople speak up when Pavel does something to them: bumps into them, points a gun
## their way, tears past in a car, or stands there staring. The line floats over the
## speaker's head a moment. Players of the genre keep naming this as what makes passers-by
## feel like people rather than scenery. Now and then two passers-by near him also stop for
## a word with each other, the overheard chatter players credit for a street sounding lived in.

enum Cause { BUMP, GUN, SPEEDING, STARE, BRAWL }

## `p` spoke up for `cause`.
signal spoke(p: Pedestrian, cause: Cause)

const LINES := {
	Cause.BUMP: ["Hej, koukej kam šlapeš!", "Neumíte chodit?", "Pozor, mladej!", "Jejda… no dovolte!"],
	Cause.GUN: ["Proboha, nestřílejte!", "Já nic, já muzikant!", "Klid, pane, klid!", "Vezměte si peněženku, jen nestřílejte!"],
	Cause.SPEEDING: ["Blázen! Tady chodí lidi!", "Myslíš, že jsi na závodech?", "Zavolám na tebe policajty!", "Zpomal, ty pitomče!"],
	Cause.BRAWL: ["Dej mu!", "Rvačka! Rvačka!", "Nechte toho, chlapi!", "Zavolejte někdo policajty!", "To je zase ten Franta z hospody."],
	Cause.STARE: ["Co čumíš?", "Dobrý den.", "Nemáte drobný na tramvaj?", "Prý zase zdraží rohlíky.", "Taky čekáte na tu privatizaci?"],
}
## Small talk of 1991, said in turn by the two who stop: the first, third... line by one.
const CHATS := [
	["Slyšel jste, že zase zdražili mlíko?", "To je ta reforma. Prej si zvykneme.", "Za komunistů byl aspoň klid."],
	["Kupóny už máte?", "Dal jsem je do nějakýho fondu. Slibujou desetkrát víc.", "Desetkrát. No to určitě."],
	["Viděla jste toho novýho souseda?", "S tím západním fárem? Prej dělá v bance.", "V bance. No jasně."],
	["Kdy jede ta tramvaj?", "Měla jet před čtvrt hodinou.", "Tak jako vždycky."],
	["Ve večerce maj banány, každej den!", "A kdo to má platit?"],
	["Večer je hokej, přijdeš?", "Jestli mě stará pustí.", "Řekni, že jdeš na schůzi."],
	["Prodávaj tu fabriku, slyšels?", "Komu? Těm z Prosperity?", "Komu jinýmu. Půlka lidí půjde domů."],
	["Tvůj kluk už má práci?", "Prodává na tržnici rifle.", "No, aspoň něco."],
	["Na náměstí otevřeli hernu.", "Další? To už je třetí.", "A pak se diví, kde jsou peníze."],
]
## Small talk that belongs to a time of day or to the rain, added to CHATS when it fits.
const TIMED_CHATS := {
	&"morning": [
		["Dobrý ráno. Ještě maj rohlíky?", "Poslední dva. Pospěšte si.", "Tak to beru oba."],
		["Zase pojedu tramvají plnou jak plechovka.", "Aspoň že jede.", "Kdy naposled jela včas?"],
		["Kafe už máte doma?", "Jenom to obyčejný. Na víc nemám."],
	],
	&"evening": [
		["Jdeš na pivo?", "U Pětky čepujou do jedenácti.", "Tak jo, na jedno."],
		["Viděls ten zápas?", "Prohráli jsme zase. Rozhodčí byl koupenej.", "Jako vždycky."],
		["Paní, nebojíte se chodit takhle večer?", "Dřív se nikdo nebál.", "Dřív bylo všechno jinak."],
	],
	&"rain": [
		["To je slejvák!", "A já si nevzal deštník.", "Tak pojďte pod stříšku."],
		["Zase prší do sklepa?", "Domovník slíbil, že to spraví.", "To slibuje od jara."],
		["Prý bude pršet celej tejden.", "Aspoň nemusím zalejvat."],
	],
}
## Game minutes when the morning and evening talk is in the air, and how hard it must rain.
const MORNING := Vector2(6 * 60, 10 * 60)
const EVENING := Vector2(18 * 60, 23 * 60)
const RAIN_TALK := 0.5
## A tough one answers a gun with this instead of begging.
const TOUGH_GUN := ["Schovej to, frajere.", "Na mě s tím nechoď."]

const BUMP_M := 0.95
const GUN_M := 12.0
## How squarely (cosine) the aim must point at someone for them to feel it.
const GUN_AIM := 0.97
const SPEEDING_M := 6.0
const SPEEDING := 14.0
const STARE_M := 2.2
const STARE_S := 2.0
## Each person speaks at most this often, and the town as a whole at most this often.
const PERSON_QUIET_S := 20.0
const TOWN_QUIET_S := 3.0
const SHOW_S := 2.8
const HEAD_HEIGHT := 2.15
## Two walkers this close, within CHAT_SEEN_M of Pavel so he hears it, may stop to chat;
## a chat starts at most every CHAT_EVERY_S.
const CHAT_M := 3.0
const CHAT_SEEN_M := 25.0
const CHAT_EVERY_S := 25.0

var _main: Main
var _rng := RandomNumberGenerator.new()
var _town_s := 0.0
## Pedestrian -> seconds until they may speak again.
var _quiet := {}
var _stare_s := 0.0
var _stared_at: Pedestrian
var _chat: Array[Pedestrian] = []
var _chat_lines: Array = []
var _chat_line := 0
var _chat_next_s := 0.0
var _chat_wait_s := CHAT_EVERY_S * 0.5


func setup(main: Main) -> void:
	name = "Remarks"
	_main = main
	_rng.seed = 1991


func _physics_process(delta: float) -> void:
	_town_s = maxf(_town_s - delta, 0.0)
	for p: Pedestrian in _quiet.keys():
		_quiet[p] -= delta
		if not is_instance_valid(p) or _quiet[p] <= 0.0:
			_quiet.erase(p)
	var player := _main.player
	if player.health.is_dead():
		return
	_tick_chat(delta)
	var nearest: Pedestrian = null
	var nearest_d := INF
	for p in _main.population.pedestrians:
		if not is_instance_valid(p) or p.is_dead() or p.is_down() or p.is_fighting():
			continue
		var d := p.global_position.distance_to(player.global_position)
		if d < nearest_d:
			nearest = p
			nearest_d = d
		var cause := _cause(p, d, player)
		if cause >= 0:
			speak(p, cause)
	_watch_stare(nearest, nearest_d, delta)


## Why `p`, `d` metres away, would speak up now; -1 for no reason.
func _cause(p: Pedestrian, d: float, player: Player) -> int:
	if player.is_driving():
		var car := _main.seat.car
		if car and d <= SPEEDING_M and car.linear_velocity.length() > SPEEDING:
			return Cause.SPEEDING
		return -1
	if d <= BUMP_M and Vector2(player.velocity.x, player.velocity.z).length() > 1.0:
		return Cause.BUMP
	if d <= GUN_M and _main.arsenal.aiming and WeaponSpecs.get_spec(_main.arsenal.current).kind == &"hitscan":
		var eye := _main.camera.camera.global_transform
		var to := (p.global_position + Vector3.UP * 1.2 - eye.origin).normalized()
		if (-eye.basis.z).dot(to) >= GUN_AIM:
			return Cause.GUN
	return -1


## Standing still close to the same person for a while gets a word out of them.
func _watch_stare(p: Pedestrian, d: float, delta: float) -> void:
	var player := _main.player
	var still := Vector2(player.velocity.x, player.velocity.z).length() < 0.3
	if p == null or d > STARE_M or not still or player.is_driving() or p != _stared_at:
		_stared_at = p
		_stare_s = 0.0
		return
	_stare_s += delta
	if _stare_s >= STARE_S:
		speak(p, Cause.STARE)
		_stare_s = -INF


## `p` says a line for `cause` over their head; false while they or the town keep quiet.
func speak(p: Pedestrian, cause: Cause) -> bool:
	if _town_s > 0.0 or _quiet.has(p):
		return false
	var pool: Array = TOUGH_GUN if cause == Cause.GUN and p.tough else LINES[cause]
	say(p, pool[_rng.randi() % pool.size()])
	_quiet[p] = PERSON_QUIET_S
	_town_s = TOWN_QUIET_S
	spoke.emit(p, cause)
	return true


## Floats `text` over `p`'s head for SHOW_S, replacing whatever they were saying.
func say(p: Pedestrian, text: String) -> void:
	var label := Label3D.new()
	label.name = "Remark"
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.006
	label.font_size = 32
	label.outline_size = 10
	label.position = Vector3.UP * HEAD_HEIGHT
	var old := p.get_node_or_null("Remark")
	if old:
		old.free()
	p.add_child(label)
	get_tree().create_timer(SHOW_S, false).timeout.connect(_drop.bind(label))


func is_chatting() -> bool:
	return not _chat.is_empty()


## Starts a chat between two free walkers near Pavel when it is time; plays it line by line.
func _tick_chat(delta: float) -> void:
	if _chat.is_empty():
		_chat_wait_s -= delta
		if _chat_wait_s <= 0.0:
			_chat_wait_s = CHAT_EVERY_S
			start_chat()
		return
	if not (_still_chatting(_chat[0]) and _still_chatting(_chat[1])):
		_end_chat()
		return
	_chat_next_s -= delta
	if _chat_next_s > 0.0:
		return
	if _chat_line >= _chat_lines.size():
		_end_chat()
		return
	say(_chat[_chat_line % 2], _chat_lines[_chat_line])
	_chat_line += 1
	_chat_next_s = SHOW_S


## Two free walkers within CHAT_M of each other and CHAT_SEEN_M of Pavel stop, turn to each
## other and chat; false when no such pair is about.
## The exchanges that fit `minutes` past midnight and `rain` (0 to 1): the everyday ones plus
## the morning's, the evening's or the rain's when they apply.
static func chat_pool(minutes: float, rain: float) -> Array:
	var pool: Array = CHATS.duplicate()
	if minutes >= MORNING.x and minutes < MORNING.y:
		pool.append_array(TIMED_CHATS[&"morning"])
	if minutes >= EVENING.x and minutes < EVENING.y:
		pool.append_array(TIMED_CHATS[&"evening"])
	if rain >= RAIN_TALK:
		pool.append_array(TIMED_CHATS[&"rain"])
	return pool


func start_chat() -> bool:
	var free: Array[Pedestrian] = []
	for p: Pedestrian in _main.population.pedestrians:
		if _is_free(p) and p.global_position.distance_to(_main.player.global_position) <= CHAT_SEEN_M:
			free.append(p)
	for i in free.size():
		for j in range(i + 1, free.size()):
			if free[i].global_position.distance_to(free[j].global_position) <= CHAT_M:
				_begin_chat(free[i], free[j])
				return true
	return false


func _begin_chat(a: Pedestrian, b: Pedestrian) -> void:
	_chat = [a, b]
	var pool := chat_pool(_main.clock.minutes, _main.weather.rain)
	_chat_lines = pool[_rng.randi() % pool.size()]
	_chat_line = 0
	_chat_next_s = 0.6
	for p: Pedestrian in _chat:
		var other := b if p == a else a
		var to := other.global_position - p.global_position
		p.hold = true
		p.onlooked = other
		p.face(atan2(-to.x, -to.z))


## Lets the two walk on, unless something else (a brawl) has since claimed them.
func _end_chat() -> void:
	for p: Pedestrian in _chat:
		if is_instance_valid(p) and p.onlooked in _chat:
			p.hold = false
			p.onlooked = _main.player
			_quiet[p] = PERSON_QUIET_S
	_chat = []


func _is_free(p: Pedestrian) -> bool:
	return is_instance_valid(p) and not p.hold and not _quiet.has(p) and _still_chatting(p)


func _still_chatting(p: Pedestrian) -> bool:
	return is_instance_valid(p) and not (p.is_dead() or p.is_down() or p.is_fighting() or p.brain.is_fleeing())


func _drop(label: Label3D) -> void:
	if is_instance_valid(label):
		label.queue_free()
