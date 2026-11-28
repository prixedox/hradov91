class_name SaveGame
extends RefCounted
## The player's progress as a small versioned JSON file. Stars are never saved.

const VERSION := 1


static func capture(main: Main) -> Dictionary:
	var weapons := {}
	for id in main.arsenal.owned():
		var state: WeaponState = main.arsenal.states[id]
		weapons[String(id)] = {mag = state.ammo_in_mag, reserve = state.reserve}
	return {
		version = VERSION,
		money = main.wallet.money,
		health = main.player.health.hp,
		armour = main.player.health.armour,
		weapons = weapons,
		current = String(main.arsenal.current),
		clock_minutes = main.clock.minutes,
		story = main.campaign.progress,
		choices = main.campaign.choices,
		jumps = main.stunt_jumps.done,
		businesses = main.businesses.owned.map(func(id: StringName) -> String: return String(id)),
	}


## "" when `data` is a usable save, else what is wrong with it.
static func validate(data: Dictionary) -> String:
	if data.get("version") != VERSION and data.get("version") != float(VERSION):
		return "save version is %s, expected %d" % [data.get("version"), VERSION]
	for key in ["money", "health", "armour", "clock_minutes"]:
		if not (data.get(key) is int or data.get(key) is float):
			return "save field '%s' is %s, expected a number" % [key, data.get(key)]
	if data.money < 0:
		return "save money %s is negative" % data.money
	if data.health <= 0 or data.health > 100:
		return "save health %s is outside 1..100" % data.health
	if data.armour < 0 or data.armour > Health.MAX_ARMOUR:
		return "save armour %s is outside 0..100" % data.armour
	if data.clock_minutes < 0 or data.clock_minutes >= GameClock.DAY:
		return "save clock %s is outside 0..1440" % data.clock_minutes
	if not data.get("weapons") is Dictionary:
		return "save weapons is %s, expected an object" % data.get("weapons")
	for id: String in data.weapons:
		WeaponCatalogue.register_all()
		if not StringName(id) in WeaponSpecs.order():
			return "save has unknown weapon '%s'" % id
		var w = data.weapons[id]
		if not w is Dictionary or not (w.get("mag") is int or w.get("mag") is float) or not (w.get("reserve") is int or w.get("reserve") is float):
			return "save weapon '%s' needs numeric mag and reserve" % id
	# Saves from before the campaign have no story field: they start at the beginning.
	if data.has("story") and not ((data.story is int or data.story is float) and data.story >= 0):
		return "save story progress %s is not a whole number of missions" % data.get("story")
	if data.has("choices"):
		if not data.choices is Dictionary or data.choices.values().any(func(v: Variant) -> bool: return not (v is String or v is StringName)):
			return "save choices %s is not an object of named choices" % [data.get("choices")]
	# Saves from before the ramps have no jumps field: none are done yet.
	if data.has("jumps"):
		if not data.jumps is Array or data.jumps.any(func(v: Variant) -> bool: return not ((v is int or v is float) and v >= 0 and v < StuntJumps.RAMPS.size())):
			return "save jumps %s is not a list of ramp numbers 0..%d" % [data.get("jumps"), StuntJumps.RAMPS.size() - 1]
	# Saves from before privatisation own no businesses.
	if data.has("businesses") and not (data.businesses is Array and data.businesses.all(func(v: Variant) -> bool: return v is String)):
		return "save businesses %s is not a list of business names" % [data.get("businesses")]
	var current: String = str(data.get("current", ""))
	if current != "fists" and not data.weapons.has(current):
		return "save current weapon '%s' is not owned" % current
	return ""


## Puts the saved state into the running game; magazines are clamped to their size.
static func apply(data: Dictionary, main: Main) -> void:
	main.wallet.money = int(data.money)
	main.player.health.reset()
	main.player.health.hp = float(data.health)
	main.player.health.add_armour(float(data.armour))
	main.arsenal.strip_to_fists()
	for id: String in data.weapons:
		var w: Dictionary = data.weapons[id]
		main.arsenal.give(StringName(id))
		var state: WeaponState = main.arsenal.states[StringName(id)]
		if state.uses_ammo():
			state.ammo_in_mag = clampi(int(w.mag), 0, state.spec.mag)
			state.reserve = maxi(int(w.reserve), 0)
	main.arsenal.select(StringName(data.current))
	main.clock.minutes = float(data.clock_minutes)
	main.campaign.choices = {}
	for key: String in data.get("choices", {}):
		main.campaign.choices[StringName(key)] = StringName(data.choices[key])
	main.campaign.set_progress(int(data.get("story", 0)))
	main.businesses.owned.clear()
	for id in data.get("businesses", []):
		main.businesses.owned.append(StringName(id))
	main.stunt_jumps.done.clear()
	for i in data.get("jumps", []):
		main.stunt_jumps.done.append(int(i))


static func write(path: String, data: Dictionary) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("SaveGame.write: cannot open %s for writing: %s" % [path, error_string(FileAccess.get_open_error())])
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return OK


## The save at `path`; {} when there is none, or after a push_error when it is unusable.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	var err := json.parse(FileAccess.get_file_as_string(path))
	var parsed = json.data
	if err != OK or not parsed is Dictionary:
		push_error("SaveGame.read: %s is not a valid save (%s); starting a new game and leaving the file for inspection" % [path, json.get_error_message() if err != OK else "not a JSON object"])
		return {}
	var problem := validate(parsed)
	if problem != "":
		push_error("SaveGame.read: %s is not a valid save: %s; starting a new game and leaving the file for inspection" % [path, problem])
		return {}
	return parsed
