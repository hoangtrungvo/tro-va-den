class_name Main
extends Node2D

const BasesScript = preload("res://scripts/bases.gd")
const FullMapScript = preload("res://scripts/fullmap.gd")

const DAY_LENGTH := 240.0
const NIGHT_LENGTH := 90.0
const FILTER_MAX := 30
const GROW_TIME := 150.0  # giay de cay chin, tuoi nuoc thi con mot nua
const CROPS_PER_CHUNK := 16
const FOOD_DRAIN := 0.10  # moi giay: nhip cham, no toi doi khoang 16 phut
const WATER_DRAIN := 0.15  # khoang 11 phut
const STARVE_EVERY := 25.0  # giay mat mot tim khi can kiet
const WATER_MAX := 6  # so chai mang theo
const SLOTS := [  # phim 1-6: [ten, bieu tuong]
	["Rựa", "machete"], ["Nỏ", "crossbow"], ["Bẫy", "scrap"],
	["Đồ ăn", "canned_food"], ["Nước", "water"], ["Hạt giống", "seed"],
	["Rìu", "fire_axe"], ["Súng hoa cải", "shotgun"], ["Bom xăng", "molotov"],
]
const FUEL_PER_M := 0.0125  # binh day 100 chay duoc 8 km
const CAN_FUEL := 40.0
const REPAIR_COST := 3  # phe lieu moi lan sua
const REPAIR_HP := 40.0
const FUEL_START := 60.0  # xe nhat ben duong khong ghi san xang
const RECIPES := [  # phim 1-3 khi dung canh bep
	{"id": "soup", "name": "Canh rau", "veg": 2, "cans": 0, "water": 1,
			"food": 60.0, "drink": 30.0, "hp": 1, "uv": 0.0},
	{"id": "stew", "name": "Hầm thịt hộp", "veg": 1, "cans": 1, "water": 0,
			"food": 80.0, "drink": 0.0, "hp": 3, "uv": 0.0},
	{"id": "tea", "name": "Trà thảo mộc", "veg": 1, "cans": 0, "water": 1,
			"food": 5.0, "drink": 70.0, "hp": 0, "uv": 40.0},
]
const BUILDS := [  # phim 1-9 va 0
	{"type": "fence", "name": "Hàng rào", "wood": 3, "scrap": 0, "hp": 10, "note": "chặn zombie"},
	{"type": "wall", "name": "Tường thép", "wood": 4, "scrap": 4, "hp": 30, "note": "chặn zombie, rất bền"},
	{"type": "turret", "name": "Súng tự động", "wood": 4, "scrap": 8, "note": "xả đạn liên tục"},
	{"type": "tower", "name": "Tháp nỏ", "wood": 6, "scrap": 4, "note": "tự bắn zombie"},
	{"type": "tent", "name": "Lều", "wood": 8, "scrap": 0, "note": "ngủ, hồi máu, điểm hồi sinh"},
	{"type": "well", "name": "Giếng", "wood": 2, "scrap": 5, "note": "tự tưới cây cả mảnh"},
	{"type": "bench", "name": "Bàn chế tạo", "wood": 4, "scrap": 2, "note": "đổi phế liệu lấy tên nỏ"},
	{"type": "solar", "name": "Pin mặt trời", "wood": 2, "scrap": 6, "note": "sạc đèn UV ban ngày"},
	{"type": "light", "name": "Đèn pha", "wood": 1, "scrap": 3, "note": "zombie đi chậm một nửa"},
	{"type": "stove", "name": "Bếp", "wood": 3, "scrap": 1, "note": "nấu ăn"},
]

var save_path := "user://save.json"
var autoload_save := true
var world := World.new()
var streamer := Streamer.new()
var player := Player.new()
var background := Background.new()
var hud := Hud.new()
var weather := Weather.new()
var sound := Sound.new()
var extras := Extras.new()
var bunker := Bunker.new()
var bases: Node
var fullmap: CanvasLayer
var juice := Juice.new()
var blood := BloodMoon.new()
var look := Look.new()
var at_checkpoint := false
var pause := PauseMenu.new()
var audio_tick := 0.0
var step_wait := 0.0
var growl_wait := 3.0
var tint := CanvasModulate.new()
var stats := {"hp": 5, "uv": 100.0, "bolts": 0, "cans": 0, "caps": 0, "scrap": 0,
		"day": 1, "clock": 0.0, "wood": 0, "vehicle": "", "jeep_given": false,
		"visited": [], "car_at": null, "boat_at": null,
		"seeds": 0, "veg": 0, "age": 0.0, "slot": 0, "fuel": 0.0, "gas": 0, "car_hp": 100.0, "mods": {}, "followers": [],
		"dog": false, "shotgun": false, "shells": 0, "molotovs": 0, "machete": false, "crossbow": false, "axe": false, "looted": 0, "cinematic": true, "nights": 0, "bunkers": {}, "checkpoints": [0], "respawn": null, "mission": null,
		"home": null, "discovered": [], "diaries": 0, "bases": {},
		"food": 100.0, "water_level": 100.0, "water": 0, "soup": 0, "stew": 0, "tea": 0}
var last_chunk := 1 << 40
var last_zone := "city"
var near_shore := false
var last_danger := 1
var safes := []  # khu an toan quanh day, cho mini map
var safes_at := 1 << 40
var farm_tick := 0.0
var starve := 0.0
var cooking := false  # bang menu dang la menu nau an
var bolts := []  # ten dang bay: khong luu
var raiders := []  # zombie cua dot dem: khong luu
var waves_done := 0
var filter_hp := FILTER_MAX
var invulnerable := 0.0
var autosave := 10.0
var drop_serial := 0


func _ready() -> void:
	_setup_input()
	add_child(background)
	add_child(tint)
	world.dir = save_path.get_basename() + "_map"
	streamer.world = world
	add_child(streamer)
	add_child(player)
	add_child(weather)
	add_child(hud)
	add_child(sound)
	add_child(juice)
	juice.camera = player.camera
	add_child(look)
	look.follow(player)
	blood.main = self
	add_child(blood)
	bases = BasesScript.new(self)
	add_child(bases)
	fullmap = FullMapScript.new()
	fullmap.main = self
	add_child(fullmap)
	bunker.main = self
	add_child(bunker)
	extras.main = self
	add_child(extras)
	pause.main = self
	add_child(pause)
	player.slashed.connect(_on_slash)
	player.shot.connect(_on_shot)
	streamer.rebased.connect(_on_rebased)
	player.position = Vector2(600, -10)
	if autoload_save:
		load_game()
	if not stats.jeep_given:  # file luu cu chua co xe o tram
		var jeep: Dictionary = world.chunk(0).things.get("0/jeep",
				{"type": "jeep", "x": 1800.0, "y": 0.0}).duplicate()
		if not jeep.has("fuel"):
			jeep.fuel = 0.0  # xe o tram khong co xang: phai di tim
		world.record(0, "0/jeep", jeep)
		stats.jeep_given = true
	extras.give_station()
	Chunk.modded = not stats.mods.is_empty()
	player.set_vehicle(stats.vehicle)
	sound.muted = stats.get("muted", false)
	look.apply(stats.cinematic)
	Chunk.lit = {}
	for i in stats.checkpoints:
		Chunk.lit[int(i)] = true
	streamer.update(player.position.x, true)
	hud.say("Trạm 9. Tay trắng: lục thùng và nhà hoang kiếm đồ, tối về giữ máy lọc.")


func _setup_input() -> void:
	var keys := {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "jump": [KEY_SPACE, KEY_W],
			"dash": [KEY_Q, KEY_SHIFT], "slash": [KEY_J], "shoot": [KEY_K], "use": [KEY_E],
			"trap": [KEY_F], "save": [KEY_F5], "attack": [], "map": [KEY_M], "help": [KEY_H], "farm": [KEY_G], "build": [KEY_B],
			"build1": [KEY_1], "build2": [KEY_2], "build3": [KEY_3], "build4": [KEY_4],
			"build5": [KEY_5], "build6": [KEY_6], "build7": [KEY_7], "build8": [KEY_8],
			"build9": [KEY_9], "build10": [KEY_0], "drink": [KEY_R], "mute": [KEY_N], "settle": [KEY_V], "claim": [KEY_C]}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for code in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = code
			InputMap.action_add_event(action, e)
		if action == "attack":  # chuot trai
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			InputMap.action_add_event(action, click)


func is_night() -> bool:
	return stats.clock >= DAY_LENGTH


func _physics_process(delta: float) -> void:
	invulnerable -= delta
	streamer.update(player.position.x)
	streamer.migrate()
	_update_travel()
	_update_clock(delta)
	_update_farm(delta)
	_update_needs(delta)
	_update_fuel(delta)
	_update_audio(delta)
	_update_machines(delta)
	_update_zombies(delta)
	_update_bolts(delta)
	_update_pickups()
	_update_checkpoint()
	extras.update(delta)
	if Input.is_action_just_pressed("settle"):
		extras.settle()
	if Input.is_action_just_pressed("claim") and not extras.active() and not fullmap.visible:
		bases.claim_territory()

	if extras.active():
		extras.menu_input()
	else:
		if Input.is_action_just_pressed("use"):
			interact()
		if Input.is_action_just_pressed("farm"):
			farm()
		if Input.is_action_just_pressed("build"):
			hud.menu.visible = not hud.menu.visible or cooking
			cooking = false
		if cooking and not _nearby(["stove", "barrel_fire"], 90.0):
			cooking = false
			hud.menu.visible = false
		if hud.menu.visible:
			if cooking:
				_show_cook_popup()
			else:
				_show_build_popup()
			for n in (RECIPES.size() if cooking else BUILDS.size()):
				if Input.is_action_just_pressed("build%d" % (n + 1)):
					if cooking:
						cook(n)
					else:
						build(n)
	if Input.is_action_just_pressed("mute"):
		sound.muted = not sound.muted
		stats.muted = sound.muted
		hud.say("Tắt tiếng." if sound.muted else "Bật tiếng.")
	_update_weapon()
	if Input.is_action_just_pressed("drink"):
		if player.vehicle == "jeep":
			refuel()
		else:
			drink()
	if Input.is_action_just_pressed("trap"):
		if player.vehicle == "jeep":
			repair()
		else:
			place_trap()
	if Input.is_action_just_pressed("save"):
		save_game()
		hud.say("Đã lưu.")
	if Input.is_action_just_pressed("help"):
		hud.help.visible = not hud.help.visible
	if Input.is_action_just_pressed("map"):
		hud.map.zoom_level = (hud.map.zoom_level + 1) % 3
	autosave -= delta
	if autosave <= 0.0:
		autosave = 10.0
		save_game()

	var logical := streamer.logical_x(player.position.x)
	background.scroll(logical)
	weather.set_zone(World.zone_of(streamer.chunk_of(player.position.x)))
	_update_hud(logical, delta)


func checkpoint_near(reach: float) -> int:
	## Manh co tram dang dung canh, hoac MAX neu khong.
	var i := streamer.chunk_of(player.position.x)
	var x := World.checkpoint(i)
	if x >= 0.0 and not bunker.inside and absf(player.position.y) < 60.0 \
			and absf(player.position.x - streamer.scene_x(i, x)) < reach:
		return i
	return World.MAX_CHUNK * 2


func _update_checkpoint() -> void:
	var i := checkpoint_near(90.0)
	var near := i <= World.MAX_CHUNK
	if near and not at_checkpoint:
		stats.respawn = i
		if not Chunk.lit.has(i):
			Chunk.lit[i] = true
			stats.checkpoints.append(i)
			if streamer.chunks.has(i):
				streamer.chunks[i].light()
			Sound.play("pickup", 0.0, 0.7)
			hud.say("Đã thắp trạm dừng chân. Gục thì tỉnh lại ở đây.")
			save_game()
	at_checkpoint = near


func teleport(i: int) -> void:
	if is_night():
		hud.say("Ban đêm đường nguy hiểm, không dịch chuyển được.")
		return
	bunker.leave()
	extras.close()
	streamer.clear()
	streamer.origin = i
	var land_x := World.checkpoint(i)
	if land_x < 0.0:
		land_x = float(bases.get_base(i).get("x", 1280.0))
	player.position = Vector2(land_x, -10)
	player.velocity = Vector2.ZERO
	streamer.update(player.position.x, true)
	player.camera.reset_smoothing()
	stats.respawn = i
	at_checkpoint = true
	Sound.play("crate", 0.0, 1.6)
	save_game()


func _update_fuel(delta: float) -> void:
	player.dry = player.vehicle == "jeep" and (stats.fuel <= 0.0 or stats.car_hp <= 0.0)
	if player.vehicle != "jeep" or player.dry or Input.get_axis("left", "right") == 0.0:
		return
	stats.fuel = maxf(stats.fuel - absf(player.velocity.x) * delta / World.PX_PER_M * FUEL_PER_M
			* (0.5 if extras.has_mod("tank") else 1.0), 0.0)
	if stats.fuel <= 0.0:
		hud.say("Hết xăng!")


func _wear(amount: float) -> void:
	## Xe hu dan khi tong va bi cao; giap va luoi ui do bot.
	if stats.car_hp <= 0.0:
		return
	amount *= (0.6 if extras.has_mod("armor") else 1.0) * (0.7 if extras.has_mod("plow") else 1.0)
	stats.car_hp = maxf(stats.car_hp - amount, 0.0)
	Sound.play("hit", -4.0, 0.6)
	if stats.car_hp <= 0.0:
		hud.say("Xe hỏng rồi! Cần %d phế liệu rồi bấm F để sửa." % REPAIR_COST)


func repair() -> void:
	if stats.car_hp >= 100.0:
		hud.say("Xe còn tốt.")
	elif stats.scrap < REPAIR_COST:
		hud.say("Sửa xe cần %d phế liệu." % REPAIR_COST)
	else:
		stats.scrap -= REPAIR_COST
		stats.car_hp = minf(stats.car_hp + REPAIR_HP, 100.0)
		Sound.play("build")
		hud.say("Sửa xe: %d%%" % int(stats.car_hp))


func refuel() -> void:
	if stats.gas <= 0:
		hud.say("Không còn can xăng. Tìm ở khu dân cư.")
	elif stats.fuel > 100.0 - CAN_FUEL / 2.0:
		hud.say("Bình còn nhiều xăng.")
	else:
		stats.gas -= 1
		stats.fuel = minf(stats.fuel + CAN_FUEL, 100.0)
		Sound.play("water", 0.0, 0.6)
		hud.say("Đã đổ 1 can xăng.")


func owned(slot: int) -> bool:
	## Chi hien va dung duoc o do khi da co mon do.
	match slot:
		0:
			return stats.machete
		1:
			return stats.crossbow
		2:
			return stats.scrap > 0
		3:
			return stats.cans + stats.veg + stats.soup + stats.stew > 0
		4:
			return stats.water + stats.tea > 0
		5:
			return stats.seeds > 0
		6:
			return stats.axe
		7:
			return stats.shotgun
		8:
			return stats.molotovs > 0
	return false


func _update_weapon() -> void:
	## Phim so doi do (khi khong mo bang), chuot trai dung do dang cam.
	if not hud.menu.visible:
		for n in SLOTS.size():
			if Input.is_action_just_pressed("build%d" % (n + 1)) and owned(n):
				stats.slot = n
				player.cancel_charge()
				Sound.play("click")
	var blocked: bool = extras.active() or hud.menu.visible or hud.help.visible or player.vehicle != ""
	if blocked or int(stats.slot) != 1:
		player.cancel_charge()
	if blocked:
		return
	if player.charge >= 0.0 and not Input.is_action_pressed("attack"):  # nha chuot: ban
		player.do_shoot(clampf(player.charge / Player.CHARGE_TIME, 0.0, 1.0))
	if not Input.is_action_just_pressed("attack"):
		return
	var side := signf(get_global_mouse_position().x - player.position.x)
	if side != 0.0:  # quay ve phia con tro
		player.facing = side
	if not owned(int(stats.slot)):  # tay khong
		player.do_slash()
		return
	match int(stats.slot):
		0:
			player.do_slash()
		1:
			if stats.bolts <= 0:
				hud.say("Hết tên nỏ.")
			elif player.attack_time <= 0.0:
				player.charge = 0.0
		2:
			place_trap()
		3:
			eat()
		4:
			drink()
		5:
			farm()
		6, 7, 8:
			extras.use(int(stats.slot))


func _update_audio(delta: float) -> void:
	sound.drive(absf(player.velocity.x), player.vehicle == "jeep" and stats.fuel > 0.0 and stats.car_hp > 0.0)
	var walking := player.vehicle == "" and player.is_on_floor() and absf(player.velocity.x) > 60.0
	step_wait -= delta
	if walking and step_wait <= 0.0:
		step_wait = 0.28
		Sound.play("step", -6.0)
	if player.vehicle == "" and player.velocity.y < -300.0 and Input.is_action_just_pressed("jump"):
		Sound.play("jump")
	audio_tick -= delta
	growl_wait -= delta
	if audio_tick > 0.0:
		return
	audio_tick = 0.5
	var track: String = "night" if is_night() else World.zone_of(streamer.chunk_of(player.position.x))
	var near := false
	for entry in _all_zombies():
		var z: Zombie = entry[0]
		var d := absf(z.global_position.x - player.position.x)
		near = near or d < 500.0
		if z.boss and d < 900.0:
			track = "boss"
	sound.music("boss" if blood.active() else track)
	if near and growl_wait <= 0.0:
		growl_wait = randf_range(2.5, 6.0)
		Sound.play("growl", -6.0)


func _update_hud(logical: float, delta: float) -> void:
	var progress: float = stats.clock / DAY_LENGTH
	if is_night():  # ban dem thanh cho thay may loc con bao nhieu
		progress = float(filter_hp) / FILTER_MAX
	hud.refresh(stats, is_night(), progress, delta)
	if blood.tonight():
		hud.day_label.text = "ĐÊM TRĂNG MÁU" if is_night() else "Tối nay trăng máu!"
	hud.show_slots(owned)
	var km := absf(logical - 600.0) / World.PX_PER_M / 1000.0
	var here_chunk := streamer.chunk_of(player.position.x)
	var zone := World.zone_of(here_chunk)
	var base_here: Dictionary = bases.get_base(here_chunk)
	var city_here := World.city_info(here_chunk)
	var title: String = str(base_here.name) if not base_here.is_empty() else \
			(str(city_here.name) if not city_here.is_empty() else World.ZONES[zone].name)
	hud.place.text = "%s  ·  %s km" % [title, String.num(km, 1)]
	hud.speed.text = "" if player.vehicle == "" else \
			"%d km/h" % roundi(absf(player.velocity.x) / World.PX_PER_M * 3.6)
	var driving := player.vehicle == "jeep"
	hud.fuel_bar.visible = driving
	hud.fuel_label.visible = driving
	hud.fuel_bar.value = stats.fuel
	hud.fuel_label.text = "Xăng %d%%  ·  R đổ can (%d)" % [ceili(stats.fuel), stats.gas]
	hud.car_bar.visible = driving
	hud.car_label.visible = driving
	hud.car_bar.value = stats.car_hp
	hud.car_label.text = "Độ bền %d%%  ·  F sửa (%d phế liệu)" % [ceili(stats.car_hp), REPAIR_COST]
	hud.ask(_prompt())
	_update_map(logical)


func _prompt() -> String:
	## Viec phim E se lam ngay luc nay.
	if player.vehicle == "jeep":
		if stats.car_hp <= 0.0 and absf(player.velocity.x) < 60.0:
			return "Xe hỏng   F  Sửa (%d/%d phế liệu)   E  Xuống xe" % [stats.scrap, REPAIR_COST]
		if stats.fuel <= 0.0 and absf(player.velocity.x) < 60.0:
			return "Hết xăng   R  Đổ can (%d)   E  Xuống xe" % stats.gas
		return "E  Xuống xe" if absf(player.velocity.x) < 60.0 else ""
	if player.vehicle == "boat":
		for d in [1, -1]:
			if not water_at(player.position.x + d * 170.0):
				return "E  Lên bờ"
		return ""
	if bunker.inside:
		return bunker.prompt()
	var down := bunker.prompt()
	if down != "":
		return down
	var bp: String = bases.prompt()
	if bp != "":
		return bp
	var extra := extras.prompt()
	if extra != "":
		return extra
	var found := _nearby(["crate", "medic", "mechanic", "courier"], 70.0)
	if found:
		var data: Dictionary = found[0].things[found[1]].data
		if data.type != "crate":
			return "E  Nói chuyện"
		if not data.get("open", false):
			return "E  Mở thùng"
	var crop := _nearby(["crop"], 36.0)
	if crop:
		var plant: Dictionary = crop[0].things[crop[1]].data
		if ripeness(plant) >= 1.0:
			return "E  Thu hoạch"
		if not plant.get("wet", false):
			return "E  Tưới nước"
		return "Cây đang lớn %d%%" % int(ripeness(plant) * 100.0)
	if _nearby(["pump"], 80.0):
		return "E  Lấy xăng"
	if _nearby(["stove", "barrel_fire"], 60.0):
		return "E  Nấu ăn"
	if _nearby(["well"], 60.0):
		return "E  Lấy nước (%d/%d)" % [stats.water, WATER_MAX]
	if _nearby(["tent"], 80.0):
		return "E  Ngủ trong lều"
	var near := _nearby(["jeep", "boat"], 180.0)
	if near:
		return "E  Lên xe" if near[0].things[near[1]].data.type == "jeep" else "E  Lên thuyền"
	if water_side(260.0) != 0:
		if _nearby(["boat"], 420.0):
			return "Lại gần thuyền để lên"
		return "E  Đóng thuyền   gỗ %d/6 · phế liệu %d/4" % [stats.wood, stats.scrap]
	return _farm_prompt()


func water_at(x: float) -> bool:
	return World.is_water(streamer.chunk_of(x))


func water_side(reach: float) -> int:
	## Huong co nuoc trong tam `reach`, 0 neu khong co.
	for d in [1, -1]:
		if water_at(player.position.x + d * reach):
			return d
	return 0


func _edge(dir: int) -> float:
	## Mep nuoc/bo gan nhat theo huong dir, tinh tu nguoi choi.
	var i := streamer.chunk_of(player.position.x)
	var wet := World.is_water(i)
	for n in 2:
		if World.is_water(i + dir) != wet:
			break
		i += dir
	return streamer.scene_x(i + (1 if dir > 0 else 0), 0.0)


func _update_travel() -> void:
	var i := streamer.chunk_of(player.position.x)
	if i != last_chunk:
		last_chunk = i
		_visit(i)
		var zone := World.zone_of(i)
		if zone != last_zone:
			last_zone = zone
			hud.say("Vào " + World.ZONES[zone].name)
		var city_here := World.city_info(i)
		if not city_here.is_empty():
			var cid := int(city_here.id)
			var seen_cities: Array = stats.get("discovered", [])
			if not seen_cities.any(func(v): return int(v) == cid):
				seen_cities.append(cid)
				stats.discovered = seen_cities
				stats.caps += 15
				Sound.play("pickup")
				hud.say("Khám phá thành phố: %s! (+15 nắp chai)" % str(city_here.name))
	if streamer.chunks.has(i):
		_warn(i)
	# nuoc chan nguoi va xe; bo chan thuyen
	var boating := player.vehicle == "boat"
	var half := 110.0 if player.vehicle != "" else 20.0
	for d in [1, -1]:
		if water_at(player.position.x) == boating and water_at(player.position.x + d * half) != boating:
			player.position.x = _edge(d) - d * half
			player.velocity.x = 0.0

	var shore := player.vehicle == "" and water_side(260.0) != 0
	if shore and not near_shore:
		hud.say("Biển chặn đường, phải đóng thuyền.")
	near_shore = shore

	if player.vehicle == "jeep" and absf(player.velocity.x) > (120.0 if extras.has_mod("plow") else 250.0):
		var sweep := absf(player.velocity.x) / 60.0 + 100.0
		for entry in _all_zombies():
			var z: Zombie = entry[0]
			if absf(z.global_position.x - player.position.x) < sweep and z.global_position.y > -80.0:
				if not (z.elite or z.boss):
					_kill(entry)
					_wear(5.0)
					player.velocity.x *= 0.82  # dong qua thi xe bi ghi lai
				elif z.hurt_time <= 0.0:
					_wear(35.0 if z.boss else 15.0)
					player.velocity.x *= 0.2 if z.boss else 0.5
					z.hurt(12 if extras.has_mod("plow") else 6, player.facing * 80.0)
					if z.hp <= 0:
						_kill(entry)


func _warn(i: int) -> void:
	## Bao khi buoc vao khu dong zombie hoac co trum con song.
	if world.is_safe(i):
		last_danger = -1
		hud.say("Khu an toàn. Quái không vào được trong totem.")
		return
	for t in streamer.chunks[i].things.values():
		if t.data.get("boss", false):
			hud.say("TRÙM đang ở gần đây!")
			Sound.play("roar", -4.0)
			return
	var level := 1 if World.near_safe(i) else World.danger(i)
	if level != last_danger:
		last_danger = level
		if level == 2:
			hud.say("Khu này đông zombie, coi chừng tinh anh!")
		elif level == 0:
			hud.say("Khu vắng. Chỉ có thú biến dị.")


func ripeness(data: Dictionary) -> float:
	var need := GROW_TIME * (0.5 if data.get("wet", false) else 1.0)
	return clampf((stats.age - data.born) / need, 0.0, 1.0)


func _update_farm(delta: float) -> void:
	## Cay va tru thanh tay tinh theo tuoi van choi, nen van lon khi manh da go.
	stats.age += delta
	farm_tick -= delta
	if farm_tick > 0.0:
		return
	farm_tick = 0.5
	for c in streamer.chunks.values():
		var welled: bool = c.things.values().any(func(t): return t.data.type == "well")
		for id in c.things.keys():
			var t: Dictionary = c.things[id]
			if t.data.type == "tower":
				_shoot(t.node, 360.0, 130.0)
			elif t.data.type == "crop":
				if welled and not t.data.get("wet", false) and ripeness(t.data) < 1.0:
					_wet(c, id)
				_grow(t.node, ripeness(t.data))


func _grow(node: Sprite2D, ripe: float) -> void:
	var stage := 2 if ripe >= 1.0 else (1 if ripe >= 0.45 else 0)
	var tex := Art.tex("sprites/farm/crop%d.png" % stage)
	if node.texture != tex:
		node.texture = tex
		var k: float = [26.0, 46.0, 64.0][stage] / tex.get_height()
		node.scale = Vector2(k, k)
		node.offset = Vector2(0, -tex.get_height() / 2.0)
		node.set_meta("size", node.scale)


func _plot() -> Dictionary:
	## Cho dat duoi chan nguoi choi, rong neu khong lam dat duoc.
	var x := player.position.x
	var i := streamer.chunk_of(x)
	if player.vehicle != "" or World.is_water(i) or not streamer.chunks.has(i) \
			or not player.is_on_floor() or player.position.y < -20.0:
		return {}
	var c: Chunk = streamer.chunks[i]
	var local := x - streamer.scene_x(i, 0.0)
	var crops := 0
	var crowded := false
	for t in c.things.values():
		if t.data.type == "crop":
			crops += 1
			crowded = crowded or absf(t.data.x - local) < 56.0
	return {"chunk": c, "x": local, "crops": crops, "crowded": crowded}


func _farm_prompt() -> String:
	var plot := _plot()
	if plot.is_empty() or not world.is_safe(plot.chunk.index):
		return ""
	if plot.crowded or plot.crops >= CROPS_PER_CHUNK or stats.seeds <= 0:
		return ""
	return "G  Gieo hạt (còn %d)" % stats.seeds


func farm() -> void:
	if bunker.inside:
		return
	var plot := _plot()
	if plot.is_empty():
		return
	var c: Chunk = plot.chunk
	if not world.is_safe(c.index):
		hud.say("Đất ngoài này nhiễm độc. Chỉ trồng được trong khu an toàn.")
		return
	if stats.seeds <= 0:
		hud.say("Hết hạt giống. Tìm thêm trong thùng.")
		return
	if plot.crowded or plot.crops >= CROPS_PER_CHUNK:
		return
	stats.seeds -= 1
	_place(c, "crop", plot.x)
	Sound.play("plant")
	Fx.puff(self, player.position + Vector2(0, player.lift), Color("6b4a30"), 8)


func _place(c: Chunk, type: String, x: float) -> void:
	var id := _add(c, type, x)
	c.things[id].data.born = stats.age
	world.record(c.index, id, c.things[id].data.duplicate())


func _tend(found: Array) -> void:
	var c: Chunk = found[0]
	var id: String = found[1]
	var t: Dictionary = c.things[id]
	if ripeness(t.data) >= 1.0:
		var seeds := 1 + randi() % 2
		stats.veg += 2
		stats.seeds += seeds
		Fx.puff(self, t.node.global_position + Vector2(0, -30), Color("ff5a4a"), 10)
		c.forget(id)
		world.remove(c.index, id)
		hud.say("+2 rau, +%d hạt" % seeds)
		Sound.play("pickup")
	elif not t.data.get("wet", false):
		_wet(c, id)


func _wet(c: Chunk, id: String) -> void:
	# tuoi giua chung: tinh lai moc gieo de cay khong nhay coc
	var t: Dictionary = c.things[id]
	var done := ripeness(t.data)
	t.data.wet = true
	t.data.born = stats.age - done * GROW_TIME * 0.5
	if absf(t.node.global_position.x - player.position.x) < 100.0:
		Sound.play("water")
	world.record(c.index, id, t.data.duplicate())
	Fx.puff(self, t.node.global_position + Vector2(0, -30), Color("7fd4ff"), 12)


func eat() -> void:
	## An mon ngon nhat dang co: mon nau, roi rau, roi do hop.
	if stats.hp >= 5 and stats.food > 90.0:
		hud.say("Đang no.")
		return
	for r in [RECIPES[1], RECIPES[0]]:
		if stats[r.id] > 0:
			_consume(r)
			return
	if stats.veg > 0:
		stats.veg -= 1
		stats.food = minf(stats.food + 15.0, 100.0)
	elif stats.cans > 0:
		stats.cans -= 1
		stats.food = minf(stats.food + 30.0, 100.0)
	else:
		hud.say("Hết đồ ăn.")
		return
	stats.hp = mini(stats.hp + 1, 5)
	Sound.play("eat")


func drink() -> void:
	if stats.water_level > 90.0 and stats.uv > 60.0:
		hud.say("Chưa khát.")
	elif stats.tea > 0:
		_consume(RECIPES[2])
	elif stats.water > 0:
		stats.water -= 1
		stats.water_level = minf(stats.water_level + 40.0, 100.0)
		Sound.play("water")
	else:
		hud.say("Hết nước. Lấy ở giếng hoặc xin Cô Mận.")


func _consume(r: Dictionary) -> void:
	Sound.play("eat")
	stats[r.id] -= 1
	stats.food = minf(stats.food + r.food, 100.0)
	stats.water_level = minf(stats.water_level + r.drink, 100.0)
	stats.hp = mini(stats.hp + r.hp, 5)
	stats.uv = minf(stats.uv + r.uv, 100.0)
	hud.say("Dùng " + r.name.to_lower() + ".")


func cook(n: int) -> void:
	var r: Dictionary = RECIPES[n]
	if stats.veg < r.veg or stats.cans < r.cans or stats.water < r.water:
		hud.say("Thiếu nguyên liệu nấu " + r.name.to_lower() + ".")
		return
	stats.veg -= r.veg
	stats.cans -= r.cans
	stats.water -= r.water
	stats[r.id] += 1
	Sound.play("cook")
	Fx.puff(self, player.position + Vector2(0, -60 + player.lift), Color(1, 1, 1, 0.8), 10)
	hud.say("Nấu xong " + r.name.to_lower() + ". " + ("R để uống." if r.id == "tea" else "Chọn ô 4 rồi bấm chuột để ăn."))


func _show_cook_popup() -> void:
	var lines := []
	for n in RECIPES.size():
		var r: Dictionary = RECIPES[n]
		var need := []
		for pair in [["veg", "rau"], ["cans", "đồ hộp"], ["water", "nước"]]:
			if r[pair[0]] > 0:
				need.append("%d %s" % [r[pair[0]], pair[1]])
		lines.append("[%d]   %s   —   %s   (đang có %d)" % [n + 1, r.name, ", ".join(need), stats[r.id]])
	hud.set_popup("NẤU ĂN  ·  Rau %d · Đồ hộp %d · Nước %d" % [stats.veg, stats.cans, stats.water],
			lines, "Bấm phím 1-3 để nấu   ·   E hoặc B để đóng")


func _cook_text() -> String:
	_show_cook_popup()
	return hud.menu_text.text


func _update_needs(delta: float) -> void:
	stats.food = maxf(stats.food - FOOD_DRAIN * delta, 0.0)
	stats.water_level = maxf(stats.water_level - WATER_DRAIN * delta, 0.0)
	if stats.food > 0.0 and stats.water_level > 0.0:
		starve = 0.0
		return
	starve += delta
	if starve >= STARVE_EVERY:
		starve = 0.0
		stats.hp -= 1
		player.flinch()
		if stats.hp <= 0:
			die("Bạn kiệt sức vì đói khát.")
		else:
			hud.say("Khát quá! R để uống." if stats.water_level <= 0.0 else "Đói quá! Phím 4 rồi bấm chuột để ăn.")


func _visit(i: int) -> void:
	## Gop manh vua toi vao cac doan da di qua.
	var seen: Array = stats.visited
	for part in seen:
		if i >= part[0] - 1 and i <= part[1] + 1:
			part[0] = mini(int(part[0]), i)
			part[1] = maxi(int(part[1]), i)
			return
	seen.append([i, i])


func _update_map(logical: float) -> void:
	var map := hud.map
	map.center = logical
	map.visited = stats.visited
	var here := streamer.chunk_of(player.position.x)
	map.marks = []
	if map.zoom_level == 0:  # dia diem quanh day
		for i in range(here - 11, here + 12):
			var spot := World.site(i)
			if spot.kind != "":
				map.marks.append([i * World.CHUNK_W + spot.x,
						Color("d9a05b") if spot.kind == "tower" else Color("c9ced6"),
						"Chòi" if spot.kind == "tower" else "Hầm", spot.kind])
			if World.checkpoint(i) >= 0.0 and not Chunk.lit.has(i):
				map.marks.append([i * World.CHUNK_W + World.checkpoint(i), Color("8a8f99"),
						"Trạm chưa thắp", "flag"])
	if map.zoom_level <= 1:  # cac thanh pho lon quanh khu vuc
		var span_chunks := 14 if map.zoom_level == 0 else 44
		for i in range(here - span_chunks, here + span_chunks + 1):
			var ci := World.city_info(i)
			if not ci.is_empty() and int(ci.part) == 1:
				map.marks.append([(float(i) + 0.5) * World.CHUNK_W, Color("ffd257"), "Thành phố", "city"])
	for i in Chunk.lit:
		if i != 0:
			map.marks.append([i * World.CHUNK_W + World.checkpoint(i), Color("39e0ff"),
					"Đã thắp", "flag"])
	if here != safes_at:  # khu an toan gan nhat moi phia
		safes_at = here
		safes = []
		for d in [1, -1]:
			for n in range(0 if d == 1 else 1, 120):
				if world.is_safe(here + d * n):
					safes.append(here + d * n)
					break
	for i in safes:
		if not bases.is_base(i):
			map.marks.append([(float(i) + 0.5) * World.CHUNK_W, Color("39e65a"), "An toàn", "safe"])
	for b in stats.get("bases", {}).values():
		var bcol: Color = BasesScript.TYPES.get(str(b.type), BasesScript.TYPES.outpost).color
		map.marks.append([float(b.chunk) * World.CHUNK_W + float(b.x), bcol, "Căn cứ", "base"])
	map.marks.append([640.0, Color("5ab0ff"), "Trạm", "station"])
	if stats.car_at != null and player.vehicle != "jeep":
		map.marks.append([float(stats.car_at), Color("ff9a3d"), "Xe", "car"])
	if stats.boat_at != null and player.vehicle != "boat":
		map.marks.append([float(stats.boat_at), Color.WHITE, "Thuyền", "boat"])
	for m in extras.marks():
		map.marks.append([m[0], m[1], m[2], "sos"])
	map.queue_redraw()


func _park() -> void:
	## Xuong phuong tien va de no lai dung cho.
	var kind := player.vehicle
	if kind == "":
		return
	var x := player.position.x
	var i := streamer.chunk_of(x)
	var c: Chunk = streamer.chunks[i]
	var id := _add(c, kind, x - streamer.scene_x(i, 0.0))
	c.things[id].data.dir = player.facing
	if kind == "jeep":
		c.things[id].data.fuel = stats.fuel
		c.things[id].data.hp = stats.car_hp
	c.things[id].node.flip_h = player.facing < 0.0
	world.record(i, id, c.things[id].data.duplicate())
	stats["car_at" if kind == "jeep" else "boat_at"] = streamer.logical_x(x)
	player.set_vehicle("")
	stats.vehicle = ""


func _board(found: Array) -> void:
	var c: Chunk = found[0]
	var t: Dictionary = c.things[found[1]]
	var kind: String = t.data.type
	player.position = Vector2(t.node.global_position.x, -2)
	player.set_vehicle(kind)
	player.facing = float(t.data.get("dir", 1))
	stats.vehicle = kind
	if kind == "jeep":
		stats.fuel = float(t.data.get("fuel", FUEL_START))
		stats.car_hp = float(t.data.get("hp", 100.0))
	Sound.play("car" if kind == "jeep" else "water")
	c.forget(found[1])
	world.remove(c.index, found[1])
	hud.say("A/D lái, Space nhún, E để xuống." if kind == "jeep" else "A/D chèo, E khi sát bờ để lên.")


func _leave_vehicle() -> void:
	if player.vehicle == "jeep":
		_park()
		return
	for d in [1, -1]:
		if not water_at(player.position.x + d * 170.0):
			var shore := _edge(d)
			_park()
			player.position = Vector2(shore + d * 30.0, -4)
			return
	hud.say("Chèo sát bờ rồi mới lên được.")


func _build_boat(side: int) -> void:
	if stats.wood < 6 or stats.scrap < 4:
		hud.say("Đóng thuyền cần 6 gỗ và 4 phế liệu (đang có %d và %d)." % [stats.wood, stats.scrap])
		return
	stats.wood -= 6
	stats.scrap -= 4
	var x := _edge(side) + side * 115.0
	var i := streamer.chunk_of(x)
	_add(streamer.chunks[i], "boat", x - streamer.scene_x(i, 0.0))
	stats.boat_at = streamer.logical_x(x)
	hud.say("Đã đóng xong thuyền. Bấm E lần nữa để lên.")
	Sound.play("build")


func _update_clock(delta: float) -> void:
	stats.clock += delta
	var at_station := absi(streamer.chunk_of(player.position.x)) <= 1
	tint.color = tint.color.lerp(look.ambient(is_night(), blood.active()), delta * 2.0)
	if look.glow:
		look.glow.position.y = -60.0 + player.lift
	stats.uv = clampf(stats.uv + delta * (8.0 if at_station and not is_night() else
			(-0.65 if is_night() else -0.12)), 0.0, 100.0)
	blood.update()
	if not is_night():
		return
	var into_night: float = stats.clock - DAY_LENGTH
	if not blood.tonight() and at_station and waves_done < 2 and into_night >= waves_done * 40.0 + 2.0:
		waves_done += 1
		_spawn_wave(2 + waves_done + stats.day / 2)
		hud.say("Đợt %d! Giữ máy lọc khí!" % waves_done)
		Sound.play("alert")
	if stats.clock >= DAY_LENGTH + NIGHT_LENGTH:
		_morning(true)


func _spawn_wave(count: int) -> void:
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(streamer.scene_x(0, 1280.0 + side * (750.0 + i * 70.0)), -5)
		_raider("runner" if i % 4 == 3 else "shambler", at, 90.0 if i % 4 == 3 else 60.0)


func _raider(look: String, at: Vector2, speed: float, extra := {}) -> Zombie:
	var z := Zombie.new()
	z.setup({"hp": 3, "look": look}.merged(extra, true))
	z.set_meta("look", look)
	z.position = at
	z.chase_range = 5000.0
	z.speed = speed
	z.z_index = 2
	add_child(z)
	raiders.append(z)
	return z


func _morning(survived: bool) -> void:
	var was_blood := blood.tonight()
	for z in raiders:
		z.queue_free()
	raiders.clear()
	waves_done = 0
	filter_hp = FILTER_MAX
	stats.clock = 0.0
	if survived:
		stats.nights += 1  # gục thi dem trang mau van con do
		stats.day = mini(stats.day + 1, 7)
		stats.caps += 20
		stats.hp = 5
		var news := "Bình minh. Thưởng 20 nắp chai."
		if was_blood:
			blood.reward()
			news = "Sống sót qua trăng máu! +100 nắp, +8 phế liệu, đạn, bom, xăng."
		elif blood.tonight():
			news = "Bình minh, +20 nắp. ĐÊM NAY TRĂNG MÁU, chuẩn bị đi!"
		news += bases.morning_income()
		hud.say(news)
		Sound.play("morning")
	save_game()


func die(reason: String) -> void:
	extras.close()
	bunker.leave()
	Sound.play("gameover")
	_park()
	stats.hp = 5
	stats.food = maxf(stats.food, 70.0)
	stats.water_level = maxf(stats.water_level, 70.0)
	stats.uv = 100.0
	_morning(false)
	streamer.clear()
	var home: Array = stats.home if stats.home != null else [0, 600.0]
	if stats.respawn != null:
		home = [int(stats.respawn), World.checkpoint(int(stats.respawn))]
	streamer.origin = int(home[0])
	player.position = Vector2(home[1], -10)
	player.velocity = Vector2.ZERO
	streamer.update(player.position.x, true)
	var spot := " Tỉnh lại ở trạm dừng chân."
	if stats.respawn == null:
		spot = " Tỉnh lại ở Trạm 9." if stats.home == null else " Tỉnh lại trong lều."
	hud.say(reason + spot)


func damage(amount: int) -> void:
	if invulnerable > 0.0 or player.dash_time > 0.0:
		return
	invulnerable = 1.0
	stats.hp -= amount
	player.flinch()
	Juice.shake(0.6)
	if stats.hp <= 0:
		die("Bạn đã gục.")
	else:
		Sound.play("hurt")


func _all_zombies() -> Array:
	## [node, chunk hoac null, id]
	var list := []
	for c in streamer.chunks.values():
		for id in c.things:
			if c.things[id].data.type == "zombie":
				list.append([c.things[id].node, c, id])
	for z in raiders:
		list.append([z, null, ""])
	return list


func _update_zombies(delta: float) -> void:
	var filter_x := streamer.scene_x(0, 1280.0)
	for entry in _all_zombies():
		var z: Zombie = entry[0]
		var raider: bool = entry[1] == null
		var at := z.global_position
		var near_player := absf(at.x - player.position.x) < 200.0
		if _banned(streamer.chunk_of(at.x)):  # nuoc va khu an toan: day ra mep gan nhat
			var from := streamer.chunk_of(at.x)
			var to := from
			while _banned(from - 1):
				from -= 1
			while _banned(to + 1):
				to += 1
			var left := streamer.scene_x(from, 0.0)
			var right := streamer.scene_x(to + 1, 0.0)
			z.position.x += (left - 20.0 if at.x - left < right - at.x else right + 20.0) - at.x
		var deep := at.y > 500.0  # zombie trong ham
		if raider:
			var filter_node: Node2D = streamer.chunks[0].things["0/air_filter"].node \
					if streamer.chunks.has(0) else null
			z.target = player if deep or near_player or z.get_meta("hunt", false) \
					or not filter_node else filter_node
			if not deep and absf(at.x - filter_x) < 50.0 and z.bite_cooldown <= 0.0:
				z.bite(1.5)
				filter_hp -= 1
				if filter_hp <= 0:
					die("Máy lọc khí đã hỏng.")
					return
		else:
			z.target = player
		if not deep:
			_fence_block(z)
		if stats.uv <= 0.0 and not raider and not z.blocked:
			z.position.x += signf(player.position.x - at.x) * z.speed * 0.3 * delta \
					if absf(player.position.x - at.x) < z.chase_range else 0.0
		if player.vehicle == "" and near_player and not world.is_safe(streamer.chunk_of(player.position.x)) \
				and absf(at.x - player.position.x) < 34.0 * z.size \
				and absf(at.y - player.position.y) < 60.0 and z.bite_cooldown <= 0.0:
			z.bite(1.2)
			damage(z.power)
			return
		if not deep and player.vehicle == "jeep" and absf(player.velocity.x) < 120.0 \
				and absf(at.x - player.position.x) < 80.0 and z.bite_cooldown <= 0.0:
			z.bite(1.5)
			if stats.car_hp > 0.0:
				_wear(8.0)
			else:  # xe nat thi can toi nguoi
				damage(1)
			return
		if not deep and _on_trap(z):
			if not (z.elite or z.boss):
				_kill(entry)
			elif z.hurt_time <= 0.0:  # quai to chi bi thuong
				z.hurt(2, 0.0)
				if z.hp <= 0:
					_kill(entry)


func _banned(i: int) -> bool:
	return World.is_water(i) or world.is_safe(i)


func _fence_block(z: Zombie) -> void:
	## Hang rao giua zombie va muc tieu thi no dung lai can den khi rao do.
	z.blocked = false
	if not z.target:
		return
	var toward := signf(z.target.global_position.x - z.global_position.x)
	for c in streamer.chunks.values():
		for id in c.things:
			var t: Dictionary = c.things[id]
			if t.data.type != "fence" and t.data.type != "wall":
				continue
			var gap: float = t.node.global_position.x - z.global_position.x
			if absf(gap) < 40.0 and signf(gap) == toward:
				z.blocked = true
				if z.bite_cooldown <= 0.0:
					z.bite(1.2)
					t.data.hp = int(t.data.hp) - 1
					t.node.modulate = Color.WHITE.lerp(Color(1, 0.4, 0.3), 1.0 - t.data.hp / (30.0 if t.data.type == "wall" else 10.0))
					if t.data.hp <= 0:
						c.forget(id)
						world.remove(c.index, id)
					else:
						world.record(c.index, id, t.data.duplicate())
				return


func _shoot(tower: Node2D, reach: float, height: float) -> void:
	## Ban zombie gan nhat trong tam.
	var best := []
	for entry in _all_zombies():
		var d := absf(entry[0].global_position.x - tower.global_position.x)
		if d < reach and absf(entry[0].global_position.y) < 80.0:
			reach = d
			best = entry
	if not best:
		return
	var z: Zombie = best[0]
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color("ffe9a0")
	line.points = PackedVector2Array([tower.global_position + Vector2(0, -height),
			z.global_position + Vector2(0, z.lift - 45)])
	line.z_index = 4
	add_child(line)
	var fade := line.create_tween()
	fade.tween_property(line, "modulate:a", 0.0, 0.2)
	fade.tween_callback(line.queue_free)
	z.hurt(1, signf(z.global_position.x - tower.global_position.x) * 6.0)
	Sound.play("gun" if height < 100.0 else "bow", -6.0)
	if z.hp <= 0:
		_kill(best)


var turret_wait := 0.0
var guard_wait := 0.0


func _update_machines(delta: float) -> void:
	## Sung tu dong, den pha, pin mat troi.
	turret_wait -= delta
	var fire := turret_wait <= 0.0
	if fire:
		turret_wait = 0.2
	guard_wait -= delta
	var aim := guard_wait <= 0.0
	if aim:
		guard_wait = 0.6
	var lamps := []
	for c in streamer.chunks.values():
		for t in c.things.values():
			match t.data.type:
				"turret":
					if fire:
						_shoot(t.node, 420.0, 55.0)
				"gturret":
					if fire:
						_shoot(t.node, 420.0, 55.0)
				"guard":
					if aim:
						_shoot(t.node, 380.0, 50.0)
				"light":
					lamps.append(t.node.global_position.x)
				"solar":
					if not is_night() and absf(t.node.global_position.x - player.position.x) < 250.0:
						stats.uv = minf(stats.uv + 6.0 * delta, 100.0)
	for entry in _all_zombies():
		var z: Zombie = entry[0]
		z.slow = 0.5 if lamps.any(func(x): return absf(x - z.global_position.x) < 220.0) else 1.0


func craft() -> void:
	if stats.scrap < 2:
		hud.say("Cần 2 phế liệu để làm tên.")
		return
	stats.scrap -= 2
	stats.bolts += 6
	Sound.play("build")
	hud.say("+6 tên nỏ")


func _show_build_popup() -> void:
	var lines := []
	for n in BUILDS.size():
		var b: Dictionary = BUILDS[n]
		var key_lbl := "0" if n == 9 else str(n + 1)
		lines.append("[%s]   %s   —   %d gỗ, %d phế liệu  (%s)" % [key_lbl, b.name, b.wood, b.scrap, b.note])
	hud.set_popup("XÂY DỰNG  ·  Gỗ %d · Phế liệu %d" % [stats.wood, stats.scrap],
			lines, "Bấm phím 1-9, 0 để xây   ·   C để chiếm vùng làm căn cứ   ·   B để đóng")


func _menu_text() -> String:
	_show_build_popup()
	return hud.menu_text.text


func build(n: int) -> void:
	if bunker.inside:
		return
	var b: Dictionary = BUILDS[n]
	var plot := _plot()
	if plot.is_empty():
		hud.say("Chỗ này không xây được.")
		return
	if stats.wood < b.wood or stats.scrap < b.scrap:
		hud.say("%s cần %d gỗ, %d phế liệu." % [b.name, b.wood, b.scrap])
		return
	var c: Chunk = plot.chunk
	for t in c.things.values():
		if (t.data.type == "purifier" or BUILDS.any(func(o): return o.type == t.data.type)) and absf(t.data.x - plot.x) < 90.0:
			hud.say("Sát công trình khác quá.")
			return
	stats.wood -= b.wood
	stats.scrap -= b.scrap
	var id := _add(c, b.type, plot.x)
	if b.has("hp"):
		c.things[id].data.hp = b.hp
		world.record(c.index, id, c.things[id].data.duplicate())
	Fx.puff(self, player.position + Vector2(0, player.lift), Color("c9a06a"), 14)
	hud.menu.visible = false
	hud.say("Đã dựng " + b.name.to_lower() + ".")
	Sound.play("build")


func sleep(found: Array) -> void:
	var c: Chunk = found[0]
	if is_night() and absi(c.index) <= 1:
		hud.say("Đêm ở trạm phải thức giữ máy lọc.")
		return
	if blood.active():
		hud.say("Trăng máu, không tài nào ngủ được.")
		return
	for entry in _all_zombies():
		if absf(entry[0].global_position.x - player.position.x) < 400.0:
			hud.say("Có zombie gần đây, không ngủ được.")
			return
	stats.home = [c.index, found[0].things[found[1]].data.x]
	stats.respawn = null  # lan luu moi nhat thang
	stats.hp = 5
	if is_night():
		_morning(false)
		stats.day = mini(stats.day + 1, 7)
		hud.say("Ngủ tới sáng. Lều là điểm hồi sinh.")
	else:
		hud.say("Nghỉ lại sức. Lều là điểm hồi sinh.")
	save_game()


func _on_trap(z: Zombie) -> bool:
	for c in streamer.chunks.values():
		for t in c.things.values():
			if t.data.type == "trap" and absf(t.node.global_position.x - z.global_position.x) < 30.0 \
					and z.global_position.y > -20.0:
				return true
	return false


func _reward(z: Zombie) -> void:
	var at := z.global_position + Vector2(0, z.lift - 70.0)
	if z.boss or z.elite:
		var caps := 25 if z.boss else 8
		stats.caps += caps
		Juice.text(self, at, "+%d nắp chai" % caps, Color("ffd257"), true)
		Juice.shake(0.8 if z.boss else 0.5)
		Juice.stop(8 if z.boss else 5)
	elif randf() < (0.7 if blood.active() else 0.35):
		var key: String = ["caps", "caps", "scrap", "bolts"][randi() % 4]
		var n := 2 if key == "caps" else 1
		stats[key] += n
		Juice.text(self, at, "+%d %s" % [n, {"caps": "nắp chai", "scrap": "phế liệu", "bolts": "tên"}[key]],
				Color("ffe9a0"))


func _kill(entry: Array) -> void:
	var z: Zombie = entry[0]
	Sound.play("roar" if z.boss else "die", 0.0, 0.7 if z.boss else 1.0)
	_corpse(z)
	_reward(z)
	if entry[1] == null:
		raiders.erase(z)
		z.queue_free()
		stats.caps += 2
		return
	_loot(z)
	var c: Chunk = entry[1]
	var x := z.position.x
	c.forget(entry[2])
	world.remove(c.index, entry[2])
	if bunker.inside:
		stats.bolts += 1
	else:
		_add(c, "bolt_drop", x)


func _loot(z: Zombie) -> void:
	if z.boss:
		stats.scrap += 15
		stats.wood += 10
		stats.caps += 50
		stats.seeds += 5
		hud.say("Hạ được TRÙM! +15 phế liệu, +10 gỗ, +50 nắp chai, +5 hạt")
	elif z.elite:
		stats.scrap += 4
		stats.caps += 10
		stats.cans += 2
		hud.say("Hạ tinh anh: +4 phế liệu, +10 nắp chai, +2 đồ hộp")
	elif z.look in World.BEASTS:
		var meat := 2 if z.look == "boar" else 1
		stats.cans += meat
		hud.say("+%d thịt (vào ô đồ hộp)" % meat)


func _corpse(z: Zombie) -> void:
	## Xac nga ngua roi mo dan (chi la hinh, khong luu).
	var body := Sprite2D.new()
	Fx.show(body, z.look, "hurt", "walk0", z.tall)
	body.modulate = z.base_tint
	body.flip_h = z.sprite.flip_h
	body.position = z.global_position + Vector2(0, z.lift)
	body.z_index = 2
	add_child(body)
	var fall := body.create_tween()
	fall.tween_property(body, "rotation", (1.0 if body.flip_h else -1.0) * PI / 2.0, 0.3)
	fall.tween_interval(0.5)
	fall.tween_property(body, "modulate:a", 0.0, 0.5)
	fall.tween_callback(body.queue_free)


func _add(c: Chunk, type: String, x: float) -> String:
	drop_serial += 1
	var id := "%s/%d_%d" % [type, Time.get_ticks_usec(), drop_serial]
	var data := {"type": type, "x": x, "y": 0.0}
	c.spawn(id, data)
	world.record(c.index, id, data)
	return id


func _on_slash() -> void:
	Sound.play("slash")
	var reach := 60.0
	if not stats.machete:  # dam tay: tam ngan, cham hon
		reach = 34.0
		player.attack_time = 0.5
	for entry in _all_zombies():
		var z: Zombie = entry[0]
		var dx := (z.global_position.x - player.position.x) * player.facing
		if dx > -20.0 and dx < reach + 20.0 * z.size and absf(z.global_position.y - player.position.y) < 60.0:
			z.hurt(1, player.facing * (22.0 if stats.machete else 10.0))
			Sound.play("hit")
			if z.hp <= 0:
				_kill(entry)


func _on_shot(direction: float, power := 0.0) -> void:
	if not stats.crossbow:
		return
	if stats.bolts <= 0:
		hud.say("Hết tên nỏ.")
		return
	stats.bolts -= 1
	Sound.play("bow")
	var b := Sprite2D.new()
	b.texture = Art.tex("sprites/items/bolt.png")
	b.scale = Vector2(0.22, 0.22)
	b.rotation = PI / 4 if direction > 0 else -PI * 3 / 4
	var from := player.position + Vector2(direction * 30, -50)
	b.position = from + Vector2(0, player.lift)
	b.z_index = 4
	add_child(b)
	b.scale *= 1.0 + power * 0.7
	b.modulate = Color.WHITE.lerp(Color(1.6, 1.3, 0.5), power)
	var slope := 0.0
	if player.position.y < -60.0:
		var aim := get_global_mouse_position() - from
		slope = clampf(aim.y / maxf(absf(aim.x), 1.0), 0.0, 1.5)
	bolts.append({"node": b, "y": from.y, "slope": slope, "dir": direction, "life": 0.9, "dmg": 2 + roundi(power * 4.0),
			"speed": 900.0 + 500.0 * power})


func _update_bolts(delta: float) -> void:
	for b in bolts.duplicate():
		b.node.position.x += b.dir * b.speed * delta
		b.life -= delta
		if b.slope > 0.0:
			b.y += b.slope * b.speed * delta
			if b.y > -20.0:
				b.life = 0.0
		b.node.position.y = b.y + Terrain.at(b.node.position.x)
		for entry in _all_zombies():
			var z: Zombie = entry[0]
			var d := Vector2(b.node.position.x, b.y) - z.global_position
			if absf(d.x) < 24.0 * z.size and d.y > -90.0 * z.size and d.y < 0.0:
				z.hurt(b.dmg, b.dir * (12.0 + 8.0 * (b.dmg - 2)))
				Sound.play("hit")
				if z.hp <= 0:
					_kill(entry)
				b.life = 0.0
				break
		if b.life <= 0.0:
			b.node.queue_free()
			bolts.erase(b)


func _nearby(types: Array, reach: float) -> Array:
	for c in streamer.chunks.values():
		for id in c.things:
			var t: Dictionary = c.things[id]
			if t.data.type in types and absf(t.node.global_position.x - player.position.x) < reach \
					and absf(player.position.y - float(t.data.get("y", 0.0))) < 45.0:
				return [c, id]
	return []


func _update_pickups() -> void:
	var wide := 220.0 if extras.has_mod("trunk") and player.vehicle == "jeep" else 100.0
	var small := 200.0 if stats.dog else 40.0  # cho tha do ve
	var can := _nearby(["jerrycan"], wide if player.vehicle != "" else small)
	if can:
		stats.gas += 2 if extras.has_mod("trunk") else 1
		can[0].forget(can[1])
		world.remove(can[0].index, can[1])
		Sound.play("pickup")
		hud.say("+1 can xăng")
	var found := _nearby(["bolt_drop"], wide if player.vehicle != "" else small)
	if found:
		stats.bolts += 1
		found[0].forget(found[1])
		Sound.play("pickup")
		world.remove(found[0].index, found[1])


func interact() -> void:
	if player.vehicle != "":
		_leave_vehicle()
		return
	if bunker.inside:
		bunker.interact()
		return
	if extras.interact():
		return
	if bunker.interact():
		return
	if bases.interact():
		return
	var found := _nearby(["crate", "medic", "mechanic", "courier"], 70.0)
	if found and found[0].things[found[1]].data.get("open", false):
		found = []
	if not found:
		var crop := _nearby(["crop"], 36.0)
		if crop:
			_tend(crop)
			return
		if _nearby(["pump"], 80.0):
			stats.gas = maxi(stats.gas, 3)
			Sound.play("water", 0.0, 0.6)
			hud.say("Lấy đầy 3 can xăng.")
			return
		if _nearby(["stove", "barrel_fire"], 60.0):
			cooking = not (cooking and hud.menu.visible)
			hud.menu.visible = cooking
			return
		if _nearby(["well"], 60.0):
			stats.water = WATER_MAX
			Sound.play("water")
			hud.say("Đã lấy đầy nước.")
			return
		var tent := _nearby(["tent"], 80.0)
		if tent:
			sleep(tent)
			return
		var near := _nearby(["jeep", "boat"], 180.0)
		if near:
			_board(near)
			return
		var side := water_side(260.0)
		if side != 0 and not _nearby(["boat"], 420.0):
			_build_boat(side)
		return
	var c: Chunk = found[0]
	var t: Dictionary = c.things[found[1]]
	match t.data.type:
		"medic":
			stats.hp = 5
			stats.water = maxi(stats.water, 3)
			hud.say("Cô Mận: \"Ngồi yên, cô băng lại cho. Cầm thêm nước này.\"")
		"mechanic":
			if stats.caps >= 10:
				stats.caps -= 10
				stats.bolts += 8
				hud.say("Lão Đe: \"8 mũi tên, 10 nắp chai.\"")
			else:
				hud.say("Lão Đe: \"Có 10 nắp chai thì quay lại.\"")
		"courier":
			var here := streamer.chunk_of(player.position.x)
			var nc := World.nearest_city(here)
			var explored: int = stats.get("discovered", []).size()
			var notes := int(stats.get("diaries", 0))
			if not nc.is_empty():
				var diff := int(nc.chunk) - here
				var m_dist := int(absf(diff) * World.CHUNK_W / World.PX_PER_M)
				var side := "phía đông" if diff > 0 else "phía tây"
				hud.say("Vy: \"Gần nhất là %s (%d m %s). Đã khám phá %d thành phố, %d nhật ký.\""
						% [nc.info.name, m_dist, side, explored, notes])
			else:
				hud.say("Vy: \"Đường dài 2 triệu km cả hai phía cộng lại. Đã khám phá %d thành phố, %d nhật ký.\""
						% [explored, notes])
		"crate":
			if t.data.get("open", false):
				return
			stats.bolts += 4
			stats.cans += 1
			stats.caps += 5
			stats.scrap += 1
			stats.wood += 2
			stats.seeds += 1
			stats.water += 1
			Sound.play("crate")
			extras.find_gear()
			var data: Dictionary = t.data.duplicate()
			data.open = true
			var id: String = found[1]
			c.forget(id)
			c.spawn(id, data)
			world.record(c.index, id, data)
			hud.say("+4 tên, +1 đồ hộp, +5 nắp chai, +1 phế liệu, +2 gỗ, +1 hạt, +1 nước")


func place_trap() -> void:
	if bunker.inside:
		return
	if player.vehicle != "" or stats.scrap < 1 or not player.is_on_floor() or player.position.y < -20.0:
		return
	var x := player.position.x + player.facing * 50.0
	var i := streamer.chunk_of(x)
	if not streamer.chunks.has(i):
		return
	var c: Chunk = streamer.chunks[i]
	var local := x - streamer.scene_x(i, 0.0)
	stats.scrap -= 1
	_add(c, "trap", local)


func warp(km: float) -> void:
	## Chi de thu nghiem khoang cach xa.
	bunker.leave()
	var chunks_away := int(km * 1000.0 * World.PX_PER_M / World.CHUNK_W)
	var i := mini(streamer.chunk_of(player.position.x) + chunks_away, World.MAX_CHUNK - 1)
	while World.is_water(i):
		i += 1
	if player.vehicle == "boat":
		_park()
	streamer.clear()
	streamer.origin = i
	player.position = Vector2(300, -10)
	player.velocity = Vector2.ZERO
	streamer.update(player.position.x, true)


func _on_rebased(shift: float) -> void:
	player.position.x += shift
	player.get_node("Camera").reset_smoothing()
	for z in raiders:
		z.position.x += shift
	extras.shift(shift)
	bunker.position.x += shift
	for b in bolts:
		b.node.position.x += shift


func save_game() -> void:
	for c in streamer.chunks.values():
		c.snapshot(world)
	world.flush(streamer.chunk_of(player.position.x))
	var wave := []  # zombie cua dot dem, luu theo vi tri so voi manh 0
	for z in raiders:
		if z.position.y > 500.0:
			continue
		wave.append({"x": z.position.x - streamer.scene_x(0, 0.0), "y": z.position.y, "hp": z.hp,
				"speed": z.speed, "look": z.get_meta("look"), "elite": z.elite, "boss": z.boss,
				"hunt": z.get_meta("hunt", false)})
	World.write_json(save_path, {"stats": stats, "origin": streamer.origin,
			"x": player.position.x, "y": -4.0 if bunker.inside else player.position.y, "filter_hp": filter_hp,
			"waves_done": waves_done, "raiders": wave})


func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary:
		push_warning("File luu hong, choi moi")
		return
	stats.merge(data.stats, true)
	if not data.stats.has("looted"):  # ban luu cu da co san vu khi
		stats.merge({"machete": true, "crossbow": true, "axe": true}, true)
	for key in ["hp", "bolts", "cans", "caps", "scrap", "day", "wood", "seeds", "veg", "water", "soup", "stew", "tea", "gas", "shells", "molotovs", "slot", "looted", "nights"]:
		stats[key] = int(stats[key])
	streamer.origin = int(data.origin)
	player.position = Vector2(data.x, data.y)
	filter_hp = int(data.get("filter_hp", FILTER_MAX))
	waves_done = int(data.get("waves_done", 0))
	for r in data.get("raiders", []):
		var z := _raider(r.get("look", "shambler"), Vector2(streamer.scene_x(0, r.x), r.y), r.speed,
				{"elite": r.get("elite", false), "boss": r.get("boss", false)})
		z.set_meta("hunt", r.get("hunt", false))
		z.hp = int(r.hp)
	# file luu kieu cu chi ghi phan thay doi: chuyen sang ban ghi tron manh
	var old: Dictionary = data.get("changes", {})
	for key in old:
		for id in old[key]:
			if old[key][id].get("gone", false):
				world.remove(int(key), id)
			else:
				var things: Dictionary = world.chunk(int(key)).things
				world.record(int(key), id, things.get(id, {}).merged(old[key][id], true))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
