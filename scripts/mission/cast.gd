class_name Cast
extends RefCounted
## The story's people: the name shown over their lines and its colour. All fictional.

const PEOPLE := {
	&"pavel": {name = "Pavel", color = Color("f2e6b8")},
	&"brko": {name = "Brko", color = Color("ff9a4e")},
	&"bures": {name = "Starý", color = Color("c9a227")},
	&"lenka": {name = "Lenka", color = Color("f08cb4")},
	&"marie": {name = "Máma", color = Color("b8d8f0")},
	&"mares": {name = "Mareš", color = Color("8fb0c8")},
	&"sustr": {name = "Šustr", color = Color("a8c890")},
	&"sobol": {name = "Doktor", color = Color("d06060")},
	&"hana": {name = "Kratochvílová", color = Color("e0e0e0")},
	&"jana": {name = "Novinářka", color = Color("c0b0e0")},
	&"thug": {name = "Chlap", color = Color("b0b0b0")},
}


static func speaker_name(id: StringName) -> String:
	return PEOPLE[id].name if PEOPLE.has(id) else String(id)


static func speaker_color(id: StringName) -> Color:
	return PEOPLE[id].color if PEOPLE.has(id) else Color.WHITE
