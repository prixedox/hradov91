extends GutTest
## Streaming over the whole city: Družba, the old town and the industrial zone.

## Old-town rows and industrial buildings have no far stand-in, so within this many
## metres they must always be built.
const NEAR := 200.0

var _layout: EstateLayout
var _parent: Node3D
var _target: Node3D
var _streamer: WorldStreamer


func before_all() -> void:
	# Paint every texture first, so the budgets below measure building alone.
	var layout := Hradov.build()
	var index := WorldCells.index(layout)
	for cell: Vector2i in index:
		WorldBuilder.build_cell(layout, cell, index).free()


func before_each() -> void:
	_layout = Hradov.build()
	_parent = Node3D.new()
	add_child_autofree(_parent)
	_target = Node3D.new()
	add_child_autofree(_target)
	_streamer = WorldStreamer.new()
	add_child_autofree(_streamer)
	_streamer.setup(_layout, _parent, _target)


func test_driving_the_avenue_never_shows_a_missing_building() -> void:
	var xz := Vector2(300, 200)
	_target.position = Vector3(xz.x, 0, xz.y)
	_streamer.load_now(xz)
	var holes := 0
	var seen := {}
	while xz.x < 1170.0:
		xz.x += 20.0 / 60.0
		_target.position = Vector3(xz.x, 0, xz.y)
		await get_tree().physics_frame
		for b: Dictionary in _layout.buildings:
			var anchor: Vector2 = b.rect.get_center()
			if anchor.distance_to(xz) <= NEAR:
				seen[b.kind] = true
				if not _streamer.is_loaded(WorldCells.cell_of(anchor)):
					holes += 1
	assert_eq(holes, 0, "building-frames missing within %.0f m" % NEAR)
	for kind: StringName in [&"town_row", &"furnace", &"shed"]:
		assert_true(seen.has(kind), "drove past a %s" % kind)


func test_far_end_loads_within_a_few_seconds_after_a_jump() -> void:
	_target.position = Vector3(70, 0, 79)
	_streamer.load_now(Vector2(70, 79))
	var far := Vector2(1100, 300)
	_target.position = Vector3(far.x, 0, far.y)
	var wanted := WorldCells.cells_within(far, WorldStreamer.LOAD_RADIUS, _layout.size)
	for i in 600:
		if wanted.all(_streamer.is_loaded):
			break
		await get_tree().physics_frame
	assert_true(wanted.all(_streamer.is_loaded), "the industrial zone loaded within 10 s")
	assert_false(_streamer.is_loaded(Vector2i(0, 0)), "Družba's corner let go")


func test_streamed_city_keeps_druzbas_far_blocks() -> void:
	var world := WorldBuilder.build_streamed(_layout)
	autofree(world)
	assert_eq(world.get_node("Far").get_child_count(), _layout.blocks.size())
	assert_true(world.has_node("Pigeons"))
