class_name Minimap
extends Control
## A round radar of the city around the player, 160 m across on foot and zooming out to
## 320 m at driving speed, turned so the camera's forward is up: roads, buildings, parking, pickups, police, north and the home save
## point, which sits on the rim when it is out of range.

const SIZE := Vector2(200, 200)
const SPAN := 160.0
## How far the radar shows at FAST_SPAN_SPEED (m/s) or faster, and how quickly it zooms.
const FAST_SPAN := 320.0
const FAST_SPAN_SPEED := 25.0
const ZOOM_RATE := 2.0
const MARGIN := 18.0
const BAR_SPACE := 52.0
const BACK := Color(0.18, 0.22, 0.16, 0.85)
const ROAD := Color("6e6e6e")
const PARKING := Color("555555")
## Squares and works yards, lighter than roads; railway as a thin dark line.
const AREA := Color("8a8678")
const RAIL := Color("3a3028")
const BUILDING := Color("2b2b2e")
const PICKUP := Color("f2c94c")
const POLICE := Color("4a7bff")
const HOME := Color("4caf50")
const RESPRAY := Color("e05aa8")
const SHOP := Color("f0ece0")
const BLINK_S := 0.3
const MISSION := Color(1.0, 0.82, 0.25)
const RADIUS := 100.0
const RIM := Color("101010")
const NORTH := Color("f0f0f0")
## Sides of the polygon the map is clipped to; enough that the rim looks round.
const CIRCLE_SIDES := 48

var _layout: EstateLayout
var _player: Player
var _camera: FollowCamera
var _police: PoliceDispatch
var _pickups: Node3D
var _wanted: Wanted
## Returns the mission objective's world position, or null; set by main.
var mission_target: Callable
## Where the paint shop is (a Vector3), or null; shown while the player is wanted.
var respray_at: Variant = null
## Where things can be bought (Vector3s), drawn as small white squares when in range.
var shops: Array[Vector3] = []
## Returns where something is happening the player may want to stop (a mugger on the
## run), drawn as blinking red dots, held on the rim when out of range.
var alerts: Callable
## Returns where businesses are for sale (Vector3s), drawn as gold squares when in range.
var for_sale: Callable
## Returns where racketeer crews wait (Vector3s), drawn as red squares when in range.
var turf: Callable
var _blink := 0.0
## Returns how fast the player is going (m/s), driving or not; set by main.
var speed: Callable
## The radar's current width in metres, easing between SPAN and FAST_SPAN.
var span := SPAN
## Returns the player's waypoint (a Vector3) or null; set by main.
var waypoint: Callable
var _index: MapIndex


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
	_index = MapIndex.build(layout)


## The shapes the radar draws, bucketed by cell; the world map draws them too.
func index() -> MapIndex:
	return _index


## The width the radar eases toward at `speed_ms`.
static func span_for_speed(speed_ms: float) -> float:
	return lerpf(SPAN, FAST_SPAN, clampf(speed_ms / FAST_SPAN_SPEED, 0.0, 1.0))


## Map pixel for a world XZ point, with `centre_xz` in the middle and the camera's
## forward (yaw 0 looks along -Z) pointing up.
static func world_to_map(world_xz: Vector2, centre_xz: Vector2, yaw: float, scale: float, map_size: Vector2) -> Vector2:
	var rel := world_xz - centre_xz
	var forward := Vector2(-sin(yaw), -cos(yaw))
	var right := Vector2(cos(yaw), -sin(yaw))
	return map_size / 2.0 + Vector2(rel.dot(right), -rel.dot(forward)) * scale


## `p` pulled in to the rim of a radar of `radius` around `centre` when it lies outside.
static func clamp_to_rim(p: Vector2, centre: Vector2, radius: float) -> Vector2:
	var rel := p - centre
	return p if rel.length() <= radius else centre + rel.normalized() * radius


func _inside(p: Vector2) -> bool:
	return p.distance_to(SIZE / 2.0) <= RADIUS


## Map positions of police cars and officers on foot within the radar.
func police_blips() -> PackedVector2Array:
	var out := PackedVector2Array()
	if _police == null:
		return out
	for unit in _police.units:
		var things: Array = [unit.car] + unit.officers.filter(func(o: Officer) -> bool: return not o.is_in_car())
		for thing in things:
			if is_instance_valid(thing):
				var p := _to_map(Vector2(thing.global_position.x, thing.global_position.z))
				if _inside(p):
					out.append(p)
	return out


func _process(delta: float) -> void:
	_blink = fmod(_blink + delta, BLINK_S * 2.0)
	var target := span_for_speed(speed.call() if speed.is_valid() else 0.0)
	span = lerpf(span, target, clampf(delta * ZOOM_RATE, 0.0, 1.0))
	queue_redraw()


func _to_map(p: Vector2) -> Vector2:
	var centre := Vector2(_player.global_position.x, _player.global_position.z)
	return world_to_map(p, centre, _camera.yaw, SIZE.x / span, SIZE)


func _draw() -> void:
	if _player == null:
		return
	var centre := SIZE / 2.0
	draw_circle(centre, RADIUS, BACK)
	var here := Vector2(_player.global_position.x, _player.global_position.z)
	for item: Dictionary in _index.query(Rect2(here - Vector2(span, span), Vector2(span, span) * 2.0)):
		_draw_rect_world(item.rect, item.color)
	# Home always shows, on the rim when far away, so the way back is never lost.
	var home := clamp_to_rim(_to_map(Vector2(_layout.spawn.x, _layout.spawn.z)), centre, RADIUS - 6.0)
	draw_rect(Rect2(home - Vector2(5, 5), Vector2(10, 10)), HOME)
	for shop: Vector3 in shops:
		var at := _to_map(Vector2(shop.x, shop.z))
		if _inside(at):
			draw_rect(Rect2(at - Vector2(3.5, 3.5), Vector2(7, 7)), SHOP)
	if for_sale.is_valid():
		for spot: Vector3 in for_sale.call():
			var at := _to_map(Vector2(spot.x, spot.z))
			if _inside(at):
				draw_rect(Rect2(at - Vector2(3.5, 3.5), Vector2(7, 7)), Businesses.MAT_COLOR)
	if turf.is_valid():
		for spot: Vector3 in turf.call():
			var at := _to_map(Vector2(spot.x, spot.z))
			if _inside(at):
				draw_rect(Rect2(at - Vector2(3.5, 3.5), Vector2(7, 7)), TurfFights.COLOR)
	if respray_at != null and _wanted != null and _wanted.stars > 0:
		var shop := clamp_to_rim(_to_map(Vector2(respray_at.x, respray_at.z)), centre, RADIUS - 6.0)
		draw_rect(Rect2(shop - Vector2(5, 5), Vector2(10, 10)), RESPRAY)
	if _pickups:
		for p: Pickup in _pickups.get_children():
			var at := _to_map(Vector2(p.global_position.x, p.global_position.z))
			if p.is_available() and _inside(at):
				draw_circle(at, 3.5, PICKUP)
	if alerts.is_valid():
		for spot: Vector3 in alerts.call():
			var at := clamp_to_rim(_to_map(Vector2(spot.x, spot.z)), centre, RADIUS - 6.0)
			draw_circle(at, 5.0, TurfFights.COLOR if _blink < BLINK_S else Color.WHITE)
	var flashing := _wanted != null and _wanted.stars > 0 and _blink < BLINK_S
	for at in police_blips():
		draw_circle(at, 4.5, Color.WHITE if flashing else POLICE)
	_draw_mission(centre)
	if waypoint.is_valid():
		var w: Variant = waypoint.call()
		if w != null:
			var p := clamp_to_rim(_to_map(Vector2(w.x, w.z)), centre, RADIUS - 7.0)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)]), WorldMap.WAYPOINT)
	_draw_player_arrow()
	draw_arc(centre, RADIUS, 0.0, TAU, CIRCLE_SIDES, RIM, 4.0, true)
	_draw_north(centre)


## The objective as a yellow diamond, held on the rim when it is out of range.
func _draw_mission(centre: Vector2) -> void:
	if not mission_target.is_valid():
		return
	var at: Variant = mission_target.call()
	if at == null:
		return
	var p := clamp_to_rim(_to_map(Vector2(at.x, at.z)), centre, RADIUS - 7.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(7, 0), p + Vector2(0, 7), p + Vector2(-7, 0)]), MISSION)
	draw_polyline(PackedVector2Array([p + Vector2(0, -7), p + Vector2(7, 0), p + Vector2(0, 7), p + Vector2(-7, 0), p + Vector2(0, -7)]), Color.BLACK, 1.5)


## An "N" on the rim, where world north (-Z) lies on the turned map.
func _draw_north(centre: Vector2) -> void:
	var dir := Vector2(sin(_camera.yaw), -cos(_camera.yaw))
	var at := centre + dir * RADIUS
	draw_circle(at, 9.0, RIM)
	var font := get_theme_default_font()
	var text_size := font.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	draw_string(font, at + Vector2(-text_size.x / 2.0, text_size.y / 2.0 - 3.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, NORTH)


## A world rectangle, turned and clipped to the radar circle.
func _draw_rect_world(rect: Rect2, color: Color) -> void:
	# The index hands over whole cells: skip what cannot reach the radar before clipping.
	var here := Vector2(_player.global_position.x, _player.global_position.z)
	if not rect.grow(span * 0.75).has_point(here):
		return
	var corners := PackedVector2Array([
		_to_map(rect.position), _to_map(Vector2(rect.end.x, rect.position.y)),
		_to_map(rect.end), _to_map(Vector2(rect.position.x, rect.end.y)),
	])
	for piece in Geometry2D.intersect_polygons(corners, _circle()):
		# Clipping at the map edge can leave slivers too thin to fill.
		if not Geometry2D.triangulate_polygon(piece).is_empty():
			draw_colored_polygon(piece, color)


static var _circle_points: PackedVector2Array


func _circle() -> PackedVector2Array:
	if _circle_points.is_empty():
		for i in CIRCLE_SIDES:
			_circle_points.append(SIZE / 2.0 + Vector2.from_angle(TAU * i / CIRCLE_SIDES) * RADIUS)
	return _circle_points


func _draw_player_arrow() -> void:
	var facing := _player.facing()
	# The body's heading relative to the camera, so the arrow turns as the player does.
	var angle := atan2(-facing.x, -facing.z) - _camera.yaw
	var centre := SIZE / 2.0
	var tip := Vector2(0, -9).rotated(-angle)
	var left := Vector2(-6, 6).rotated(-angle)
	var right := Vector2(6, 6).rotated(-angle)
	draw_colored_polygon(PackedVector2Array([centre + tip, centre + right, centre + left]), Color.WHITE)
