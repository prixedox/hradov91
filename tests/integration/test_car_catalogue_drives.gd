extends GutTest
## Each catalogue model stands on four wheels and drives straight under throttle without
## flipping: a guard against proportions that build but do not drive.


func test_every_model_drives() -> void:
	CarCatalogue.register_all()
	var layout := EstateDruzba.build()
	add_child_autofree(WorldBuilder.build(layout))
	for m: Array in CarCatalogue.MODELS:
		var car := CarBuilder.build(m[0], 1)
		add_child(car)
		car.global_position = Vector3(20, 0.3, 360)
		car.occupied = true
		await wait_physics_frames(30)
		assert_gt(car.global_basis.y.dot(Vector3.UP), 0.95, "%s stands upright" % m[0])
		car.set_controls(1, 0, 0, false)
		await wait_seconds(1.5)
		car.set_controls(0, 0, 0, false)
		assert_gt(car.linear_velocity.length(), 4.0, "%s gets going" % m[0])
		assert_gt(car.global_basis.y.dot(Vector3.UP), 0.9, "%s stays upright" % m[0])
		car.queue_free()
		await wait_physics_frames(1)
