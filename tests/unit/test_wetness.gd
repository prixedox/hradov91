extends GutTest


func after_each() -> void:
	Wetness.clear()


func test_rain_darkens_and_glosses_paving_then_it_dries() -> void:
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.9
	mat.albedo_color = Color(0.8, 0.8, 0.8)
	Wetness.register(mat)
	Wetness.register(mat)
	Wetness.apply(1.0)
	assert_almost_eq(mat.roughness, Wetness.WET_ROUGHNESS, 0.001)
	assert_lt(mat.albedo_color.v, 0.8, "wet paving is darker")
	Wetness.apply(0.0)
	assert_almost_eq(mat.roughness, 0.9, 0.001, "dry again, once registered twice or not")
	assert_almost_eq(mat.albedo_color.v, 0.8, 0.001)


func test_paving_registered_mid_shower_is_wet_at_once() -> void:
	Wetness.apply(1.0)
	var mat := StandardMaterial3D.new()
	Wetness.register(mat)
	assert_almost_eq(mat.roughness, Wetness.WET_ROUGHNESS, 0.001)


func test_ground_registers_its_paving() -> void:
	Wetness.clear()
	autofree(GroundBuilder.build(EstateDruzba.build()))
	Wetness.apply(1.0)
	assert_almost_eq(GroundBuilder.surface_material(&"asphalt").roughness, Wetness.WET_ROUGHNESS, 0.001)
