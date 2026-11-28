extends "res://tests/support/story_test.gd"
## The city built at an offset is the same city moved: every story position, shop and ramp
## lands where it was plus the offset. Guards the move into the region (S2.5).

const OFFSET := Vector2(1024, 1536)


func after_each() -> void:
	Hradov.origin = Vector2.ZERO
	super()


func test_the_moved_city_is_valid_and_sized_to_hold_it() -> void:
	Hradov.origin = OFFSET
	var l := Hradov.build()
	assert_eq(l.validate(), "")
	assert_eq(l.size, Hradov.SIZE + OFFSET)


func test_every_story_position_moves_with_the_city() -> void:
	var here := Story.missions(Hradov.build())
	Hradov.origin = OFFSET
	var there := Story.missions(Hradov.build())
	assert_eq(there.size(), here.size())
	for i in here.size():
		_same_but_moved(here[i], there[i], String(here[i].id))


func test_shops_ramps_and_the_patrol_move_with_the_city() -> void:
	var main_here: Node = await _boot()
	var dealer: Vector3 = main_here.gun_dealer.global_position
	var lip := StuntJumps.lip(0)
	var spawn: Vector3 = main_here.player.global_position
	main_here.free()
	Hradov.origin = OFFSET
	var main_there: Node = await _boot()
	var by := Vector3(OFFSET.x, 0, OFFSET.y)
	assert_almost_eq(main_there.gun_dealer.global_position.distance_to(dealer + by), 0.0, 0.01)
	assert_almost_eq(StuntJumps.lip(0).distance_to(lip + by), 0.0, 0.01)
	assert_almost_eq(main_there.player.global_position.distance_to(spawn + by), 0.0, 0.5)


## Walks two mission dictionaries side by side: each Vector3 must be the other plus OFFSET
## (directions such as UP stay), everything else equal in shape.
func _same_but_moved(a: Variant, b: Variant, where: String) -> void:
	if a is Dictionary:
		for k: Variant in a:
			# A box's size is a Vector3 but not a place.
			if k != &"size":
				_same_but_moved(a[k], b[k], "%s.%s" % [where, k])
	elif a is Array:
		for i in a.size():
			_same_but_moved(a[i], b[i], "%s[%d]" % [where, i])
	elif a is Vector3 and a.length() > 2.0:
		var moved: Vector3 = a + Vector3(OFFSET.x, 0, OFFSET.y)
		assert_almost_eq(b.distance_to(moved), 0.0, 0.01, "%s: %s moved to %s, not %s" % [where, a, b, moved])
