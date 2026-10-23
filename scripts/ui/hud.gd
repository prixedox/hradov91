class_name Hud
extends Control
## The player's state in one line, and a crosshair while aiming. (The full HUD is M5.)

const CROSS := 8.0

var _player: Player
var _arsenal: Arsenal
var _wallet: Wallet
var _wanted: Wanted
var _label := Label.new()
var _cross := Control.new()


func _init() -> void:
	name = "Hud"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)
	_cross.set_anchors_preset(Control.PRESET_CENTER)
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.draw.connect(_draw_cross)
	add_child(_cross)


func setup(player: Player, arsenal: Arsenal, wallet: Wallet, wanted: Wanted = null) -> void:
	_player = player
	_arsenal = arsenal
	_wallet = wallet
	_wanted = wanted


func status_text() -> String:
	var weapon: WeaponState = _arsenal.states[_arsenal.current]
	var ammo := ""
	if weapon.uses_ammo():
		ammo = "  %d/%d" % [weapon.ammo_in_mag, weapon.reserve]
		if weapon.is_reloading():
			ammo += " (nabíjí)"
	var stars := "   %s" % "★".repeat(_wanted.stars) if _wanted and _wanted.stars > 0 else ""
	return "Zdraví %d   Vesta %d   |   %s%s   |   %d Kčs%s" % [
		ceili(_player.health.hp), ceili(_player.health.armour), weapon.spec.name, ammo, _wallet.money, stars]


func _process(_delta: float) -> void:
	if _player == null:
		return
	_label.text = status_text()
	_cross.visible = _arsenal.aiming
	_cross.queue_redraw()


func _draw_cross() -> void:
	var c := Color(1, 1, 1, 0.9)
	_cross.draw_line(Vector2(-CROSS, 0), Vector2(CROSS, 0), c, 2.0)
	_cross.draw_line(Vector2(0, -CROSS), Vector2(0, CROSS), c, 2.0)
