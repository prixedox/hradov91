class_name WorldMap
extends Control
## The whole region on one screen, opened with M: roads and buildings, the player, home,
## shops and the mission. A left click sets a waypoint, which the radar then shows, and a
## right click clears it; reaching it clears it too. The game pauses while it is open.

const BACK := Color(0.12, 0.14, 0.11, 0.96)
const WAYPOINT := Color("c86bff")
## The map fills this share of the screen's shorter fit.
const FILL := 0.9
## Within this many metres of the waypoint it is reached and cleared.
const REACHED_M := 20.0

## The waypoint as a world point, or null.
var waypoint: Variant = null
## Returns the mission objective's world position, or null; set by main.
var mission_target: Callable
var shops: Array[Vector3] = []

var _layout: EstateLayout
var _index: MapIndex
var _player: Player
var _home := Vector2.ZERO


func _init() -> void:
	name = "WorldMap"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func setup(layout: EstateLayout, index: MapIndex, player: Player) -> void:
	_layout = layout
	_index = index
	_player = player
	_home = Vector2(layout.spawn.x, layout.spawn.z)


## Screen point for world `xz` on a map of `screen` pixels showing a layout of `world_size`,
## fitted and centred.
static func world_to_screen(xz: Vector2, world_size: Vector2, screen: Vector2) -> Vector2:
	var s := _scale(world_size, screen)
	return (screen - world_size * s) / 2.0 + xz * s


static func screen_to_world(p: Vector2, world_size: Vector2, screen: Vector2) -> Vector2:
	var s := _scale(world_size, screen)
	return (p - (screen - world_size * s) / 2.0) / s


static func _scale(world_size: Vector2, screen: Vector2) -> float:
	return minf(screen.x / world_size.x, screen.y / world_size.y) * FILL


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	queue_redraw()


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Sets the waypoint at world `xz`, on the ground.
func set_waypoint(xz: Vector2) -> void:
	waypoint = Vector3(xz.x, 0, xz.y)
	queue_redraw()


func clear_waypoint() -> void:
	waypoint = null
	queue_redraw()


func _process(_delta: float) -> void:
	if waypoint != null and _player and _player.global_position.distance_to(waypoint) <= REACHED_M:
		clear_waypoint()


func _gui_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventMouseButton and event.pressed):
		return
	var click := event as InputEventMouseButton
	if click.button_index == MOUSE_BUTTON_LEFT:
		set_waypoint(screen_to_world(click.position, _layout.size, size))
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		clear_waypoint()
	accept_event()


# Opening is main's call, which knows when the map makes sense (not on the title screen).
func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("map") or event.is_action_pressed("pause")):
		close()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if _layout == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var corner := world_to_screen(Vector2.ZERO, _layout.size, size)
	var far := world_to_screen(_layout.size, _layout.size, size)
	draw_rect(Rect2(corner, far - corner), Minimap.BACK)
	for item: Dictionary in _index.items:
		var a := world_to_screen(item.rect.position, _layout.size, size)
		var b := world_to_screen(item.rect.end, _layout.size, size)
		draw_rect(Rect2(a, (b - a).max(Vector2.ONE)), item.color)
	for shop: Vector3 in shops:
		_square(Vector2(shop.x, shop.z), 4.0, Minimap.SHOP)
	_square(_home, 6.0, Minimap.HOME)
	if mission_target.is_valid():
		var at: Variant = mission_target.call()
		if at != null:
			_diamond(Vector2(at.x, at.z), Minimap.MISSION)
	if waypoint != null:
		_diamond(Vector2(waypoint.x, waypoint.z), WAYPOINT)
	if _player:
		var p := world_to_screen(Vector2(_player.global_position.x, _player.global_position.z), _layout.size, size)
		var facing := _player.facing()
		var angle := atan2(facing.x, -facing.z)
		draw_colored_polygon(PackedVector2Array([
			p + Vector2(0, -10).rotated(angle), p + Vector2(7, 7).rotated(angle), p + Vector2(-7, 7).rotated(angle)]), Color.WHITE)
	var font := get_theme_default_font()
	draw_string(font, Vector2(24, size.y - 24), "LMB cíl · RMB zrušit cíl · M zavřít", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.8))


func _square(xz: Vector2, half: float, color: Color) -> void:
	var p := world_to_screen(xz, _layout.size, size)
	draw_rect(Rect2(p - Vector2(half, half), Vector2(half, half) * 2.0), color)


func _diamond(xz: Vector2, color: Color) -> void:
	var p := world_to_screen(xz, _layout.size, size)
	var pts := PackedVector2Array([p + Vector2(0, -8), p + Vector2(8, 0), p + Vector2(0, 8), p + Vector2(-8, 0)])
	draw_colored_polygon(pts, color)
	pts.append(pts[0])
	draw_polyline(pts, Color.BLACK, 1.5)
