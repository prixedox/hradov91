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
			{type = &"meet", id = &"uklizecka", limit = 25.0, text = "Vytáhni uklízečku od ohně (E)!"},
			{type = &"talk", shot = {from = herna + Vector3(-3.0, 1.7, 5.0), at = herna + Vector3(1.0, 1.4, 0.8)}, lines = [
				[&"uklizecka", "Pane... děkuju. Já tam jenom myla podlahy."],
				[&"pavel", "Běžte domů, paní. A nikomu nic."],
			]},
			{type = &"wanted", crime = Wanted.Crime.GUNFIRE},
			{type = &"lose_wanted", text = "Hoří! Zmiz, než přijedou fízlové a hasiči."},
			{type = &"meet", id = &"brko", text = "Vrať se za Brkem ke garážím (E)."},
			{type = &"talk", shot = {from = yard + Vector3(2.4, 1.7, 3.4), at = yard + Vector3(0, 1.4, 0)}, lines = [
				[&"brko", "Slyšel jsem, že jsi tam někoho tahal z ohně."],
				[&"pavel", "Uklízečku. Neměl tam nikdo bejt."],
				[&"brko", "Starej to vědět nemusí. Ale Doktor teď ví, kdo jsi."],
				[&"jana", "Litoval jste toho?"],
				[&"pavel", "Tý herny ne. Toho, jak málo chybělo."],
			]},
			{type = &"pay", amount = 3000},
		],
	}


## Mission 6: Prosperita tours the estate selling coupon dreams. Pavel drives Šustr between
## meetings the Doctor's people break up, and comes home to find his mother has signed.
static func coupon_book(layout: EstateLayout) -> Dictionary:
	var home := layout.spawn
	var car_spot := Vector3(96, 0, 95)
	# Block B's entrance side and the tower's, where the meetings are held.
	var hall_one := Vector3(262, 0, 80)
	var hall_two := Vector3(192, 0, 290)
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
