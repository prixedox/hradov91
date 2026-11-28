extends GutTest
## The first-boot probe's thresholds: what fps at HIGH picks which level.


func test_pick_by_fps_at_high() -> void:
	assert_eq(QualityProbe.pick(60.0), Settings.Quality.HIGH)
	assert_eq(QualityProbe.pick(QualityProbe.HIGH_FPS), Settings.Quality.HIGH)
	assert_eq(QualityProbe.pick(39.9), Settings.Quality.MEDIUM)
	assert_eq(QualityProbe.pick(QualityProbe.MEDIUM_FPS), Settings.Quality.MEDIUM)
	assert_eq(QualityProbe.pick(24.9), Settings.Quality.LOW)
	assert_eq(QualityProbe.pick(0.0), Settings.Quality.LOW)
