class_name MapIndex
extends RefCounted
## The layout's map shapes (areas, rails, roads, parking, buildings) bucketed by world cell,
## so the radar and the world map draw only what is near instead of the whole region.

## {rect: Rect2, color: Color}, in draw order: earlier items lie under later ones.
var items: Array[Dictionary] = []
## Cell -> indices into `items` whose rect touches that cell.
var _cells: Dictionary = {}


static func build(layout: EstateLayout) -> MapIndex:
	var index := MapIndex.new()
	for area: Dictionary in layout.areas:
		index._add(area.rect, Minimap.AREA)
	for rail: Dictionary in layout.rails:
		index._add(EstateLayout.segment_rect({from = rail.from, to = rail.to, width = 1.6}), Minimap.RAIL)
	for road: Dictionary in layout.roads:
		index._add(EstateLayout.segment_rect(road), Minimap.ROAD)
	for lot: Rect2 in layout.parking:
		index._add(lot, Minimap.PARKING)
	for f: Dictionary in layout.footprints():
		index._add(f.rect, Minimap.BUILDING)
	return index


## The items whose cells `rect` touches, in draw order; may include a few just outside it.
func query(rect: Rect2) -> Array[Dictionary]:
	var lo := WorldCells.cell_of(rect.position)
	var hi := WorldCells.cell_of(rect.end)
	var found := {}
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			for i: int in _cells.get(Vector2i(x, y), []):
				found[i] = true
	var ids: Array = found.keys()
	ids.sort()
	var out: Array[Dictionary] = []
	for i: int in ids:
		out.append(items[i])
	return out


func _add(rect: Rect2, color: Color) -> void:
	var i := items.size()
	items.append({rect = rect, color = color})
	var lo := WorldCells.cell_of(rect.position)
	var hi := WorldCells.cell_of(rect.end)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var cell := Vector2i(x, y)
			if not _cells.has(cell):
				_cells[cell] = []
			_cells[cell].append(i)
