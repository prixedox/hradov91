extends GutTest

var _clock: GameClock
var _layers: SkyLayers


func before_each() -> void:
	_clock = GameClock.new(12 * 60)
	var sun := DirectionalLight3D.new()
	add_child_autofree(sun)
	_layers = SkyLayers.new()
	add_child_autofree(_layers)
	_layers.setup(_clock, sun)


func test_has_clouds_and_stars() -> void:
	assert_not_null(_layers.get_node_or_null("Clouds"))
	assert_not_null(_layers.get_node_or_null("Stars"))


func test_clouds_white_by_day_dark_at_night_glowing_at_dusk() -> void:
	var noon: Dictionary = _layers.cloud_colours()
	_clock.minutes = 0.0
	var night: Dictionary = _layers.cloud_colours()
	_clock.minutes = 19.75 * 60.0
	var dusk: Dictionary = _layers.cloud_colours()
	assert_gt(noon.lit.get_luminance(), 0.8)
	assert_lt(night.lit.get_luminance(), 0.25)
	assert_eq(noon.glow, 0.0)
	assert_gt(dusk.glow, 0.3, "sunset paints the clouds")
