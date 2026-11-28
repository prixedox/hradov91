class_name GunDealer
extends Node3D
## A lock-up at the end of the Družba garages where no questions are asked: one mat sells
## rounds for the gun in hand, one a vest, and one the next gun off the rack. Stand on a mat
## and press E to buy.

const AMMO_COST := 150
## Rounds sold at once, in magazines of the gun in hand (a sawn-off's two shells make 8).
const AMMO_MAGS := 4
const VEST_COST := 300
const VEST := 50.0
const REACH := 1.2
## Where the two mats lie, in the dealer's own frame.
const AMMO_MAT := Vector3(0, 0, -1.6)
const VEST_MAT := Vector3(0, 0, 1.6)
const RACK_MAT := Vector3(0, 0, 3.2)
## What the rack sells, cheapest first: [weapon, price]. The heavy guns are for the garrison's
## dealer in Lázně Kamenec, later.
const STOCK := [
	[&"knuckles", 100], [&"machete", 200], [&"pocket_pistol", 400], [&"revolver", 700],
	[&"double_barrel", 900], [&"hornet", 1200], [&"carbine", 1800],
]
## Magazines that come with a gun off the rack.
const RACK_MAGS := 2
## The seller stands behind the crate.
const SELLER_SPOT := Vector3(-2.3, 0.05, 0)
const SELLER_SEED := 1888

var _main: Main
var _on := &""


static func build(main: Main, at: Vector3) -> GunDealer:
	var d := GunDealer.new()
	d._main = main
	d.name = "GunDealer"
	d.position = at
	for mat: Array in [[AMMO_MAT, Color("8a3a2a")], [VEST_MAT, Color("3a4a6a")], [RACK_MAT, Color("4a5a3a")]]:
		MeshKit.add_box(d, "Mat", Vector3(1.4, 0.03, 1.0), mat[0], MeshKit.flat(mat[1]))
	MeshKit.add_box(d, "Crate", Vector3(0.9, 0.7, 0.7), Vector3(-1.4, 0, 0), MeshKit.flat(PropBuilder.CRATE_WOOD))
	var seller := Pedestrian.spawn(main.walk_graph, main.walk_graph.nearest(Vector2(at.x, at.z)), SELLER_SEED)
	seller.name = "Dealer"
	seller.hold = true
	seller.tough = true
	d.add_child(seller)
	seller.position = SELLER_SPOT
	# A body's front is its -Z; this turns it to the mats on +X.
	seller.face(-PI / 2.0)
	return d


## Which mat the player stands on: &"ammo", &"vest", &"rack" or &"".
func mat_under_player() -> StringName:
	var p := _main.player
	if p.is_driving():
		return &""
	for m: Array in [[&"ammo", AMMO_MAT], [&"vest", VEST_MAT], [&"rack", RACK_MAT]]:
		var at: Vector3 = to_global(m[1])
		if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() <= REACH:
			return m[0]
	return &""


## Whether E means "buy" right now, not "get in the car".
func claims_use() -> bool:
	return mat_under_player() != &""


func _physics_process(_delta: float) -> void:
	var mat := mat_under_player()
	if mat != _on:
		_on = mat
		if mat == &"ammo":
			_main.hud.flash_message("Náboje do zbraně v ruce: E za %d Kčs" % AMMO_COST, 3.0)
		elif mat == &"vest":
			_main.hud.flash_message("Neprůstřelná vesta: E za %d Kčs" % VEST_COST, 3.0)
		elif mat == &"rack":
			var offer := next_offer()
			_main.hud.flash_message("Došly mi kusy, máš všechno." if offer.is_empty() else "%s: E za %d Kčs" % [WeaponSpecs.get_spec(offer[0]).name, offer[1]], 3.0)
	if mat != &"" and Input.is_action_just_pressed("use"):
		_main.hud.flash_message(buy(mat))


## The cheapest gun on the rack the player does not own yet, as [weapon, price], or [].
func next_offer() -> Array:
	for item: Array in STOCK:
		if not item[0] in _main.arsenal.owned():
			return item
	return []


## Sells what mat `what` offers; returns the line to show either way.
func buy(what: StringName) -> String:
	var arsenal := _main.arsenal
	if what == &"rack":
		var offer := next_offer()
		if offer.is_empty():
			return "Došly mi kusy, máš všechno."
		var spec := WeaponSpecs.get_spec(offer[0])
		if not _main.wallet.pay(offer[1]):
			return "%s stojí %d Kčs." % [spec.name, offer[1]]
		arsenal.give(offer[0], spec.get("mag", 0) * RACK_MAGS)
		Sfx.ui(&"till")
		return "Koupeno: %s." % spec.name
	if what == &"ammo":
		var state: WeaponState = arsenal.states.get(arsenal.current)
		if state == null or not state.is_gun():
			return "Na tohle náboje nemám. Vezmi do ruky bouchačku."
		if not _main.wallet.pay(AMMO_COST):
			return "Náboje stojí %d Kčs." % AMMO_COST
		arsenal.give(arsenal.current, state.spec.mag * AMMO_MAGS)
		Sfx.ui(&"till")
		return "Koupeno: %d nábojů." % (state.spec.mag * AMMO_MAGS)
	var health := _main.player.health
	if health.armour >= Health.MAX_ARMOUR:
		return "Vestu už máš."
	if not _main.wallet.pay(VEST_COST):
		return "Vesta stojí %d Kčs." % VEST_COST
	health.add_armour(VEST)
	Sfx.ui(&"till")
	return "Koupeno: vesta."
