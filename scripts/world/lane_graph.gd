class_name LaneGraph
extends RefCounted
## Right-hand traffic lanes. Each road is split into pieces wherever another road
## meets it; each piece carries one lane per direction, offset to the right of travel.
## Map convention: Vector2(x, z) with -Z north, so the right of direction f is
## Vector2(-f.y, f.x) and `f.cross(p - centre) > 0` means p is right of travel.

const POINT_SPACING := 10.0
const LINK_SLACK := 2.0

## {road: int, piece: int, points: PackedVector2Array, dir: Vector2, width: float}
var lanes: Array[Dictionary] = []
## Lanes a car may take after reaching the end of lane i.
var next: Array[PackedInt32Array] = []


static func right_of(dir: Vector2) -> Vector2:
	return Vector2(-dir.y, dir.x)


static func from_layout(layout: EstateLayout) -> LaneGraph:
	var g := LaneGraph.new()
	var piece := 0
	for i in layout.roads.size():
		var road: Dictionary = layout.roads[i]
		var cuts := _cuts_along(layout, i)
		for k in range(1, cuts.size()):
			var a: Vector2 = road.from.lerp(road.to, cuts[k - 1])
			var b: Vector2 = road.from.lerp(road.to, cuts[k])
			g._add_lane(i, piece, a, b, road.width)
			g._add_lane(i, piece, b, a, road.width)
			piece += 1
	g._link_ends()
	return g


## Parameters in [0, 1] along road i where it starts, ends, or another road's end meets it.
static func _cuts_along(layout: EstateLayout, i: int) -> PackedFloat32Array:
	var road: Dictionary = layout.roads[i]
	var length: float = road.from.distance_to(road.to)
	var rect := EstateLayout.segment_rect(road)
	var cuts := PackedFloat32Array([0.0, 1.0])
	for j in layout.roads.size():
		if j == i:
			continue
		for end: Vector2 in [layout.roads[j].from, layout.roads[j].to]:
			if rect.has_point(end):
				var t := clampf((end - road.from).dot(road.to - road.from) / (length * length), 0.0, 1.0)
				if t > 0.01 and t < 0.99 and not _has_close(cuts, t, 1.0 / length):
					cuts.append(t)
	cuts.sort()
	return cuts


static func _has_close(values: PackedFloat32Array, t: float, eps: float) -> bool:
	for v in values:
		if absf(v - t) < eps:
			return true
	return false


func _add_lane(road: int, piece: int, a: Vector2, b: Vector2, width: float) -> void:
	var dir := (b - a).normalized()
	var offset := right_of(dir) * width / 4.0
	var count := maxi(1, ceili(a.distance_to(b) / POINT_SPACING))
	var pts := PackedVector2Array()
	for k in count + 1:
		pts.append(a.lerp(b, float(k) / count) + offset)
	lanes.append({road = road, piece = piece, points = pts, dir = dir, width = width})
	next.append(PackedInt32Array())


func _link_ends() -> void:
	for i in lanes.size():
		var end: Vector2 = lanes[i].points[lanes[i].points.size() - 1]
		for j in lanes.size():
			if lanes[j].piece == lanes[i].piece:
				continue
			var reach: float = maxf(lanes[i].width, lanes[j].width) + LINK_SLACK
			if end.distance_to(lanes[j].points[0]) <= reach and lanes[i].dir.dot(lanes[j].dir) > -0.5:
				next[i].append(j)


## Lane ends, where cars slow down.
func junction_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	for lane in lanes:
		out.append(lane.points[lane.points.size() - 1])
	return out


func is_strongly_connected() -> bool:
	if lanes.is_empty():
		return true
	var back: Array[PackedInt32Array] = []
	back.resize(lanes.size())
	for i in lanes.size():
		for j in next[i]:
			back[j].append(i)
	return _reaches_all(next) and _reaches_all(back)


func _reaches_all(adj: Array[PackedInt32Array]) -> bool:
	var seen := PackedByteArray()
	seen.resize(lanes.size())
	var stack: Array[int] = [0]
	seen[0] = 1
	var count := 1
	while not stack.is_empty():
		var n: int = stack.pop_back()
		for m in adj[n]:
			if not seen[m]:
				seen[m] = 1
				count += 1
				stack.append(m)
	return count == lanes.size()
