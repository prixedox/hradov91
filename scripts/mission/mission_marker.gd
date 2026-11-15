class_name MissionMarker
extends Node3D
## The genre's objective beacon: a tall, softly glowing column of light with a bobbing
## arrow, visible across the estate so the player always knows where to go.

const HEIGHT := 40.0
const RADIUS := 1.2
const COLOR := Color(1.0, 0.82, 0.25)
const BOB_M := 0.3
const SPIN := 1.5

var _arrow: MeshInstance3D
var _t := 0.0

## Materials by colour, shared by every marker of that colour.
static var _beam_mats: Dictionary = {}
static var _arrow_mats: Dictionary = {}


## Story and mission beacons keep the default yellow; side work picks its own colour.
func _init(color := COLOR) -> void:
	name = "MissionMarker"
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = RADIUS
	cyl.bottom_radius = RADIUS
	cyl.height = HEIGHT
	cyl.radial_segments = 16
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.material = _beam(color)
	beam.mesh = cyl
	beam.position.y = HEIGHT / 2.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	_arrow = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.45
	cone.bottom_radius = 0.0
	cone.height = 0.7
	cone.radial_segments = 4
	cone.material = _arrow_material(color)
	_arrow.mesh = cone
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arrow)


func _process(delta: float) -> void:
	_t += delta
	_arrow.position.y = 2.4 + sin(_t * 2.5) * BOB_M
	_arrow.rotation.y = _t * SPIN


static func _beam(color: Color) -> StandardMaterial3D:
	if not _beam_mats.has(color):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(color, 0.22)
		# Fades as the camera walks into it, so standing in the light never floods the screen.
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 1.0
		mat.distance_fade_max_distance = 6.0
		_beam_mats[color] = mat
	return _beam_mats[color]


static func _arrow_material(color: Color) -> StandardMaterial3D:
	if not _arrow_mats.has(color):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.5
		_arrow_mats[color] = mat
	return _arrow_mats[color]
