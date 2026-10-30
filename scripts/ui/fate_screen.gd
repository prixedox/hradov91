class_name FateScreen
extends Label
## The genre's "you died" / "you were caught" moment: the world slows down and drains
## of colour while one big word fades in over a sting, until the trip home. The world's
## sound slows and dulls with it (Sfx follows Engine.time_scale).

const KILLED := "ZABIT"
const CAUGHT := "ZATČEN"
const KILLED_COLOR := Color("b3261e")
const CAUGHT_COLOR := Color("e8e4d8")
const SLOW_MOTION := 0.35
const GREY_SATURATION := 0.15
const FADE_S := 0.8

var _env: Environment
var _saturation := 1.0
var _tween: Tween


func _init() -> void:
	name = "FateScreen"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", 110)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 14)


func setup(env: Environment) -> void:
	_env = env


## Slows and greys the world and fades in the word for `killed` or caught.
func show_fate(killed: bool) -> void:
	text = KILLED if killed else CAUGHT
	add_theme_color_override("font_color", KILLED_COLOR if killed else CAUGHT_COLOR)
	_saturation = _env.adjustment_saturation
	visible = true
	modulate.a = 0.0
	Engine.time_scale = SLOW_MOTION
	Sfx.ui(&"sting_killed" if killed else &"sting_caught")
	_tween = create_tween().set_ignore_time_scale(true).set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, FADE_S)
	_tween.tween_property(_env, "adjustment_saturation", GREY_SATURATION, FADE_S)


## Back to normal speed and colour.
func clear() -> void:
	if _tween:
		_tween.kill()
	Engine.time_scale = 1.0
	_env.adjustment_saturation = _saturation
	visible = false


func _exit_tree() -> void:
	# Leaving mid-moment (quitting, a scene swap) must not leave the whole engine slowed.
	if visible:
		clear()
