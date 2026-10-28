class_name Minimap
extends Control
## A 160 m square of the estate around the player, turned so the camera's forward is
## up: roads, buildings, parking, pickups, police and the home save point.

const SIZE := Vector2(200, 200)
const SPAN := 160.0
const MARGIN := 18.0
const BAR_SPACE := 52.0
const BACK := Color(0.18, 0.22, 0.16, 0.85)
const ROAD := Color("6e6e6e")
const PARKING := Color("555555")
const BUILDING := Color("2b2b2e")
const PICKUP := Color("f2c94c")
const POLICE := Color("4a7bff")
const HOME := Color("4caf50")
const BLINK_S := 0.3

var _layout: EstateLayout
var _player: Player
var _camera: FollowCamera
var _police: PoliceDispatch
var _pickups: Node3D
var _wanted: Wanted
var _blink := 0.0


func _init() -> void:
	name = "Minimap"
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, MARGIN)
	position.y -= BAR_SPACE


func setup(layout: EstateLayout, player: Player, camera: FollowCamera, police: PoliceDispatch, pickups: Node3D, wanted: Wanted = null) -> void:
	_layout = layout
	_player = player
	_camera = camera
	_police = police
	_pickups = pickups
	_wanted = wanted


## Map pixel for a world XZ point, with `centre_xz` in the middle and the camera's
## forward (yaw 0 looks along -Z) pointing up.
static func world_to_map(world_xz: Vector2, centre_xz: Vector2, yaw: float, scale: float, map_size: Vector2) -> Vector2:
	var rel := world_xz - centre_xz
	var forward := Vector2(-sin(yaw), -cos(yaw))
	var right := Vector2(cos(yaw), -sin(yaw))
	return map_size / 2.0 + Vector2(rel.dot(right), -rel.dot(forward)) * scale


## Map positions of police cars and officers on foot within the square.
func police_blips() -> PackedVector2Array:
	var out := PackedVector2Array()
	if _police == null:
		return out
	for unit in _police.units:
		var things: Array = [unit.car] + unit.officers.filter(func(o: Officer) -> bool: return not o.is_in_car())
		for thing in things:
			if is_instance_valid(thing):
				var p := _to_map(Vector2(thing.global_position.x, thing.global_position.z))
				if Rect2(Vector2.ZERO, SIZE).has_point(p):
					out.append(p)
	return out


func _process(delta: float) -> void:
	_blink = fmod(_blink + delta, BLINK_S * 2.0)
	queue_redraw()


func _to_map(p: Vector2) -> Vector2:
	var centre := Vector2(_player.global_position.x, _player.global_position.z)
	return world_to_map(p, centre, _camera.yaw, SIZE.x / SPAN, SIZE)


func _draw() -> void:
	if _player == null:
		return
	draw_rect(Rect2(Vector2.ZERO, SIZE), BACK)
	for road: Dictionary in _layout.roads:
		_draw_rect_world(EstateLayout.segment_rect(road), ROAD)
	for lot: Rect2 in _layout.parking:
		_draw_rect_world(lot, PARKING)
	for f: Dictionary in _layout.footprints():
		_draw_rect_world(f.rect, BUILDING)
	var home := _to_map(Vector2(_layout.spawn.x, _layout.spawn.z))
	if Rect2(Vector2.ZERO, SIZE).has_point(home):
		draw_rect(Rect2(home - Vector2(5, 5), Vector2(10, 10)), HOME)
	if _pickups:
		for p: Pickup in _pickups.get_children():
			var at := _to_map(Vector2(p.global_position.x, p.global_position.z))
			if p.is_available() and Rect2(Vector2.ZERO, SIZE).has_point(at):
				draw_circle(at, 3.5, PICKUP)
	var flashing := _wanted != null and _wanted.stars > 0 and _blink < BLINK_S
	for at in police_blips():
		draw_circle(at, 4.5, Color.WHITE if flashing else POLICE)
	_draw_player_arrow()
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color.BLACK, false, 2.0)


## A world rectangle, turned and clipped to the map square.
func _draw_rect_world(rect: Rect2, color: Color) -> void:
	var corners := PackedVector2Array([
		_to_map(rect.position), _to_map(Vector2(rect.end.x, rect.position.y)),
		_to_map(rect.end), _to_map(Vector2(rect.position.x, rect.end.y)),
	])
	var square := PackedVector2Array([Vector2.ZERO, Vector2(SIZE.x, 0), SIZE, Vector2(0, SIZE.y)])
	for piece in Geometry2D.intersect_polygons(corners, square):
		# Clipping at the map edge can leave slivers too thin to fill.
		if not Geometry2D.triangulate_polygon(piece).is_empty():
			draw_colored_polygon(piece, color)


func _draw_player_arrow() -> void:
	var facing := _player.facing()
	# The body's heading relative to the camera, so the arrow turns as the player does.
	var angle := atan2(-facing.x, -facing.z) - _camera.yaw
	var centre := SIZE / 2.0
	var tip := Vector2(0, -9).rotated(-angle)
	var left := Vector2(-6, 6).rotated(-angle)
	var right := Vector2(6, 6).rotated(-angle)
	draw_colored_polygon(PackedVector2Array([centre + tip, centre + right, centre + left]), Color.WHITE)
