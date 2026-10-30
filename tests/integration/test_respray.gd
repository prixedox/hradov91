extends GutTest

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://test_respray.json"


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


## Boots, gets in a car, gets wanted and parks on the pad; returns [main, the car's paint before].
func _boot_in_a_car_on_the_pad(money: int) -> Array:
	var main := MAIN.instantiate()
	main.save_path = PATH
	add_child_autofree(main)
	await wait_seconds(1.0)
	main.wallet.money = money
	var car: Car = main.find_children("*", "Car", true, false)[0]
	main.player.global_position = car.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(5)
	assert_eq(main.seat.car, car, "in a car")
	main.wanted.report(Wanted.Crime.CARJACK)
	assert_gt(main.wanted.stars, 0)
	assert_eq(main.minimap.respray_at, main.respray.global_position, "the radar knows the way while wanted")
	var before := car.body_mesh.get_surface_override_material(0)
	car.global_position = main.respray.global_position + Vector3.UP * 0.5
	car.global_rotation = main.respray.global_rotation
	car.linear_velocity = Vector3.ZERO
	await wait_physics_frames(60)
	return [main, before]


func test_a_paid_respray_loses_the_police_and_the_colour() -> void:
	var got: Array = await _boot_in_a_car_on_the_pad(1000)
	var main: Node = got[0]
	assert_eq(main.wanted.stars, 0, "the police lost the car")
	assert_eq(main.wallet.money, 1000 - Respray.COST)
	assert_ne(main.seat.car.body_mesh.get_surface_override_material(0), got[1], "a new coat of paint")
	main.wanted.report(Wanted.Crime.CARJACK)
	await wait_physics_frames(30)
	assert_gt(main.wanted.stars, 0, "one visit, one respray: staying on the pad does not keep clearing stars")


func test_no_money_no_respray() -> void:
	var got: Array = await _boot_in_a_car_on_the_pad(100)
	var main: Node = got[0]
	assert_gt(main.wanted.stars, 0, "still wanted")
	assert_eq(main.wallet.money, 100)
	assert_eq(main.seat.car.body_mesh.get_surface_override_material(0), got[1], "and the old paint")
