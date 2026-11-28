extends GutTest
## Hradov's own cars: every model is a valid CarSpecs spec, registered, uniquely named.


func test_every_model_registers_and_is_valid() -> void:
	CarCatalogue.register_all()
	var names := {}
	for m: Array in CarCatalogue.MODELS:
		assert_eq(CarSpecs.validate(CarCatalogue.spec(m)), "", "model %s" % m[0])
		assert_true(m[0] in CarSpecs.kinds(), "%s registered" % m[0])
		assert_false(names.has(m[1]), "the name %s is used once" % m[1])
		names[m[1]] = true
	assert_gte(CarSpecs.kinds().size(), 40, "at least forty kinds of car")


func test_everyday_cars_leave_out_the_special_ones_and_favour_the_old_three() -> void:
	var everyday := CarCatalogue.everyday()
	assert_false(&"sanitka" in everyday, "the ambulance is not a passer-by's car")
	assert_false(&"generalka" in everyday)
	assert_gt(everyday.count(&"lidovka"), everyday.count(&"kometa"), "the estate's own cars stay the most common")


func test_a_seed_always_picks_the_same_car() -> void:
	assert_eq(CarCatalogue.for_seed(401), CarCatalogue.for_seed(401))
	var seen := {}
	for s in 60:
		seen[CarCatalogue.for_seed(s)] = true
	assert_gt(seen.size(), 10, "parked rows are varied")
