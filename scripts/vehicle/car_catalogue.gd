class_name CarCatalogue
extends RefCounted
## Hradov's own cars beside the engine's three: about forty fictional models of the early 90s
## (old Eastern saloons, new boxy hatchbacks, the first Western imports), made from a few body
## classes with a model's own tweaks, and registered with CarSpecs. All names and designs are
## made up.

## Body classes: proportions and handling that a model starts from.
const CLASSES := {
	&"saloon": {
		mass = 1000.0, top_speed = 38.0, engine_force = 4400.0, drive = &"rear",
		body = Vector3(1.66, 0.74, 4.4), cabin = Vector3(1.5, 0.6, 2.1), cabin_offset = 0.0, wheelbase = 2.55, track = 1.38,
		shape = {nose_drop = 0.25, nose_len = 0.5, tail_drop = 0.2, tail_len = 0.5, screen = 0.45, rear_screen = 0.35, shoulder = 0.12},
	},
	&"hatch": {
		mass = 850.0, top_speed = 38.0, engine_force = 4300.0, drive = &"front",
		body = Vector3(1.6, 0.74, 3.7), cabin = Vector3(1.48, 0.62, 2.1), cabin_offset = 0.35, wheelbase = 2.4, track = 1.36,
		shape = {nose_drop = 0.22, nose_len = 0.3, tail_drop = 0.1, tail_len = 0.18, screen = 0.5, rear_screen = 0.15, shoulder = 0.12},
	},
	&"estate": {
		mass = 1100.0, top_speed = 36.0, engine_force = 4400.0, drive = &"rear",
		body = Vector3(1.68, 0.76, 4.5), cabin = Vector3(1.52, 0.62, 2.7), cabin_offset = 0.45, wheelbase = 2.6, track = 1.4,
		shape = {nose_drop = 0.25, nose_len = 0.5, tail_drop = 0.05, tail_len = 0.12, screen = 0.45, rear_screen = 0.08, shoulder = 0.1},
	},
	&"coupe": {
		mass = 950.0, top_speed = 44.0, engine_force = 5200.0, drive = &"rear",
		body = Vector3(1.66, 0.68, 4.2), cabin = Vector3(1.42, 0.52, 1.7), cabin_offset = 0.25, wheelbase = 2.4, track = 1.4,
		shape = {nose_drop = 0.3, nose_len = 0.7, tail_drop = 0.25, tail_len = 0.6, screen = 0.6, rear_screen = 0.6, shoulder = 0.14},
	},
	&"van": {
		mass = 1500.0, top_speed = 32.0, engine_force = 5000.0, drive = &"rear",
		body = Vector3(1.8, 1.0, 4.6), cabin = Vector3(1.74, 0.85, 3.4), cabin_offset = 0.5, wheelbase = 2.7, track = 1.5,
		shape = {nose_drop = 0.1, nose_len = 0.25, tail_drop = 0.0, tail_len = 0.05, screen = 0.3, rear_screen = 0.02, shoulder = 0.08},
	},
	&"pickup": {
		mass = 1300.0, top_speed = 34.0, engine_force = 4800.0, drive = &"rear",
		body = Vector3(1.72, 0.8, 4.6), cabin = Vector3(1.6, 0.66, 1.4), cabin_offset = -0.6, wheelbase = 2.75, track = 1.45,
		shape = {nose_drop = 0.2, nose_len = 0.45, tail_drop = 0.0, tail_len = 0.05, screen = 0.3, rear_screen = 0.05, shoulder = 0.08},
	},
	&"offroad": {
		mass = 1450.0, top_speed = 33.0, engine_force = 5200.0, drive = &"rear",
		body = Vector3(1.7, 0.95, 3.9), cabin = Vector3(1.6, 0.75, 2.2), cabin_offset = 0.35, wheelbase = 2.3, track = 1.45,
		shape = {nose_drop = 0.08, nose_len = 0.2, tail_drop = 0.02, tail_len = 0.05, screen = 0.2, rear_screen = 0.03, shoulder = 0.06},
	},
	&"limo": {
		mass = 1700.0, top_speed = 42.0, engine_force = 6200.0, drive = &"rear",
		body = Vector3(1.85, 0.78, 5.2), cabin = Vector3(1.62, 0.62, 2.6), cabin_offset = 0.05, wheelbase = 3.1, track = 1.55,
		shape = {nose_drop = 0.22, nose_len = 0.75, tail_drop = 0.18, tail_len = 0.7, screen = 0.5, rear_screen = 0.4, shoulder = 0.14},
	},
	&"sports": {
		mass = 1000.0, top_speed = 52.0, engine_force = 6800.0, drive = &"rear",
		body = Vector3(1.75, 0.6, 4.2), cabin = Vector3(1.4, 0.45, 1.6), cabin_offset = 0.35, wheelbase = 2.4, track = 1.5,
		shape = {nose_drop = 0.45, nose_len = 0.9, tail_drop = 0.3, tail_len = 0.5, screen = 0.75, rear_screen = 0.7, shoulder = 0.16},
	},
	&"minibus": {
		mass = 1900.0, top_speed = 30.0, engine_force = 5600.0, drive = &"rear",
		body = Vector3(1.9, 1.15, 4.9), cabin = Vector3(1.84, 0.85, 4.3), cabin_offset = 0.15, wheelbase = 2.9, track = 1.6,
		shape = {nose_drop = 0.05, nose_len = 0.15, tail_drop = 0.0, tail_len = 0.03, screen = 0.12, rear_screen = 0.02, shoulder = 0.1},
	},
}

## How a model is trimmed for its era: the Eastern 60s–70s (chrome, round lamps), the 80s
## (black plastic, square lamps) and a Western import of 1991 (painted bumpers, slim lamps).
const ERAS := {
	&"old": {bumper = &"chrome", head = &"round", rim = Color("c4c6c8"), hub = Color("e0e2e4"), holes = 4, paint = &"car_paint", rim_radius = 0.2},
	&"eighties": {bumper = &"black", head = &"rect", rim = Color("8e9092"), hub = Color("1e1e1e"), holes = 4, paint = &"car_paint", rim_radius = 0.205},
	&"import": {bumper = &"body", head = &"slim", rim = Color("b8babd"), hub = Color("9a9c9f"), holes = 5, paint = &"car_paint_modern", rim_radius = 0.23},
}

## Each model: [kind, name, class, era, length factor, power factor, two-stroke, how common
## in traffic (0 never: special cars that only stories and dealers bring)].
const MODELS := [
	[&"kometa", "Kometa", &"saloon", &"old", 1.0, 1.0, false, 3],
	[&"rubin", "Rubín", &"saloon", &"old", 1.04, 1.08, false, 2],
	[&"zora", "Zora", &"saloon", &"eighties", 0.98, 1.0, false, 3],
	[&"plamen", "Plamen", &"saloon", &"eighties", 1.02, 1.1, false, 2],
	[&"hvezda", "Hvězda", &"saloon", &"import", 1.03, 1.25, false, 1],
	[&"mrak", "Mrak", &"saloon", &"old", 1.08, 0.95, false, 1],
	[&"brouk", "Brouk", &"hatch", &"old", 0.88, 0.85, true, 3],
	[&"jiskra", "Jiskra", &"hatch", &"eighties", 0.95, 1.0, false, 3],
	[&"kanarek", "Kanárek", &"hatch", &"eighties", 0.9, 0.9, false, 2],
	[&"sip", "Šíp", &"hatch", &"import", 1.0, 1.2, false, 2],
	[&"vlnka", "Vlnka", &"hatch", &"import", 0.92, 1.05, false, 1],
	[&"skrivan", "Skřivan", &"hatch", &"old", 0.85, 0.8, true, 2],
	[&"kombik", "Kombík", &"estate", &"old", 1.0, 0.95, false, 2],
	[&"pohoda", "Pohoda", &"estate", &"eighties", 1.0, 1.0, false, 2],
	[&"cestovatel", "Cestovatel", &"estate", &"import", 1.04, 1.2, false, 1],
	[&"chalupar", "Chalupář", &"estate", &"old", 0.96, 0.9, true, 2],
	[&"strela", "Střela", &"coupe", &"old", 1.0, 1.0, false, 1],
	[&"blesk", "Blesk", &"coupe", &"eighties", 1.0, 1.1, false, 1],
	[&"kondor", "Kondor", &"coupe", &"import", 1.05, 1.25, false, 1],
	[&"pracant", "Pracant", &"van", &"old", 1.0, 1.0, false, 2],
	[&"dodavka", "Dodávka 12", &"van", &"eighties", 1.05, 1.05, false, 2],
	[&"pekar", "Pekař", &"van", &"old", 0.95, 0.95, true, 1],
	[&"stehovak", "Stěhovák", &"van", &"import", 1.08, 1.15, false, 1],
	[&"valnik", "Valník", &"pickup", &"old", 1.0, 1.0, false, 2],
	[&"farmar", "Farmář", &"pickup", &"eighties", 1.04, 1.05, false, 1],
	[&"stavbyvedouci", "Stavbyvedoucí", &"pickup", &"import", 1.02, 1.2, false, 1],
	[&"kamzik", "Kamzík", &"offroad", &"old", 1.0, 1.0, false, 1],
	[&"medved", "Medvěd", &"offroad", &"eighties", 1.06, 1.1, false, 1],
	[&"lovec", "Lovec", &"offroad", &"import", 1.08, 1.25, false, 1],
	[&"generalka", "Generálka", &"limo", &"old", 1.0, 1.0, false, 0],
	[&"tajemnik", "Tajemník", &"limo", &"eighties", 0.96, 1.0, false, 1],
	[&"barona", "Barona", &"limo", &"import", 1.04, 1.2, false, 1],
	[&"rarasek", "Rarášek", &"sports", &"old", 0.95, 0.9, false, 0],
	[&"furie", "Fúrie", &"sports", &"eighties", 1.0, 1.0, false, 1],
	[&"divoka", "Divoká", &"sports", &"import", 1.02, 1.15, false, 1],
	[&"vylet", "Výlet", &"minibus", &"old", 1.0, 1.0, false, 1],
	[&"zajezd", "Zájezd", &"minibus", &"eighties", 1.05, 1.05, false, 1],
	[&"sanitka", "Sanitka", &"van", &"eighties", 1.05, 1.1, false, 0],
	[&"pojizdna", "Pojízdná prodejna", &"van", &"old", 1.1, 0.9, false, 0],
	[&"taxik", "Taxík", &"saloon", &"eighties", 1.0, 1.05, false, 1],
]

static var _registered := false


## Registers every model with CarSpecs, once.
static func register_all() -> void:
	if _registered:
		return
	_registered = true
	for m: Array in MODELS:
		if not CarSpecs.register(m[0], spec(m)):
			push_error("CarCatalogue: model %s did not register; see the CarSpecs error above" % m[0])


## The CarSpecs spec for a MODELS row.
static func spec(model: Array) -> Dictionary:
	var c: Dictionary = CLASSES[model[2]]
	var era: Dictionary = ERAS[model[3]]
	var length: float = model[4]
	var power: float = model[5]
	var two_stroke: bool = model[6]
	var body: Vector3 = c.body
	var cabin: Vector3 = c.cabin
	return {
		name = model[1], mass = c.mass * length, top_speed = c.top_speed * sqrt(power) * (0.85 if two_stroke else 1.0),
		engine_force = c.engine_force * power, reverse_speed = 6.0, drive = c.drive,
		engine = &"two" if two_stroke else &"four",
		body = Vector3(body.x, body.y, body.z * length), cabin = Vector3(cabin.x, cabin.y, cabin.z * length),
		cabin_offset = c.cabin_offset * length, wheelbase = c.wheelbase * length, track = c.track,
		smoke_tint = Color("7f8fa8") if two_stroke else Color("8a8a8a"),
		shape = (c.shape as Dictionary).duplicate(),
		style = {
			bumper = era.bumper, head = era.head, rear_doors = model[2] in [&"saloon", &"estate", &"limo", &"hatch"],
			rim = era.rim, hub = era.hub, holes = era.holes, tail = Vector2(0.25, 0.14) if model[3] != &"old" else Vector2(0.14, 0.18),
			grille = &"slats" if model[3] != &"old" else &"bars", deck_louvres = false,
			rear_wiper = model[2] in [&"hatch", &"estate", &"offroad", &"van", &"minibus"], white_roof = model[3] == &"old" and length < 0.9,
			paint = era.paint, rim_radius = era.rim_radius,
		},
	}


## Every kind a passer-by might drive or park: the engine's three, which stay the most
## common, then the catalogue's by how common each is.
static func everyday() -> Array[StringName]:
	register_all()
	var out: Array[StringName] = []
	for kind: StringName in CarSpecs.KINDS:
		for i in 4:
			out.append(kind)
	for m: Array in MODELS:
		for i in m[7]:
			out.append(m[0])
	return out


## A kind for an everyday car that is always the same for `seed`: parked cars in a layout.
static func for_seed(seed: int) -> StringName:
	var kinds := everyday()
	return kinds[absi(hash(seed)) % kinds.size()]


## A kind for an everyday car, picked with `rng`.
static func pick(rng: RandomNumberGenerator) -> StringName:
	var kinds := everyday()
	return kinds[rng.randi() % kinds.size()]
