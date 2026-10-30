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
