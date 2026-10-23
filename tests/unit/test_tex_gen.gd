extends GutTest

const KINDS := [&"car_paint", &"coat", &"denim", &"police_paint", &"uniform", 
	&"panel_facade", &"panel_side", &"asphalt", &"pavement", &"concrete", &"grass",
	&"brick", &"garage_door", &"tracksuit", &"bark", &"leaves", &"shop_sign",
]


func _mean_luminance(img: Image, rect: Rect2i) -> float:
	var total := 0.0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			total += img.get_pixel(x, y).get_luminance()
	return total / float(rect.get_area())


func test_same_seed_same_pixels() -> void:
	for kind: StringName in KINDS:
		assert_eq(TexGen.make(kind, 7).get_data(), TexGen.make(kind, 7).get_data(), "kind %s" % kind)


func test_different_seed_differs() -> void:
	assert_ne(TexGen.make(&"panel_facade", 1).get_data(), TexGen.make(&"panel_facade", 2).get_data())


func test_sizes_in_range() -> void:
	for kind: StringName in KINDS:
		var img := TexGen.make(kind, 3)
		assert_eq(img.get_width(), img.get_height(), "kind %s square" % kind)
		assert_between(img.get_width(), 64, 256, "kind %s size" % kind)
		assert_true(is_equal_approx(log(img.get_width()) / log(2.0), roundf(log(img.get_width()) / log(2.0))), "kind %s power of two" % kind)


func test_facade_has_dark_windows() -> void:
	var img := TexGen.make(&"panel_facade", 5)
	img.clear_mipmaps()
	var win: Rect2i = TexGen.FACADE_WINDOW_RECT
	assert_lt(_mean_luminance(img, win), 0.35)
	var slab := Rect2i(win.position.x, 4, win.size.x, win.position.y - 12)
	assert_gt(_mean_luminance(img, slab), 0.45)


func test_unknown_kind_errors() -> void:
	assert_null(TexGen.make(&"nope", 0))
	assert_push_error("unknown kind 'nope'")


func test_car_paint_kind() -> void:
	var img := TexGen.make(&"car_paint", 0)
	img.clear_mipmaps()
	assert_eq(img.get_width(), 128)
	var bottom := _mean_luminance(img, Rect2i(0, 124, 128, 4))
	var middle := _mean_luminance(img, Rect2i(0, 60, 128, 4))
	assert_gt(absf(bottom - middle), 0.05, "rust band at the bottom")
