extends GutTest
## Everything in the game is fictional: no real people, brands or events in its text. Each
## pattern is one found once (or an obvious neighbour); a name's start catches Czech endings.

const DENIED: Array[String] = [
	"husák", "havel", "klaus", "kožen", "harvard", "tuzex", "barum", "mercedes", "škod",
	"jawa", "tatra", "trabant", "wartburg", "žiguli", "pepsi", "coca", "kofol", "becherov",
	"pilsner", "budvar", "baťa", "marlboro", "čedok",
]


func _pattern() -> RegEx:
	# Not \b: it treats a leading "š" as a non-word character and so never matches "škod".
	return RegEx.create_from_string("(?i)(?<![\\p{L}\\d])(" + "|".join(DENIED) + ")")


func test_the_pattern_catches_names_with_czech_endings() -> void:
	assert_not_null(_pattern().search("Za Husáka byl klid."))
	assert_not_null(_pattern().search("Přijel škodovkou."))
	assert_null(_pattern().search("Za komunistů byl klid."), "an ordinary line passes")


func test_no_real_names_in_the_games_text() -> void:
	var found: Array[String] = []
	var pattern := _pattern()
	for path in _scripts("res://scripts"):
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			for literal in RegEx.create_from_string("\"[^\"]*\"").search_all(lines[i]):
				var hit := pattern.search(literal.get_string())
				if hit:
					found.append("%s:%d %s" % [path, i + 1, hit.get_string()])
	assert_eq(found, [] as Array[String], "real names in the game's text")


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out
