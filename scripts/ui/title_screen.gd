class_name TitleScreen
extends Node
## The game's front door: the estate lives on behind a slow aerial pass at golden hour
## while the title and the menu sit over it. Choosing a way in hands control back.

const MAIN := preload("res://scenes/main.tscn")
## A long, flat ellipse over the city's length, always looking in: Družba, the squares and
## the steelworks come round in turn and the camera never faces the edge of the world.
const ORBIT_CENTRE := Vector3(600, 0, 200)
const ORBIT_RADII := Vector2(430, 120)
const ORBIT_HEIGHT := 80.0
## Radians per second: one lap takes a few minutes, slow enough to read as a film shot.
const ORBIT_SPEED := 0.03
const GOLDEN_HOUR := 19.0 * 60.0 + 25.0

var main: Main
var _camera := Camera3D.new()
var _ui := CanvasLayer.new()
var _continue := Button.new()
var _chapters := Button.new()
var _menu := VBoxContainer.new()
var _chapter_list := GridContainer.new()
var _controls := VBoxContainer.new()
var _angle := 0.4


func _ready() -> void:
	main = MAIN.instantiate()
	main.resume_save = false
	add_child(main)
	main.clock.minutes = GOLDEN_HOUR
	_camera.fov = 60.0
	add_child(_camera)
	_camera.make_current()
	# The city builds around the aerial shot, not the player waiting at home.
	main.streamer.follow(_camera)
	_freeze(true)
	_build_menu()


## The keys, as the title's help panel lists them: [what, keys].
const CONTROLS: Array[Array] = [
	["Chůze", "WASD · Shift běh · Alt pomalu · mezerník skok"],
	["Rozhlížení", "myš (klikni do hry) · V pohled z očí / zezadu"],
	["Boj", "LMB rána / výstřel · RMB mířit · R přebít · 1–6 skupina zbraní (znovu: další v ní) nebo kolečko"],
	["Auto", "E nastoupit / vystoupit, za jízdy vyskočit · W plyn · S brzda, couvání · A/D řízení · mezerník ruční brzda · Q rádio"],
	["Mise", "vejdi do zlatého sloupu světla · E mluvit, přeskočit větu"],
	["Uložení", "E na zelené rohožce u domu"],
	["Kdykoli", "Esc pauza · M mapa · F12 snímek obrazovky"],
]


## How many chapters the save has reached: the ones the player may replay.
## The Continue button's text: where the save picks the story up.
func continue_label() -> String:
	if not FileAccess.file_exists(main.save_path):
		return "Pokračovat"
	var story := int(SaveGame.read(main.save_path).get("story", 0))
	if story >= main.campaign.missions.size():
		return "Pokračovat — volné město"
	return "Pokračovat — " + chapter_name(story)


## "7. Vekslák": chapter `index` (0-based) as the menus show it.
func chapter_name(index: int) -> String:
	var title: String = main.campaign.missions[index].title.get_slice("\n", 0)
	return "%d. %s" % [index + 1, title.left(1) + title.substr(1).to_lower()]


func chapters_reached() -> int:
	var saved := SaveGame.read(main.save_path) if FileAccess.file_exists(main.save_path) else {}
	return mini(int(saved.get("story", 0)) + 1, main.campaign.missions.size())


## Loads the save, then sets the story back to chapter `index` (0-based) and puts the
## player a few steps from its beacon.
func replay_chapter(index: int) -> void:
	main.continue_saved()
	main.campaign.set_progress(index)
	var start: Vector3 = main.campaign.next_mission().start
	main.player.teleport(start + Vector3(0, 0.1, 4))
	_enter()


## Starts the story from the beginning, ignoring any save until the next one is written.
func new_game() -> void:
	main.clock.minutes = GameClock.new().minutes
	_enter()


## Picks up the saved game; false (and nothing happens) without one.
func continue_game() -> bool:
	if not main.continue_saved():
		return false
	_enter()
	return true


func _enter() -> void:
	_ui.visible = false
	set_process(false)
	_freeze(false)
	main.camera.camera.make_current()
	main.streamer.follow(main.camera)
	main.streamer.load_now(Vector2(main.player.global_position.x, main.player.global_position.z))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_angle += ORBIT_SPEED * delta
	_camera.global_position = Hradov.at(ORBIT_CENTRE) + Vector3(cos(_angle) * ORBIT_RADII.x, ORBIT_HEIGHT, sin(_angle) * ORBIT_RADII.y)
	_camera.look_at(Hradov.at(ORBIT_CENTRE) + Vector3(0, 10, 0))


## Behind the title the player stands still, unarmed and unseen, and Esc does nothing;
## the title theme plays.
func _freeze(on: bool) -> void:
	main.on_title = on
	main.player.set_input_enabled(not on)
	main.arsenal.set_enabled(not on)
	main.hud.visible = not on
	main.minimap.visible = not on
	main.pause_menu.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	if on:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_menu() -> void:
	add_child(_ui)
	var root := _menu
	root.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 90)
	# Centred on the left edge's middle; growing only down ran off a 720-pixel screen.
	root.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_theme_constant_override("separation", 14)
	_ui.add_child(root)
	# The sub-panels live in the tree from the start, hidden, so they are freed with the
	# title even if never opened.
	for panel: Control in [_chapter_list, _controls]:
		panel.visible = false
		_ui.add_child(panel)
	var title := Label.new()
	title.text = "HRADOV '91"
	_style(title, 88, Color("f2e6b8"))
	root.add_child(title)
	var tagline := Label.new()
	tagline.text = "Kupóny — příběh jednoho řidiče z devadesátek"
	_style(tagline, 24, Color("d8cfb0"))
	root.add_child(tagline)
	root.add_child(Control.new())
	_continue.text = continue_label()
	_continue.disabled = not FileAccess.file_exists(main.save_path)
	_continue.pressed.connect(continue_game)
	var fresh := _button("Nová hra", new_game)
	_chapters.text = "Kapitoly"
	_chapters.disabled = _continue.disabled
	_chapters.pressed.connect(_show_chapters)
	var help := _button("Ovládání", _show_controls)
	for b: Button in [_continue, fresh, _chapters, help, _button("Konec", func() -> void: get_tree().quit())]:
		b.custom_minimum_size = Vector2(320, 48)
		b.add_theme_font_size_override("font_size", 26)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		root.add_child(b)
	(_continue if not _continue.disabled else fresh).grab_focus.call_deferred()


## Swaps the menu for the list of chapters reached, each with its title card's first line.
func _show_chapters() -> void:
	_menu.visible = false
	# Two columns, so all fifteen chapters fit on a 900-pixel-high screen.
	_chapter_list.columns = 2
	_chapter_list.add_theme_constant_override("h_separation", 12)
	_chapter_list.add_theme_constant_override("v_separation", 6)
	_chapter_list.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 90)
	_chapter_list.grow_vertical = Control.GROW_DIRECTION_BOTH
	for child in _chapter_list.get_children():
		child.queue_free()
	for i in chapters_reached():
		var b := _button(chapter_name(i), replay_chapter.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(320, 0)
		b.add_theme_font_size_override("font_size", 20)
		_chapter_list.add_child(b)
	var back := _button("Zpět", func() -> void:
		_chapter_list.visible = false
		_menu.visible = true)
	back.add_theme_font_size_override("font_size", 20)
	_chapter_list.add_child(back)
	_chapter_list.visible = true
	_chapter_list.get_child(0).grab_focus.call_deferred()


## Swaps the menu for the list of keys.
func _show_controls() -> void:
	_menu.visible = false
	if _controls.get_child_count() == 0:
		_controls.add_theme_constant_override("separation", 8)
		for row: Array in CONTROLS:
			var line := Label.new()
			line.text = "%s: %s" % row
			_style(line, 22, Color("f2e6b8"))
			_controls.add_child(line)
		var back := _button("Zpět", func() -> void:
			_controls.visible = false
			_menu.visible = true)
		back.custom_minimum_size = Vector2(320, 44)
		back.add_theme_font_size_override("font_size", 22)
		back.alignment = HORIZONTAL_ALIGNMENT_LEFT
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_controls.add_child(back)
		_controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 90)
		_controls.grow_vertical = Control.GROW_DIRECTION_BOTH
	_controls.visible = true
	_controls.get_child(-1).grab_focus.call_deferred()


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	return b


func _style(label: Label, size: int, color: Color) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", maxi(size / 8, 4))
