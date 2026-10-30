class_name ActThree
extends RefCounted
## Act III, "Tunel": 1993 to 1994. Prosperita's savings vanish to Cyprus, and Pavel finds
## out who signed. All characters, firms and places are fictional.


## Mission 11: the fund's counters are shut "for technical reasons". At night Pavel searches
## the boot of Šustr's car outside the office, past a watchman, and reads the ledger.
static func prosperita(layout: EstateLayout) -> Dictionary:
	var at := func(local: Vector3) -> Vector3: return ActTwo.near(layout, &"prosperita_door", local)
	var boot: Vector3 = at.call(Vector3(12, 0, 10.6))
	return {
		id = &"prosperita",
		title = "PROSPERITA\nHradov, květen 1993",
		start = at.call(Vector3(-22, 0, 16)),
		steps = [
			{type = &"time", minutes = 2 * 60},
			{type = &"spawn", id = &"hlidac", who = &"hlidac", at = at.call(Vector3(-8, 0, 3)), facing = PI / 2.0, tag = &"hlidka", armed = true},
			{type = &"patrol", id = &"hlidac", points = [at.call(Vector3(-9, 0, 3)), at.call(Vector3(9, 0, 3))]},
			{type = &"spawn_car", id = &"sustr_car", kind = &"hranatka", paint = 3, at = at.call(Vector3(12, 0, 8))},
			{type = &"talk", lines = [
				[&"jana", "Proč jste tam v noci šel?"],
				[&"pavel", "Máma nemohla vybrat ani korunu. Na přepážce Prosperity visel papír: z technických důvodů zavřeno."],
				[&"pavel", "Šustr vozil všechno v kufru auta. Účetní knihu taky. Nikomu nevěřil."],
			]},
			{type = &"watch", tag = &"hlidka"},
			{type = &"interact", at = boot, text = "Proplíž se za Šustrovo auto a prohledej kufr (E). Hlídač tě nesmí vidět."},
			{type = &"talk", shot = {from = at.call(Vector3(14, 1.4, 13.5)), at = boot + Vector3.UP * 0.9}, lines = [
				[&"pavel", "Kypr. Aphrodite Trust Limited. Převod z fondu Prosperita: čtyři sta dvacet milionů."],
				[&"pavel", "Mámina kuchyň. Celej barák. Celá Družba."],
				[&"pavel", "A pod tím podpis. L. Bureš."],
			]},
			{type = &"go_to", at = at.call(Vector3(-4, 0, 42)), radius = 6.0, text = "Zmiz, než tě hlídač uvidí."},
			{type = &"talk", lines = [
				[&"jana", "Bureš to věděl."],
				[&"pavel", "Bureš to vymyslel. Šustr jenom počítal. A já jsem jim vozil zákazníky."],
			]},
		],
	}


## Where the steelworks' settling tank stands for mission 12: on open ground beside the works
## gate, in the gate's own frame.
static func tank_at(layout: EstateLayout) -> Vector3:
	return ActTwo.near(layout, &"steelworks_gate", Vector3(22, 0, 14))


## Mission 12: Brko asked about the ledger and has not come home. At dawn Pavel tails the
## Vlčí důl men's van to the steelworks settling tank and finds what they sink there.
static func wolf_hollow(layout: EstateLayout) -> Dictionary:
	var pub := ActOne.front_door(layout, &"pub")
	var tank := tank_at(layout)
	var drums := tank + Vector3(-SetPieces.TANK_SIZE.x / 2.0 - 1.0, 0, -0.8)
	return {
		id = &"wolf_hollow",
		title = "VLČÍ DŮL\nHradov, září 1993",
		start = pub + Vector3(0, 0, 3.0),
		steps = [
			{type = &"time", minutes = 5 * 60 + 10},
			{type = &"set_piece", kind = &"sludge_tank", at = tank},
			{type = &"spawn", id = &"lenka", who = &"lenka", at = pub + Vector3(-1.0, 0, 0.5), facing = PI},
			{type = &"spawn_car", id = &"car", kind = &"lidovka", paint = 2, at = ActOne.kerb_in_front(layout, &"pub") + Vector3(-8, 0, 0), yaw = -PI / 2.0},
			{type = &"spawn_car", id = &"van", kind = &"dvoutaktka", paint = 0, at = ActOne.kerb_in_front(layout, &"pub") + Vector3(14, 0, 0), yaw = -PI / 2.0},
			{type = &"talk", shot = {from = pub + Vector3(-2.6, 1.7, 3.8), at = pub + Vector3(-0.6, 1.5, 0.6)}, lines = [
				[&"lenka", "Pavle. Brko se včera večer neukázal. Ani dneska."],
				[&"lenka", "Ptal se v hospodě po nějaký knize. Že ji prej Šustr ztratil a že ví, kdo ji má."],
				[&"pavel", "To je moje vina."],
				[&"lenka", "Támhle ta Dvoutaktka. Stojí tu od půlnoci. Ti tři v ní nejsou odsud."],
			]},
			{type = &"drive", id = &"van", to = tank + Vector3(0, 0, -SetPieces.TANK_SIZE.z), who = &"exfizl"},
			{type = &"enter_car", at = ActOne.kerb_in_front(layout, &"pub") + Vector3(-8, 0, 0), text = "Nasedni do auta."},
			{type = &"follow", id = &"van", far = 60.0, text = "Jeď za Dvoutaktkou. Ať tě nevidí, ale neztrať ji."},
			{type = &"spawn", id = &"exfizl", who = &"exfizl", at = drums + Vector3(-1.5, 0, 2.5), facing = PI / 2.0, tag = &"gang", armed = true, weapon = &"shotgun"},
			{type = &"spawn", id = &"bratr", who = &"bratr", at = drums + Vector3(-2.5, 0, -1.5), facing = PI / 2.0, tag = &"gang", armed = true},
			{type = &"spawn", id = &"bratr2", who = &"bratr2", at = drums + Vector3(-0.5, 0, -3.0), facing = PI / 2.0, tag = &"gang"},
			{type = &"talk", shot = {from = drums + Vector3(-9, 1.8, 5), at = drums + Vector3(-1, 1.2, 0)}, lines = [
				[&"exfizl", "Další zvědavej. Hoši, ten kanystr louhu ještě nevylívejte."],
				[&"bratr", "Šustr říkal jenom ten jeden v teplákách."],
				[&"exfizl", "Šustr platí od kusu."],
			]},
			{type = &"defeat", tag = &"gang", text = "Vypořádej se s nimi."},
			{type = &"interact", at = drums + Vector3(-0.8, 0, 0), text = "Podívej se k sudům (E)."},
			{type = &"talk", shot = {from = drums + Vector3(-3.5, 1.5, 2.0), at = drums + Vector3(0, 0.6, -0.6)}, lines = [
				[&"pavel", "Mikina. S pruhama. Ta, ve který vyšel z basy."],
				[&"jana", "..."],
				[&"pavel", "Ten den jsem přestal dělat pro Starýho. Jenom on to ještě nevěděl."],
			]},
			{type = &"lose_wanted", text = "Zmiz od ocelárny."},
		],
	}
