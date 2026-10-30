extends GutTest

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://test_snack.json"


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _boot() -> Node:
	var main := MAIN.instantiate()
	main.save_path = PATH
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func test_e_on_the_mat_buys_a_snack_that_heals() -> void:
	var main: Node = await _boot()
	main.wallet.money = 500
	main.player.health.hp = 30.0
	var at: Vector3 = main.snack_counter.global_position
	assert_true(main.layout.is_point_free(Vector2(at.x, at.z), 0.5), "the mat lies on open pavement")
	main.player.teleport(at + Vector3.UP * 0.2)
	await wait_physics_frames(3)
	assert_true(main.snack_counter.claims_use())
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	await wait_physics_frames(2)
	assert_eq(main.player.health.hp, 30.0 + SnackCounter.HEAL)
	assert_eq(main.wallet.money, 500 - SnackCounter.COST)


func test_no_sale_when_full_or_broke() -> void:
	var main: Node = await _boot()
	main.wallet.money = 500
	assert_eq(main.snack_counter.buy(), "Hlad nemáš.", "full health")
	main.player.health.hp = 50.0
	main.wallet.money = 10
	assert_string_contains(main.snack_counter.buy(), "stojí")
	assert_eq(main.player.health.hp, 50.0)
	assert_eq(main.wallet.money, 10)
