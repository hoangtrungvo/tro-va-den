class_name Terrain
extends RefCounted
## Doi thoai, lien mach qua moi manh. Chi la phan hien thi: va cham van tinh tren mat phang,
## moi thu duoc ve nang len theo h() tai cho no dung.

const CELL := 800.0  # khoang cach giua hai diem doi
const TOP := 140.0  # doi cao nhat (pixel)
const RAMP := 700.0  # thoai dan ve phang truoc bien, khu an toan, tram 9

static var origin_px := 0.0  # toa do that cua goc canh, streamer cap nhat
static var _flat := {}


static func flat(index: int) -> bool:
	if not _flat.has(index):
		_flat[index] = absi(index) <= 1 or World.is_water(index) or World.safe_roll(index) \
				or not World.city_info(index).is_empty()
	return _flat[index]


static func _knot(cell: int) -> float:
	return float(absi(hash([World.WORLD_SEED, cell, "hill"])) % 1000) / 999.0


static func h(logical: float) -> float:
	## Do lech theo truc y (am la cao len) tai toa do that `logical`.
	var index := floori(logical / World.CHUNK_W)
	if flat(index):
		return 0.0
	var local := logical - float(index) * World.CHUNK_W
	var weight := 1.0
	if flat(index - 1):
		weight = minf(weight, local / RAMP)
	if flat(index + 1):
		weight = minf(weight, (World.CHUNK_W - local) / RAMP)
	var spot := World.site(index)
	if spot.kind != "":  # nen phang quanh cong trinh
		var half := 200.0 if spot.kind == "tower" else 690.0
		weight = minf(weight, maxf(absf(local - spot.x) - half, 0.0) / 500.0)
	var cell := floori(logical / CELL)
	var t := smoothstep(0.0, 1.0, logical / CELL - cell)
	return -TOP * lerpf(_knot(cell), _knot(cell + 1), t) * smoothstep(0.0, 1.0, weight)


static func at(scene_x: float) -> float:
	return h(origin_px + scene_x)
