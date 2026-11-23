extends GutTest

const TITLE := preload("res://scenes/title.tscn")
const PATH := "user://test_title_save.json"


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _boot() -> TitleScreen:
	var t: TitleScreen = TITLE.instantiate()
	add_child_autofree(t)
	t.main.save_path = PATH
	await wait_frames(5)
	return t


func test_title_holds_the_game_until_the_player_chooses() -> void:
	var t := await _boot()
	assert_false(t.main.player._input_enabled, "nobody walks about behind the title")
	assert_false(t.main.hud.visible)
	assert_ne(get_viewport().get_camera_3d(), t.main.camera.camera, "the aerial shot runs")
	t.new_game()
	assert_true(t.main.player._input_enabled)
	assert_true(t.main.hud.visible)
	assert_eq(get_viewport().get_camera_3d(), t.main.camera.camera)
	assert_eq(t.main.campaign.progress, 0, "a new story")
	var home := Vector2(t.main.player.global_position.x, t.main.player.global_position.z)
	assert_true(t.main.streamer.is_loaded(WorldCells.cell_of(home)), "home is built the moment play starts")
	# The aerial shot's far cells are queued for freeing; let them go before the test ends.
	await wait_physics_frames(1)


func test_continue_loads_the_save_and_without_one_does_nothing() -> void:
	var t := await _boot()
	assert_false(t.continue_game(), "no save yet")
	assert_false(t.main.player._input_enabled)
	var data := SaveGame.capture(t.main)
	data.money = 4321
	data.story = 2
	SaveGame.write(PATH, data)
	assert_true(t.continue_game())
	assert_eq(t.main.wallet.money, 4321)
	assert_eq(t.main.campaign.progress, 2, "the story picks up where it was saved")
	assert_true(t.main.player._input_enabled)
	await wait_physics_frames(1)


func test_chapters_reached_can_be_replayed() -> void:
	var t := await _boot()
	var data := SaveGame.capture(t.main)
	data.story = 3
	SaveGame.write(PATH, data)
	assert_eq(t.chapters_reached(), 4, "the three won and the one in progress")
	t.replay_chapter(1)
	await wait_physics_frames(3)
	assert_eq(t.main.campaign.progress, 1)
	assert_true(t.main.player._input_enabled)
	var start: Vector3 = t.main.campaign.next_mission().start
	assert_lt(t.main.player.global_position.distance_to(start), 6.0, "a few steps from the chapter's beacon")


func test_theme_on_the_title_tension_in_a_mission_silence_between() -> void:
	var t := await _boot()
	var music: Music = t.main.music
	assert_eq(music.current(), &"theme", "the title plays its theme")
	assert_eq(music.audible(), [&"theme"] as Array[StringName])
	t.new_game()
	await wait_frames(2)
	assert_eq(music.current(), &"", "free roam is left to the ambience")
	assert_eq(music.audible(), [&"theme"] as Array[StringName], "the theme fades rather than cuts")
	await wait_seconds(Music.CROSSFADE_S + 0.3)
	assert_eq(music.audible(), [] as Array[StringName], "faded out")
	t.main.player.global_position = t.main.campaign.next_mission().start + Vector3.UP * 0.2
	await wait_physics_frames(3)
	assert_true(t.main.missions.is_running(), "the beacon starts the first mission")
	await wait_frames(2)
	assert_eq(music.current(), &"tension")
	assert_true(music.is_ducked(), "the mission opens on a scene, so the music steps back")
	# Off the beacon first, or standing on it starts the mission again.
	t.main.player.teleport(t.main.layout.spawn)
	t.main.missions.fail("Test.")
	await wait_physics_frames(3)
	assert_false(t.main.missions.is_running())
	assert_eq(music.current(), &"", "a mission over, the cue fades")


func test_menu_is_centred_on_screen_so_it_fits_small_windows() -> void:
	var t := await _boot()
	var screen := t.get_viewport().get_visible_rect()
	var menu: Rect2 = t._menu.get_global_rect()
	assert_almost_eq(menu.get_center().y, screen.get_center().y, 2.0, "centred, not hanging from the middle")
	assert_lt(menu.size.y, 720.0, "short enough for a 720-pixel screen")


func test_controls_panel_lists_the_keys_and_goes_back() -> void:
	var t := await _boot()
	t._show_controls()
	await wait_frames(2)
	assert_false(t._menu.visible)
	assert_eq(t._controls.get_child_count(), TitleScreen.CONTROLS.size() + 1, "a line for each key group and the way back")
	(t._controls.get_child(-1) as Button).pressed.emit()
	assert_true(t._menu.visible, "back to the menu")
	assert_false(t._controls.visible)


func test_continue_names_the_chapter_the_save_reached() -> void:
	var t := await _boot()
	assert_eq(t.continue_label(), "Pokračovat", "no save")
	var data := SaveGame.capture(t.main)
	data.story = 6
	SaveGame.write(PATH, data)
	assert_eq(t.continue_label(), "Pokračovat — 7. Vekslák")
	data.story = t.main.campaign.missions.size()
	SaveGame.write(PATH, data)
	assert_eq(t.continue_label(), "Pokračovat — volné město", "the story is over")
