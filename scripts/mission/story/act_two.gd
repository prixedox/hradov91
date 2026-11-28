class_name ActTwo
extends RefCounted
## Act II, "Kupóny": 1992. It opens in Družba, where the herna still pays the Doctor and
## Prosperita sells coupon dreams in the estate hall. All characters are fictional.


## Mission 5: Starý wants the Doctor's herna gone. Pavel pours the petrol at night and
## finds out too late that the cleaner is still inside.
static func stocktaking(layout: EstateLayout) -> Dictionary:
	var garages := ActOne.building(layout, &"garage_row")
	var yard := Vector3(garages.get_center().x, 0, garages.end.y + 4.0)
	var herna := ActOne.front_door(layout, &"herna")
	var herna_rect := ActOne.building(layout, &"herna")
	# The flames stand across the herna's whole front, just off the wall.
	var blaze := Vector3(herna_rect.get_center().x, 0, herna_rect.end.y + 0.6)
	return {
		id = &"stocktaking",
		title = "INVENTURA\nHradov, březen 1992",
		start = yard + Vector3(4, 0, 4),
		steps = [
			{type = &"time", minutes = 90},
			{type = &"spawn", id = &"brko", who = &"brko", at = yard, facing = PI},
			{type = &"talk", shot = {from = yard + Vector3(2.4, 1.7, 3.4), at = yard + Vector3(0, 1.4, 0)}, lines = [
				[&"brko", "Starej má pro tebe inventuru."],
				[&"pavel", "Inventuru?"],
				[&"brko", "Herna pořád platí Doktorovi. Tak herna nebude. Kanystr máš v kufru."],
				[&"brko", "V noci tam nikdo není. Polejt, škrtnout, zmizet."],
			]},
			{type = &"go_to", at = herna + Vector3(0, 0, 2.5), radius = 3.0, text = "Dojdi s kanystrem k herně."},
			{type = &"ignite", at = herna + Vector3(0, 0, 1.2), fire_at = blaze, size = Vector3(herna_rect.size.x, 3.0, 1.2), text = "Polij vchod benzínem a zapal (E)."},
			{type = &"wait", seconds = 1.5},
			{type = &"spawn", id = &"uklizecka", who = &"uklizecka", at = herna + Vector3(1.6, 0, 0.8), facing = PI},
			{type = &"talk", shot = {from = herna + Vector3(-3.0, 1.7, 5.0), at = herna + Vector3(1.0, 1.4, 0.8)}, lines = [
				[&"uklizecka", "Pomoc! Je tu někdo?! Hoří!"],
				[&"pavel", "Do háje. Někdo tam je."],
			]},
			{type = &"protect", id = &"uklizecka"},
			{type = &"meet", id = &"uklizecka", limit = 25.0, record = [&"cleaner", &"saved"], lapse = [&"cleaner", &"left"], text = "Vytáhni uklízečku od ohně (E), nebo ji tam nech."},
			{type = &"talk", when = [&"cleaner", &"saved"], shot = {from = herna + Vector3(-3.0, 1.7, 5.0), at = herna + Vector3(1.0, 1.4, 0.8)}, lines = [
				[&"uklizecka", "Pane... děkuju. Já tam jenom myla podlahy."],
				[&"pavel", "Běžte domů, paní. A nikomu nic."],
			]},
			{type = &"talk", when = [&"cleaner", &"left"], shot = {from = herna + Vector3(-3.0, 1.7, 5.0), at = herna + Vector3(1.0, 1.4, 0.8)}, lines = [
				[&"uklizecka", "Pomoc! Moje ruce...!"],
				[&"pavel", "Zmizni, Konvičko. Hasiči ji vytáhnou. Musej."],
			]},
			{type = &"wanted", crime = Wanted.Crime.GUNFIRE},
			{type = &"lose_wanted", text = "Hoří! Zmiz, než přijedou fízlové a hasiči."},
			{type = &"meet", id = &"brko", text = "Vrať se za Brkem ke garážím (E)."},
			{type = &"talk", when = [&"cleaner", &"saved"], shot = {from = yard + Vector3(2.4, 1.7, 3.4), at = yard + Vector3(0, 1.4, 0)}, lines = [
				[&"brko", "Slyšel jsem, že jsi tam někoho tahal z ohně."],
				[&"pavel", "Uklízečku. Neměl tam nikdo bejt."],
				[&"brko", "Starej to vědět nemusí. Ale Doktor teď ví, kdo jsi."],
				[&"jana", "Litoval jste toho?"],
				[&"pavel", "Tý herny ne. Toho, jak málo chybělo."],
			]},
			{type = &"talk", when = [&"cleaner", &"left"], shot = {from = yard + Vector3(2.4, 1.7, 3.4), at = yard + Vector3(0, 1.4, 0)}, lines = [
				[&"brko", "Hasiči tam našli uklízečku. Žije. Ruce má na maděru."],
				[&"pavel", "Neměl tam nikdo bejt."],
				[&"brko", "Neměl. Starej to vědět nemusí. Ale Doktor teď ví, kdo jsi."],
				[&"jana", "Litoval jste toho?"],
				[&"pavel", "Každej den. Ne tý herny."],
			]},
			{type = &"pay", amount = 3000},
		],
	}


## Mission 6: Prosperita tours the estate selling coupon dreams. Pavel drives Šustr between
## meetings the Doctor's people break up, and comes home to find his mother has signed.
static func coupon_book(layout: EstateLayout) -> Dictionary:
	var home := layout.spawn
	var car_spot := Hradov.at(Vector3(96, 0, 95))
	# Block B's entrance side and the tower's, where the meetings are held.
	var hall_one := Hradov.at(Vector3(262, 0, 80))
	var hall_two := Hradov.at(Vector3(192, 0, 290))
	return {
		id = &"coupon_book",
		title = "KUPÓNOVÁ KNÍŽKA\nHradov, duben 1992",
		start = home + Vector3(4, 0, 6),
		steps = [
			{type = &"time", minutes = 10 * 60},
			{type = &"spawn", id = &"marie", who = &"marie", at = home + Vector3(1.2, 0, 1.4), facing = PI},
			{type = &"spawn", id = &"sustr", who = &"sustr", at = car_spot + Vector3(2.6, 0, 0), facing = PI / 2.0},
			{type = &"spawn_car", id = &"prosperita", kind = &"hranatka", paint = 3, at = car_spot},
			{type = &"talk", shot = {from = home + Vector3(-1.8, 1.7, 4.4), at = home + Vector3(1.0, 1.4, 1.4)}, lines = [
				[&"marie", "Pavle, dneska jsou v sídlišti ti pánové z Prosperity. Pan Bureš říkal, že s kupónama je to jistota."],
				[&"pavel", "Mami, nedávej tam všechno."],
				[&"marie", "Ty mi nebudeš radit, kluku. Vždyť ty pro pana Bureše děláš taky."],
			]},
			{type = &"meet", id = &"sustr", text = "Pan inženýr Šustr čeká u auta na parkovišti (E)."},
			{type = &"talk", shot = {from = car_spot + Vector3(5.0, 1.7, 3.2), at = car_spot + Vector3(2.4, 1.5, 0)}, lines = [
				[&"sustr", "Ing. Šustr, Prosperita. Pan Bureš o vás mluvil velmi pěkně."],
				[&"sustr", "Máme dnes dvě schůze v sídlišti. Doktorovi lidé nám je rozhánějí. To se dnes nestane."],
				[&"pavel", "Kupóny?"],
				[&"sustr", "Budoucnost, pane Konvička. Tisíc bodů z každé knížky, za rok desetinásobek. Garantujeme."],
			]},
			{type = &"protect", id = &"sustr"},
			{type = &"enter_car", kind = &"hranatka", at = car_spot, text = "Nasedni do bílé Hranatky Prosperity."},
			{type = &"board", id = &"sustr", text = "Zastav u inženýra, ať nastoupí."},
			{type = &"drive_to", at = hall_one, radius = 9.0, text = "Odvez Šustra na první schůzi u druhého paneláku."},
			{type = &"leave", id = &"sustr", text = "Zastav, ať vystoupí."},
			{type = &"spawn", id = &"rvac", who = &"thug", at = hall_one + Vector3(-5, 0, 4), facing = 0.6, tag = &"rvaci"},
			{type = &"spawn", id = &"rvac2", who = &"thug2", at = hall_one + Vector3(-6, 0, 2), facing = 0.9, tag = &"rvaci"},
			{type = &"talk", shot = {from = hall_one + Vector3(4.0, 1.8, 6.0), at = hall_one + Vector3(-4, 1.4, 3)}, lines = [
				[&"thug", "Prosperita? Zlodějna! Doktor vzkazuje, ať si ty papíry strčíte..."],
				[&"sustr", "Pane Konvička, prosím. Diskuse skončila."],
			]},
			{type = &"defeat", tag = &"rvaci", text = "Ochraň Šustra. Rozežeň výtržníky."},
			{type = &"board", id = &"sustr", text = "Šustr chce na druhou schůzi. Zastav u něj."},
			{type = &"drive_to", at = hall_two, radius = 9.0, text = "Odvez ho k věžáku."},
			{type = &"leave", id = &"sustr", text = "Zastav, ať vystoupí."},
			{type = &"spawn", id = &"strelec", who = &"brigadnik", at = hall_two + Vector3(9, 0, 5), facing = -1.2, tag = &"rvaci2", armed = true},
			{type = &"spawn", id = &"rvac3", who = &"brigadnik2", at = hall_two + Vector3(7, 0, 7), facing = -1.0, tag = &"rvaci2"},
			{type = &"talk", shot = {from = hall_two + Vector3(-3.0, 1.8, 7.0), at = hall_two + Vector3(6, 1.4, 5)}, lines = [
				[&"brigadnik", "Pane inženýre! Doktor by s vámi rád mluvil. Osobně."],
				[&"sustr", "Konvička! Udělejte něco!"],
			]},
			{type = &"defeat", tag = &"rvaci2", text = "Ochraň Šustra!"},
			{type = &"board", id = &"sustr", text = "Zastav u Šustra."},
			{type = &"drive_to", at = home + Vector3(0, 0, 10), radius = 9.0, text = "Odvez ho zpátky k tvému domu."},
			{type = &"leave", id = &"sustr", text = "Zastav, ať vystoupí."},
			{type = &"talk", shot = {from = home + Vector3(-1.8, 1.7, 4.4), at = home + Vector3(1.0, 1.4, 1.4)}, lines = [
				[&"sustr", "Výborná práce. Lidé potřebují vidět, že jsme silní. Silným se věří."],
				[&"marie", "Pavle! Podepsala jsem. Všech tisíc bodů. A ty úspory ze spořitelny taky."],
				[&"marie", "Pan inženýr byl tak milý. Za rok si koupíme novou kuchyň."],
				[&"jana", "Kolik lidí tehdy podepsalo?"],
				[&"pavel", "Celej barák. Celá Družba. Celá republika."],
			]},
			{type = &"pay", amount = 4000},
		],
	}


## Where the layout's place `name` is; push_error and the origin when it has none.
static func place(layout: EstateLayout, name: StringName) -> Vector3:
	if not layout.places.has(name):
		push_error("ActTwo.place: the layout has no place '%s'; missions need Hradov.build()" % name)
		return Vector3.ZERO
	return layout.places[name].pos


## A point near place `name` in its own frame: `local` is (to the right, up, out of the
## building's door), so offsets read the same whichever way the building faces.
static func near(layout: EstateLayout, name: StringName, local: Vector3) -> Vector3:
	var facing: float = layout.places[name].facing if layout.places.has(name) else 0.0
	return place(layout, name) + Basis(Vector3.UP, facing) * Vector3(local.x, local.y, -local.z)


## Mission 7: Starý, back on the station square where he once changed money, sends a case of
## Deutschmarks to the bank before it shuts. The Doctor knows the route.
static func money_changer(layout: EstateLayout) -> Dictionary:
	var square := place(layout, &"station_square")
	var bank := place(layout, &"bank_door")
	return {
		id = &"money_changer",
		title = "VEKSLÁK\nHradov, květen 1992",
		start = near(layout, &"station_square", Vector3(4, 0, 4)),
		steps = [
			{type = &"time", minutes = 16 * 60 + 30},
			{type = &"spawn", id = &"bures", who = &"bures", at = square, facing = PI},
			{type = &"spawn", id = &"brko", who = &"brko", at = near(layout, &"station_square", Vector3(1.6, 0, 0.6)), facing = PI},
			{type = &"spawn_car", id = &"car", kind = &"lidovka", paint = 4, at = near(layout, &"station_square", Vector3(-8, 0, 6))},
			{type = &"talk", shot = {from = near(layout, &"station_square", Vector3(-2.4, 1.7, 3.6)), at = near(layout, &"station_square", Vector3(0.6, 1.5, 0.2))}, lines = [
				[&"bures", "Tady jsem začínal, Pavle. Marky, bony, dolary. Pod hodinama, za sloupem."],
				[&"bures", "Dneska se tomu říká banka. Ale peníze jsou pořád peníze a lidi pořád lidi."],
				[&"bures", "Kufr. Dvě stě tisíc marek. Do banky na náměstí, panu řediteli osobně. Zavírá za dvě minuty."],
				[&"brko", "A kdyby se cestou někdo ptal, co v tom kufru vezeš..."],
				[&"bures", "Tak mu Pavel neodpoví. Že, Pavle?"],
			]},
			{type = &"drive_to", at = bank, radius = 12.0, limit = 120.0, text = "Dovez kufr do banky na náměstí."},
			{type = &"spawn", id = &"lupic", who = &"brigadnik", at = near(layout, &"bank_door", Vector3(-7, 0, 6)), facing = PI / 2.0, tag = &"prepad", armed = true, weapon = &"vosa"},
			{type = &"spawn", id = &"lupic2", who = &"brigadnik2", at = near(layout, &"bank_door", Vector3(7, 0, 7)), facing = -PI / 2.0, tag = &"prepad", armed = true},
			{type = &"talk", shot = {from = near(layout, &"bank_door", Vector3(0, 2.0, 12)), at = near(layout, &"bank_door", Vector3(0, 1.2, 5))}, lines = [
				[&"brigadnik", "Kufr, kamaráde. Doktor ho podepíše za tebe."],
			]},
			{type = &"defeat", tag = &"prepad", text = "Ubraň kufr!"},
			{type = &"spawn", id = &"reditel", who = &"reditel", at = near(layout, &"bank_door", Vector3(0.8, 0, 0.6)), facing = PI},
			{type = &"meet", id = &"reditel", text = "Předej kufr řediteli (E)."},
			{type = &"talk", shot = {from = near(layout, &"bank_door", Vector3(-2.4, 1.7, 3.6)), at = near(layout, &"bank_door", Vector3(0.8, 1.5, 0.6))}, lines = [
				[&"reditel", "Pan Bureš je vždycky přesný. I když dnes trochu hlučně."],
				[&"reditel", "Vyřiďte mu, že fond Prosperita má u nás od dnešního dne otevřený účet. A já mám zavřeno."],
				[&"jana", "Banka věděla, odkud ty marky jsou?"],
				[&"pavel", "Banka věděla, kolik jich je. Nic víc ji nezajímalo."],
			]},
			{type = &"pay", amount = 5000},
		],
	}


## Mission 8: Captain Mareš, on Starý's payroll, hands Pavel a witness to "sort out" past the
## steelworks. Pavel gives him money and a train time instead, and Mareš sees.
static func the_captain(layout: EstateLayout) -> Dictionary:
	var hq := place(layout, &"police_hq")
	var yard := place(layout, &"rail_yard")
	var gate := place(layout, &"steelworks_gate")
	# Both cars wait on the avenue's eastbound side, already pointing towards the works.
	var mares_spot := Vector3(hq.x + 8, 0, Hradov.avenue_z() + 2.5)
	var pavel_spot := Vector3(hq.x - 6, 0, Hradov.avenue_z() + 2.5)
	return {
		id = &"the_captain",
		title = "PAN KAPITÁN\nHradov, červen 1992",
		start = near(layout, &"police_hq", Vector3(3, 0, 4)),
		steps = [
			{type = &"time", minutes = 21 * 60 + 15},
			{type = &"spawn", id = &"mares", who = &"mares", at = hq, facing = PI},
			{type = &"spawn_car", id = &"mares_car", kind = &"hranatka", paint = 1, at = mares_spot, yaw = -PI / 2.0},
			{type = &"spawn_car", id = &"pavel_car", kind = &"lidovka", paint = 2, at = pavel_spot, yaw = -PI / 2.0},
			{type = &"talk", shot = {from = near(layout, &"police_hq", Vector3(-2.2, 1.7, 3.8)), at = near(layout, &"police_hq", Vector3(0, 1.5, 0.3))}, lines = [
				[&"mares", "Konvička? Kapitán Mareš. Starej o vás mluví."],
				[&"mares", "Mám tu svědka. Chce vypovídat o Burešovi. O vekslu, o autech, o všem."],
				[&"mares", "Odvezete ho za město. Za ocelárnu. A tam to vyřešíte."],
				[&"pavel", "Vyřeším?"],
				[&"mares", "Nejsem malej kluk, Konvičko. Vy taky ne. Jeďte za mnou."],
			]},
			{type = &"drive", id = &"mares_car", to = yard, who = &"mares"},
			{type = &"enter_car", at = pavel_spot, text = "Nasedni do své Lidovky na třídě."},
			{type = &"follow", id = &"mares_car", text = "Jeď za Marešovou Hranatkou. Neztrať ji."},
			{type = &"spawn", id = &"svedek", who = &"svedek", at = near(layout, &"rail_yard", Vector3(3, 0, 3)), facing = PI},
			{type = &"talk", shot = {from = near(layout, &"rail_yard", Vector3(-3.0, 1.8, 6.0)), at = near(layout, &"rail_yard", Vector3(2.4, 1.4, 3))}, lines = [
				[&"mares", "Tady ho máte. Já jsem tu nebyl a nic nevím."],
				[&"svedek", "Pane kapitáne, slíbil jste mi ochranu..."],
				[&"mares", "Však vás ochrání. Pan Konvička."],
			]},
			{type = &"board", id = &"svedek", text = "Zastav u svědka, ať nastoupí."},
			{type = &"drive_to", at = gate, radius = 12.0, text = "Odvez ho za ocelárnu."},
			{type = &"leave", id = &"svedek", text = "Zastav, ať vystoupí."},
			{type = &"talk", shot = {from = near(layout, &"steelworks_gate", Vector3(-3.0, 1.7, 4.0)), at = near(layout, &"steelworks_gate", Vector3(0, 1.4, 0))}, lines = [
				[&"svedek", "Vy mě zabijete, že jo."],
			]},
			{type = &"either", key = &"witness", options = [
				[&"spared", {type = &"meet", id = &"svedek"}],
				[&"killed", {type = &"kill", id = &"svedek"}],
			], text = "Dej mu peníze a pusť ho (E). Nebo udělej, co chce Mareš."},
			{type = &"talk", when = [&"witness", &"spared"], shot = {from = near(layout, &"steelworks_gate", Vector3(-3.0, 1.7, 4.0)), at = near(layout, &"steelworks_gate", Vector3(0, 1.4, 0))}, lines = [
				[&"pavel", "Ne. Tady máte dva tisíce. Vlak na Vídeň jede v šest ráno."],
				[&"pavel", "Ať vás tady už nikdo nikdy nevidí. Hlavně ne Mareš."],
				[&"svedek", "Bůh vám to oplatí, pane."],
				[&"jana", "A Mareš?"],
				[&"pavel", "Mareš stál za plotem s cigaretou. Viděl všechno. A neřekl ani slovo. Ten si to schovával na horší časy."],
			]},
			{type = &"pay", amount = -2000, when = [&"witness", &"spared"]},
			{type = &"talk", when = [&"witness", &"killed"], lines = [
				[&"jana", "A Mareš?"],
				[&"pavel", "Mareš stál za plotem s cigaretou. Řekl jen: dobrá práce, Konvičko. Od tý noci mě měl v hrsti."],
			]},
		],
	}


## Mission 9: war with the spa brigade. Brko and Pavel take the Doctor's men at the chop
## shop; the Doctor himself breaks out in his car and has to be run down.
static func spa_brigade(layout: EstateLayout) -> Dictionary:
	var chop := place(layout, &"chop_shop")
	var gate := place(layout, &"bazaar_gate")
	return {
		id = &"spa_brigade",
		title = "LÁZEŇSKÁ BRIGÁDA\nHradov, srpen 1992",
		start = near(layout, &"bazaar_gate", Vector3(0, 0, 5)),
		steps = [
			{type = &"time", minutes = 22 * 60},
			{type = &"spawn", id = &"brko", who = &"brko", at = near(layout, &"bazaar_gate", Vector3(1.4, 0, 2)), facing = PI},
			{type = &"talk", shot = {from = near(layout, &"bazaar_gate", Vector3(2.8, 1.7, 5.4)), at = near(layout, &"bazaar_gate", Vector3(1.0, 1.5, 2))}, lines = [
				[&"brko", "Doktor si v naší dílně za bazarem přeznačuje auta. V naší, Konvice."],
				[&"brko", "Starej řekl: dost. Tady máš Vosu. Je to rychlejší než modlitba."],
				[&"pavel", "Kolik jich tam je?"],
				[&"brko", "Dost na to, aby to bylo slyšet až v lázních."],
			]},
			{type = &"give", weapon = &"vosa", ammo = 120},
			{type = &"spawn", id = &"b1", who = &"brigadnik", at = near(layout, &"chop_shop", Vector3(-4, 0, -2)), facing = 0.0, tag = &"dilna", armed = true, weapon = &"vosa"},
			{type = &"spawn", id = &"b2", who = &"brigadnik2", at = near(layout, &"chop_shop", Vector3(3, 0, -3)), facing = 0.0, tag = &"dilna", armed = true, weapon = &"shotgun"},
			{type = &"spawn", id = &"b3", who = &"brigadnik3", at = near(layout, &"chop_shop", Vector3(0, 0, -6)), facing = 0.0, tag = &"dilna", armed = true},
			{type = &"spawn_car", id = &"doktor_car", kind = &"hranatka", paint = 0, at = near(layout, &"chop_shop", Vector3(-8, 0, -6)), yaw = PI},
			{type = &"go_to", at = near(layout, &"chop_shop", Vector3(0, 0, 6)), radius = 8.0, text = "Dojdi k dílně za bazarem."},
			{type = &"defeat", tag = &"dilna", text = "Vyčisti Doktorovu dílnu."},
			{type = &"talk", shot = {from = near(layout, &"chop_shop", Vector3(-3, 1.8, 2)), at = near(layout, &"chop_shop", Vector3(-8, 1.2, -6))}, lines = [
				[&"sobol", "Bureš posílá řidiče, aby dělal válku. Jak... sovětské."],
				[&"sobol", "Ještě se uvidíme, pane Konvička. Ve vlaku, v nemocnici, v novinách."],
			]},
			{type = &"flee", id = &"doktor_car", who = &"sobol"},
			{type = &"stop_car", id = &"doktor_car", text = "Doktor ujíždí! Zastav jeho auto."},
			{type = &"talk", lines = [
				[&"brko", "Auto je na šrot, ale on zdrhnul do kolejiště. Krvácí jak prase."],
				[&"pavel", "Mohli jsme ho dostat."],
				[&"brko", "Starej ho chtěl vystrašit, ne pohřbít. Mrtvej Doktor by poslal z lázní deset živejch."],
			]},
			{type = &"lose_wanted", text = "Zmiz z industriálky, než přijede policie."},
			{type = &"pay", amount = 8000},
		],
	}


## Mission 10: Pavel marries Lenka at the old town square with Starý as his witness. Brko
## drinks, picks a fight with a patrol, and has to be driven away before he is arrested.
static func wedding(layout: EstateLayout) -> Dictionary:
	var square := place(layout, &"old_town_square")
	var home := layout.spawn
	return {
		id = &"wedding",
		title = "SVATBA\nHradov, září 1992",
		start = near(layout, &"old_town_square", Vector3(0, 0, 14)),
		steps = [
			{type = &"time", minutes = 14 * 60},
			{type = &"spawn", id = &"lenka", who = &"lenka", at = near(layout, &"old_town_square", Vector3(-0.8, 0, 2)), facing = PI},
			{type = &"spawn", id = &"marie", who = &"marie", at = near(layout, &"old_town_square", Vector3(-2.4, 0, 2.6)), facing = PI},
			{type = &"spawn", id = &"bures", who = &"bures", at = near(layout, &"old_town_square", Vector3(1.6, 0, 2.2)), facing = PI},
			{type = &"spawn", id = &"brko", who = &"brko", at = near(layout, &"old_town_square", Vector3(3.2, 0, 3.0)), facing = PI},
			{type = &"spawn_car", id = &"car", kind = &"lidovka", paint = 2, at = near(layout, &"old_town_square", Vector3(10, 0, 10))},
			{type = &"talk", shot = {from = near(layout, &"old_town_square", Vector3(0, 1.8, 9)), at = near(layout, &"old_town_square", Vector3(0, 1.5, 2.4))}, lines = [
				[&"lenka", "Tak a teď už se mnou nikam neutečeš, výběrčí."],
				[&"pavel", "Ani nechci."],
				[&"marie", "Kdyby to viděl táta... Pavle, já jsem tak šťastná."],
				[&"bures", "Na novomanžele. A na to, aby jim nikdy nic nechybělo. O to se postarám."],
				[&"brko", "Na Konvici! Na Lenku! Na Starýho! A na republiku, ať nám ji nikdo nerozkrade!"],
				[&"bures", "Zdeněk už má dost, Pavle. Odvez ho, než si ho všimnou ti v zeleném."],
			]},
			{type = &"wanted", crime = Wanted.Crime.ASSAULT_OFFICER},
			{type = &"enter_car", at = near(layout, &"old_town_square", Vector3(10, 0, 10)), text = "Brko praštil policajta! Nasedni do auta."},
			{type = &"board", id = &"brko", text = "Zastav u Brka a naber ho."},
			{type = &"lose_wanted", text = "Ujeď policii."},
			{type = &"drive_to", at = home + Vector3(0, 0, 10), radius = 10.0, text = "Odvez Brka do Družby."},
			{type = &"leave", id = &"brko", text = "Zastav, ať vystoupí."},
			{type = &"talk", lines = [
				[&"brko", "Konvice... Ty jsi jedinej, kdo mi kdy pomoh. Já ti to nezapomenu."],
				[&"pavel", "Jdi spát, Brko."],
				[&"jana", "To byl nejšťastnější den?"],
				[&"pavel", "Byl. Do večera jsem ho měl celej. Pak už jsem z něj měl jen půlku."],
			]},
			{type = &"pay", amount = 10000},
		],
	}
