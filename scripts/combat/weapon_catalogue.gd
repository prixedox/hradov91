class_name WeaponCatalogue
extends RefCounted
## Hradov's own weapons beside the engine's twelve, for thirty in all: each is drawn, animated
## and heard as a built-in it resembles (`looks`) and sits in that weapon's number-key group.
## Fictional names, no real makes or models.

## Groups: 0 melee, 1 pistols, 2 shotguns, 3 machine pistols, 4 rifles, 5 thrown.
const WEAPONS := {
	&"knuckles": {name = "boxer", kind = &"melee", damage = 14.0, cooldown = 0.35, reach = 1.2, looks = &"fists", group = 0},
	&"machete": {name = "mačeta", kind = &"melee", damage = 38.0, cooldown = 0.6, reach = 1.5, looks = &"knife", group = 0},
	&"pipe": {name = "trubka", kind = &"melee", damage = 24.0, cooldown = 0.8, reach = 1.5, looks = &"crowbar", group = 0},
	&"shovel": {name = "lopata", kind = &"melee", damage = 26.0, cooldown = 0.95, reach = 1.9, looks = &"bat", group = 0},
	&"hockey_stick": {name = "hokejka", kind = &"melee", damage = 18.0, cooldown = 0.7, reach = 2.0, looks = &"bat", group = 0},
	&"chain": {name = "řetěz", kind = &"melee", damage = 20.0, cooldown = 0.65, reach = 1.8, looks = &"bat", group = 0},
	# A six-shot revolver: slow to load, but each round lands like the Sokol's.
	&"revolver": {
		name = "Revolver Bubák", kind = &"hitscan", damage = 40.0, cooldown = 0.45, mag = 6,
		reload = 2.6, range = 70.0, spread_move = 2.2, spread_aim = 0.45, pickup_ammo = 12, kick = 0.35,
		looks = &"sokol", group = 1,
	},
	&"pocket_pistol": {
		name = "Kapesní pistole", kind = &"hitscan", damage = 16.0, cooldown = 0.2, mag = 8,
		reload = 1.2, range = 45.0, spread_move = 2.0, spread_aim = 0.7, pickup_ammo = 16, kick = 0.12,
		looks = &"pistol", group = 1,
	},
	&"target_pistol": {
		name = "Sportovní pistole", kind = &"hitscan", damage = 22.0, cooldown = 0.3, mag = 10,
		reload = 1.5, range = 110.0, spread_move = 1.4, spread_aim = 0.15, pickup_ammo = 20, kick = 0.12,
		looks = &"pistol", group = 1,
	},
	# The hunter's side-by-side: two barrels, a tighter cone and a longer reach than the sawn-off.
	&"double_barrel": {
		name = "Kozlice", kind = &"hitscan", damage = 16.0, cooldown = 0.35, mag = 2,
		reload = 2.6, range = 45.0, spread_move = 5.0, spread_aim = 2.5,
		pellets = 8, falloff_from = 8.0, falloff_to = 35.0, knock_down = 7.0,
		pickup_ammo = 8, kick = 0.6, two_handed = true, looks = &"shotgun", group = 2,
	},
	&"pump_shotgun": {
		name = "Pumpa", kind = &"hitscan", damage = 12.0, cooldown = 0.75, mag = 6,
		reload = 3.2, range = 32.0, spread_move = 6.0, spread_aim = 4.0,
		pellets = 8, falloff_from = 5.0, falloff_to = 24.0, knock_down = 5.0,
		pickup_ammo = 12, kick = 0.55, two_handed = true, looks = &"shotgun", group = 2,
	},
	&"hornet": {
		name = "Sršeň", kind = &"hitscan", damage = 7.0, cooldown = 0.055, mag = 25,
		reload = 1.3, range = 40.0, spread_move = 3.5, spread_aim = 1.3,
		auto = true, climb = 0.6, climb_max = 7.0, climb_recover = 10.0, pickup_ammo = 50, kick = 0.08,
		looks = &"vosa", group = 3,
	},
	&"bumblebee": {
		name = "Čmelák", kind = &"hitscan", damage = 13.0, cooldown = 0.11, mag = 32,
		reload = 1.9, range = 60.0, spread_move = 3.0, spread_aim = 0.9,
		auto = true, climb = 0.5, climb_max = 6.0, climb_recover = 9.0, pickup_ammo = 32, kick = 0.14,
		looks = &"vosa", group = 3,
	},
	&"carbine": {
		name = "Karabina", kind = &"hitscan", damage = 38.0, cooldown = 0.3, mag = 10,
		reload = 2.2, range = 150.0, spread_move = 3.0, spread_aim = 0.3,
		pickup_ammo = 20, kick = 0.3, two_handed = true, looks = &"samopal", group = 4,
	},
	# A hunting rifle with a scope: slower than the army's bolt-action, longer and truer.
	&"hunting_rifle": {
		name = "Lovecká kulovnice", kind = &"hitscan", damage = 150.0, cooldown = 1.6, mag = 4,
		reload = 3.4, range = 280.0, spread_move = 5.0, spread_aim = 0.06,
		pickup_ammo = 8, kick = 0.55, two_handed = true, looks = &"bolt_rifle", group = 4,
	},
	&"machine_gun": {
		name = "Lehký kulomet", kind = &"hitscan", damage = 22.0, cooldown = 0.09, mag = 60,
		reload = 4.5, range = 130.0, spread_move = 5.0, spread_aim = 1.2,
		auto = true, climb = 1.0, climb_max = 9.0, climb_recover = 6.0, pickup_ammo = 60, kick = 0.3, two_handed = true,
		looks = &"samopal", group = 4,
	},
	&"dynamite": {
		name = "Dynamit", kind = &"thrown", damage = 200.0, cooldown = 1.0, mag = 1,
		reload = 0.6, radius = 8.0, throw_speed = 13.0, fuse = 3.5, pickup_ammo = 2,
		looks = &"grenade", group = 5,
	},
	# Loud and harmless enough: it scatters a crowd and makes people drop what they hold.
	&"firecracker": {
		name = "Petarda", kind = &"thrown", damage = 6.0, cooldown = 0.5, mag = 1,
		reload = 0.3, radius = 3.0, throw_speed = 16.0, fuse = 1.5, pickup_ammo = 6,
		looks = &"grenade", group = 5,
	},
}

static var _registered := false


## Registers every weapon with WeaponSpecs, once.
static func register_all() -> void:
	if _registered:
		return
	_registered = true
	for id: StringName in WEAPONS:
		if not WeaponSpecs.register(id, WEAPONS[id]):
			push_error("WeaponCatalogue: %s did not register; see the WeaponSpecs error above" % id)
