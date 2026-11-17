extends GutTest

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://test_save_m5.json"


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _boot() -> Node:
	var main := MAIN.instantiate()
	main.save_path = PATH
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func _write_raw(text: String) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_round_trip() -> void:
	var main: Node = await _boot()
	main.wallet.money = 777
	main.player.health.add_armour(30)
	main.arsenal.give(&"pistol", 20)
	main.arsenal.select(&"pistol")
	main.clock.minutes = 600.0
	main.campaign.choices = {&"cleaner": &"saved"}
	main.stunt_jumps.done.assign([0, 2])
	var data := SaveGame.capture(main)
	assert_eq(SaveGame.validate(data), "")
	assert_eq(SaveGame.write(PATH, data), OK)
	main.wallet.money = 1
	main.arsenal.strip_to_fists()
	main.campaign.choices = {}
	main.stunt_jumps.done.clear()
	SaveGame.apply(SaveGame.read(PATH), main)
	assert_eq(main.wallet.money, 777)
	assert_eq(main.stunt_jumps.done, [0, 2] as Array[int], "paid jumps stay paid")
	assert_eq(main.campaign.choices, {&"cleaner": &"saved"}, "story choices come back as names")
	assert_eq(main.player.health.armour, 30.0)
	assert_eq(main.arsenal.current, &"pistol")
	assert_eq(main.arsenal.states[&"pistol"].ammo_in_mag, 12)
	assert_eq(main.arsenal.states[&"pistol"].reserve, 8)
	assert_almost_eq(main.clock.minutes, 600.0, 0.1)


func test_new_guns_round_trip() -> void:
	var main: Node = await _boot()
	main.arsenal.give(&"shotgun", 8)
	main.arsenal.give(&"vosa", 40)
	main.arsenal.select(&"vosa")
	var data := SaveGame.capture(main)
	assert_eq(SaveGame.validate(data), "")
	assert_eq(SaveGame.write(PATH, data), OK)
	main.arsenal.strip_to_fists()
	SaveGame.apply(SaveGame.read(PATH), main)
	assert_eq(main.arsenal.current, &"vosa")
	assert_eq(main.arsenal.states[&"shotgun"].ammo_in_mag, 2)
	assert_eq(main.arsenal.states[&"shotgun"].reserve, 6)
	assert_eq(main.arsenal.states[&"vosa"].ammo_in_mag, 20)
	assert_eq(main.arsenal.states[&"vosa"].reserve, 20)


func test_validate_catches_bad_fields() -> void:
	var good := {version = 1, money = 10, health = 100, armour = 0, weapons = {}, current = "fists", clock_minutes = 900}
	assert_eq(SaveGame.validate(good), "")
	for broken: Dictionary in [
		{money = "lots"}, {health = 500}, {armour = -1}, {clock_minutes = 3000},
		{weapons = {bazooka = {mag = 1, reserve = 1}}}, {current = "bazooka"}, {story = -1}, {story = "half"},
		{choices = []}, {choices = {cleaner = 3}},
	]:
		var data := good.duplicate(true)
		data.merge(broken, true)
		assert_ne(SaveGame.validate(data), "", "rejects %s" % broken)


func test_load_clamps_magazines() -> void:
	var main: Node = await _boot()
	SaveGame.apply({version = 1, money = 10, health = 100, armour = 0, weapons = {pistol = {mag = 99, reserve = 5}}, current = "pistol", clock_minutes = 900}, main)
	assert_eq(main.arsenal.states[&"pistol"].ammo_in_mag, 12)


func test_corrupt_save_starts_new_game() -> void:
	_write_raw("{not json at all")
	var main: Node = await _boot()
	assert_push_error("save")
	assert_eq(main.wallet.money, 500, "fresh start")
	assert_true(FileAccess.file_exists(PATH), "the bad file is left for inspection")


func test_wrong_version_rejected() -> void:
	_write_raw(JSON.stringify({version = 2, money = 9999, health = 100, armour = 0, weapons = {}, current = "fists", clock_minutes = 900}))
	var main: Node = await _boot()
	assert_push_error("version")
	assert_eq(main.wallet.money, 500)


func test_cannot_save_while_wanted_or_driving() -> void:
	var main: Node = await _boot()
	main.wanted.report(Wanted.Crime.GUNFIRE)
	assert_false(main.save_point.try_save())
	assert_string_contains(main.hud.message_text(), "Hledaný")
	main.wanted.clear()
	main.player.set_driving(true)
	assert_false(main.save_point.try_save())
	main.player.set_driving(false)
	assert_false(FileAccess.file_exists(PATH))


func test_save_at_home_then_boot_restores() -> void:
	var first: Node = await _boot()
	first.wallet.money = 900
	first.arsenal.give(&"bat")
	assert_true(first.save_point.try_save())
	assert_eq(first.hud.message_text(), "Uloženo")
	first.free()
	var second: Node = await _boot()
	assert_eq(second.wallet.money, 900)
	assert_true(&"bat" in second.arsenal.owned())


func test_cannot_save_mid_mission() -> void:
	var main: Node = await _boot()
	main.missions.start({id = &"t", title = "T", start = Vector3.ZERO, steps = [{type = &"wait", seconds = 99.0}]})
	assert_false(main.save_point.try_save())
	assert_string_contains(main.hud.message_text(), "misi")
	assert_false(FileAccess.file_exists(PATH))
