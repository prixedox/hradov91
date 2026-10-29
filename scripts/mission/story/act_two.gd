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
