extends GutTest

var _player: Player
var _arsenal: Arsenal
var _wallet: Wallet
var _wanted: Wanted
var _clock: GameClock
var _hud: Hud


func before_each() -> void:
	var cam := FollowCamera.new()
	add_child_autofree(cam)
	_player = Player.new()
	add_child_autofree(_player)
	_arsenal = Arsenal.new()
	_player.add_child(_arsenal)
	_arsenal.setup(_player, cam)
	_wallet = Wallet.new()
	_wanted = Wanted.new()
	_clock = GameClock.new(16 * 60 + 5)
	_hud = Hud.new()
	add_child_autofree(_hud)
	_hud.setup(_player, _arsenal, _wallet, _wanted, _clock)
	await wait_process_frames(2)


func test_shows_clock_money_weapon() -> void:
	_arsenal.give(&"pistol", 24)
	_arsenal.select(&"pistol")
	await wait_process_frames(2)
	var text := _hud.status_text()
	assert_string_contains(text, "16:05")
	assert_string_contains(text, "500 Kčs")
	assert_string_contains(text, "Pistole P91")
	assert_string_contains(text, "12/12")


func test_bars_follow_health_and_armour() -> void:
	_player.health.damage(30)
	_player.health.add_armour(40)
	await wait_process_frames(2)
	assert_almost_eq(_hud.health_bar_value(), 70.0, 0.01)
	assert_almost_eq(_hud.armour_bar_value(), 40.0, 0.01)


func test_stars_drawn_not_glyphs() -> void:
	_wanted.report(Wanted.Crime.MURDER)
	await wait_process_frames(2)
	assert_eq(_hud.star_count(), 2)
	assert_false("★" in _hud.status_text(), "stars are drawn shapes, not a font glyph")
	_wanted.clear()
	await wait_process_frames(2)
	assert_eq(_hud.star_count(), 0)


func test_flash_message_expires() -> void:
	_hud.flash_message("Uloženo", 0.5)
	await wait_process_frames(2)
	assert_eq(_hud.message_text(), "Uloženo")
	await wait_seconds(0.7)
	assert_eq(_hud.message_text(), "")
