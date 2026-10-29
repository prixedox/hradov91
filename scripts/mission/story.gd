class_name Story
extends RefCounted
## The campaign's missions in play order, built for `layout`. Each chapter's missions
## live in their own script under scripts/mission/story/.


static func missions(layout: EstateLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = [ActOne.last_shift(layout), ActOne.collector(layout), ActOne.foreign_order(layout), ActOne.kettle(layout), ActTwo.stocktaking(layout), ActTwo.coupon_book(layout)]
	return out
