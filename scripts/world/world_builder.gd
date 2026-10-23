class_name WorldBuilder
extends RefCounted
## Turns an EstateLayout into the playable district.

const BOUNDARY_HEIGHT := 30.0
const BOUNDARY_THICKNESS := 2.0
## Parked cars start a little above the ground and settle onto their wheels.
const PARKED_DROP := 0.3


## The district as a node tree (Ground, Buildings, Props, Boundary), or null
## after a push_error when the layout does not validate.
static func build(layout: EstateLayout) -> Node3D:
	var err := layout.validate()
	if err != "":
		push_error("WorldBuilder.build: invalid layout: %s" % err)
		return null
	var world := Node3D.new()
	world.name = "World"
	world.add_child(GroundBuilder.build(layout))
	var buildings := Node3D.new()
	buildings.name = "Buildings"
	world.add_child(buildings)
	for i in layout.blocks.size():
		var block := BuildingBuilder.block(layout.blocks[i])
		block.name = "Block%d" % i
		buildings.add_child(block)
	for i in layout.buildings.size():
		var spec: Dictionary = layout.buildings[i].duplicate()
		if spec.kind == &"boiler_house":
			spec.chimney = layout.chimney
		var b := BuildingBuilder.building(spec)
		b.name = "%s%d" % [b.name, i]
		buildings.add_child(b)
	var props := Node3D.new()
	props.name = "Props"
	world.add_child(props)
	for i in layout.props.size():
		var p := PropBuilder.build(layout.props[i])
		p.name = "%s%d" % [p.name, i]
		props.add_child(p)
	var cars := Node3D.new()
	cars.name = "Cars"
	world.add_child(cars)
	for i in layout.parked.size():
		var spot: Dictionary = layout.parked[i]
		var car := CarBuilder.build(spot.kind, spot.seed)
		car.name = "Car%d" % i
		car.position = Vector3(spot.pos.x, PARKED_DROP, spot.pos.y)
		car.rotation.y = spot.rot
		cars.add_child(car)
	var pickups := Node3D.new()
	pickups.name = "Pickups"
	world.add_child(pickups)
	for spec: Dictionary in layout.pickups:
		pickups.add_child(PickupBuilder.build(spec))
	world.add_child(_boundary(layout.size))
	return world


static func _boundary(size: Vector2) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Boundary"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var t := BOUNDARY_THICKNESS
	var h := BOUNDARY_HEIGHT
	MeshKit.add_box_shape(body, Vector3(t, h, size.y), Vector3(-t / 2.0, -1, size.y / 2.0))
	MeshKit.add_box_shape(body, Vector3(t, h, size.y), Vector3(size.x + t / 2.0, -1, size.y / 2.0))
	MeshKit.add_box_shape(body, Vector3(size.x, h, t), Vector3(size.x / 2.0, -1, -t / 2.0))
	MeshKit.add_box_shape(body, Vector3(size.x, h, t), Vector3(size.x / 2.0, -1, size.y + t / 2.0))
	return body
