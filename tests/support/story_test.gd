extends GutTest
## Shared moves for the story playthrough tests: boot the game, skip scenes, walk up to
## people, take and park cars. Each test plays a mission the way a player would, with teleports.

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://test_story.json"


func _boot() -> Node:
	var main := MAIN.instantiate()
	main.save_path = PATH
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


## Skips talk steps by ending their cutscene; returns when the step index moves on.
func _finish_talk(main: Node) -> void:
	var cut: Cutscene = main.get_node("UI/Cutscene") if main.has_node("UI/Cutscene") else main.find_child("Cutscene", true, false)
	while main.missions.current_step().get("type") == &"talk":
		Input.action_press("use")
		await wait_physics_frames(1)
		Input.action_release("use")
		await wait_physics_frames(1)
	assert_false(cut.is_playing())


func _drive_to(main: Node, at: Vector3) -> void:
	var car: Car = main.seat.car
	car.global_position = at + Vector3.UP * 0.5
	car.linear_velocity = Vector3.ZERO
	await wait_physics_frames(20)


## Walks up to `id` and presses E.
func _meet(main: Node, id: StringName) -> void:
	var p: Pedestrian = main.missions.actors().person(id)
	main.player.global_position = p.global_position + Vector3(0, 0.2, 1.2)
	await wait_physics_frames(2)
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	await wait_physics_frames(2)


## Gets into the car of `kind` nearest the current step's beacon.
func _take_car(main: Node, kind: StringName) -> void:
	var at: Vector3 = main.missions.current_step().at
	var best: Car = null
	for c: Car in main.find_children("*", "Car", true, false):
		if c.kind == kind and (best == null or c.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = c
	main.player.global_position = best.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(5)
	assert_eq(main.seat.car, best, "in the %s" % kind)


func _park_and_leave(main: Node) -> void:
	await _drive_to(main, main.missions.current_step().at)
	# A teleported car bounces on its springs a while; nobody gets out of a moving car.
	await wait_physics_frames(60)
	main.seat.use()
	await wait_physics_frames(5)
	assert_null(main.seat.car, "out of the car")


## Gets in the car, picks `id` up, drives to the step's goal and lets them out.
func _ride(main: Node, id: StringName) -> void:
	if not main.missions.actors().is_aboard(id):
		var p: Pedestrian = main.missions.actors().person(id)
		var car: Car = main.seat.car
		car.global_position = p.global_position + Vector3(4, 0.5, 0)
		car.linear_velocity = Vector3.ZERO
		await wait_physics_frames(60)
	assert_true(main.missions.actors().is_aboard(id), "%s aboard" % id)
	await _drive_to(main, main.missions.current_step().at)
	await wait_physics_frames(60)
