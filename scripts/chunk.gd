class_name Chunk
extends Node2D
## Mot manh ban do dang duoc nap. Vi tri cac vat la toa do cuc bo trong manh.

const HEIGHTS := {"medic": 84.0, "mechanic": 92.0, "courier": 68.0, "air_filter": 120.0,
		"barrel_fire": 80.0, "wrecked_car": 110.0, "street_lamp": 230.0, "crate": 56.0,
		"trap": 46.0, "bolt_drop": 30.0, "jeep": 120.0, "boat": 74.0, "crop": 26.0, "purifier": 130.0,
		"fence": 66.0, "tower": 170.0, "tent": 100.0, "well": 112.0,
		"wall": 100.0, "turret": 80.0, "bench": 84.0, "solar": 110.0, "light": 180.0, "stove": 76.0, "guard": 86.0, "gturret": 80.0, "post": 200.0, "sign": 100.0, "jerrycan": 40.0, "pump": 110.0,
		"house": 290.0, "hospital": 315.0, "market": 295.0, "police": 300.0, "gas_station": 265.0,
		"diary": 34.0, "camp": 86.0,
		"survivor": 88.0, "resident": 88.0, "trader": 100.0, "pup": 46.0, "supply": 56.0}
const PATHS := {"medic": "sprites/npcs/medic.png", "mechanic": "sprites/npcs/mechanic.png",
		"courier": "sprites/npcs/courier.png", "air_filter": "sprites/props/air_filter.png",
		"barrel_fire": "sprites/props/barrel_fire.png",
		"wrecked_car": "sprites/props/wrecked_car.png",
		"street_lamp": "sprites/props/street_lamp.png",
		"trap": "sprites/props/rebar_spikes.png", "bolt_drop": "sprites/items/bolt.png",
		"jeep": "sprites/props/car.png", "boat": "sprites/props/boat.png",
		"crop": "sprites/farm/crop0.png", "purifier": "sprites/farm/purifier.png",
		"fence": "sprites/farm/fence.png", "tower": "sprites/farm/tower.png",
		"tent": "sprites/farm/tent.png", "well": "sprites/farm/well.png",
		"wall": "sprites/farm/wall.png", "turret": "sprites/farm/turret.png", "bench": "sprites/farm/bench.png", "solar": "sprites/farm/solar.png", "light": "sprites/farm/light.png", "stove": "sprites/farm/stove.png",
		"guard": "sprites/farm/guard_m.png", "gturret": "sprites/farm/turret.png",
		"post": "sprites/farm/post.png", "sign": "sprites/farm/sign.png",
		"jerrycan": "sprites/farm/jerrycan.png", "pump": "sprites/farm/pump.png",
		"house": "sprites/farm/house.png", "hospital": "sprites/farm/house.png",
		"market": "sprites/farm/house.png", "police": "sprites/farm/house.png",
		"gas_station": "sprites/farm/house.png", "diary": "sprites/items/log_page.png",
		"camp": "sprites/farm/tent.png",
		"survivor": "sprites/people/p0.png",
		"resident": "sprites/people/p0.png", "trader": "sprites/people/trader.png",
		"pup": "sprites/people/pup0.png", "supply": "sprites/props/crate_closed.png"}
const BUILDING_BADGES := {
	"hospital": ["BỆNH VIỆN", Color("d8f3ff"), Color("ff5c6c")],
	"market": ["SIÊU THỊ", Color("fff1d0"), Color("6ce07a")],
	"police": ["ĐỒN CẢNH SÁT", Color("d6e0f5"), Color("68a4ff")],
	"gas_station": ["TRẠM XĂNG", Color("ffe4c4"), Color("ff9f43")],
}
const DECKS := [[129.0, 299.0], [236.0, 297.0], [349.0, 226.0]]  # [do cao, be rong] san choi
const TOWER_HEIGHT := 377.0
const TREES := {"city": [["oak", "dead"], 4], "forest": [["oak", "pine", "pine"], 12],
		"desert": [["cactus", "cactus", "dead"], 5], "snow": [["snowpine", "snowpine", "dead"], 8],
		"industrial": [["dead"], 4], "sea": [["palm"], 6]}
const TOTEM_INSET := 30.0
var totems := []  # x cua cac totem trong manh
static var lit := {}  # tram da thap den: manh -> true
var beacon: Sprite2D
static var modded := false  # xe da do thi ve ban do
var index := 0
var things := {}  # id -> {"node": Node2D, "data": Dictionary}


var zone := "city"


func build(world: World, chunk_index: int) -> void:
	index = chunk_index
	zone = World.zone_of(index)
	world.chunk(index)
	if World.is_water(index):
		_water()
	else:
		_scenery()
		_floor_body(0.0, World.CHUNK_W)
		_ground()
		_site()
		if World.checkpoint(index) >= 0.0:
			light()
	if not World.is_water(index) and index != 0 and not world.is_safe(index):
		_pollute()
	if world.is_safe(index):  # hai dau khu an toan (cac manh lien nhau tinh la mot khu)
		if not world.is_safe(index - 1):
			_totem(TOTEM_INSET)
		if not world.is_safe(index + 1):
			_totem(World.CHUNK_W - TOTEM_INSET)
	var all := world.entities(index)
	for id in all:
		spawn(id, all[id])


func _site() -> void:
	var spot := World.site(index)
	if spot.kind == "":
		return
	var tower: bool = spot.kind == "tower"
	var s := Art.sprite("sprites/world/%s.png" % ("tower" if tower else "hatch"),
			TOWER_HEIGHT if tower else 78.0)
	s.position = Vector2(spot.x, hill(spot.x) + 4.0)
	add_child(s)
	if not tower:
		return
	for deck in DECKS:  # san mot chieu: nhay tu duoi len duoc
		var body := StaticBody2D.new()
		body.collision_layer = 1
		Art.box(body, Vector2(deck[1], 12), Vector2(spot.x, -deck[0] + 6))
		body.get_child(body.get_child_count() - 1).one_way_collision = true
		add_child(body)


func _trees(rng: RandomNumberGenerator) -> void:
	var spec: Array = TREES[zone]
	var spot := World.site(index)
	for i in int(spec[1]):
		var kind: String = spec[0][rng.randi() % spec[0].size()]
		var tall := rng.randf_range(210.0, 300.0)
		var x: float = (i + rng.randf_range(0.1, 0.9)) * World.CHUNK_W / spec[1]
		if (spot.kind != "" and absf(x - spot.x) < 260.0) or (index == 0 and x > 600.0 and x < 2450.0):
			continue
		var s := Art.sprite("sprites/world/%s.png" % kind, tall)
		s.position = Vector2(x, hill(x) + 2.0)
		s.flip_h = rng.randi() % 2 == 0
		s.modulate = Color(0.92, 0.94, 0.97)
		s.z_index = -2
		add_child(s)


func _totem(x: float) -> void:
	## Moc ranh gioi (luat cua game, khong phai vat pham): quai khong sinh va khong vao.
	totems.append(x)
	var s := Art.sprite("sprites/world/totem.png", 170.0)
	s.position = Vector2(x, hill(x) + 6.0)
	s.z_index = 1
	add_child(s)
	var ward := Fx.particles(36, 1.8, Color(1.0, 0.25, 0.2, 0.85), 5.0)  # man chan bay len
	ward.position = Vector2(x, hill(x) - 110.0)
	ward.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ward.emission_rect_extents = Vector2(6, 110)
	ward.direction = Vector2.UP
	ward.spread = 4.0
	ward.initial_velocity_min = 12.0
	ward.initial_velocity_max = 40.0
	ward.gravity = Vector2.ZERO
	ward.z_index = 1
	add_child(ward)


func light() -> void:
	## Dung (lai) cot den cua tram theo trang thai da thap hay chua.
	if beacon:
		beacon.queue_free()
	var on := lit.has(index)
	var x := World.checkpoint(index)
	beacon = Art.sprite("sprites/world/beacon_%s.png" % ("on" if on else "off"), 150.0)
	beacon.position = Vector2(x, hill(x) + 6.0)
	add_child(beacon)


func _floor_body(from: float, to: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	Art.box(body, Vector2(to - from, 200), Vector2((from + to) / 2.0, 100))
	add_child(body)


func _rect(at: Vector2, size: Vector2, color: Color) -> void:
	var r := ColorRect.new()
	r.position = at
	r.size = size
	r.color = color
	add_child(r)


func _water() -> void:
	## Mat nuoc; san vo hinh chi de thuyen noi.
	_floor_body(0.0, World.CHUNK_W)
	_rect(Vector2(0, -6), Vector2(World.CHUNK_W, 430), Color("2f93b8"))
	_rect(Vector2(0, -6), Vector2(World.CHUNK_W, 8), Color("bfeeff"))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([World.WORLD_SEED, index, "wave"])
	waves = Node2D.new()
	add_child(waves)
	for i in 60:
		var r := ColorRect.new()
		r.position = Vector2(rng.randf_range(30, World.CHUNK_W - 90), rng.randf_range(12, 300))
		r.size = Vector2(rng.randf_range(20, 60), 4)
		r.color = Color(0.75, 0.93, 1.0, 0.55)
		waves.add_child(r)


func hill(x: float) -> float:
	return Terrain.h(float(index) * World.CHUNK_W + x)


const BLEND := 480.0  # moi ben mep, hai vung tron dan vao nhau


func _other(side: int) -> String:
	## Vung khac o manh ben canh (-1 trai, 1 phai), rong neu khong can tron.
	var next := index + side
	if World.is_water(next) or World.zone_of(next) == zone:
		return ""
	return World.zone_of(next)


func _ground() -> void:
	## Mat dat uon theo doi. O mep giap vung khac, hai lop dat chong len nhau va mo dan.
	var left := _other(-1)
	var right := _other(1)
	var fill := PackedVector2Array()
	var colors := PackedColorArray()
	var own := Color(World.ZONES[zone].fill)
	var xs := []
	for i in int(World.CHUNK_W / 64.0) + 1:
		xs.append(i * 64.0)
	for x in xs:
		fill.append(Vector2(x, hill(x) + 20.0))
		colors.append(_soil(own, left, right, x))
	for i in range(xs.size() - 1, -1, -1):
		fill.append(Vector2(xs[i], 460))
		colors.append(_soil(own, left, right, xs[i]))
	var soil := Polygon2D.new()
	soil.polygon = fill
	soil.vertex_colors = colors
	add_child(soil)

	var from := BLEND if left != "" else 0.0
	var to := World.CHUNK_W - BLEND if right != "" else World.CHUNK_W
	_strip(zone, from, to, 0.0, Callable())
	# t = ti le cua vung BEN PHAI, giong nhau o hai manh nen mep khop
	if left != "":
		var t := func(x: float) -> float: return 0.5 + 0.5 * x / BLEND
		var rest := func(x: float) -> float: return 1.0 - t.call(x)
		_strip(left, 0.0, BLEND, World.CHUNK_W, func(x: float) -> float: return 1.0 - pow(t.call(x), 2), rest)
		_strip(zone, 0.0, BLEND, 0.0, t, t)
	if right != "":
		var t := func(x: float) -> float: return 0.5 * (x - to) / BLEND
		var rest := func(x: float) -> float: return 1.0 - t.call(x)
		_strip(zone, to, World.CHUNK_W, 0.0, func(x: float) -> float: return 1.0 - pow(t.call(x), 2), rest)
		_strip(right, to, World.CHUNK_W, -World.CHUNK_W, t, t)


func _soil(own: Color, left: String, right: String, x: float) -> Color:
	if left != "" and x < BLEND:
		return own.lerp(Color(World.ZONES[left].fill), 0.5 * (1.0 - x / BLEND))
	if right != "" and x > World.CHUNK_W - BLEND:
		return own.lerp(Color(World.ZONES[right].fill), 0.5 * (1.0 - (World.CHUNK_W - x) / BLEND))
	return own


func _strip(look: String, from: float, to: float, phase: float, alpha: Callable,
		share := Callable()) -> void:
	## Lop mat dat cua vung `look` tu from den to; phase = lech giua x cua manh nay va manh goc.
	var city := look == "city"
	var tex := Art.tex("sprites/tiles/road_long.png" if city else "sprites/grounds/%s.png" % look)
	var k := 0.6 if city else 80.0 / tex.get_height()
	var cut := Vector2(200, 360) if city else Vector2(tex.get_width() * 0.08, tex.get_width() * 0.84)
	var tall := tex.get_height() * k
	var rise := -tall * 0.52 if city else -5.0
	var piece := cut.y * k  # be rong mot vien gach tren man hinh
	var x := from
	while x < to - 0.5:
		var n := floori((x + phase) / piece + 0.0001)
		var start := n * piece - phase
		var next := minf(minf(x + 64.0, start + piece), to)
		var u0 := (x - start) / k
		var u1 := (next - start) / k
		if posmod(n, 2) == 1:  # lat xen ke de giau duong noi
			u0 = cut.y - u0
			u1 = cut.y - u1
		var quad := Polygon2D.new()
		quad.texture = tex
		var a := hill(x) + rise
		var b := hill(next) + rise
		var drop_a := 0.0
		var drop_b := 0.0
		if city and share.is_valid():
			drop_a = (1.0 - smoothstep(0.5, 1.0, share.call(x))) * (-rise - 4.0)
			drop_b = (1.0 - smoothstep(0.5, 1.0, share.call(next))) * (-rise - 4.0)
		quad.polygon = PackedVector2Array([Vector2(x, a + drop_a), Vector2(next, b + drop_b),
				Vector2(next, b + tall), Vector2(x, a + tall)])
		quad.uv = PackedVector2Array([Vector2(cut.x + u0, drop_a / k), Vector2(cut.x + u1, drop_b / k),
				Vector2(cut.x + u1, tex.get_height()), Vector2(cut.x + u0, tex.get_height())])
		if alpha.is_valid():
			var left_a := Color(1, 1, 1, alpha.call(x))
			var right_a := Color(1, 1, 1, alpha.call(next))
			quad.vertex_colors = PackedColorArray([left_a, right_a, right_a, left_a])
		add_child(quad)
		x = next


func _scatter(rng: RandomNumberGenerator, list: Array, tallest: float, count: int,
		y: float, z: int, tone: Color) -> void:
	if list.is_empty():
		return
	var biggest := 1.0
	for t in list:
		biggest = maxf(biggest, t.get_height())
	var k := tallest / biggest
	for i in count:
		var tex: Texture2D = list[rng.randi() % list.size()]
		var x := (i + rng.randf_range(0.15, 0.85)) * World.CHUNK_W / count
		var flip := rng.randi() % 2 == 0
		var s := Sprite2D.new()
		s.texture = tex
		s.scale = Vector2(k, k)
		s.offset = Vector2(0, -tex.get_height() / 2.0)
		# vat rong dat theo chan thap nhat de khong ho chan tren suon doi
		var half := tex.get_width() * k * 0.4
		s.position = Vector2(x, y + maxf(hill(x), maxf(hill(x - half), hill(x + half))))
		s.flip_h = flip and tallest < 100.0  # cong trinh co bien chu thi khong lat
		s.modulate = tone
		s.z_index = z
		add_child(s)


func _scenery() -> void:
	## Canh trang tri nhieu lop, chi phu thuoc so manh nen lan nao cung giong nhau.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([World.WORLD_SEED, index, "scene"])
	var in_city := not World.city_info(index).is_empty()
	var look_zone := "city" if in_city else zone
	var big := Art.zone_set(look_zone, "struct")
	var small := Art.zone_set(look_zone, "detail")
	_scatter(rng, big, 440.0 if in_city else 400.0, 9 if in_city else 6, -22.0, -4, Color(0.68, 0.78, 0.92, 0.85))  # lop xa
	_scatter(rng, big, 320.0 if in_city else 290.0, 7 if in_city else (3 if index == 0 else 5), 0.0, -3, Color(0.8, 0.85, 0.93))
	if not in_city:
		_trees(rng)
	_scatter(rng, small, 90.0, 18, -4.0, -1, Color.WHITE)
	_scatter(rng, small, 46.0, 20, 6.0, 0, Color.WHITE)


func spawn(id: String, data: Dictionary) -> Node2D:
	var node: Node2D
	if data.type == "zombie":
		var z := Zombie.new()
		z.setup(data)
		node = z
	elif data.type == "crate":
		var file := "crate_open" if data.get("open", false) else "crate_closed"
		node = Art.sprite("sprites/props/%s.png" % file, HEIGHTS.crate)
	else:
		var path: String = PATHS[data.type]
		if data.type == "guard" and data.get("dir", 1) < 0:
			path = "sprites/farm/guard_f.png"
		if data.type in ["survivor", "resident"]:
			path = "sprites/people/p%d.png" % int(data.get("role", 0))
		elif data.type == "jeep" and modded:
			path = "sprites/farm/car_mod.png"
		node = Art.sprite(path, HEIGHTS[data.type])
		if data.get("dir", 1) < 0:
			node.flip_h = true
	node.position = Vector2(data.x, data.y)
	if data.type != "zombie":  # zombie tu nang hinh theo doi moi khung
		node.position.y += hill(data.x)
	node.z_index = 2 if data.type == "zombie" else 1
	node.set_meta("size", node.scale)
	if data.type == "barrel_fire":
		_flames(node)
	elif data.type == "crate" and data.get("open", false):
		node.set_meta("pop", true)
	elif BUILDING_BADGES.has(data.type):
		var badge: Array = BUILDING_BADGES[data.type]
		node.modulate = badge[1]
		_sign_plate(node, str(badge[0]), badge[2], -HEIGHTS[data.type] - 10.0)
	elif data.type == "sign" and data.has("city_name"):
		_sign_plate(node, str(data.city_name).to_upper(), Color("ffd257"), -118.0)
	elif data.type == "camp":
		node.modulate = Color(0.82, 0.78, 0.72) if not data.get("open", false) else Color(0.6, 0.58, 0.55)
	add_child(node)
	things[id] = {"node": node, "data": data.duplicate()}
	return node


func _sign_plate(parent: Node2D, text: String, color: Color, y_offset: float) -> void:
	## Bien ten ro rang tren mat tien cong trinh / cua ngo thanh pho.
	var holder := Node2D.new()
	holder.scale = Vector2(1.0 / maxf(parent.scale.x, 0.01), 1.0 / maxf(parent.scale.y, 0.01))
	holder.position = Vector2(0.0, y_offset / maxf(parent.scale.y, 0.01))
	holder.z_index = 2
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-110.0, -14.0)
	label.size = Vector2(220.0, 28.0)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	holder.add_child(label)
	parent.add_child(holder)


func _flames(barrel: Node2D) -> void:
	var fire := Fx.particles(36, 0.7, Color.WHITE, 8.0)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("fff3a0"), Color("ff8a1f"), Color(0.6, 0.1, 0.05, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	fire.color_ramp = ramp
	fire.direction = Vector2.UP
	fire.spread = 18.0
	fire.initial_velocity_min = 25.0
	fire.initial_velocity_max = 70.0
	fire.gravity = Vector2(0, -60)
	fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fire.emission_rect_extents = Vector2(14, 3)
	fire.position = Vector2(barrel.position.x, barrel.position.y - HEIGHTS.barrel_fire * 0.8)
	fire.z_index = 2
	add_child(fire)


var miasma: Node2D  # lop doc phu manh chua thanh tay


func purify() -> void:
	## Thanh tay manh dat khi chiem lam can cu: xoa suong doc va dung totem chan quai.
	if miasma:
		miasma.queue_free()
		miasma = null
	if totems.is_empty():
		_totem(TOTEM_INSET)
		_totem(World.CHUNK_W - TOTEM_INSET)


func _pollute() -> void:
	miasma = Node2D.new()
	miasma.z_index = 1
	add_child(miasma)
	var fog := Fx.particles(90, 4.0, Color(0.62, 0.85, 0.25, 0.45), 9.0)
	var points := PackedVector2Array()
	for i in 160:
		var x := (i + 0.5) * World.CHUNK_W / 160.0
		points.append(Vector2(x, hill(x) - 6.0 - (i % 3) * 8.0))
	fog.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
	fog.emission_points = points
	fog.direction = Vector2.UP
	fog.initial_velocity_min = 6.0
	fog.initial_velocity_max = 22.0
	fog.gravity = Vector2(0, -6)
	fog.preprocess = 4.0
	miasma.add_child(fog)


var clock := 0.0
var waves: Node2D


func _process(delta: float) -> void:
	clock += delta
	if waves:
		waves.position.x = sin(clock * 0.8) * 26.0
		waves.modulate.a = 0.75 + sin(clock * 2.1) * 0.25
	for t in things.values():
		var node: Node2D = t.node
		var size: Vector2 = node.get_meta("size", Vector2.ONE)
		match t.data.type:
			"medic", "mechanic", "courier":  # tho nhe
				node.scale.y = size.y * (1.0 + sin(clock * 2.0 + node.position.x) * 0.018)
			"air_filter":  # may dang chay
				node.scale = size * (1.0 + sin(clock * 18.0) * 0.006)
			"bolt_drop", "diary":
				node.position.y = hill(node.position.x) - 4.0 + sin(clock * 4.0) * 4.0


func forget(id: String) -> void:
	things[id].node.queue_free()
	things.erase(id)


func snapshot(world: World) -> void:
	## Ghi lai vat co the dich chuyen truoc khi go manh hoac luu.
	for id in things:
		var t: Dictionary = things[id]
		if t.data.type == "zombie":
			t.data.x = t.node.position.x
			t.data.y = minf(t.node.position.y, 0.0)
			t.data.hp = t.node.hp
			world.record(index, id, t.data.duplicate())
