class_name FrameBudget
extends RefCounted
## What one streamed world cell may cost the renderer. The streamer keeps about 8 cells
## loaded whatever the map's size, so a bigger map stays fast only if every cell stays
## within this budget. Measured 2026-11-28 on Hradov: the heaviest cell (the old town's
## market) builds 561 surfaces, the densest (the estate's towers) 53 k triangles, and the
## whole frame peaked at 539 draw calls at LOW on an Intel UHD 620.

## Mesh surfaces built in a cell, counting each LOD variant: roughly its draw calls before
## visibility ranges cut them.
const CELL_SURFACES := 640
const CELL_TRIANGLES := 64000


## {surfaces, triangles} under `node`; a MultiMesh counts as one surface per mesh surface,
## with its triangles times its instances.
static func measure(node: Node) -> Dictionary:
	var acc := {surfaces = 0, triangles = 0}
	_add(node, acc)
	return acc


static func _add(node: Node, acc: Dictionary) -> void:
	if node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh:
		var mm := (node as MultiMeshInstance3D).multimesh
		if mm.mesh:
			acc.surfaces += mm.mesh.get_surface_count()
			acc.triangles += _triangles(mm.mesh) * mm.instance_count
	elif node is MeshInstance3D and (node as MeshInstance3D).mesh:
		var mesh := (node as MeshInstance3D).mesh
		acc.surfaces += mesh.get_surface_count()
		acc.triangles += _triangles(mesh)
	for child in node.get_children():
		_add(child, acc)


static func _triangles(mesh: Mesh) -> int:
	var count := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		count += (indices.size() if not indices.is_empty() else verts.size()) / 3
	return count
