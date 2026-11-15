class_name Cast
extends RefCounted
## The story's people: the name shown over their lines, its colour, and the body seed
## that gives them their look (BodyMesh.build). All fictional.

const PEOPLE := {
	&"pavel": {name = "Pavel", color = Color("f2e6b8")},
	&"brko": {name = "Brko", color = Color("ff9a4e"), seed = 1275},
	&"bures": {name = "Starý", color = Color("c9a227"), seed = 1024},
	&"lenka": {name = "Lenka", color = Color("f08cb4"), seed = 1025},
	&"marie": {name = "Máma", color = Color("b8d8f0"), seed = 1006},
	&"mares": {name = "Mareš", color = Color("8fb0c8"), seed = 1153},
	&"sustr": {name = "Šustr", color = Color("a8c890"), seed = 1013},
	&"sobol": {name = "Doktor", color = Color("d06060"), seed = 1534},
	&"hana": {name = "Kratochvílová", color = Color("e0e0e0"), seed = 1023},
	&"jana": {name = "Novinářka", color = Color("c0b0e0"), seed = 1009},
	&"thug": {name = "Chlap", color = Color("b0b0b0"), seed = 1122},
	&"thug2": {name = "Chlap", color = Color("b0b0b0"), seed = 1133},
	&"trafikant": {name = "Trafikant", color = Color("c8b890"), seed = 1078},
	&"vedouci": {name = "Vedoucí", color = Color("e0b0a0"), seed = 1073},
	&"hernik": {name = "Herník", color = Color("b090d0"), seed = 1367},
	&"vyhazovac": {name = "Vyhazovač", color = Color("909090"), seed = 1101},
	&"bazarnik": {name = "Mirek z bazaru", color = Color("d8c070"), seed = 1037},
	&"exfizl": {name = "Bývalý esenbák", color = Color("b07060"), seed = 1747},
	&"bratr": {name = "Bratr", color = Color("a08070"), seed = 1776},
	&"bratr2": {name = "Bratr", color = Color("a08070"), seed = 1773},
	&"hlidac": {name = "Hlídač", color = Color("a0a0b8"), seed = 1405},
	&"reditel": {name = "Ředitel banky", color = Color("b8c8d8"), seed = 1402},
	&"svedek": {name = "Svědek", color = Color("c8c8a0"), seed = 1430},
	&"uklizecka": {name = "Uklízečka", color = Color("c8c0d8"), seed = 1007},
	&"pasazer": {name = "Cestující", color = Color("d0d0c0"), seed = 1205},
	&"pasazerka": {name = "Cestující", color = Color("d0d0c0"), seed = 1018},
	&"pasazer2": {name = "Cestující", color = Color("d0d0c0"), seed = 1290},
	&"brigadnik": {name = "Doktorův člověk", color = Color("d08080"), seed = 1131},
	&"brigadnik2": {name = "Doktorův člověk", color = Color("d08080"), seed = 1086},
	&"brigadnik3": {name = "Doktorův člověk", color = Color("d08080"), seed = 1060},
	&"vypalnik": {name = "Výpalník", color = Color("c09080"), seed = 1801},
	&"vypalnik2": {name = "Výpalník", color = Color("c09080"), seed = 1812},
	&"vypalnik3": {name = "Výpalník", color = Color("c09080"), seed = 1823},
	&"vypalnik4": {name = "Výpalník", color = Color("c09080"), seed = 1834},
}


static func speaker_name(id: StringName) -> String:
	return PEOPLE[id].name if PEOPLE.has(id) else String(id)


static func speaker_color(id: StringName) -> Color:
	return PEOPLE[id].color if PEOPLE.has(id) else Color.WHITE


## The body seed for `id`; push_error and a fixed fallback seed for someone not in the cast.
static func seed_of(id: StringName) -> int:
	if not PEOPLE.has(id) or not PEOPLE[id].has("seed"):
		push_error("Cast.seed_of: '%s' has no look in the cast" % id)
		return 0
	return PEOPLE[id].seed
