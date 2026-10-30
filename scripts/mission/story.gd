class_name Story
extends RefCounted
## The campaign's missions in play order, built for `layout`. Each chapter's missions
## live in their own script under scripts/mission/story/.


static func missions(layout: EstateLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		ActOne.last_shift(layout), ActOne.collector(layout), ActOne.foreign_order(layout), ActOne.kettle(layout),
		ActTwo.stocktaking(layout), ActTwo.coupon_book(layout),
	]
	# The rest plays in the old town and the industrial zone: a layout without them (the
	# tiled streaming bench) gets the Družba chapters only.
	if not layout.places.has(&"station_square"):
		return out
	out.append_array([
		ActTwo.money_changer(layout), ActTwo.the_captain(layout), ActTwo.spa_brigade(layout), ActTwo.wedding(layout),
		ActThree.prosperita(layout), ActThree.wolf_hollow(layout), ActThree.the_old_man(layout),
		ActThree.the_witness(layout), ActThree.the_buffet(layout),
	])
	return out
