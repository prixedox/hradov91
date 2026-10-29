class_name TiledEstate
extends RefCounted
## n x n copies of Sídliště Družba side by side: a big world for streaming tests and the bench.

const TILE := 400.0


static func build(n: int) -> EstateLayout:
	var base := EstateDruzba.build()
	var l := EstateLayout.new()
	l.size = Vector2(TILE * n, TILE * n)
	var centre := n / 2
	for ty in n:
		for tx in n:
			var copy := ty * n + tx
			var off := Vector2(tx, ty) * TILE
			var seed_off := copy * 1000
			for b: Dictionary in base.blocks:
				l.blocks.append({rect = Rect2(b.rect.position + off, b.rect.size), floors = b.floors, entrances = b.entrances, seed = b.seed + seed_off})
			for b: Dictionary in base.buildings:
				# The layout holds one chimney, so only the centre copy keeps its boiler house.
				if b.kind == &"boiler_house" and not (tx == centre and ty == centre):
					continue
				l.buildings.append({kind = b.kind, rect = Rect2(b.rect.position + off, b.rect.size), height = b.height, seed = b.seed + seed_off})
			for seg: Dictionary in base.roads:
				l.roads.append({from = seg.from + off, to = seg.to + off, width = seg.width})
			for seg: Dictionary in base.paths:
				l.paths.append({from = seg.from + off, to = seg.to + off, width = seg.width})
			for r: Rect2 in base.parking:
				l.parking.append(Rect2(r.position + off, r.size))
			for p: Dictionary in base.props:
				l.props.append({kind = p.kind, pos = p.pos + off, rot = p.rot, seed = p.seed + seed_off})
			for c: Dictionary in base.parked:
				l.parked.append({kind = c.kind, pos = c.pos + off, rot = c.rot, seed = c.seed + seed_off})
			for d: Dictionary in base.decals:
				l.decals.append({kind = d.kind, pos = d.pos + off, rot = d.rot, size = d.size, seed = d.seed + seed_off})
			for k: Dictionary in base.pickups:
				l.pickups.append({kind = k.kind, pos = k.pos + off})
	var mid := Vector2(centre, centre) * TILE
	l.tram_track = {from = base.tram_track.from + mid, to = base.tram_track.to + mid}
	l.chimney = base.chimney + mid
	l.spawn = base.spawn + Vector3(mid.x, 0, mid.y)
	return l
