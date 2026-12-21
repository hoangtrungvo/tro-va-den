class_name World
extends RefCounted
## Sinh ban do tu so thu tu manh, va luu TRON moi manh da di qua.
## Chi lan dau den moi sinh; tu do ve sau manh duoc doc tu file luu, nen doi luat
## sinh ban do khong lam doi vung da di. Moi file giu REGION manh.

const CHUNK_W := 2560.0
const PX_PER_M := 48.0
const MAP_KM := 2000000.0
const WORLD_SEED := 9
const REGION := 64
const ZONE_LEN := 40  # so manh moi zone (khoang 2 km)
const ZONES := {
	"city": {"name": "Phố Đổ Nát", "color": "c9b48a", "fill": "8a7a55", "zombies": ["shambler", "walker"]},
	"forest": {"name": "Rừng Hoang", "color": "4f9e4a", "fill": "5e4630", "zombies": ["runner", "shambler"]},
	"sea": {"name": "Vùng Biển", "color": "3aa6c8", "fill": "c2a266", "zombies": ["shambler", "walker"]},
	"snow": {"name": "Vùng Tuyết", "color": "e8f4ff", "fill": "7f9aab", "zombies": ["spitter", "walker"]},
	"industrial": {"name": "Khu Công Nghiệp", "color": "8d8d99", "fill": "57524e", "zombies": ["riot", "shambler"]},
	"desert": {"name": "Sa Mạc", "color": "e8b84a", "fill": "b98a4a", "zombies": ["walker", "runner"]},
}
const HP := {"riot": 6, "spitter": 4, "runner": 2, "dog": 2, "boar": 6}
const BEASTS := ["dog", "boar"]
const CITY_STRIDE := 18  # moi ~18 manh co mot thanh pho lon (rong 3 manh)
const CITY_NAMES := [
	"Thành phố Bình Minh", "Đô Thị Đèn Dầu", "Thành phố Cảng Sương",
	"Phố Cổ Gió Bụi", "Thị trấn Hổ Phách", "Thành phố Thép Cũ",
	"Khu Phố Ga Trung Tâm", "Thành phố Hoàng Hôn", "Đô Thị Tro Tàn",
	"Thị trấn Cửa Bắc",
]
## Manh ngoai cung o moi phia; tram 9 la manh 0.
const MAX_CHUNK := int(MAP_KM * 1000.0 * PX_PER_M / CHUNK_W / 2.0)

var dir := "user://save_map"
var _regions := {}  # so vung -> {"chi so manh" -> ban ghi}
var _dirty := {}


static func zone_of(index: int) -> String:
	var k := floori((index + ZONE_LEN / 2.0) / ZONE_LEN)
	if k == 0:
		return "city"
	if k > 0:
		return ["forest", "sea", "snow", "industrial", "desert", "city"][(k - 1) % 6]
	return ["desert", "industrial", "sea", "forest", "snow", "city"][(-k - 1) % 6]


static func is_water(index: int) -> bool:
	## Giua zone bien la nuoc: khong di bo hay lai xe qua duoc, phai co thuyen.
	var at := posmod(index + ZONE_LEN / 2, ZONE_LEN)
	return zone_of(index) == "sea" and at >= 4 and at < 20


static func danger(index: int) -> int:
	## Theo tung cum 4 manh: 0 vang (chi thu bien di), 1 thuong, 2 dong zombie.
	if absi(index) <= 3:
		return 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WORLD_SEED, floori(index / 4.0), "danger"])
	var roll := rng.randf()
	return 0 if roll < 0.35 else (2 if roll > 0.75 else 1)


static func near_safe(index: int) -> bool:
	## Linh canh don sach quanh khu an toan: 2 manh moi ben khong co quai.
	for d in range(-2, 3):
		if safe_roll(index + d):
			return true
	return false


static func city_info(index: int) -> Dictionary:
	## Thanh pho lon gom 3 manh lien tiep (part 0: cua ngo, 1: trung tam, 2: khu pho dong).
	if absi(index) <= 5 or is_water(index) or safe_roll(index):
		return {}
	var slot := posmod(index, CITY_STRIDE)
	if slot < 9 or slot > 11:
		return {}
	var cid := floori(float(index) / float(CITY_STRIDE))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WORLD_SEED, cid, "city_name"])
	return {"id": cid, "name": CITY_NAMES[rng.randi() % CITY_NAMES.size()], "part": slot - 9}


static func nearest_city(from_index: int) -> Dictionary:
	## Tim trung tam thanh pho gan nhat (trong pham vi 60 manh).
	for d in 60:
		for side in ([0] if d == 0 else [1, -1]):
			var i: int = from_index + d * int(side)
			var info := city_info(i)
			if not info.is_empty() and int(info.part) == 1:
				return {"chunk": i, "info": info}
	return {}


static func has_boss(index: int) -> bool:
	## Cum dong zombie o khu thanh thi co mot trum.
	return danger(index) == 2 and posmod(index, 4) == 1 and not is_water(index) and not near_safe(index) \
			and city_info(index).is_empty() and zone_of(index) in ["city", "industrial"]


static func _populate(index: int, zone: String, out: Dictionary) -> void:
	## Dieu chinh quai theo muc nguy hiem cua khu.
	var level := danger(index)
	if level == 1:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WORLD_SEED, index, "mobs"])
	if level == 0:  # khu vang: khong co zombie, chi vai con thu
		for id in out.entities.keys():
			if out.entities[id].type == "zombie":
				out.entities.erase(id)
		for i in rng.randi_range(1, 2):
			var kind: String = BEASTS[rng.randi() % 2]
			out.entities["%d/beast%d" % [index, i]] = {"type": "zombie", "look": kind,
					"x": _dry(rng.randf_range(500.0, 2300.0), out.pit), "y": 0.0, "hp": HP[kind]}
		return
	for i in 7:  # khu dong: them 4 con thuong va 1-2 tinh anh
		var elite := i >= 4
		if i == 6 or (i == 5 and rng.randf() < 0.5):
			continue
		var look: String = ZONES[zone].zombies[rng.randi() % 2]
		var data := {"type": "zombie", "look": look, "y": 0.0, "hp": HP.get(look, 3),
				"x": _dry(rng.randf_range(400.0, 2400.0), out.pit)}
		if elite:
			data.elite = true
			data.hp *= 3
		out.entities["%d/horde%d" % [index, i]] = data
	if has_boss(index):
		out.pit = Vector2.ZERO  # trum khong rot ho
		out.entities["%d/boss" % index] = {"type": "zombie", "look": "walker", "boss": true,
				"x": 1500.0, "y": 0.0, "hp": 40}


static func safe_roll(index: int) -> bool:
	## Khoang 1/25 manh la khu an toan co linh canh; khong nam sat tram 9.
	if absi(index) <= 3 or is_water(index):
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WORLD_SEED, index, "safe"])
	return rng.randf() < 0.04


func is_safe(index: int) -> bool:
	## Manh da luu thi theo ban luu (vung cu khong tu bien thanh khu an toan).
	var region := _region(index)
	if region.has(str(index)):
		return region[str(index)].get("safe", false)
	return safe_roll(index)


func claim(index: int, kind: String, label: String) -> void:
	## Chiem cu manh dat lam can cu: thanh tay doc, mo trong trot va chan zombie.
	var data := chunk(index)
	data.safe = true
	data.base_type = kind
	data.base_name = label
	_mark(index)


func base_type(index: int) -> String:
	var region := _region(index)
	if region.has(str(index)):
		return str(region[str(index)].get("base_type", ""))
	return ""


static func _outpost(index: int, out: Dictionary) -> void:
	out.safe = true
	var plan := [["post", 120, 1], ["gturret", 300, -1], ["guard", 480, -1], ["sign", 700, 1],
			["bench", 950, 1], ["barrel_fire", 1150, 1], ["well", 1380, 1], ["tent", 1640, 1],
			["pump", 1900, 1], ["trader", 1780, 1], ["guard", 2080, 1], ["gturret", 2260, 1], ["post", 2440, 1]]
	for i in plan.size():
		var f: Array = plan[i]
		out.entities["%d/safe%d" % [index, i]] = {"type": f[0], "x": float(f[1]), "y": 0.0,
				"dir": f[2]}


## Xac suat co can xang tren mot manh: nhieu o khu dan cu, hiem o noi hoang.
const FUEL_ODDS := {"city": 0.35, "industrial": 0.3, "desert": 0.1, "snow": 0.06, "forest": 0.04,
		"sea": 0.04}


static func _fuel(index: int, out: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WORLD_SEED, index, "fuel"])
	if rng.randf() < FUEL_ODDS[zone_of(index)]:
		out.entities["%d/fuel" % index] = {"type": "jerrycan", "x": rng.randf_range(600.0, 2200.0),
				"y": 0.0}


static func _extras(index: int, out: Dictionary) -> void:
	## Nha hoang, nguoi song sot, thuong nhan, cho lac, nhat ky, trai hoang, bien chi duong.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WORLD_SEED, index, "extras"])
	var home := zone_of(index) in ["city", "industrial"]
	for spec in [["house", 0.25 if home else 0.04], ["survivor", 0.09], ["trader", 0.04], ["pup", 0.02]]:
		var roll := rng.randf()
		var x := rng.randf_range(400.0, 2200.0)
		if roll < spec[1]:
			out.entities["%d/%s" % [index, spec[0]]] = {"type": spec[0], "x": x, "y": 0.0,
					"role": rng.randi() % 3}
	var explore := RandomNumberGenerator.new()
	explore.seed = hash([WORLD_SEED, index, "explore"])
	if explore.randf() < 0.12:
		out.entities["%d/diary" % index] = {"type": "diary", "x": explore.randf_range(450.0, 2150.0),
				"y": 0.0, "entry": explore.randi() % 12}
	if not home and explore.randf() < 0.09:
		out.entities["%d/camp" % index] = {"type": "camp", "x": explore.randf_range(500.0, 2000.0), "y": 0.0}
	if explore.randf() < 0.08:
		out.entities["%d/roadsign" % index] = {"type": "sign", "x": explore.randf_range(220.0, 520.0),
				"y": 0.0, "road": true}


static func _city(index: int, info: Dictionary, out: Dictionary) -> void:
	## Thanh pho lon 3 manh: cua ngo + tram xang, trung tam + benh vien + sieu thi, khu pho + don canh sat.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WORLD_SEED, index, "city_layout"])
	var part := int(info.part)
	out.city = info.name
	out.city_id = int(info.id)
	out.entities["%d/lamp_l" % index] = {"type": "street_lamp", "x": 360.0, "y": 0.0}
	out.entities["%d/lamp_r" % index] = {"type": "street_lamp", "x": 2180.0, "y": 0.0}
	match part:
		0:
			out.entities["%d/city_sign" % index] = {"type": "sign", "x": 180.0, "y": 0.0,
					"city_name": info.name}
			out.entities["%d/gas_station" % index] = {"type": "gas_station", "x": 920.0, "y": 0.0}
			out.entities["%d/wreck" % index] = {"type": "wrecked_car", "x": 1520.0, "y": 0.0}
			out.entities["%d/fuel" % index] = {"type": "jerrycan", "x": 1140.0, "y": 0.0}
			out.entities["%d/crate0" % index] = {"type": "crate", "x": 1860.0, "y": 0.0}
			if rng.randf() < 0.55:
				out.entities["%d/survivor" % index] = {"type": "survivor", "x": 2040.0, "y": 0.0,
						"role": rng.randi() % 3}
		1:
			out.entities["%d/hospital" % index] = {"type": "hospital", "x": 760.0, "y": 0.0}
			out.entities["%d/diary" % index] = {"type": "diary", "x": 1240.0, "y": 0.0,
					"entry": absi(int(info.id)) % 12}
			out.entities["%d/market" % index] = {"type": "market", "x": 1720.0, "y": 0.0}
			out.entities["%d/crate0" % index] = {"type": "crate", "x": 1340.0, "y": 0.0}
			out.entities["%d/wreck" % index] = {"type": "wrecked_car", "x": 2280.0, "y": 0.0}
			if rng.randf() < 0.35:
				out.entities["%d/jeep" % index] = {"type": "jeep", "x": 500.0, "y": 0.0}
		_:
			out.entities["%d/police" % index] = {"type": "police", "x": 860.0, "y": 0.0}
			out.entities["%d/house" % index] = {"type": "house", "x": 1780.0, "y": 0.0}
			out.entities["%d/crate0" % index] = {"type": "crate", "x": 1340.0, "y": 0.0}
			out.entities["%d/city_sign" % index] = {"type": "sign", "x": 2380.0, "y": 0.0,
					"city_name": info.name}
			if rng.randf() < 0.45:
				out.entities["%d/trader" % index] = {"type": "trader", "x": 1520.0, "y": 0.0}
			elif rng.randf() < 0.5:
				out.entities["%d/survivor" % index] = {"type": "survivor", "x": 1520.0, "y": 0.0,
						"role": rng.randi() % 3}
	if not near_safe(index):
		var count := rng.randi_range(2, 4)
		for i in count:
			var look: String = ["shambler", "walker", "runner", "riot"][rng.randi() % (4 if part == 1 else 3)]
			var data := {"type": "zombie", "look": look, "y": 0.0, "hp": HP.get(look, 3),
					"x": 420.0 + i * 480.0 + rng.randf_range(-80.0, 80.0)}
			if part == 1 and i == count - 1 and rng.randf() < 0.6:
				data.elite = true
				data.hp *= 2
			out.entities["%d/city_z%d" % [index, i]] = data


static func checkpoint(index: int) -> float:
	## Vi tri tram dung chan trong manh, -1 neu manh khong co. 5 manh mot tram.
	if index == 0:
		return 640.0
	if posmod(index, 5) != 0 or is_water(index):
		return -1.0
	return 500.0 if site(index).kind != "" else 1000.0


static func site(index: int) -> Dictionary:
	## Cong trinh co dinh cua manh: choi canh leo duoc hoac mieng ham. Chi phu thuoc so manh.
	if index == -1:  # ngay canh tram de thu
		return {"kind": "tower", "x": 1200.0}
	if index == 1:
		return {"kind": "bunker", "x": 1300.0}
	if absi(index) <= 1 or is_water(index) or safe_roll(index) or not city_info(index).is_empty():
		return {"kind": "", "x": 0.0}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WORLD_SEED, index, "site"])
	var roll := rng.randf()
	return {"kind": "tower" if roll < 0.12 else ("bunker" if roll < 0.2 else ""), "x": 1280.0}


static func generate(index: int) -> Dictionary:
	## Cung mot chi so luon cho ra cung mot manh.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WORLD_SEED, index])
	var out := {"pit": Vector2.ZERO, "platforms": [], "entities": {}}
	if is_water(index):
		return out
	if index == 0:
		var fixed := [["medic", 750], ["mechanic", 900], ["courier", 1040],
				["air_filter", 1280], ["barrel_fire", 1460], ["jeep", 1800]]
		for f in fixed:
			out.entities["0/" + f[0]] = {"type": f[0], "x": float(f[1]), "y": 0.0}
		return out

	if safe_roll(index):
		_outpost(index, out)
		return out
	var city := city_info(index)
	if not city.is_empty():
		_city(index, city, out)
		return out
	_fuel(index, out)
	_extras(index, out)
	if site(index).kind == "tower":  # thung do tren tang cao nhat
		out.entities["%d/lookout" % index] = {"type": "crate", "x": site(index).x, "y": -Chunk.DECKS[2][0]}

	# ho coc khong cham mep manh, nhay don hoac doi deu qua duoc
	var pit_x := rng.randf_range(600.0, 1700.0)
	out.pit = Vector2(pit_x, rng.randf_range(150.0, 210.0))
	for i in rng.randi_range(2, 3):
		var kind: String = ["floor_medium", "block_small", "catwalk"][rng.randi() % 3]
		out.platforms.append({"type": kind, "x": 350.0 + i * 720.0 + rng.randf_range(0, 200),
				"y": -rng.randf_range(120.0, 190.0)})
	out.entities["%d/car" % index] = {"type": "wrecked_car" if rng.randi() % 2 == 0 else "street_lamp",
			"x": rng.randf_range(150.0, 450.0), "y": 0.0}
	for i in rng.randi_range(1, 2):
		out.entities["%d/crate%d" % [index, i]] = {"type": "crate",
				"x": _dry(rng.randf_range(300.0, 2300.0), out.pit), "y": 0.0}
	for i in rng.randi_range(2, 4):
		out.entities["%d/zombie%d" % [index, i]] = {"type": "zombie",
				"look": ["shambler", "walker"][rng.randi() % 2],
				"x": _dry(rng.randf_range(400.0, 2400.0), out.pit), "y": 0.0, "hp": 3}

	var zone := zone_of(index)
	if zone != "city":
		out.entities.erase("%d/car" % index)  # zone khac dung canh rieng
		for id in out.entities:
			var e: Dictionary = out.entities[id]
			if e.type == "zombie":
				e.look = ZONES[zone].zombies[0 if e.look == "shambler" else 1]
				e.hp = HP.get(e.look, 3)
	_populate(index, zone, out)
	if near_safe(index):
		for id in out.entities.keys():
			if out.entities[id].type == "zombie":
				out.entities.erase(id)
	var extra := RandomNumberGenerator.new()  # rieng, de khong xao tron phan tren
	extra.seed = hash([WORLD_SEED, index, "extra"])
	if extra.randf() < 0.17:
		out.entities["%d/jeep" % index] = {"type": "jeep",
				"x": _dry(extra.randf_range(500.0, 2100.0), out.pit), "y": 0.0}
	if zone == "sea":  # bo bien co them go de dong thuyen
		for i in 2:
			out.entities["%d/wood%d" % [index, i]] = {"type": "crate",
					"x": _dry(500.0 + i * 800.0, out.pit), "y": 0.0}
	return out


static func _dry(x: float, pit: Vector2) -> float:
	## Day vat ra khoi mieng ho.
	if x > pit.x - 60.0 and x < pit.x + pit.y + 60.0:
		return pit.x + pit.y + 90.0
	return x


func chunk(index: int) -> Dictionary:
	## Ban ghi day du cua manh: {"pit": [x, rong], "platforms": [...], "things": {...}}.
	var region := _region(index)
	var key := str(index)
	if not region.has(key):
		var layout := generate(index)
		region[key] = {"pit": [layout.pit.x, layout.pit.y], "platforms": layout.platforms,
				"things": layout.entities, "safe": layout.get("safe", false)}
		_mark(index)
	return region[key]


func entities(index: int) -> Dictionary:
	return chunk(index).things.duplicate(true)


func record(index: int, id: String, data: Dictionary) -> void:
	var things: Dictionary = chunk(index).things
	if things.get(id) != data:
		things[id] = data
		_mark(index)


func remove(index: int, id: String) -> void:
	if chunk(index).things.erase(id):
		_mark(index)


func _mark(index: int) -> void:
	_dirty[floori(float(index) / REGION)] = true


func _path(number: int) -> String:
	return "%s/r%d.json" % [dir, number]


func _region(index: int) -> Dictionary:
	var number := floori(float(index) / REGION)
	if not _regions.has(number):
		var loaded = {}
		var path := _path(number)
		if FileAccess.file_exists(path):
			loaded = JSON.parse_string(FileAccess.get_file_as_string(path))
			if not loaded is Dictionary:
				push_warning("File vung hong, giu ban .bad: " + path)
				DirAccess.rename_absolute(path, path + ".bad")
				loaded = {}
		_regions[number] = loaded
	return _regions[number]


static func write_json(path: String, data: Variant) -> bool:
	## Ghi qua file tam de tat ngang khong lam hong file cu.
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not f:
		push_error("Khong ghi duoc " + path)
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


func flush(near: int) -> void:
	## Ghi cac vung da doi, roi bo khoi bo nho nhung vung o xa (da nam tren dia).
	DirAccess.make_dir_recursive_absolute(dir)
	for number in _dirty.keys():
		if write_json(_path(number), _regions[number]):
			_dirty.erase(number)
	var here := floori(float(near) / REGION)
	for number in _regions.keys():
		if absi(number - here) > 2 and not _dirty.has(number):
			_regions.erase(number)
