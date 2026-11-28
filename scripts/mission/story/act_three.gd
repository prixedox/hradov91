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


## Mission 13: Starý sends Pavel to kill Šustr, "the man who robbed your mother". At the rail
## yard Mareš has sold them all to the Doctor; Šustr runs with the money and is run down.
static func the_old_man(layout: EstateLayout) -> Dictionary:
	var gate := func(local: Vector3) -> Vector3: return ActTwo.near(layout, &"bazaar_gate", local)
	var yard := func(local: Vector3) -> Vector3: return ActTwo.near(layout, &"rail_yard", local)
	return {
		id = &"the_old_man",
		title = "STARÝ\nHradov, listopad 1993",
		start = gate.call(Vector3(0, 0, 6)),
		steps = [
			{type = &"time", minutes = 17 * 60 + 40},
			{type = &"spawn", id = &"bures", who = &"bures", at = gate.call(Vector3(1.2, 0, 1.6)), facing = PI},
			{type = &"talk", shot = {from = gate.call(Vector3(-2.4, 1.7, 5.0)), at = gate.call(Vector3(1.0, 1.5, 1.6))}, lines = [
				[&"bures", "Vím, že víš o Kypru, Pavle. Šustr je neopatrnej. Ty taky."],
				[&"bures", "Všichni jsme udělali chyby. Šustr tu svoji udělal moc velkou. Je v kolejišti a chystá se zmizet."],
				[&"bures", "Ten, kdo okradl tvoji mámu. Vyřeš to."],
				[&"pavel", "A Brko? Kdo vyřešil Brka?"],
				[&"bures", "Zdeněk byl jako můj syn. Proto to musíš udělat ty, a ne někdo cizí."],
			]},
			{type = &"give", weapon = &"pistol", ammo = 48},
			{type = &"go_to", at = yard.call(Vector3(0, 0, 6)), radius = 14.0, text = "Jeď do kolejiště."},
			{type = &"spawn", id = &"sustr", who = &"sustr", at = yard.call(Vector3(-6, 0, -8)), facing = 0.0},
			{type = &"spawn", id = &"mares", who = &"mares", at = yard.call(Vector3(-4, 0, -7)), facing = 0.0},
			{type = &"spawn_car", id = &"sustr_car", kind = &"hranatka", paint = 3, at = yard.call(Vector3(-10, 0, -10))},
			{type = &"spawn", id = &"b1", who = &"brigadnik", at = yard.call(Vector3(6, 0, -6)), facing = 0.0, tag = &"brigada", armed = true, weapon = &"vosa"},
			{type = &"spawn", id = &"b2", who = &"brigadnik2", at = yard.call(Vector3(8, 0, -9)), facing = 0.0, tag = &"brigada", armed = true, weapon = &"shotgun"},
			{type = &"spawn", id = &"b3", who = &"brigadnik3", at = yard.call(Vector3(4, 0, -12)), facing = 0.0, tag = &"brigada", armed = true, weapon = &"vosa"},
			{type = &"talk", shot = {from = yard.call(Vector3(-0.5, 1.7, -2.5)), at = yard.call(Vector3(-4.5, 1.4, -8))}, lines = [
				[&"mares", "Konvička. Starej vás poslal pozdě. Doktor platí líp a hned."],
				[&"sustr", "Pane kapitáne, vy jste slíbil, že..."],
				[&"brigadnik", "Doktor pozdravuje. Bureš je minulost, pane inženýre. A vy taky, řidiči."],
			]},
			{type = &"defeat", tag = &"brigada", text = "Přežij přestřelku v kolejišti."},
			{type = &"flee", id = &"sustr_car", who = &"sustr"},
			{type = &"stop_car", id = &"sustr_car", text = "Šustr ujíždí s penězi! Zastav ho."},
			{type = &"talk", lines = [
				[&"sustr", "Konvičko... polovinu. Můžete mít polovinu. Kypr, jachta, cokoliv."],
				[&"pavel", "Moje máma tam má čtyřicet tisíc. Na novou kuchyň."],
				[&"sustr", "Bureš vás zabije, až zjistí, že žiju."],
				[&"pavel", "Bureš je minulost. Řekl to tvůj kamarád z lázní."],
				[&"jana", "Zabil jste ho?"],
				[&"pavel", "Ne. Svázal jsem ho jeho vlastní kravatou, vzal jsem kufřík s druhou knihou a zavolal policii z budky. Poprvé v životě."],
			]},
			{type = &"lose_wanted", text = "Zmiz, než přijede policie. Teď už ta správná."},
		],
	}


## Mission 14: Pavel turns witness. He hands both ledgers to the investigator from Prague,
## then has to get his mother out of block A and to police headquarters alive.
static func the_witness(layout: EstateLayout) -> Dictionary:
	var hq := func(local: Vector3) -> Vector3: return ActTwo.near(layout, &"police_hq", local)
	var home := layout.spawn
	return {
		id = &"the_witness",
		title = "SVĚDEK\nHradov, leden 1994",
		start = hq.call(Vector3(0, 0, 5)),
		steps = [
			{type = &"time", minutes = 18 * 60 + 30},
			{type = &"spawn", id = &"hana", who = &"hana", at = hq.call(Vector3(0.6, 0, 1.4)), facing = PI},
			{type = &"spawn_car", id = &"car", kind = &"lidovka", paint = 2, at = Vector3(hq.call(Vector3.ZERO).x - 8, 0, Hradov.avenue_z() + 2.5), yaw = PI / 2.0},
			{type = &"talk", shot = {from = hq.call(Vector3(-2.2, 1.7, 4.4)), at = hq.call(Vector3(0.6, 1.5, 1.4))}, lines = [
				[&"hana", "JUDr. Kratochvílová, útvar pro odhalování organizovaného zločinu. Z Prahy. Vy jste ten řidič."],
				[&"pavel", "Dvě knihy. Šustrova a Burešova. Kypr, převody, podpisy. A jména."],
				[&"hana", "S tímhle Bureš sedne. Možná. Ale vy budete potřebovat ochranu. A vaše rodina hned."],
				[&"pavel", "Bureš už to ví."],
				[&"hana", "Pak nečekejte na mě. Přivezte matku sem. Já vám otevřu bránu."],
			]},
			{type = &"give", weapon = &"vosa", ammo = 120},
			{type = &"enter_car", at = Vector3(hq.call(Vector3.ZERO).x - 8, 0, Hradov.avenue_z() + 2.5), text = "Nasedni do auta."},
			{type = &"spawn", id = &"marie", who = &"marie", at = home + Vector3(1.2, 0, 1.4), facing = PI},
			{type = &"protect", id = &"marie"},
			{type = &"drive_to", at = home + Vector3(0, 0, 10), radius = 10.0, limit = 150.0, text = "Do Družby pro mámu, než tam dorazí Burešovi lidé."},
			{type = &"spawn", id = &"v1", who = &"thug", at = home + Vector3(-14, 0, 14), facing = PI * 0.75, tag = &"vrazi", armed = true, weapon = &"shotgun"},
			{type = &"spawn", id = &"v2", who = &"thug2", at = home + Vector3(16, 0, 16), facing = -PI * 0.75, tag = &"vrazi", armed = true, weapon = &"vosa"},
			{type = &"spawn", id = &"v3", who = &"brigadnik", at = home + Vector3(0, 0, 28), facing = 0.0, tag = &"vrazi", armed = true},
			{type = &"talk", shot = {from = home + Vector3(-2.0, 1.7, 5.0), at = home + Vector3(1.0, 1.4, 1.4)}, lines = [
				[&"marie", "Pavle? Co se děje? Kdo jsou ti lidé?"],
				[&"pavel", "Mami, nic si neber. Jedeme hned."],
			]},
			{type = &"defeat", tag = &"vrazi", text = "Ochraň mámu!"},
			{type = &"board", id = &"marie", text = "Zastav u mámy, ať nastoupí."},
			{type = &"wanted", crime = Wanted.Crime.MURDER},
			{type = &"drive_to", at = hq.call(Vector3(0, 0, 8)), radius = 14.0, text = "Dovez mámu na policejní ředitelství. Celé město jde po tobě."},
			{type = &"leave", id = &"marie", text = "Zastav u brány."},
			{type = &"talk", shot = {from = hq.call(Vector3(-2.2, 1.7, 4.4)), at = hq.call(Vector3(0.6, 1.5, 1.4))}, lines = [
				[&"hana", "Jste tu. Oba. Brána je zavřená a za ní jste v bezpečí."],
				[&"marie", "Pavle... Pan Bureš byl takovej gentleman."],
				[&"pavel", "Já vím, mami. Proto jsme tady."],
			]},
		],
	}


## The epilogue: autumn 1999 in the railway buffet. The tape clicks off, Pavel says how it
## ended for everyone, and walks out past a black car that has its engine running.
static func the_buffet(layout: EstateLayout) -> Dictionary:
	var door := func(local: Vector3) -> Vector3: return ActTwo.near(layout, &"buffet_door", local)
	return {
		id = &"the_buffet",
		title = "BUFET\nHradov, podzim 1999",
		start = door.call(Vector3(0, 0, 4)),
		steps = [
			{type = &"time", minutes = 16 * 60 + 50},
			{type = &"spawn", id = &"jana", who = &"jana", at = door.call(Vector3(0.8, 0, 1.2)), facing = PI},
			{type = &"spawn_car", id = &"black", kind = &"hranatka", paint = 0, at = door.call(Vector3(12, 0, 10))},
			{type = &"talk", shot = {from = door.call(Vector3(-2.2, 1.6, 4.0)), at = door.call(Vector3(0.6, 1.5, 1.2))}, lines = [
				[&"jana", "A dál?"],
				[&"pavel", "Bureš dostal čtyři roky za podvod. Za Brka nic. Po třech ho pustili za dobré chování."],
				[&"pavel", "Doktor zmizel. Prý je na Krymu, prý v Praze, prý v zemi."],
				[&"pavel", "Mareš se utopil při rybaření. Ve Vlčím dole. Nikdo nevěděl, že rybaří."],
				[&"jana", "A vaše matka?"],
				[&"pavel", "Z Prosperity dostala zpátky čtyři procenta. Kuchyň nemá dodnes."],
				[&"pavel", "Ta uklízečka z herny mi každý Vánoce posílá pohled. Nevím, kde vzala adresu.", [&"cleaner", &"saved"]],
				[&"pavel", "Ta uklízečka z herny svědčila u soudu. Ruce v rukavicích. Na mě se ani nepodívala.", [&"cleaner", &"left"]],
				[&"pavel", "A z Vídně mi jednou přišla pohlednice. Bez podpisu. Jen: děkuju.", [&"witness", &"spared"]],
				[&"pavel", "A za ocelárnou leží chlap, o kterým nikdo nic neví. Jen já. A Mareš, dokud žil.", [&"witness", &"killed"]],
				[&"jana", "A vy?"],
				[&"pavel", "Já mám jiný jméno, jinou práci a vlak za dvacet minut. Vypněte to, prosím."],
			]},
			{type = &"go_to", at = door.call(Vector3(0, 0, 14)), radius = 4.0, text = "Odejdi z bufetu."},
			{type = &"drive", id = &"black", to = door.call(Vector3(0, 0, 80))},
			{type = &"talk", shot = {from = door.call(Vector3(-6, 1.4, 16)), at = door.call(Vector3(10, 1.0, 10))}, lines = [
				[&"jana", "Pane Konvička! Ještě jedna otázka..."],
				[&"pavel", "..."],
			]},
			{type = &"wait", seconds = 3.0},
		],
	}
