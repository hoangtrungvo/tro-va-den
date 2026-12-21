class_name NpcAI
extends RefCounted
## Hanh vi tu dong cho tat ca NPC: nong dan (gieo hat, tuoi, thu hoach), linh gac (tuan tra,
## ban zombie, sua rao), dau bep (nau an ben bep), va NPC o Tram 9 / khu an toan.

const WALK_SPEED := 86.0
const GUARD_SPEED := 102.0
const SELF_FARM_CAP := 6  # so cay nong dan tu kiem hat trong duoc khi nguoi choi het hat
const BLOCKERS := ["post", "tent", "well", "bench", "stove", "barrel_fire", "pump", "sign",
		"house", "hospital", "market", "police", "gas_station", "air_filter", "gturret", "turret", "tower"]


static func update(main: Main, delta: float) -> void:
	for c in main.streamer.chunks.values():
		for id in c.things.keys():
			if not c.things.has(id):
				continue
			var t: Dictionary = c.things[id]
			var kind: String = t.data.type
			match kind:
				"resident":
					_update_resident(main, c, id, t, delta)
				"medic":
					_update_medic(main, c, t, delta)
				"mechanic":
					_update_mechanic(main, c, t, delta)
				"courier":
					_update_patrol(main, c, t, delta, 150.0, 58.0)
				"guard":
					_update_outpost_guard(main, c, t, delta)
				"trader":
					_face_player(main, t.node, 180.0)


static func describe(main: Main, c: Chunk, t: Dictionary) -> String:
	var ai := _state(t.node, float(t.data.x))
	var role := int(t.data.get("role", 0))
	var task: String = ai.get("task", "Đang nghỉ ngơi.")
	match role:
		0:
			var crops := _count_type(c, "crop")
			if main.world.is_safe(c.index):
				return "Nông dân: %s (%d/%d ô cây trên đất sạch)" % [task, crops, Main.CROPS_PER_CHUNK]
			return "Nông dân: Đất ở đây nhiễm độc, không trồng mới được. %s" % task
		1:
			return "Lính gác: %s" % task
		_:
			return "Đầu bếp: %s" % task


static func _state(node: Node2D, default_x: float) -> Dictionary:
	if not node.has_meta("ai"):
		node.set_meta("ai", {
			"home_x": default_x,
			"target_x": default_x,
			"wait": randf_range(0.5, 2.0),
			"act": 0.0,
			"shoot": 0.0,
			"scavenge": 0.0,
			"bob": randf() * TAU,
			"task": "Đang quan sát xung quanh.",
		})
	return node.get_meta("ai")


static func _walk(c: Chunk, node: Node2D, ai: Dictionary, goal_x: float, speed: float, delta: float) -> bool:
	var clamped := clampf(goal_x, 90.0, World.CHUNK_W - 90.0)
	var dx := clamped - node.position.x
	if absf(dx) <= maxf(speed * delta, 6.0):
		node.position.x = clamped
		node.position.y = c.hill(node.position.x)
		return true
	var dir := signf(dx)
	node.position.x += dir * speed * delta
	ai.bob = float(ai.bob) + delta * 11.0
	node.position.y = c.hill(node.position.x) - absf(sin(float(ai.bob))) * 3.0
	if node is Sprite2D:
		node.flip_h = dir < 0.0
	return false


static func _face_player(main: Main, node: Node2D, reach: float) -> void:
	if not (node is Sprite2D):
		return
	var dx := main.player.position.x - node.global_position.x
	if absf(dx) < reach and absf(dx) > 12.0:
		node.flip_h = dx < 0.0


static func _count_type(c: Chunk, kind: String) -> int:
	var n := 0
	for t in c.things.values():
		if t.data.type == kind:
			n += 1
	return n


static func _update_resident(main: Main, c: Chunk, id: String, t: Dictionary, delta: float) -> void:
	var role := int(t.data.get("role", 0))
	match role:
		0:
			_farmer(main, c, id, t, delta)
		1:
			_guard(main, c, id, t, delta)
		_:
			_cook(main, c, id, t, delta)


static func _farmer(main: Main, c: Chunk, _id: String, t: Dictionary, delta: float) -> void:
	var node: Node2D = t.node
	var ai := _state(node, float(t.data.x))
	ai.act = maxf(float(ai.act) - delta, 0.0)
	ai.scavenge = float(ai.scavenge) + delta

	# 1. Uu tien thu hoach cay chin
	var ripe_id := _nearest_crop(main, c, node.position.x, true)
	if ripe_id != "":
		ai.task = "Đang ra thu hoạch cây chín."
		var crop: Dictionary = c.things[ripe_id]
		if _walk(c, node, ai, float(crop.data.x), WALK_SPEED, delta) and float(ai.act) <= 0.0:
			ai.act = 1.6
			main.stats.veg += 2
			main.stats.seeds += 1
			crop.data.born = main.stats.age
			crop.data.wet = false
			main.world.record(c.index, ripe_id, crop.data.duplicate())
			Fx.puff(main, crop.node.global_position + Vector2(0, -28), Color("ff5a4a"), 8)
			if absf(node.global_position.x - main.player.position.x) < 700.0:
				Juice.text(main, node.global_position + Vector2(0, -96), "+2 rau, +1 hạt", Color("8ef57a"))
		return

	# 2. Tuoi cay dang kho
	var dry_id := _nearest_crop(main, c, node.position.x, false)
	if dry_id != "":
		ai.task = "Đang đi tưới nước cho cây."
		var crop: Dictionary = c.things[dry_id]
		if _walk(c, node, ai, float(crop.data.x), WALK_SPEED, delta) and float(ai.act) <= 0.0:
			ai.act = 1.4
			main._wet(c, dry_id)
			if absf(node.global_position.x - main.player.position.x) < 700.0:
				Juice.text(main, node.global_position + Vector2(0, -96), "Tưới cây", Color("7fd4ff"))
		return

	# 3. Neu dat sach (khu an toan): tim cho trong de gieo hat moi!
	if main.world.is_safe(c.index):
		var crops := _count_type(c, "crop")
		var use_player_seed: bool = main.stats.seeds > 0
		var limit := Main.CROPS_PER_CHUNK if use_player_seed else SELF_FARM_CAP
		if crops < limit:
			var spot := _find_farm_spot(c, float(ai.home_x))
			if spot >= 0.0:
				ai.task = "Đang tìm đất sạch để trồng cây."
				if _walk(c, node, ai, spot, WALK_SPEED, delta) and float(ai.act) <= 0.0:
					if use_player_seed:
						main.stats.seeds -= 1
						ai.act = 3.5
					else:
						ai.act = 14.0  # tu kiem hat trong cham hon mot chut
					main._place(c, "crop", spot)
					Fx.puff(main, node.global_position + Vector2(0, -10), Color("6b4a30"), 8)
					if absf(node.global_position.x - main.player.position.x) < 700.0:
						Sound.play("plant", -8.0)
						Juice.text(main, node.global_position + Vector2(0, -96), "Gieo hạt!", Color("a8f070"))
				return
		ai.task = "Đang trông coi vườn rau."
	else:
		# Dat nhiem doc: di quanh nhat hat giong giup nguoi choi
		ai.task = "Đang nhặt hạt giống quanh trạm."
		if float(ai.scavenge) >= 75.0:
			ai.scavenge = 0.0
			main.stats.seeds += 1
			if absf(node.global_position.x - main.player.position.x) < 700.0:
				Juice.text(main, node.global_position + Vector2(0, -96), "+1 hạt giống", Color("d4f07a"))

	_patrol_idle(c, node, ai, 170.0, WALK_SPEED * 0.72, delta)


static func _nearest_crop(main: Main, c: Chunk, from_x: float, want_ripe: bool) -> String:
	var best_id := ""
	var best_d := INF
	for id in c.things:
		var t: Dictionary = c.things[id]
		if t.data.type != "crop":
			continue
		var ripe: bool = main.ripeness(t.data) >= 1.0
		if want_ripe and not ripe:
			continue
		if not want_ripe and (ripe or t.data.get("wet", false)):
			continue
		var d := absf(float(t.data.x) - from_x)
		if d < best_d:
			best_d = d
			best_id = id
	return best_id


static func _find_farm_spot(c: Chunk, anchor_x: float) -> float:
	## Tim vi tri trong tren dat sach cach xa cay khac >= 64px va tranh cong trinh.
	var step := 68.0
	for ring in 26:
		for side in ([0] if ring == 0 else [1, -1]):
			var x: float = anchor_x + float(ring * int(side)) * step
			if x < 200.0 or x > World.CHUNK_W - 200.0:
				continue
			if _spot_free(c, x):
				return x
	return -1.0


static func _spot_free(c: Chunk, x: float) -> bool:
	for t in c.things.values():
		var kind: String = t.data.type
		var tx := float(t.data.x)
		if kind == "crop" and absf(tx - x) < 62.0:
			return false
		if kind in BLOCKERS and absf(tx - x) < 72.0:
			return false
	return true


static func _guard(main: Main, c: Chunk, _id: String, t: Dictionary, delta: float) -> void:
	var node: Node2D = t.node
	var ai := _state(node, float(t.data.x))
	ai.shoot = maxf(float(ai.shoot) - delta, 0.0)
	ai.act = maxf(float(ai.act) - delta, 0.0)

	# 1. Tim zombie trong tam nhin
	var best_z: Zombie = null
	var best_d := 540.0
	for entry in main._all_zombies():
		var z: Zombie = entry[0]
		if absf(z.global_position.y) > 80.0:
			continue
		var d := absf(z.global_position.x - node.global_position.x)
		if d < best_d:
			best_d = d
			best_z = z

	if best_z:
		ai.task = "Đang chiến đấu với zombie!"
		var zx := best_z.global_position.x - c.global_position.x
		var dir := signf(zx - node.position.x)
		if node is Sprite2D and dir != 0.0:
			node.flip_h = dir < 0.0
		if best_d > 340.0:
			_walk(c, node, ai, zx - dir * 260.0, GUARD_SPEED, delta)
		elif best_d < 150.0:
			_walk(c, node, ai, zx - dir * 240.0, GUARD_SPEED, delta)
		if best_d < 400.0 and float(ai.shoot) <= 0.0:
			ai.shoot = 0.85
			main._shoot(node, 400.0, 50.0)
		return

	# 2. Sua hang rao / tuong bi hu
	var fix_id := ""
	var fix_x := 0.0
	for fid in c.things:
		var ft: Dictionary = c.things[fid]
		if ft.data.type in ["fence", "wall"]:
			var cap := 30 if ft.data.type == "wall" else 10
			if int(ft.data.get("hp", cap)) < cap:
				fix_id = fid
				fix_x = float(ft.data.x)
				break
	if fix_id != "":
		ai.task = "Đang sửa hàng rào phòng thủ."
		if _walk(c, node, ai, fix_x, WALK_SPEED, delta) and float(ai.act) <= 0.0:
			ai.act = 3.0
			var ft: Dictionary = c.things[fix_id]
			var cap := 30 if ft.data.type == "wall" else 10
			ft.data.hp = mini(int(ft.data.get("hp", cap)) + 2, cap)
			ft.node.modulate = Color.WHITE.lerp(Color(1, 0.4, 0.3), 1.0 - float(ft.data.hp) / float(cap))
			main.world.record(c.index, fix_id, ft.data.duplicate())
			Fx.puff(main, ft.node.global_position + Vector2(0, -35), Color("ffd257"), 6)
			if absf(node.global_position.x - main.player.position.x) < 700.0:
				Juice.text(main, node.global_position + Vector2(0, -96), "Sửa rào", Color("ffd257"))
		return

	# 3. Tuan tra quanh can cu
	ai.task = "Đang tuần tra gác đêm." if main.is_night() else "Đang tuần tra giữ an ninh."
	_patrol_idle(c, node, ai, 240.0 if main.is_night() else 180.0, WALK_SPEED * 0.85, delta)


static func _cook(main: Main, c: Chunk, id: String, t: Dictionary, delta: float) -> void:
	var node: Node2D = t.node
	var ai := _state(node, float(t.data.x))
	ai.act = maxf(float(ai.act) - delta, 0.0)

	# Tim bep hoac thung lua trong manh
	var fire_x := -1.0
	for ft in c.things.values():
		if ft.data.type in ["stove", "barrel_fire"]:
			fire_x = float(ft.data.x)
			break

	var cook_period := 75.0 if fire_x >= 0.0 else 110.0
	if fire_x >= 0.0:
		ai.task = "Đang nấu ăn bên bếp lửa."
		var at_stove := _walk(c, node, ai, fire_x - 42.0, WALK_SPEED * 0.85, delta)
		if at_stove:
			if node is Sprite2D:
				node.flip_h = false
			if float(ai.act) <= 0.0:
				ai.act = 6.0
				Fx.puff(main, Vector2(c.global_position.x + fire_x, c.hill(fire_x) - 64.0),
						Color(1.0, 0.96, 0.88, 0.65), 4)
	else:
		ai.task = "Đang chuẩn bị đồ ăn (có bếp sẽ nấu nhanh hơn)."
		_patrol_idle(c, node, ai, 120.0, WALK_SPEED * 0.65, delta)

	if main.stats.age - float(t.data.get("born", main.stats.age)) >= cook_period:
		t.data.born = main.stats.age
		var make_tea: bool = main.stats.water_level < 45.0 or main.stats.uv < 45.0
		if make_tea:
			main.stats.tea += 1
		else:
			main.stats.soup += 1
		main.world.record(c.index, id, t.data.duplicate())
		if absf(node.global_position.x - main.player.position.x) < 900.0:
			var dish := "trà thảo mộc" if make_tea else "canh rau"
			Juice.text(main, node.global_position + Vector2(0, -96), "+1 " + dish, Color("ffe28a"))
			main.hud.say("Đầu bếp đưa bạn một phần %s." % dish)


static func _update_medic(main: Main, c: Chunk, t: Dictionary, delta: float) -> void:
	var node: Node2D = t.node
	var ai := _state(node, float(t.data.x))
	ai.act = maxf(float(ai.act) - delta, 0.0)
	_patrol_idle(c, node, ai, 85.0, 52.0, delta)
	_face_player(main, node, 150.0)
	# Neu nguoi choi bi thuong nang di ngang qua, Co Man tu dong bang bo nhe
	if main.stats.hp <= 2 and float(ai.act) <= 0.0 \
			and absf(main.player.position.x - node.global_position.x) < 110.0:
		ai.act = 25.0
		main.stats.hp = mini(main.stats.hp + 1, 5)
		Juice.text(main, main.player.position + Vector2(0, -100), "+1 tim", Color("ff7b8a"))
		main.hud.say("Cô Mận: \"Trầy xước hết rồi, cô băng tạm cho này!\"")


static func _update_mechanic(main: Main, c: Chunk, t: Dictionary, delta: float) -> void:
	var node: Node2D = t.node
	var ai := _state(node, float(t.data.x))
	ai.act = maxf(float(ai.act) - delta, 0.0)
	# Neu may loc khi bi hu, Lao De di toi sua!
	if c.index == 0 and main.filter_hp < Main.FILTER_MAX and c.things.has("0/air_filter"):
		var fx := float(c.things["0/air_filter"].data.x)
		if _walk(c, node, ai, fx - 55.0, 78.0, delta) and float(ai.act) <= 0.0:
			ai.act = 4.0
			main.filter_hp = mini(main.filter_hp + 1, Main.FILTER_MAX)
			Fx.puff(main, c.things["0/air_filter"].node.global_position + Vector2(0, -60), Color("ffd257"), 6)
			if absf(node.global_position.x - main.player.position.x) < 700.0:
				Juice.text(main, node.global_position + Vector2(0, -96), "Sửa máy lọc +1", Color("ffd257"))
		return
	_patrol_idle(c, node, ai, 110.0, 56.0, delta)
	_face_player(main, node, 150.0)


static func _update_outpost_guard(main: Main, c: Chunk, t: Dictionary, delta: float) -> void:
	var node: Node2D = t.node
	var ai := _state(node, float(t.data.x))
	var nearest_z: Zombie = null
	var best_d := 460.0
	for entry in main._all_zombies():
		var z: Zombie = entry[0]
		var d := absf(z.global_position.x - node.global_position.x)
		if d < best_d:
			best_d = d
			nearest_z = z
	if nearest_z and node is Sprite2D:
		node.flip_h = nearest_z.global_position.x < node.global_position.x
		return
	_patrol_idle(c, node, ai, 75.0, 48.0, delta)


static func _update_patrol(main: Main, c: Chunk, t: Dictionary, delta: float, span: float, speed: float) -> void:
	var node: Node2D = t.node
	var ai := _state(node, float(t.data.x))
	_patrol_idle(c, node, ai, span, speed, delta)
	_face_player(main, node, 140.0)


static func _patrol_idle(c: Chunk, node: Node2D, ai: Dictionary, span: float, speed: float, delta: float) -> void:
	if float(ai.wait) > 0.0:
		ai.wait = float(ai.wait) - delta
		return
	if _walk(c, node, ai, float(ai.target_x), speed, delta):
		ai.wait = randf_range(1.8, 4.2)
		ai.target_x = clampf(float(ai.home_x) + randf_range(-span, span), 140.0, World.CHUNK_W - 140.0)
