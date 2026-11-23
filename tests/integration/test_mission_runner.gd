extends GutTest

var _world: Node3D
var _player: Player
var _runner: MissionRunner


func before_each() -> void:
	_world = WorldBuilder.build(EstateDruzba.build())
	add_child_autofree(_world)
	_player = Player.new()
	add_child_autofree(_player)
	_player.global_position = Vector3(70, 0.2, 100)
	_runner = MissionRunner.new()
	add_child_autofree(_runner)
	_runner.setup(MissionContext.new(_player, _world))


func _walk_mission() -> Dictionary:
	return {id = &"test", title = "Test", start = Vector3.ZERO, steps = [
		{type = &"go_to", at = Vector3(80, 0, 100), text = "Jdi k domu."},
		{type = &"wait", seconds = 0.5, text = ""},
	]}


func test_steps_advance_and_complete() -> void:
	watch_signals(_runner)
	assert_true(_runner.start(_walk_mission()))
	assert_eq(_runner.step_index, 0)
	assert_not_null(_runner.marker_position(), "the objective has a beacon")
	_player.global_position = Vector3(80, 0.2, 100)
	await wait_physics_frames(3)
	assert_eq(_runner.step_index, 1)
	assert_null(_runner.marker_position(), "a wait has nowhere to go")
	await wait_seconds(0.7)
	assert_signal_emitted_with_parameters(_runner, "completed", [&"test", {}])
	assert_false(_runner.is_running())


func test_dying_fails_the_mission() -> void:
	watch_signals(_runner)
	_runner.start(_walk_mission())
	_player.take_damage(500.0, null)
	assert_signal_emitted(_runner, "failed")
	assert_false(_runner.is_running())
	assert_null(_runner.marker_position())


func test_a_malformed_mission_does_not_start() -> void:
	var bad := {id = &"bad", title = "Bad", start = Vector3.ZERO, steps = [{type = &"teleport"}]}
	assert_false(_runner.start(bad))
	assert_push_error("teleport")
	assert_false(_runner.is_running())


func test_campaign_starts_missions_in_order_at_their_markers() -> void:
	var campaign := Campaign.new()
	add_child_autofree(campaign)
	var second := _walk_mission()
	second.id = &"second"
	second.start = Vector3(60, 0, 100)
	var first := _walk_mission()
	first.start = Vector3(75, 0, 100)
	campaign.setup(_runner, _player, _world, [first, second] as Array[Dictionary])
	assert_eq(campaign.start_position(), first.start)
	_player.global_position = Vector3(75, 0.2, 100)
	await wait_physics_frames(2)
	assert_true(_runner.is_running(), "walking into the start marker starts the mission")
	assert_null(campaign.start_position())
	_player.global_position = Vector3(80, 0.2, 100)
	await wait_seconds(0.8)
	assert_eq(campaign.progress, 1)
	assert_eq(campaign.start_position(), second.start, "the next mission's marker appears")


func test_a_step_the_game_cannot_serve_is_refused() -> void:
	var gift := {id = &"g", title = "G", start = Vector3.ZERO, steps = [{type = &"give", weapon = &"bat"}]}
	assert_false(_runner.start(gift), "no arsenal in this context")
	assert_push_error("give")
	assert_false(_runner.is_running())


func test_running_out_of_time_fails_and_the_clock_shows() -> void:
	watch_signals(_runner)
	_runner.start({id = &"t", title = "T", start = Vector3.ZERO, steps = [
		{type = &"go_to", at = Vector3(300, 0, 300), limit = 1.0, text = "Rychle!"},
	]})
	await wait_physics_frames(2)
	assert_signal_emitted_with_parameters(_runner, "countdown_changed", [1])
	await wait_seconds(1.2)
	assert_signal_emitted_with_parameters(_runner, "failed", [&"t", "Nestihl jsi to včas."])
	assert_signal_emitted_with_parameters(_runner, "countdown_changed", [-1])


func test_e_after_a_failure_retries_from_the_start() -> void:
	var campaign := Campaign.new()
	add_child_autofree(campaign)
	var m := _walk_mission()
	m.start = Vector3(75, 0, 100)
	campaign.setup(_runner, _player, _world, [m] as Array[Dictionary])
	_player.global_position = Vector3(75, 0.2, 100)
	await wait_physics_frames(2)
	_runner.fail("test")
	_player.global_position = Vector3(150, 0.2, 150)
	await wait_physics_frames(2)
	assert_true(campaign.retry_pending())
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	await wait_physics_frames(5)
	assert_true(_runner.is_running(), "back on the beacon, the mission starts again")
	assert_false(campaign.retry_pending())


func test_choices_steer_steps_and_reach_the_campaign() -> void:
	var m := {id = &"c", title = "C", start = Vector3(75, 0, 100), steps = [
		{type = &"wait", seconds = 0.2, limit = 0.1, lapse = [&"door", &"shut"]},
		{type = &"go_to", at = Vector3(200, 0, 200), when = [&"door", &"open"]},
		{type = &"wait", seconds = 0.1, record = [&"seen", &"yes"]},
	]}
	var campaign := Campaign.new()
	add_child_autofree(campaign)
	campaign.setup(_runner, _player, _world, [m] as Array[Dictionary])
	campaign.choices = {&"old": &"kept"}
	watch_signals(_runner)
	_player.global_position = Vector3(75, 0.2, 100)
	await wait_seconds(0.6)
	assert_signal_not_emitted(_runner, "failed", "a lapse moves on instead of failing")
	assert_eq(campaign.progress, 1, "the go_to for a choice not made was skipped")
	assert_eq(campaign.choices, {&"old": &"kept", &"door": &"shut", &"seen": &"yes"})


func test_choices_of_a_failed_mission_are_forgotten() -> void:
	var m := {id = &"f", title = "F", start = Vector3.ZERO, steps = [
		{type = &"wait", seconds = 0.05, record = [&"k", &"v"]},
		{type = &"wait", seconds = 5.0},
	]}
	watch_signals(_runner)
	_runner.start(m)
	await wait_seconds(0.2)
	_runner.fail("test")
	assert_signal_not_emitted(_runner, "completed")
	_runner.start(_walk_mission())
	_player.global_position = Vector3(80, 0.2, 100)
	await wait_seconds(0.8)
	assert_signal_emitted_with_parameters(_runner, "completed", [&"test", {}])


func test_a_retry_skips_the_briefing_for_one_line_from_whoever_gave_it() -> void:
	var m := {id = &"r", title = "R", start = Vector3.ZERO, steps = [
		{type = &"spawn", id = &"brko", who = &"brko", at = Vector3(1, 0, 1)},
		{type = &"talk", lines = [[&"pavel", "Co mám dělat?"], [&"brko", "Vybrat prachy."]]},
		{type = &"give", weapon = &"bat"},
		{type = &"talk", lines = [[&"brko", "Tady máš pálku."]]},
		{type = &"go_to", at = Vector3(80, 0, 100)},
		{type = &"talk", lines = [[&"brko", "Dobrá práce."]]},
	]}
	var told := Campaign.retold(m, 1)
	assert_eq(told.steps.map(func(s: Dictionary) -> StringName: return s.type),
		[&"spawn", &"talk", &"give", &"go_to", &"talk"], "the briefing is one talk; later talks stay")
	assert_eq(told.steps[1].lines, [[&"brko", Campaign.RETRY_LINES[1]]], "said by the one who briefed")
	assert_eq(m.steps.size(), 6, "the story itself is untouched")
	m.steps[1].lines = [[&"jana", "Začněte od začátku."]]
	assert_eq(Campaign.retold(m, 0).steps[1].lines[0][1], Campaign.RETRY_NARRATED)


func test_retrying_a_failed_mission_plays_it_retold() -> void:
	var campaign := Campaign.new()
	add_child_autofree(campaign)
	var m := {id = &"b", title = "B", start = Vector3(75, 0, 100), steps = [
		{type = &"talk", lines = [[&"brko", "Dlouhá řeč."], [&"brko", "Ještě delší."]]},
		{type = &"go_to", at = Vector3(300, 0, 300)},
	]}
	campaign.setup(_runner, _player, _world, [m] as Array[Dictionary])
	_player.global_position = Vector3(75, 0.2, 100)
	await wait_physics_frames(2)
	# Without a cutscene a talk ends at once, so look at the mission as started.
	assert_eq(_runner.mission.steps[0].lines.size(), 2, "the first time in full")
	_runner.fail("test")
	await wait_physics_frames(2)
	assert_true(_runner.is_running(), "still on the beacon, so it starts again")
	assert_eq(_runner.mission.steps[0].lines, [[&"brko", Campaign.RETRY_LINES[0]]])
