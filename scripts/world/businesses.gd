class_name Businesses
extends Node3D
## Privatisation, 1991: a few small businesses are up for sale. Stand on the gold mat by
## the door, press E and pay, and from then on it pays its owner a share of the takings
## every morning at six.

const OPENING := 6.0 * 60.0
const REACH := 1.2
const MAT_COLOR := Color("c9a227")

## Each: id, the name shown, where its mat lies, the price and the daily takings.
var offers: Array[Dictionary] = []
## Ids bought so far; kept in the save.
var owned: Array[StringName] = []
var _main: Main
var _on := -1
var _mats: Array[MeshInstance3D] = []
var _last_minutes := -1.0


## The offers Hradov puts up for sale, given its layout.
static func offers_for(l: EstateLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Array in [[&"herna", "Herna Eso", 1500, 150], [&"pub", "Hospoda U Kotle", 2500, 250]]:
		var door := ActOne.front_door(l, b[0])
		out.append({id = b[0], name = b[1], at = door - Vector3(2.6, 0, 0), price = b[2], income = b[3]})
	if l.places.has(&"old_town_square"):
		var c: Vector3 = l.places[&"old_town_square"].pos
		out.append({id = &"kiosk", name = "Trafika na náměstí", at = c + Vector3(-40, 0, -19), price = 1000, income = 100})
	return out


func setup(main: Main, sale: Array[Dictionary]) -> void:
	name = "Businesses"
	_main = main
	offers = sale
	for o in offers:
		var mat := MeshKit.add_box(self, "Mat_%s" % o.id, Vector3(1.4, 0.03, 1.0), o.at + Vector3.UP * 0.02, MeshKit.flat(MAT_COLOR))
		_mats.append(mat)


## Mats of businesses still for sale, for the radar.
func for_sale() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for o in offers:
		if not o.id in owned:
			out.append(o.at)
	return out


## Index of the offer whose mat the player stands on, or -1.
func offer_under_player() -> int:
	var p := _main.player
	if p.is_driving():
		return -1
	for i in offers.size():
		var at: Vector3 = offers[i].at
		if not offers[i].id in owned and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() <= REACH:
			return i
	return -1


## Whether E means "buy" right now, not "get in the car".
func claims_use() -> bool:
	return offer_under_player() != -1


## Each morning's takings from everything owned; 0 when nothing is.
func daily_income() -> int:
	var sum := 0
	for o in offers:
		if o.id in owned:
			sum += o.income
	return sum


func _physics_process(_delta: float) -> void:
	_pay_out_at_opening()
	for i in offers.size():
		_mats[i].visible = not offers[i].id in owned
	var i := offer_under_player()
	if i != _on:
		_on = i
		if i != -1:
			var o: Dictionary = offers[i]
			_main.hud.flash_message("%s na prodej: E za %d Kčs, vynáší %d Kčs denně." % [o.name, o.price, o.income], 3.5)
	if i != -1 and Input.is_action_just_pressed("use"):
		_main.hud.flash_message(buy(i), 3.0)


## Buys offer `i`; returns the line to show either way.
func buy(i: int) -> String:
	var o: Dictionary = offers[i]
	if o.id in owned:
		return "%s už je tvoje." % o.name
	if not _main.wallet.pay(o.price):
		return "%s stojí %d Kčs." % [o.name, o.price]
	owned.append(o.id)
	Sfx.ui(&"till")
	return "%s je tvoje! Každé ráno v šest přinese %d Kčs." % [o.name, o.income]


func _pay_out_at_opening() -> void:
	var now := _main.clock.minutes
	var crossed := _last_minutes >= 0.0 and _last_minutes < OPENING and now >= OPENING
	# Past midnight the clock wraps; a jump from late evening to after six also counts.
	crossed = crossed or (_last_minutes > now and now >= OPENING)
	_last_minutes = now
	var pay := daily_income()
	if crossed and pay > 0:
		_main.wallet.earn(pay)
		Sfx.ui(&"till")
		_main.hud.flash_message("Ranní tržby z podniků: +%d Kčs" % pay, 3.5)
