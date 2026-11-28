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


## The pavement in front of a shop, pub or herna: their doors face +Z, off centre by 30 %.
static func front_door(layout: EstateLayout, kind: StringName) -> Vector3:
	var r := building(layout, kind)
	return Vector3(r.get_center().x + r.size.x * 0.3, 0, r.end.y + 1.6)


## On the ring road in front of the shops, where a car can pull up.
static func kerb_in_front(layout: EstateLayout, kind: StringName) -> Vector3:
	var r := building(layout, kind)
	return Vector3(r.get_center().x, 0, Hradov.at(Vector3(0, 0, Hradov.SIZE.y - EstateDruzba.RING_INSET - 2.0)).z)


## Mission 1: laid off, Pavel drives home and finds Brko, out on the amnesty, being
## beaten at the garages; he fights the men off and drives Brko to the pub.
static func last_shift(layout: EstateLayout) -> Dictionary:
	var garages := building(layout, &"garage_row")
	# The garage doors face +Z: the scene plays on the strip in front of them.
	var scene := Vector3(garages.get_center().x, 0, garages.end.y + 4.0)
	var pub_stop := kerb_in_front(layout, &"pub")
	var home := layout.spawn
	var car_spot := Hradov.at(Vector3(62, 0, 95))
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
			{type = &"drive_to", at = pub_stop, radius = 7.0, text = "Odvez Brka do hospody U Kotle."},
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


## Where the layout's first prop of `kind` stands, or push_error and the origin.
static func prop_at(layout: EstateLayout, kind: StringName) -> Vector3:
	for p: Dictionary in layout.props:
		if p.kind == kind:
			return Vector3(p.pos.x, 0, p.pos.y)
	push_error("ActOne.prop_at: the layout has no '%s'" % kind)
	return Vector3.ZERO


## Mission 2: Pavel collects Starý's "insurance" from the kiosk, the večerka and the
## herna; the herna pays someone called the Doctor now, and has to be persuaded.
static func collector(layout: EstateLayout) -> Dictionary:
	var pub := front_door(layout, &"pub")
	var shop := front_door(layout, &"shop")
	var herna := front_door(layout, &"herna")
	# The kiosk's hatch faces +Z, onto the tram stop.
	var kiosk := prop_at(layout, &"kiosk") + Vector3(0, 0, 2.2)
	return {
		id = &"collector",
		title = "VÝBĚRČÍ",
		start = pub + Vector3(0, 0, 3.0),
		steps = [
			{type = &"spawn", id = &"brko", who = &"brko", at = pub + Vector3(1.2, 0, 0.6), facing = PI},
			{type = &"spawn", id = &"trafikant", who = &"trafikant", at = kiosk, facing = PI},
			{type = &"spawn", id = &"vedouci", who = &"vedouci", at = shop + Vector3(0, 0, 0.4), facing = PI},
			{type = &"spawn", id = &"hernik", who = &"hernik", at = herna + Vector3(-0.8, 0, 0.6), facing = PI, tag = &"herna"},
			{type = &"spawn", id = &"vyhazovac", who = &"vyhazovac", at = herna + Vector3(0.9, 0, 0.8), facing = PI, tag = &"herna"},
			{type = &"talk", shot = {from = pub + Vector3(-2.2, 1.7, 4.2), at = pub + Vector3(1.0, 1.4, 0.6)}, lines = [
				[&"brko", "Konvice! Starej tě bere. Zatím na zkoušku."],
				[&"pavel", "Co mám dělat?"],
				[&"brko", "Pojištění. Trafika, večerka a herna. Každej měsíc platěj Starýmu, aby se jim nic nestalo."],
				[&"pavel", "A co by se jim stalo?"],
				[&"brko", "No přece nic. Proto platěj."],
				[&"brko", "Tady máš pálku. Kdyby někdo zapomněl."],
			]},
			{type = &"give", weapon = &"bat"},
			{type = &"meet", id = &"trafikant", text = "Vyber peníze v trafice u tramvajové zastávky (E)."},
			{type = &"talk", shot = {from = kiosk + Vector3(2.4, 1.7, 2.6), at = kiosk + Vector3(0, 1.4, 0)}, lines = [
				[&"trafikant", "Zase vy? Vždyť jsem platil minulej měsíc."],
				[&"pavel", "Je novej měsíc, pane."],
				[&"trafikant", "Tady. Dva tisíce. A vyřiďte Starýmu, že tohle už není socialismus. Tohle je horší."],
			]},
			{type = &"meet", id = &"vedouci", text = "Vyber peníze ve večerce (E)."},
			{type = &"talk", shot = {from = shop + Vector3(-2.0, 1.6, 3.0), at = shop + Vector3(0, 1.4, 0.4)}, lines = [
				[&"vedouci", "Pan Bureš je takovej gentleman. Vyřiďte mu, že ho moc pozdravuju."],
				[&"vedouci", "A že si u nás nikdo nedovolí ani okno rozbít. Díkybohu."],
			]},
			{type = &"go_to", at = herna + Vector3(0, 0, 2.6), radius = 3.0, text = "Vyber peníze v herně."},
			{type = &"talk", shot = {from = herna + Vector3(2.6, 1.7, 3.6), at = herna + Vector3(0, 1.4, 0.7)}, lines = [
				[&"hernik", "Bureš? Bureš ať si vybírá na nádraží. Tady se platí Doktorovi."],
				[&"pavel", "Doktorovi? Kdo je Doktor?"],
				[&"hernik", "Ten, kdo tě rozbije, když se budeš moc ptát. Lojzo!"],
				[&"vyhazovac", "Padej, kluku."],
			]},
			{type = &"defeat", tag = &"herna", text = "Vysvětli herníkovi, kdo tu vybírá."},
			{type = &"talk", lines = [
				[&"hernik", "Dobře, dobře! Tady, všechno. Ale Doktor se to dozví."],
			]},
			{type = &"wanted", crime = Wanted.Crime.ASSAULT},
			{type = &"lose_wanted", text = "Někdo zavolal fízly. Setřes je."},
			{type = &"meet", id = &"brko", text = "Odnes peníze Brkovi do hospody U Kotle (E)."},
			{type = &"talk", shot = {from = pub + Vector3(-2.2, 1.7, 4.2), at = pub + Vector3(1.0, 1.4, 0.6)}, lines = [
				[&"brko", "Tři obálky. Jedna od herny, ze který nikdo nic nečekal."],
				[&"brko", "Doktor, říkáš? To se Starýmu nebude líbit."],
				[&"brko", "Tady. Tvůj podíl. Víc, než ti dali v depu za měsíc."],
				[&"jana", "Kdo byl Doktor?"],
				[&"pavel", "To jsem se dozvěděl pozdějc. Moc pozdě."],
			]},
			{type = &"pay", amount = 2000},
		],
	}


## Where the layout parks its first car of `kind`; push_error and the origin when none.
static func parked_at(layout: EstateLayout, kind: StringName) -> Vector3:
	for c: Dictionary in layout.parked:
		if c.kind == kind:
			return Vector3(c.pos.x, 0, c.pos.y)
	push_error("ActOne.parked_at: the layout parks no '%s'" % kind)
	return Vector3.ZERO


## Mission 3: a night order for Starý's bazaar, three cars to be at the garages by dawn
## and over the border by noon. The third one is seen.
static func foreign_order(layout: EstateLayout) -> Dictionary:
	var garages := building(layout, &"garage_row")
	var yard := Vector3(garages.get_center().x, 0, garages.end.y + 4.0)
	var drops: Array[Vector3] = [
		Vector3(garages.position.x + 10, 0, garages.end.y + 4.0),
		Vector3(garages.position.x + 24, 0, garages.end.y + 4.0),
		Vector3(garages.end.x - 10, 0, garages.end.y + 4.0),
	]
	var white := Hradov.at(Vector3(252, 0, 95))
	var blue := Hradov.at(Vector3(242, 0, 301))
	var two_stroke := parked_at(layout, &"dvoutaktka")
	return {
		id = &"foreign_order",
		title = "ZAHRANIČNÍ OBJEDNÁVKA\nHradov, půlnoc",
		start = yard + Vector3(4, 0, 4),
		steps = [
			{type = &"time", minutes = 23 * 60 + 30},
			{type = &"spawn", id = &"brko", who = &"brko", at = yard + Vector3(-1.0, 0, 0), facing = PI},
			{type = &"spawn", id = &"bazarnik", who = &"bazarnik", at = yard + Vector3(1.0, 0, 0), facing = PI},
			{type = &"spawn_car", id = &"white", kind = &"hranatka", paint = 3, at = white},
			{type = &"spawn_car", id = &"blue", kind = &"lidovka", paint = 1, at = blue},
			{type = &"talk", shot = {from = yard + Vector3(2.4, 1.7, 3.6), at = yard + Vector3(0, 1.4, 0)}, lines = [
				[&"bazarnik", "Objednávka z východu. Bílá Hranatka, modrá Lidovka a jakákoliv Dvoutaktka. Do rána."],
				[&"brko", "Starej říká, že máš ruce na volant. Tak ukaž."],
				[&"pavel", "Kradený auta?"],
				[&"bazarnik", "Kradený? Mladej, to jsou auta, co měněj majitele. Jako celá republika."],
			]},
			{type = &"enter_car", kind = &"hranatka", at = white, text = "Ukradni bílou Hranatku na parkovišti u druhého paneláku."},
			{type = &"drive_to", kind = &"hranatka", at = drops[0], radius = 3.5, text = "Zaparkuj ji před garážemi."},
			{type = &"exit_car", text = "Vystup."},
			{type = &"enter_car", kind = &"dvoutaktka", at = two_stroke, text = "Teď jakoukoliv Dvoutaktku. Jedna stojí na parkovišti u domu."},
			{type = &"drive_to", kind = &"dvoutaktka", at = drops[1], radius = 3.5, text = "Zaparkuj ji vedle Hranatky."},
			{type = &"exit_car", text = "Vystup."},
			{type = &"enter_car", kind = &"lidovka", at = blue, text = "Poslední: modrá Lidovka u věžáku."},
			{type = &"wanted", crime = Wanted.Crime.CARJACK},
			{type = &"lose_wanted", text = "Hlídka tě viděla! Setřes ji, než pojedeš ke garážím."},
			{type = &"drive_to", kind = &"lidovka", at = drops[2], radius = 3.5, text = "Zaparkuj Lidovku u garáží."},
			{type = &"exit_car", text = "Vystup."},
			{type = &"talk", shot = {from = yard + Vector3(2.4, 1.7, 3.6), at = yard + Vector3(0, 1.4, 0)}, lines = [
				[&"bazarnik", "Tři kusy. Do poledne budou za hranicema a s novejma papírama."],
				[&"brko", "Vidíš, Konvice? A nikdo nic."],
				[&"bazarnik", "Tady. Pan Bureš vzkazuje, že šikovný ruce se u něj neztratěj."],
			]},
			{type = &"pay", amount = 3000},
		],
	}


## Mission 4: the Doctor's men come to U Kotle to show Starý whose estate it is. Pavel
## meets Lenka, gets a pistol from Brko, and fires it at people for the first time.
static func kettle(layout: EstateLayout) -> Dictionary:
	var pub := front_door(layout, &"pub")
	var herna := front_door(layout, &"herna")
	# They come along the shop fronts from the herna's side.
	var line := herna + Vector3(8, 0, 6)
	return {
		id = &"kettle",
		title = "KOTEL\nHradov, září 1991",
		start = pub + Vector3(0, 0, 3.0),
		steps = [
			{type = &"time", minutes = 20 * 60 + 40},
			{type = &"spawn", id = &"lenka", who = &"lenka", at = pub + Vector3(-1.0, 0, 0.5), facing = PI},
			{type = &"spawn", id = &"brko", who = &"brko", at = pub + Vector3(1.6, 0, 1.0), facing = PI},
			{type = &"talk", shot = {from = pub + Vector3(-2.6, 1.7, 3.8), at = pub + Vector3(-0.6, 1.5, 0.6)}, lines = [
				[&"lenka", "Ty jsi ten Konvička, co teď mlátí lidi pro Starýho?"],
				[&"pavel", "Jenom když musím."],
				[&"lenka", "U Kotle se nemlátí. U Kotle se pije. Pivo, nebo rum?"],
				[&"pavel", "Pivo. A tvý jméno."],
				[&"lenka", "To si musíš zasloužit, výběrčí."],
			]},
			{type = &"talk", shot = {from = pub + Vector3(3.6, 1.7, 3.6), at = pub + Vector3(1.6, 1.5, 1.0)}, lines = [
				[&"brko", "Konvice, pojď sem. Doktor se ozval. Prej si to dneska přijde vybrat sám."],
				[&"brko", "Tohle je Pistole devadesát jedna. Doufej, že ji nebudeš potřebovat."],
				[&"pavel", "A když budu?"],
				[&"brko", "Tak míř na břicho. Na hlavu se trefujou jenom v kině."],
			]},
			{type = &"give", weapon = &"pistol", ammo = 36},
			{type = &"spawn", id = &"b1", who = &"brigadnik", at = line, facing = PI / 2.0, tag = &"brigada", armed = true},
			{type = &"spawn", id = &"b2", who = &"brigadnik2", at = line + Vector3(2.0, 0, 1.5), facing = PI / 2.0, tag = &"brigada", armed = true},
			{type = &"spawn", id = &"b3", who = &"brigadnik3", at = line + Vector3(3.5, 0, -1.0), facing = PI / 2.0, tag = &"brigada", armed = true},
			{type = &"wait", seconds = 2.0, text = "Někdo jde po ulici..."},
			{type = &"talk", shot = {from = line + Vector3(-5.0, 1.7, -1.5), at = line + Vector3(1.8, 1.3, 0.2)}, lines = [
				[&"brigadnik", "Hospoda U Kotle? Vzkaz od Doktora."],
				[&"brigadnik", "Bureš tady nemá co vybírat. Ani dneska, ani nikdy."],
			]},
			{type = &"defeat", tag = &"brigada", text = "Ubraň hospodu U Kotle!"},
			{type = &"lose_wanted", text = "Ztrať se, než dorazí policie."},
			{type = &"spawn", id = &"bures", who = &"bures", at = pub + Vector3(3.0, 0, 3.5), facing = PI * 0.75},
			{type = &"meet", id = &"lenka", text = "Vrať se za Lenkou (E)."},
			{type = &"talk", shot = {from = pub + Vector3(-2.6, 1.7, 3.8), at = pub + Vector3(-0.6, 1.5, 0.6)}, lines = [
				[&"lenka", "Lenka. Jmenuju se Lenka."],
				[&"pavel", "Tak sis to rozmyslela."],
				[&"lenka", "Zasloužil sis to. A teď mi slib, že tu pistoli schováš."],
				[&"brko", "Dneska ses narodil podruhý, Konvice. A Starej to ví."],
				[&"bures", "Pane Konvička. Slyšel jsem, že jste mi ubránil hospodu."],
				[&"bures", "Od dneška pracujete pro mě. Pořádně."],
				[&"jana", "Tak jste se stal mafiánem."],
				[&"pavel", "Tak jsem se stal zaměstnancem. Aspoň jsem si to tehdy myslel."],
			]},
			{type = &"pay", amount = 5000},
		],
	}
