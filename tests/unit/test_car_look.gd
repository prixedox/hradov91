extends GutTest


func _car(kind: StringName) -> Car:
	var car := CarBuilder.build(kind, 1)
	autofree(car)
	return car


func _highest_y_near(mesh: Mesh, z: float, within: float) -> float:
	var top := -INF
	for v: Vector3 in mesh.get_faces():
		if absf(v.z - z) < within:
			top = maxf(top, v.y)
	return top


func test_body_fills_its_spec_box() -> void:
	for kind: StringName in CarSpecs.KINDS:
		var car := _car(kind)
		var body: Vector3 = car.spec.body
		var aabb := car.body_mesh.get_aabb()
		assert_almost_eq(aabb.size, body, Vector3.ONE * 0.03, "%s body size" % kind)
		assert_almost_eq(car.body_mesh.position.y + aabb.position.y, CarBuilder.CLEARANCE, 0.03, "%s sits on its clearance" % kind)


func test_nose_and_tail_slope_down() -> void:
	for kind: StringName in CarSpecs.KINDS:
		var car := _car(kind)
		var body: Vector3 = car.spec.body
		var mesh := car.body_mesh.mesh
		var mid := mesh.get_aabb().end.y
		assert_lt(_highest_y_near(mesh, -body.z / 2.0, 0.02), mid - 0.1, "%s nose is lower than the hood line" % kind)
		assert_lt(_highest_y_near(mesh, body.z / 2.0, 0.02), mid - 0.05, "%s tail is lower than the deck" % kind)


func test_cabin_roof_at_spec_height() -> void:
	for kind: StringName in CarSpecs.KINDS:
		var car := _car(kind)
		var cabin: MeshInstance3D = car.get_node("Cabin")
		var aabb := cabin.get_aabb()
		var top: float = CarBuilder.CLEARANCE + car.spec.body.y + car.spec.cabin.y
		assert_almost_eq(cabin.position.y + aabb.end.y, top, 0.03, "%s roof height" % kind)
		assert_lt(aabb.size.x, car.spec.body.x, "%s greenhouse inside the body's width" % kind)


func test_every_wheel_has_a_hubcap() -> void:
	var car := _car(&"lidovka")
	for w in car.wheels:
		assert_true(w.has_node("Hubcap"), "%s hubcap" % w.name)
