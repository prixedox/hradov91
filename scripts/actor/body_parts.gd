class_name BodyParts
extends RefCounted
## Skinned geometry for BodyMesh: one rest-pose skeleton shared by every person and
## smooth tubes whose joint rings are weighted to both bones, so knees and elbows bend
## without gaps. Units are metres, feet at y = 0, facing -Z.

enum Bone {
	PELVIS, SPINE, CHEST, NECK, HEAD,
	L_UPPER_ARM, L_FOREARM, L_HAND, R_UPPER_ARM, R_FOREARM, R_HAND,
	L_THIGH, L_SHIN, L_FOOT, R_THIGH, R_SHIN, R_FOOT,
}

const BONE_NAMES: Array[String] = [
	"Pelvis", "Spine", "Chest", "Neck", "Head",
	"L_UpperArm", "L_Forearm", "L_Hand", "R_UpperArm", "R_Forearm", "R_Hand",
	"L_Thigh", "L_Shin", "L_Foot", "R_Thigh", "R_Shin", "R_Foot",
]
## Parent bone and offset from it at rest; -1 is the skeleton root.
const BONE_REST := [
	[-1, Vector3(0, 0.94, 0)], [Bone.PELVIS, Vector3(0, 0.08, 0)], [Bone.SPINE, Vector3(0, 0.2, 0)],
	[Bone.CHEST, Vector3(0, 0.27, 0)], [Bone.NECK, Vector3(0, 0.07, 0)],
	[Bone.CHEST, Vector3(-0.19, 0.24, 0)], [Bone.L_UPPER_ARM, Vector3(0, -0.29, 0)], [Bone.L_FOREARM, Vector3(0, -0.26, 0)],
	[Bone.CHEST, Vector3(0.19, 0.24, 0)], [Bone.R_UPPER_ARM, Vector3(0, -0.29, 0)], [Bone.R_FOREARM, Vector3(0, -0.26, 0)],
	[Bone.PELVIS, Vector3(-0.095, -0.04, 0)], [Bone.L_THIGH, Vector3(0, -0.42, 0)], [Bone.L_SHIN, Vector3(0, -0.4, 0)],
	[Bone.PELVIS, Vector3(0.095, -0.04, 0)], [Bone.R_THIGH, Vector3(0, -0.42, 0)], [Bone.R_SHIN, Vector3(0, -0.4, 0)],
]
## Sole height under the ankle bone; the gait keeps the lowest sole on the ground.
const ANKLE_HEIGHT := 0.08
const HEAD_CENTRE := Vector3(0, 1.68, -0.005)
const HEAD_RADII := Vector3(0.093, 0.118, 0.106)
const SIDES := 10

## Body surfaces in order; BodyMesh puts one material on each.
enum Surface { TOP, LEGS, SKIN, FACE, SHOES }

static var _body: ArrayMesh
static var _skin_binds: Skin
static var _hair: Dictionary = {}
static var _skirt: ArrayMesh
static var _cap: ArrayMesh


static func skeleton() -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "Skeleton"
	for i in BONE_NAMES.size():
		sk.add_bone(BONE_NAMES[i])
		if BONE_REST[i][0] >= 0:
			sk.set_bone_parent(i, BONE_REST[i][0])
		sk.set_bone_rest(i, Transform3D(Basis(), BONE_REST[i][1]))
	sk.reset_bone_poses()
	return sk


## Bone position in model space at rest.
static func rest_origin(bone: int) -> Vector3:
	var at := Vector3.ZERO
	var b := bone
	while b >= 0:
		at += BONE_REST[b][1]
		b = BONE_REST[b][0]
	return at


static func skin_binds(sk: Skeleton3D) -> Skin:
	if _skin_binds == null:
		_skin_binds = sk.create_skin_from_rest_transforms()
	return _skin_binds


## Every person shares this mesh; clothes and faces differ only by material.
static func body() -> ArrayMesh:
	if _body:
		return _body
	var tools: Array[SurfaceTool] = []
	for s in Surface.size():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools.append(st)
	var top := tools[Surface.TOP]
	var legs := tools[Surface.LEGS]
	var skin := tools[Surface.SKIN]
	# Hips and crotch in trouser cloth, the shirt overlapping them at the belt.
	_tube(legs, [
		[0.8, 0.12, 0.085, {Bone.PELVIS: 1.0}],
		[0.9, 0.158, 0.103, {Bone.PELVIS: 1.0}],
		[1.0, 0.162, 0.103, {Bone.PELVIS: 0.6, Bone.SPINE: 0.4}],
		[1.06, 0.158, 0.1, {Bone.PELVIS: 0.3, Bone.SPINE: 0.7}],
	], Transform3D(), 0.5)
	_tube(top, [
		[0.97, 0.167, 0.107, {Bone.PELVIS: 0.6, Bone.SPINE: 0.4}],
		[1.1, 0.155, 0.1, {Bone.SPINE: 1.0}],
		[1.22, 0.162, 0.106, {Bone.SPINE: 0.5, Bone.CHEST: 0.5}],
		[1.34, 0.18, 0.116, {Bone.CHEST: 1.0}],
		[1.43, 0.188, 0.112, {Bone.CHEST: 1.0}],
		[1.49, 0.14, 0.085, {Bone.CHEST: 1.0}],
		[1.52, 0.065, 0.058, {Bone.CHEST: 0.6, Bone.NECK: 0.4}],
	], Transform3D(), 0.5)
	_tube(skin, [
		[1.47, 0.06, 0.058, {Bone.CHEST: 0.5, Bone.NECK: 0.5}],
		[1.56, 0.055, 0.056, {Bone.NECK: 1.0}],
		[1.62, 0.058, 0.06, {Bone.NECK: 0.3, Bone.HEAD: 0.7}],
	], Transform3D(), 0.0)
	_head(tools[Surface.FACE])
	_add_features(skin)
	for side: float in [-1.0, 1.0]:
		var left := side < 0.0
		var arm := [Bone.L_UPPER_ARM, Bone.L_FOREARM, Bone.L_HAND] if left else [Bone.R_UPPER_ARM, Bone.R_FOREARM, Bone.R_HAND]
		var leg := [Bone.L_THIGH, Bone.L_SHIN, Bone.L_FOOT] if left else [Bone.R_THIGH, Bone.R_SHIN, Bone.R_FOOT]
		var outer := 0.375 if left else -0.125
		var sx := side * 0.19
		_ellipsoid(top, Vector3(sx * 0.93, 1.44, 0), Vector3(0.06, 0.052, 0.062), {Bone.CHEST: 0.5, arm[0]: 0.5})
		_tube(top, [
			[1.47, 0.069, 0.071, {Bone.CHEST: 0.5, arm[0]: 0.5}],
			[1.4, 0.067, 0.069, {arm[0]: 1.0}],
			[1.28, 0.057, 0.061, {arm[0]: 1.0}],
			[1.19, 0.051, 0.053, {arm[0]: 0.7, arm[1]: 0.3}],
			[1.16, 0.049, 0.052, {arm[0]: 0.4, arm[1]: 0.6}],
			[1.11, 0.051, 0.053, {arm[1]: 1.0}],
			[1.0, 0.046, 0.048, {arm[1]: 1.0}],
			[0.92, 0.039, 0.038, {arm[1]: 1.0}],
		], Transform3D(Basis(), Vector3(sx, 0, 0)), outer)
		# Palm faces the thigh, so the hand is wide along Z and thin along X.
		_tube(skin, [
			[0.95, 0.028, 0.032, {arm[1]: 0.5, arm[2]: 0.5}],
			[0.9, 0.023, 0.043, {arm[2]: 1.0}],
			[0.84, 0.022, 0.044, {arm[2]: 1.0}],
			[0.8, 0.015, 0.028, {arm[2]: 1.0}],
		], Transform3D(Basis(), Vector3(sx, 0, 0)), 0.0)
		# Thumb on the front of the hand.
		_tube(skin, [
			[0.0, 0.013, 0.013, {arm[2]: 1.0}],
			[-0.055, 0.010, 0.010, {arm[2]: 1.0}],
		], Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(sx, 0.91, -0.028)), 0.0)
		var lx := side * 0.095
		_tube(legs, [
			[0.98, 0.103, 0.109, {Bone.PELVIS: 0.6, leg[0]: 0.4}],
			[0.88, 0.101, 0.107, {Bone.PELVIS: 0.2, leg[0]: 0.8}],
			[0.7, 0.087, 0.092, {leg[0]: 1.0}],
			[0.55, 0.071, 0.076, {leg[0]: 0.85, leg[1]: 0.15}],
			[0.48, 0.067, 0.071, {leg[0]: 0.5, leg[1]: 0.5}],
			[0.42, 0.067, 0.074, {leg[0]: 0.15, leg[1]: 0.85}],
			[0.33, 0.067, 0.078, {leg[1]: 1.0}],
			[0.16, 0.051, 0.055, {leg[1]: 1.0}],
			[0.1, 0.049, 0.053, {leg[1]: 0.5, leg[2]: 0.5}],
		], Transform3D(Basis(), Vector3(lx, 0, 0)), outer)
		# Shoe runs heel to toe along -Z; the tube's rings stand across that axis.
		_tube(tools[Surface.SHOES], [
			[0.0, 0.046, 0.04, {leg[2]: 1.0}],
			[-0.05, 0.052, 0.05, {leg[2]: 1.0}],
			[-0.2, 0.052, 0.04, {leg[2]: 1.0}],
			[-0.27, 0.04, 0.026, {leg[2]: 1.0}],
		], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(lx, 0.045, 0.065)), 0.0)
	_body = ArrayMesh.new()
	for st in tools:
		st.commit(_body)
	_default_materials(_body)
	return _body


## Skinned to the head bone; a shell over the scalp cut along a hairline.
static func hair(style: StringName) -> ArrayMesh:
	if _hair.has(style):
		return _hair[style]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match style:
		&"short":
			_shell(st, Vector3(1.07, 1.06, 1.06), 0.32, -0.25, 0.0, 0.0)
		&"mullet":
			_shell(st, Vector3(1.08, 1.07, 1.07), 0.32, -1.35, 1.0, 0.0)
		&"perm":
			_shell(st, Vector3(1.3, 1.2, 1.24), 0.28, -0.55, 0.3, 0.07)
		_:
			push_error("BodyParts.hair: no mesh for style '%s'" % style)
			return null
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	_default_materials(mesh)
	_hair[style] = mesh
	return mesh


## A coat's lower half: flares from the waist to the knee, each side following its thigh.
static func coat_skirt() -> ArrayMesh:
	if _skirt:
		return _skirt
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for i in 5:
		var t := i / 4.0
		var y := lerpf(1.02, 0.5, t)
		rings.append([y, lerpf(0.172, 0.21, t), lerpf(0.112, 0.15, t), {}])
	_tube_weighted(st, rings, Transform3D(), 0.5, func(ring: int, p: Vector3) -> Dictionary:
		var t := ring / 4.0
		var thigh := Bone.L_THIGH if p.x < 0.0 else Bone.R_THIGH
		# Centre front and back stay with the pelvis so the hem does not tear.
		var follow := t * 0.8 * clampf(absf(p.x) / 0.12, 0.0, 1.0)
		return {Bone.PELVIS: 1.0 - follow, thigh: follow} if follow > 0.0 else {Bone.PELVIS: 1.0})
	_skirt = ArrayMesh.new()
	st.commit(_skirt)
	_default_materials(_skirt)
	return _skirt


## A peaked police cap: a crown band plus a short visor.
static func cap() -> ArrayMesh:
	if _cap:
		return _cap
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := {Bone.HEAD: 1.0}
	_tube(st, [
		[1.73, 0.1, 0.113, w], [1.79, 0.103, 0.117, w], [1.82, 0.112, 0.128, w], [1.835, 0.06, 0.07, w],
	], Transform3D(), 0.0)
	_tube(st, [[0.0, 0.085, 0.006, w], [-0.07, 0.07, 0.005, w]],
		Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.25), Vector3(0, 1.735, -0.1)), 0.0)
	_cap = ArrayMesh.new()
	st.commit(_cap)
	_default_materials(_cap)
	return _cap


## Every person overrides these; a surface without any material makes the renderer complain.
static func _default_materials(mesh: ArrayMesh) -> void:
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, MeshKit.flat(Color.WHITE))


## Nose and ears, in skin.
static func _add_features(skin: SurfaceTool) -> void:
	var w := {Bone.HEAD: 1.0}
	var c := HEAD_CENTRE
	_tube(skin, [
		[0.0, 0.014, 0.012, w], [-0.018, 0.016, 0.014, w], [-0.028, 0.006, 0.006, w],
	], Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.45), c + Vector3(0, 0.0, -0.1)), 0.0)
	for side: float in [-1.0, 1.0]:
		_ellipsoid(skin, c + Vector3(side * 0.088, 0.0, 0.012), Vector3(0.012, 0.024, 0.017), w)


## Head ellipsoid with the face texture's front at u = 0.5; the jaw narrows below the eyes.
static func _head(st: SurfaceTool) -> void:
	var rings := 10
	var w := {Bone.HEAD: 1.0}
	for r in rings:
		for s in SIDES * 2:
			var quad: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var lat := PI / 2.0 - PI * float(r + corner.y) / rings
				var az := -PI + TAU * float(s + corner.x) / (SIDES * 2)
				var jaw := 1.0 if lat > 0.0 else lerpf(1.0, 0.78, -lat / (PI / 2.0))
				var unit := Vector3(cos(lat) * sin(az) * jaw, sin(lat), -cos(lat) * cos(az))
				quad.append(HEAD_CENTRE + unit * HEAD_RADII)
				uvs.append(Vector2(float(s + corner.x) / (SIDES * 2), float(r + corner.y) / rings))
			_quad(st, quad, uvs, func(p: Vector3) -> Vector3: return ((p - HEAD_CENTRE) / (HEAD_RADII * HEAD_RADII)).normalized(), w)


## Scalp shell: `front_lat` and `back_lat` are the hairline latitudes in radians,
## `hang` keeps the back straight below the ear line instead of following the skull.
static func _shell(st: SurfaceTool, scale: Vector3, front_lat: float, back_lat: float, hang: float, curl: float) -> void:
	var rings := 9
	var w := {Bone.HEAD: 1.0}
	var radii := HEAD_RADII * scale
	var point := func(s: int, r: int) -> Vector3:
		var az := -PI + TAU * float(s) / (SIDES * 2)
		var back := (1.0 - cos(az)) / 2.0
		var cut := lerpf(front_lat, back_lat, back * back)
		var lat := lerpf(PI / 2.0, cut, float(r) / rings)
		var ring := cos(lat)
		if lat < 0.0:
			ring = lerpf(ring, 1.0, hang * back)
		var bump := 1.0 + curl * sin(az * 7.0) * sin(lat * 9.0)
		var c := HEAD_CENTRE + Vector3(0, 0.01, 0.006)
		return c + Vector3(ring * sin(az), sin(lat), -ring * cos(az)) * radii * bump
	for r in rings:
		for s in SIDES * 2:
			var quad: Array[Vector3] = [point.call(s, r), point.call(s + 1, r), point.call(s + 1, r + 1), point.call(s, r + 1)]
			var uvs: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
			_quad(st, quad, uvs, func(p: Vector3) -> Vector3: return (p - HEAD_CENTRE).normalized(), w)


static func _ellipsoid(st: SurfaceTool, centre: Vector3, radii: Vector3, weights: Dictionary) -> void:
	var rings := 5
	for r in rings:
		for s in SIDES:
			var quad: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var lat := PI / 2.0 - PI * float(r + corner.y) / rings
				var az := TAU * float(s + corner.x) / SIDES
				quad.append(centre + Vector3(cos(lat) * sin(az), sin(lat), -cos(lat) * cos(az)) * radii)
				uvs.append(Vector2(float(s + corner.x) / SIDES, float(r + corner.y) / rings))
			_quad(st, quad, uvs, func(p: Vector3) -> Vector3: return ((p - centre) / (radii * radii)).normalized(), weights)


## Rings are [y, radius_x, radius_z, {bone: weight}] in either order, closed at both ends.
## `u_shift` turns the texture so a stripe or a coat's buttons land where they belong.
static func _tube(st: SurfaceTool, rings: Array, xf: Transform3D, u_shift: float) -> void:
	var down := rings.duplicate()
	if down[0][0] < down[-1][0]:
		down.reverse()
	_tube_weighted(st, down, xf, u_shift, func(ring: int, _p: Vector3) -> Dictionary: return down[ring][3])


## Rings must run from top to bottom: the winding depends on it.
static func _tube_weighted(st: SurfaceTool, rings: Array, xf: Transform3D, u_shift: float, weights: Callable) -> void:
	var ring_point := func(ring: int, s: int) -> Vector3:
		var az := TAU * float(s) / SIDES
		return xf * Vector3(rings[ring][1] * sin(az), rings[ring][0], -rings[ring][2] * cos(az))
	var ring_normal := func(ring: int, s: int) -> Vector3:
		var az := TAU * float(s) / SIDES
		return (xf.basis * Vector3(sin(az) / rings[ring][1], 0, -cos(az) / rings[ring][2])).normalized()
	for ring in rings.size() - 1:
		for s in SIDES:
			var ids := [[ring, s], [ring, s + 1], [ring + 1, s + 1], [ring + 1, s]]
			for tri: Array in [[0, 2, 1], [0, 3, 2]]:
				for k: int in tri:
					var r: int = ids[k][0]
					var side: int = ids[k][1]
					var p: Vector3 = ring_point.call(r, side)
					_vertex(st, p, ring_normal.call(r, side), Vector2(float(side) / SIDES + u_shift, -p.y), weights.call(r, p))
	for end: int in [0, rings.size() - 1]:
		var centre := xf * Vector3(0, rings[end][0], 0)
		var axis := xf.basis * (Vector3.UP if end == 0 else Vector3.DOWN)
		for s in SIDES:
			var a: Vector3 = ring_point.call(end, s)
			var b: Vector3 = ring_point.call(end, s + 1)
			var tri := [centre, a, b] if end == 0 else [centre, b, a]
			for p: Vector3 in tri:
				_vertex(st, p, axis.normalized(), Vector2(0.5, 0.5), weights.call(end, p))


## Corners come counter-clockwise as seen from outside; Godot's front faces are clockwise.
static func _quad(st: SurfaceTool, q: Array[Vector3], uv: Array[Vector2], normal_at: Callable, weights: Dictionary) -> void:
	for k: int in [0, 2, 1, 0, 3, 2]:
		_vertex(st, q[k], normal_at.call(q[k]), uv[k], weights)


static func _vertex(st: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, weights: Dictionary) -> void:
	var bones := PackedInt32Array([0, 0, 0, 0])
	var w := PackedFloat32Array([0, 0, 0, 0])
	var i := 0
	for bone: int in weights:
		bones[i] = bone
		w[i] = weights[bone]
		i += 1
	st.set_color(Color.WHITE)
	st.set_normal(n)
	st.set_uv(uv)
	st.set_bones(bones)
	st.set_weights(w)
	st.add_vertex(p)
