class_name Hud
extends Control
## Clock, money and wanted stars top right; weapon and ammo bottom right; health and
## armour bars bottom left (the minimap sits above them); a crosshair while aiming.

const CROSS := 8.0
const MARGIN := 18.0
const BAR_SIZE := Vector2(200, 14)
const STAR_RADIUS := 11.0
const HEALTH_COLOR := Color("c0392b")
const ARMOUR_COLOR := Color("2e6fb5")
const STAR_COLOR := Color("f2c94c")

const MONEY_GAIN := Color("8fd06a")
const MONEY_LOSS := Color("e06a5a")
const MONEY_DELTA_S := 2.5

var _player: Player
var _arsenal: Arsenal
var _wallet: Wallet
var _wanted: Wanted
var _clock: GameClock

var _top := Label.new()
var _weapon := Label.new()
var _message := Label.new()
var _objective := Label.new()
var _countdown := Label.new()
var _health := ProgressBar.new()
var _armour := ProgressBar.new()
var _stars := Control.new()
var _cross := Control.new()
var _message_s := 0.0
## The money shown last, and a moment's "+150 Kčs" under it when it changes.
var _money_seen := -1
var _money_delta := Label.new()
var _money_delta_s := 0.0


func _init() -> void:
	name = "Hud"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(_top, 22)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, MARGIN)
	_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_top)
	_stars.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, MARGIN)
	_stars.position.y += 34
	_stars.custom_minimum_size = Vector2(STAR_RADIUS * 2 * Wanted.MAX_STARS + 8, STAR_RADIUS * 2)
	_stars.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stars.draw.connect(_draw_stars)
	add_child(_stars)
	_style_label(_money_delta, 22)
	_money_delta.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, MARGIN)
	_money_delta.position.y += 34 + STAR_RADIUS * 2 + 8
	_money_delta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_money_delta.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_money_delta)
	_style_label(_weapon, 24)
	_weapon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, MARGIN)
	_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_weapon.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_weapon)
	_style_label(_countdown, 34)
	_countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 24)
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_countdown)
	_style_label(_objective, 24)
	_objective.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 70)
	_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_objective.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_objective.add_theme_color_override("font_color", Color("f2e6b8"))
	add_child(_objective)
	_style_label(_message, 26)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 80)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_message)
	_bar(_armour, ARMOUR_COLOR, MARGIN)
	_bar(_health, HEALTH_COLOR, MARGIN + BAR_SIZE.y + 6)
	_cross.set_anchors_preset(Control.PRESET_CENTER)
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.draw.connect(_draw_cross)
	add_child(_cross)


func setup(player: Player, arsenal: Arsenal, wallet: Wallet, wanted: Wanted = null, clock: GameClock = null) -> void:
	_player = player
	_arsenal = arsenal
	_wallet = wallet
	_wanted = wanted
	_clock = clock


## Everything the HUD says, in one line (the stars are drawn, not written).
func status_text() -> String:
	return "%s   %s   %s" % [_top_text(), _weapon_text(), "Zdraví %d Vesta %d" % [ceili(_player.health.hp), ceili(_player.health.armour)]]


func star_count() -> int:
	return _wanted.stars if _wanted else 0


func health_bar_value() -> float:
	return _health.value


func armour_bar_value() -> float:
	return _armour.value


func flash_message(text: String, seconds := 2.0) -> void:
	_message.text = text
	_message_s = seconds


## The mission objective under the action; "" hides it.
func set_objective(text: String) -> void:
	_objective.text = text


## A mission clock as m:ss, red in the last ten seconds; -1 hides it.
func set_countdown(seconds: int) -> void:
	_countdown.text = "" if seconds < 0 else "%d:%02d" % [seconds / 60, seconds % 60]
	_countdown.add_theme_color_override("font_color", Color("e04a3a") if seconds >= 0 and seconds <= 10 else Color.WHITE)


func countdown_text() -> String:
	return _countdown.text


func objective_text() -> String:
	return _objective.text


func message_text() -> String:
	return _message.text


func _top_text() -> String:
	var clock := _clock.hhmm() + "   " if _clock else ""
	return "%s%d Kčs" % [clock, _wallet.money]


func _weapon_text() -> String:
	var weapon: WeaponState = _arsenal.states[_arsenal.current]
	if not weapon.uses_ammo():
		return weapon.spec.name
	if weapon.is_thrown():
		return "%s  %d" % [weapon.spec.name, weapon.total()]
	var ammo := "%d/%d" % [weapon.ammo_in_mag, weapon.reserve]
	if weapon.is_reloading():
		ammo += " (nabíjí)"
	return "%s  %s" % [weapon.spec.name, ammo]


func _process(delta: float) -> void:
	if _player == null:
		return
	_top.text = _top_text()
	_show_money_change(delta)
	_weapon.text = _weapon_text()
	_health.value = _player.health.hp
	_armour.value = _player.health.armour
	_armour.visible = _player.health.armour > 0.0
	_cross.visible = _arsenal.aiming
	_cross.queue_redraw()
	_stars.queue_redraw()
	if _message_s > 0.0:
		_message_s -= delta
		if _message_s <= 0.0:
			_message.text = ""


## The text under the money while it shows a change, else "".
func money_change_text() -> String:
	return _money_delta.text


func _show_money_change(delta: float) -> void:
	var money := _wallet.money
	# Loading a save behind the title is not news.
	if _money_seen < 0 or not is_visible_in_tree():
		_money_seen = money
		return
	if money != _money_seen:
		var change := money - _money_seen
		_money_delta.text = ("+%d Kčs" if change > 0 else "−%d Kčs") % absi(change)
		_money_delta.add_theme_color_override("font_color", MONEY_GAIN if change > 0 else MONEY_LOSS)
		_money_delta_s = MONEY_DELTA_S
		_money_seen = money
	elif _money_delta_s > 0.0:
		_money_delta_s -= delta
		if _money_delta_s <= 0.0:
			_money_delta.text = ""


func _style_label(label: Label, size: int) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _bar(bar: ProgressBar, color: Color, from_bottom: float) -> void:
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = BAR_SIZE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.55)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, MARGIN)
	bar.position.y -= from_bottom - MARGIN
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(bar)


## Five-pointed stars as polygons: a font glyph may be missing from the default font.
func _draw_stars() -> void:
	var count := star_count()
	for k in count:
		var centre := Vector2(_stars.size.x - STAR_RADIUS - k * (STAR_RADIUS * 2 + 4), STAR_RADIUS)
		var pts := PackedVector2Array()
		for p in 10:
			var r := STAR_RADIUS if p % 2 == 0 else STAR_RADIUS * 0.45
			var a := -PI / 2.0 + p * PI / 5.0
			pts.append(centre + Vector2(cos(a), sin(a)) * r)
		_stars.draw_colored_polygon(pts, STAR_COLOR)
		var outline := pts.duplicate()
		outline.append(pts[0])
		_stars.draw_polyline(outline, Color.BLACK, 1.5)


func _draw_cross() -> void:
	var c := Color(1, 1, 1, 0.9)
	_cross.draw_line(Vector2(-CROSS, 0), Vector2(CROSS, 0), c, 2.0)
	_cross.draw_line(Vector2(0, -CROSS), Vector2(0, CROSS), c, 2.0)
