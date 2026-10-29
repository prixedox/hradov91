class_name ActOne
extends RefCounted
## Act I, "Amnestie": summer 1991 in sídliště Družba. Places come from the layout, so
## the missions follow the estate if it changes. All characters are fictional.

const PAVEL_PAINT := 2


## A building of `kind` in `layout`; push_error and an empty rect when there is none.
static func building(layout: EstateLayout, kind: StringName) -> Rect2:
	for b: Dictionary in layout.buildings:
		if b.kind == kind:
			return b.rect
	push_error("ActOne.building: the layout has no '%s'" % kind)
	return Rect2()


## Mission 1: laid off, Pavel drives home and finds Brko, out on the amnesty, being
## beaten at the garages; he fights the men off and drives Brko to the pub.
static func last_shift(layout: EstateLayout) -> Dictionary:
	var garages := building(layout, &"garage_row")
	var pub := building(layout, &"pub")
	# The garage doors face +Z: the scene plays on the strip in front of them.
	var scene := Vector3(garages.get_center().x, 0, garages.end.y + 4.0)
	var pub_door := Vector3(pub.get_center().x, 0, pub.position.y - 6.0)
	var home := layout.spawn
	var car_spot := Vector3(62, 0, 95)
	return {
		id = &"last_shift",
		title = "POSLEDNÍ SMĚNA\nHradov, léto 1991",
		start = home + Vector3(-8, 0, 7),
		steps = [
			{type = &"spawn_car", id = &"pavel_car", kind = &"lidovka", paint = PAVEL_PAINT, at = car_spot},
			{type = &"spawn", id = &"brko", who = &"brko", at = scene, facing = PI},
			{type = &"spawn", id = &"thug", who = &"thug", at = scene + Vector3(-1.4, 0, 1.0), facing = -2.4, tag = &"thugs"},
			{type = &"spawn", id = &"thug2", who = &"thug2", at = scene + Vector3(1.4, 0, 1.0), facing = 2.4, tag = &"thugs"},
			{type = &"talk", lines = [
				[&"jana", "Tak, pane Konvičko. Začněte od začátku."],
				[&"pavel", "Léto devadesát jedna. Ráno mi v depu řekli, že autobusy půjdou do privatizace."],
				[&"pavel", "A já s nima nepůjdu. Táta mi nechal starou Lidovku. Tak jsem jel domů."],
			]},
			{type = &"enter_car", kind = &"lidovka", text = "Nastup do tátovy červené Lidovky na parkovišti."},
			{type = &"drive_to", at = scene + Vector3(0, 0, 9), radius = 9.0, text = "Jeď ke garážím za panelákem."},
			{type = &"talk", shot = {from = scene + Vector3(2.6, 1.7, 3.4), at = scene + Vector3(0, 1.3, 0.4)}, lines = [
				[&"thug", "Kotrba, kde jsou ty prachy? Čekali jsme na tebe tři roky."],
				[&"brko", "Za mřížema se blbě vydělává, hoši."],
				[&"thug", "Tak ti to spočítáme jinak."],
				[&"brko", "Konvice?! Konvice, ty vole, pomoz mi!"],
			]},
			{type = &"defeat", tag = &"thugs", text = "Vystup a zbij ty dva chlapy."},
			{type = &"talk", shot = {from = scene + Vector3(-1.6, 1.7, 2.6), at = scene + Vector3(0, 1.5, 0)}, lines = [
				[&"brko", "Tři roky jsem tvůj ksicht neviděl. Amnestie, chápeš? Otevřeli brány a řekli: běž."],
				[&"pavel", "Vypadáš hrozně, Brko."],
				[&"brko", "Ty taky. Hoď mě ke Kotli. Pivo platím. Teda... platíš ty."],
			]},
			{type = &"enter_car", text = "Nasedni zpátky do auta."},
			{type = &"board", id = &"brko", text = "Zastav u Brka, ať může nastoupit."},
			{type = &"drive_to", at = pub_door, radius = 8.0, text = "Odvez Brka do hospody U Kotle."},
			{type = &"leave", id = &"brko", text = "Zastav, ať Brko vystoupí."},
			{type = &"talk", lines = [
				[&"brko", "Zítra se zastav. Seznámím tě s jedním pánem. Říkají mu Starý."],
				[&"pavel", "Jakej pán?"],
				[&"brko", "Takovej, co platí líp než tvoje depo."],
				[&"jana", "A vy jste šel."],
				[&"pavel", "Já jsem šel."],
			]},
		],
	}
