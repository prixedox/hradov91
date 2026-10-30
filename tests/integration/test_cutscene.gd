extends GutTest

var _player: Player
var _cutscene: Cutscene
var _game_camera: Camera3D


func before_each() -> void:
	add_child_autofree(WorldBuilder.build(EstateDruzba.build()))
	_player = Player.new()
	add_child_autofree(_player)
	_player.global_position = Vector3(70, 0.2, 100)
	_game_camera = Camera3D.new()
	add_child_autofree(_game_camera)
	_game_camera.make_current()
	_cutscene = Cutscene.new()
	add_child_autofree(_cutscene)
	_cutscene.setup(_player, null, null, _game_camera)


func test_lines_play_in_order_with_frozen_controls_then_release() -> void:
	watch_signals(_cutscene)
	_cutscene.play([[&"brko", "Konvice!"], [&"pavel", "Brko? Ty už jsi venku?"]], {from = Vector3(75, 2, 105), at = Vector3(70, 1.5, 100)})
	assert_eq(_cutscene.current_line(), [&"brko", "Konvice!"])
	assert_false(_player._input_enabled, "no walking off mid-scene")
	assert_ne(get_viewport().get_camera_3d(), _game_camera, "the scene has its own shot")
	await wait_seconds(Cutscene.LINE_BASE_S + Cutscene.LINE_PER_CHAR_S * 8 + 0.2)
	assert_eq(_cutscene.current_line()[0], &"pavel")
	await wait_seconds(Cutscene.LINE_BASE_S + Cutscene.LINE_PER_CHAR_S * 22 + 0.2)
	assert_signal_emitted(_cutscene, "finished")
	assert_false(_cutscene.is_playing())
	assert_true(_player._input_enabled)
	assert_eq(get_viewport().get_camera_3d(), _game_camera)


func test_runner_waits_for_the_talk_to_end() -> void:
	var runner := MissionRunner.new()
	add_child_autofree(runner)
	var world := Node3D.new()
	add_child_autofree(world)
	var ctx := MissionContext.new(_player, world)
	ctx.cutscene = _cutscene
	runner.setup(ctx)
	runner.start({id = &"t", title = "T", start = Vector3.ZERO, steps = [
		{type = &"talk", lines = [[&"bures", "Posaď se, Pavle."]]},
		{type = &"wait", seconds = 99.0},
	]})
	await wait_physics_frames(5)
	assert_eq(runner.step_index, 0, "still talking")
	await wait_seconds(Cutscene.LINE_BASE_S + Cutscene.LINE_PER_CHAR_S * 16 + 0.3)
	assert_eq(runner.step_index, 1)


func test_talk_lines_are_validated() -> void:
	assert_ne(MissionStep.validate({type = &"talk", lines = []}), "")
	assert_ne(MissionStep.validate({type = &"talk", lines = [["only one"]]}), "")
	assert_eq(MissionStep.validate({type = &"talk", lines = [[&"brko", "Čau."]]}), "")


func test_the_e_that_skips_the_last_line_does_not_reach_the_car() -> void:
	var seat := CarSeat.new()
	add_child_autofree(seat)
	var cam := FollowCamera.new()
	add_child_autofree(cam)
	var cars := Node3D.new()
	add_child_autofree(cars)
	seat.setup(_player, cam, cars)
	var cut := Cutscene.new()
	add_child_autofree(cut)
	cut.setup(_player, seat, null, _game_camera)
	cut.play([[&"brko", "Konec."]])
	assert_false(seat.is_physics_processing())
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	assert_false(cut.is_playing())
	assert_false(seat.is_physics_processing(), "not on the same tick as the skip")
	await wait_seconds(Cutscene.HANDBACK_S + 0.1)
	assert_true(seat.is_physics_processing())


func test_a_scene_right_after_another_keeps_the_seat_frozen() -> void:
	var seat := CarSeat.new()
	add_child_autofree(seat)
	var cam := FollowCamera.new()
	add_child_autofree(cam)
	var cars := Node3D.new()
	add_child_autofree(cars)
	seat.setup(_player, cam, cars)
	var cut := Cutscene.new()
	add_child_autofree(cut)
	cut.setup(_player, seat, null, _game_camera)
	cut.play([[&"brko", "Jedna."]])
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	cut.play([[&"brko", "Dvě, hned potom."]])
	await wait_seconds(Cutscene.HANDBACK_S + 0.1)
	assert_true(cut.is_playing())
	assert_false(seat.is_physics_processing(), "the first scene's hand-back must not free the seat mid-scene")
