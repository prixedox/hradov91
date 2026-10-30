extends GutTest


func _state(pos := Vector3.ZERO, car := &"", stars := 0, step_s := 0.0) -> Dictionary:
	return {pos = pos, car_kind = car, stars = stars, step_s = step_s}


func test_go_to_needs_to_be_within_radius() -> void:
	var step := {type = &"go_to", at = Vector3(10, 0, 0), radius = 3.0}
	assert_false(MissionStep.is_done(step, _state(Vector3.ZERO)))
	assert_true(MissionStep.is_done(step, _state(Vector3(8, 5, 0))), "height does not matter")


func test_enter_car_any_or_a_kind() -> void:
	assert_false(MissionStep.is_done({type = &"enter_car"}, _state()))
	assert_true(MissionStep.is_done({type = &"enter_car"}, _state(Vector3.ZERO, &"lidovka")))
	var kind := {type = &"enter_car", kind = &"hranatka"}
	assert_false(MissionStep.is_done(kind, _state(Vector3.ZERO, &"lidovka")))
	assert_true(MissionStep.is_done(kind, _state(Vector3.ZERO, &"hranatka")))


func test_drive_to_needs_the_car_there() -> void:
	var step := {type = &"drive_to", at = Vector3(0, 0, 50), kind = &"lidovka"}
	assert_false(MissionStep.is_done(step, _state(Vector3(0, 0, 50))), "on foot does not count")
	assert_false(MissionStep.is_done(step, _state(Vector3(0, 0, 50), &"hranatka")), "wrong car")
	assert_true(MissionStep.is_done(step, _state(Vector3(0, 0, 49), &"lidovka")))


func test_lose_wanted_and_wait() -> void:
	assert_false(MissionStep.is_done({type = &"lose_wanted"}, _state(Vector3.ZERO, &"", 1)))
	assert_true(MissionStep.is_done({type = &"lose_wanted"}, _state()))
	assert_false(MissionStep.is_done({type = &"wait", seconds = 2.0}, _state(Vector3.ZERO, &"", 0, 1.9)))
	assert_true(MissionStep.is_done({type = &"wait", seconds = 2.0}, _state(Vector3.ZERO, &"", 0, 2.0)))


func test_validate_names_the_problem() -> void:
	assert_eq(MissionStep.validate({type = &"go_to", at = Vector3.ZERO}), "")
	assert_string_contains(MissionStep.validate({type = &"fly"}), "fly")
	assert_string_contains(MissionStep.validate({type = &"drive_to"}), "'at'")
	assert_string_contains(MissionStep.validate({type = &"wait"}), "seconds")


func test_instant_steps_and_their_checks() -> void:
	for step: Dictionary in [{type = &"give", weapon = &"bat"}, {type = &"pay", amount = 100}, {type = &"wanted", crime = Wanted.Crime.ASSAULT}]:
		assert_eq(MissionStep.validate(step), "", str(step))
		assert_true(step.type in MissionStep.INSTANT)
	assert_ne(MissionStep.validate({type = &"give", weapon = &"bazooka"}), "")
	assert_ne(MissionStep.validate({type = &"pay", amount = 1.5}), "")
	assert_ne(MissionStep.validate({type = &"wanted", crime = 99}), "")
	assert_ne(MissionStep.validate({type = &"meet"}), "", "meet needs an id")


func test_spawn_takes_a_gun_by_name() -> void:
	var step := {type = &"spawn", id = &"g1", who = &"brko", at = Vector3.ZERO, armed = true, weapon = &"vosa"}
	assert_eq(MissionStep.validate(step), "")
	step.weapon = &"bat"
	assert_string_contains(MissionStep.validate(step), "not a gun")


func test_ignite_needs_its_three_places() -> void:
	assert_eq(MissionStep.validate({type = &"ignite", at = Vector3.ZERO, fire_at = Vector3.ONE, size = Vector3(4, 3, 1)}), "")
	assert_string_contains(MissionStep.validate({type = &"ignite", at = Vector3.ZERO}), "fire_at")


func test_choice_fields_are_checked() -> void:
	var meet := {type = &"meet", id = &"a", limit = 5.0, record = [&"k", &"yes"], lapse = [&"k", &"no"]}
	assert_eq(MissionStep.validate(meet), "")
	assert_string_contains(MissionStep.validate({type = &"meet", id = &"a", lapse = [&"k", &"no"]}), "limit")
	assert_string_contains(MissionStep.validate({type = &"wait", seconds = 1, when = &"k"}), "when")
	assert_string_contains(MissionStep.validate({type = &"talk", lines = [[&"a", "x", &"k"]]}), "condition")
	assert_eq(MissionStep.validate({type = &"talk", lines = [[&"a", "x", [&"k", &"yes"]]]}), "")


func test_either_takes_the_first_option_done() -> void:
	var step := {type = &"either", key = &"w", options = [
		[&"near", {type = &"go_to", at = Vector3(10, 0, 0)}],
		[&"killed", {type = &"kill", id = &"x"}],
	]}
	assert_eq(MissionStep.validate(step), "")
	var state := _state()
	state.dead = func(_id: StringName) -> bool: return false
	assert_null(MissionStep.chosen(step, state))
	assert_false(MissionStep.is_done(step, state))
	state.dead = func(_id: StringName) -> bool: return true
	assert_eq(MissionStep.chosen(step, state), &"killed")
	state.pos = Vector3(10, 0, 0)
	assert_eq(MissionStep.chosen(step, state), &"near", "the first option wins a tie")
	assert_eq(MissionStep.marker_at(step), Vector3(10, 0, 0))


func test_either_refuses_bad_options() -> void:
	assert_string_contains(MissionStep.validate({type = &"either", key = &"w", options = [[&"a", {type = &"kill", id = &"x"}]]}), "two or more")
	assert_string_contains(MissionStep.validate({type = &"either", key = &"w", options = [
		[&"a", {type = &"kill", id = &"x"}], [&"b", {type = &"pay", amount = 5}]]}), "waiting step")
	assert_string_contains(MissionStep.validate({type = &"either", key = &"w", options = [
		[&"a", {type = &"kill"}], [&"b", {type = &"kill", id = &"y"}]]}), "needs an 'id'")
