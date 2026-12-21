extends Node
## Chay: godot --headless --path game res://tests/test.tscn

const SAVE := "user://test_save.json"
var failures := 0


func check(ok: bool, what: String) -> void:
	print(("  OK  " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func new_game(load_save: bool) -> Node:
	var m: Node = load("res://main.tscn").instantiate()
	m.save_path = SAVE
	m.autoload_save = load_save
	add_child(m)
	if not load_save:  # cac bai test can do co san
		m.stats.merge({"bolts": 12, "cans": 2, "scrap": 2, "seeds": 4, "water": 3, "gas": 1,
				"molotovs": 1, "machete": true, "crossbow": true, "axe": true, "looted": 9}, true)
		m.streamer.chunks[0].things[find(m, 0, "jeep")].data.fuel = m.FUEL_START
	return m


func find(m: Node, index: int, type: String) -> String:
	for id in m.streamer.chunks[index].things:
		if m.streamer.chunks[index].things[id].data.type == type:
			return id
	return ""


func goto(m: Node, index: int, local_x: float) -> void:
	m.player.position = Vector2(m.streamer.scene_x(index, local_x), -5)
	m.player.velocity = Vector2.ZERO
	await frames(8)


func wipe() -> void:
	DirAccess.remove_absolute(SAVE)
	var folder := SAVE.get_basename() + "_map"
	if DirAccess.dir_exists_absolute(folder):
		for f in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + "/" + f)
		DirAccess.remove_absolute(folder)


func _ready() -> void:
	wipe()
	var m := new_game(false)
	await frames(30)
	check(m.player.is_on_floor(), "nhan vat dung tren dat")
	check(m.streamer.chunks.keys().size() == 3, "nap 3 manh quanh nguoi choi")
	check(World.generate(123456).hash() == World.generate(123456).hash(), "sinh manh tat dinh")
	check(World.MAX_CHUNK * 2 * World.CHUNK_W / World.PX_PER_M / 1000.0 > 1999999.0,
			"ban do dai 2 trieu km")

	# di bo that bang phim
	var start: float = m.player.position.x
	Input.action_press("right")
	await frames(60)
	Input.action_release("right")
	check(m.player.position.x > start + 200.0, "phim di chuyen hoat dong")

	# mo thung, dat bay, giet zombie roi di xa va quay lai
	await goto(m, 1, 100.0)
	m.stats.hp = 5
	var crate := find(m, 1, "crate")
	var crate_x: float = m.streamer.chunks[1].things[crate].data.x
	m.invulnerable = 999.0
	await goto(m, 1, crate_x)
	m.interact()
	check(m.streamer.chunks[1].things[crate].data.get("open", false), "mo duoc thung")
	var zid := find(m, 1, "zombie")
	m._kill([m.streamer.chunks[1].things[zid].node, m.streamer.chunks[1], zid])
	await goto(m, 1, 120.0)
	m.player.facing = 1.0
	m.place_trap()
	var trap := find(m, 1, "trap")
	check(trap != "", "dat duoc bay")
	var caps: int = m.stats.caps

	for i in range(2, 9):
		await goto(m, i, 100.0)
	check(not m.streamer.chunks.has(1), "manh cu da duoc go")
	check(m.streamer.origin != 0, "goc toa do da doi")
	check(absf(m.player.position.x) < World.CHUNK_W * 3.0, "toa do canh van nho")
	check(m.streamer.chunks.size() <= 5, "so manh trong bo nho co gioi han")
	for i in range(7, 0, -1):
		await goto(m, i, 100.0)
	var c: Chunk = m.streamer.chunks[1]
	check(c.things[crate].data.get("open", false), "quay lai thung van mo")
	check(not c.things.has(zid), "zombie da chet khong song lai")
	check(c.things.has(trap), "bay van con")
	await goto(m, 1, crate_x)
	m.interact()
	check(m.stats.caps == caps, "thung da mo khong cho do lan nua")

	# zombie buoc qua mep manh
	var mover := find(m, 2, "zombie")
	m.streamer.chunks[2].things[mover].node.position = Vector2(-20, -5)
	await frames(3)
	check(m.streamer.chunks[1].things.has(mover) and not m.streamer.chunks[2].things.has(mover),
			"zombie chuyen manh")
	check(not m.world.entities(2).has(mover), "khong nhan doi zombie")

	# luu va mo lai
	m.save_game()
	m.queue_free()
	await frames(3)
	m = new_game(true)
	await frames(10)
	check(m.streamer.chunks[1].things[crate].data.get("open", false), "tai lai: thung van mo")
	check(m.streamer.chunks[1].things.has(trap), "tai lai: bay van con")
	check(not m.streamer.chunks[1].things.has(zid), "tai lai: zombie van chet")

	# o rat xa
	m.invulnerable = 999.0
	m.warp(900000.0)
	await frames(30)
	check(m.streamer.logical_x(m.player.position.x) / World.PX_PER_M / 1000.0 > 899000.0,
			"toi duoc 900000 km")
	check(m.player.is_on_floor() and absf(m.player.position.x) < 8000.0, "o xa van dung vung")

	# dem, dot zombie, sang hom sau
	m.die("thu")
	await frames(5)
	m.invulnerable = 9999.0
	m.stats.clock = m.DAY_LENGTH + 3.0
	await frames(5)
	check(m.raiders.size() > 0, "dem co dot zombie")
	m.stats.clock = m.DAY_LENGTH + m.NIGHT_LENGTH
	await frames(3)
	check(m.stats.day >= 2 and m.raiders.is_empty(), "qua dem sang ngay moi")

	# vung da di qua: doc lai tu file, khong sinh lai
	m.save_game()
	var w := World.new()
	w.dir = m.world.dir
	check(FileAccess.file_exists(w.dir + "/r0.json"), "co file vung")
	var kept: Dictionary = w.chunk(5)
	kept.platforms = []
	w._mark(5)
	w.flush(5)
	var again := World.new()
	again.dir = w.dir
	check(again.chunk(5).platforms.is_empty(), "manh da di qua lay tu file luu")
	for i in [1, 4, 8]:
		check(FileAccess.get_file_as_string(w.dir + "/r0.json").contains('"%d":' % i),
				"manh %d da duoc luu" % i)

	# dem dang do duoc luu
	m.die("thu")
	await frames(5)
	m.invulnerable = 9999.0
	m.stats.clock = m.DAY_LENGTH + 3.0
	await frames(5)
	m.filter_hp = 17
	var count: int = m.raiders.size()
	m.save_game()
	m.queue_free()
	await frames(3)
	m = new_game(true)
	check(m.filter_hp == 17 and m.raiders.size() == count and count > 0, "tai lai giua dem")

	await travel(m)
	await farming(get_child(get_child_count() - 1))
	await building(get_child(get_child_count() - 1))
	await cooking(get_child(get_child_count() - 1))
	await mobs(get_child(get_child_count() - 1))
	await outpost(get_child(get_child_count() - 1))
	await controls(get_child(get_child_count() - 1))
	await fuel(get_child(get_child_count() - 1))
	await features(get_child(get_child_count() - 1))
	await bare_start()
	await durability()
	await places()
	await stations()
	await blood_moon()
	await npc_and_city()
	await bases_and_maps()
	wipe()
	var g := new_game(false)
	await frames(5)
	g.invulnerable = 99999.0
	var haven := 4
	while not World.safe_roll(haven) or World.safe_roll(haven - 1) or World.safe_roll(haven + 1):
		haven += 1
	g.streamer.clear()
	g.streamer.origin = haven
	g.player.position = Vector2(1280, -10)
	g.streamer.update(1280.0, true)
	await frames(10)
	check(g.streamer.chunks[haven].totems.size() == 2, "khu an toan co totem hai dau")
	var foe: Zombie = g._raider("runner", Vector2(-120, -5), 120.0)
	foe.set_meta("hunt", true)
	foe.hp = 999
	await frames(120)
	check(is_instance_valid(foe) and g.streamer.chunk_of(foe.position.x) != haven, "quai khong vuot duoc totem")
	check(g.look.on and g.look.grade_layer.visible, "mac dinh do hoa dien anh")
	g.pause.toggle()
	g.pause.style.pressed.emit()
	check(not g.look.on and not g.stats.cinematic and not g.look.haze_layer.visible, "tat duoc")
	g.pause.toggle()
	wipe()
	var last := get_child(get_child_count() - 1)
	await frames(40)
	check(Sound.inst.track != "" and last.sound.engine != null, "co nhac nen")
	for name_ in ["slash", "bow", "gun", "hit", "hurt", "die", "growl", "roar", "pickup", "crate", "build",
			"plant", "water", "eat", "cook", "jump", "step", "car", "alert", "morning",
			"gameover", "engine", "music_city", "music_forest", "music_sea", "music_snow",
			"music_industrial", "music_desert", "music_night", "music_boss"]:
		if not ResourceLoader.exists("res://audio/%s.wav" % name_):
			check(false, "thieu am thanh " + name_)

	wipe()
	print("FAILURES: %d" % failures)
	get_tree().quit(1 if failures else 0)


func travel(old: Node) -> void:
	old.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	await frames(5)

	var seen := {}
	for i in range(-260, 260, 10):
		seen[World.zone_of(i)] = true
	check(seen.size() == 6, "co 6 zone khac nhau")
	for z in World.ZONES:
		check(Art.zone_set(z, "struct").size() >= 7 and Art.zone_set(z, "detail").size() >= 12,
				"zone %s du asset" % z)

	for look in ["shambler", "walker", "runner", "spitter", "riot"]:
		check(Fx.height(look, "walk0") > 50.0 and Fx.frame(look, "attack") != null, "khung " + look)
	Input.action_press("slash")
	await frames(3)
	Input.action_release("slash")
	check(m.player.pose.begins_with("act:slash"), "animation chem")
	await frames(30)
	Input.action_press("right")
	await frames(8)
	check(m.player.pose.begins_with("run:"), "animation chay")
	Input.action_release("right")
	await frames(5)

	# len xe o tram, lai, phong qua ho, xuong
	m.player.position = Vector2(1800, -2)
	await frames(3)
	m.interact()
	check(m.player.vehicle == "jeep", "len duoc xe")
	var hp: int = m.stats.hp
	Input.action_press("right")
	await frames(600)
	Input.action_release("right")
	var far: int = m.streamer.chunk_of(m.player.position.x)
	check(far >= 3, "lai xe di xa (manh %d)" % far)
	await frames(300)
	check(m.stats.hp == hp and m.player.position.y < 10.0, "lai xe tren doi an toan")
	var peak := 0.0
	var step := 0.0
	for n in 4000:
		var a := Terrain.h(World.CHUNK_W * 8.0 + n * 8.0)
		peak = minf(peak, a)
		step = maxf(step, absf(a - Terrain.h(World.CHUNK_W * 8.0 + n * 8.0 + 8.0)))
	check(peak < -60.0 and step < 6.0, "co doi, lien mach, khong co vach")
	check(Terrain.h(600.0) == 0.0, "tram 9 bang phang")
	m.interact()
	check(m.player.vehicle == "" and m.stats.car_at != null, "xuong xe")
	var parked: int = m.streamer.chunk_of(m.player.position.x)
	m.save_game()
	var jeeps := 0
	for t in m.world.chunk(parked).things.values():
		jeeps += 1 if t.type == "jeep" else 0
	check(jeeps >= 1, "xe do lai duoc luu")
	check(m.stats.visited.size() == 1 and m.stats.visited[0][1] >= far, "mini map ghi doan da di")

	# bien: khong di bo qua, dong thuyen, cheo sang
	var first := 0
	while not World.is_water(first):
		first += 1
	m.streamer.clear()
	m.streamer.origin = first - 1
	m.player.position = Vector2(World.CHUNK_W - 300.0, -5)
	m.streamer.update(m.player.position.x, true)
	await frames(5)
	Input.action_press("right")
	await frames(120)
	Input.action_release("right")
	check(not m.water_at(m.player.position.x), "bien chan nguoi di bo")
	m.stats.wood = 0
	m.interact()
	check(m.player.vehicle == "" and m.stats.boat_at == null, "thieu go thi khong dong duoc")
	m.stats.wood = 6
	m.stats.scrap = 4
	m.interact()
	check(m.stats.boat_at != null and m.stats.wood == 0, "dong duoc thuyen")
	await frames(2)
	m.interact()
	check(m.player.vehicle == "boat", "len thuyen")
	var last := first
	while World.is_water(last + 1):
		last += 1
	Input.action_press("right")
	for n in 9000:
		await get_tree().physics_frame
		if m.streamer.chunk_of(m.player.position.x + 120.0) > last:
			break
	await frames(30)
	Input.action_release("right")
	check(m.streamer.chunk_of(m.player.position.x) == last, "cheo den bo ben kia, khong len can")
	await frames(60)
	m.interact()
	check(m.player.vehicle == "" and not m.water_at(m.player.position.x), "len bo")
	await frames(10)
	check(m.player.is_on_floor(), "dung tren dat ben kia")


func farming(old: Node) -> void:
	old.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	m.player.position = Vector2(600, -5)
	await frames(10)
	m.farm()
	check(find(m, 0, "crop") == "" and m.stats.seeds == 4, "ngoai khu an toan khong trong duoc")

	var safe := 4
	while not World.safe_roll(safe):
		safe += 1
	var clear := true
	for d in range(-2, 3):
		for e in World.generate(safe + d).entities.values():
			clear = clear and e.type != "zombie"
	check(clear, "quanh khu an toan khong co zombie")
	m.streamer.clear()
	m.streamer.origin = safe
	m.player.position = Vector2(1850, -5)
	m.streamer.update(m.player.position.x, true)
	await frames(10)
	m.farm()
	var first := find(m, safe, "crop")
	check(first != "" and m.stats.seeds == 3, "gieo duoc trong khu an toan")
	m._wet(m.streamer.chunks[safe], first)
	check(m.streamer.chunks[safe].things[first].data.wet, "tuoi duoc cay")
	m.stats.age += m.GROW_TIME
	await frames(40)
	m.interact()
	check(m.stats.veg == 2 and not m.streamer.chunks[safe].things.has(first), "thu hoach duoc rau")
	m.stats.hp = 3
	m.eat()
	check(m.stats.hp == 4 and m.stats.veg == 1, "an rau hoi mau")
	m.farm()
	var planted := find(m, safe, "crop")
	m.save_game()
	m.queue_free()
	await frames(3)
	m = new_game(true)
	await frames(10)
	check(m.streamer.chunks[safe].things.has(planted), "tai lai: cay van con")


func building(old: Node) -> void:
	old.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	m.player.position = Vector2(400, -5)
	await frames(10)
	m.stats.wood = 0
	m.build(0)
	check(find(m, 0, "fence") == "", "thieu go khong xay duoc")
	m.stats.wood = 30
	m.stats.scrap = 20
	m.build(0)
	var fence := find(m, 0, "fence")
	check(fence != "" and m.stats.wood == 27, "dung hang rao")
	var z: Zombie = m._raider("shambler", Vector2(250, -5), 60.0)
	m.player.position = Vector2(800, -5)
	await frames(240)
	check(z.position.x < 400.0 and m.streamer.chunks[0].things[fence].data.hp < 10, "rao chan zombie")
	m.player.position = Vector2(650, -5)
	await frames(10)
	m.build(3)
	check(find(m, 0, "tower") != "", "dung thap no")
	await frames(300)
	check(not is_instance_valid(z), "thap no ban chet zombie")
	m.player.position = Vector2(900, -5)
	await frames(10)
	m.build(5)
	m._place(m.streamer.chunks[0], "crop", 960.0)
	await frames(40)
	var crop := find(m, 0, "crop")
	check(crop != "" and m.streamer.chunks[0].things[crop].data.get("wet", false), "gieng tu tuoi")
	m.player.position = Vector2(2000, -5)
	await frames(10)
	m.build(4)
	m.stats.hp = 2
	m.interact()
	check(m.stats.hp == 5 and m.stats.home != null, "ngu trong leu")
	m.die("test")
	await frames(10)
	check(absf(m.player.position.x - 2000.0) < 60.0, "hoi sinh o leu")
	m.stats.wood = 40
	m.stats.scrap = 40
	var spot := 1100.0
	for n in [1, 2, 6, 7, 8]:
		m.player.position = Vector2(spot, -5)
		await frames(8)
		m.build(n)
		check(find(m, 0, m.BUILDS[n].type) != "", "xay " + m.BUILDS[n].type)
		spot += 130.0
	var foe: Zombie = m._raider("shambler", Vector2(1300, -5), 0.0)
	await frames(90)
	check(not is_instance_valid(foe), "sung tu dong ban ha zombie")
	m.save_game()
	m.queue_free()
	await frames(3)
	m = new_game(true)
	await frames(10)
	check(find(m, 0, "tower") != "" and find(m, 0, "tent") != "", "tai lai: cong trinh van con")


func cooking(old: Node) -> void:
	old.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	await frames(30)
	check(m.stats.food < 100.0 and m.stats.water_level < m.stats.food, "doi va khat tang dan")
	m.stats.water_level = 30.0
	m.drink()
	check(m.stats.water_level == 70.0 and m.stats.water == 2, "uong nuoc")
	m.stats.veg = 4
	m.player.position = Vector2(1460, -5)
	await frames(10)
	m.interact()
	check(m.cooking and m.hud.menu.visible, "mo menu nau an canh thung lua")
	m.cook(1)
	m.cook(0)
	check(m.stats.stew == 1 and m.stats.soup == 1 and m.stats.cans == 1 and m.stats.water == 1,
			"nau duoc mon")
	m.stats.hp = 1
	m.stats.food = 10.0
	m.eat()
	check(m.stats.stew == 0 and m.stats.hp == 4 and m.stats.food == 90.0, "an mon ham hoi mau")
	m.stats.food = 0.0
	m.starve = m.STARVE_EVERY
	await frames(2)
	check(m.stats.hp == 3, "doi lau thi mat tim")
	m.save_game()
	m.queue_free()
	await frames(3)
	m = new_game(true)
	await frames(5)
	check(m.stats.soup == 1 and m.stats.food < 1.0, "tai lai: giu mon an va do doi")


func mobs(old: Node) -> void:
	old.queue_free()
	await frames(3)
	wipe()
	var quiet := 4
	while World.danger(quiet) != 0 or World.is_water(quiet) or World.near_safe(quiet):
		quiet += 1
	var looks := []
	for e in World.generate(quiet).entities.values():
		if e.type == "zombie":
			looks.append(e.look)
	check(looks.size() > 0 and looks.all(func(l): return l in World.BEASTS), "khu vang chi co thu")
	var lair := 4
	while not World.has_boss(lair):
		lair += 1
	var found: Array = World.generate(lair).entities.values()
	check(found.any(func(e): return e.get("boss", false)) and found.any(func(e): return e.get("elite", false)),
			"khu thanh pho dong co trum va tinh anh")
	var m := new_game(false)
	m.invulnerable = 99999.0
	await frames(5)
	m.streamer.clear()
	m.streamer.origin = lair
	m.player.position = Vector2(100, -5)
	m.streamer.update(m.player.position.x, true)
	await frames(10)
	var id := "%d/boss" % lair
	var boss: Zombie = m.streamer.chunks[lair].things[id].node
	check(boss.boss and boss.hp == 40 and boss.tall > 150.0, "trum to va trau")
	var scrap: int = m.stats.scrap
	boss.hurt(10, 0.0)
	m.save_game()
	m.queue_free()
	await frames(3)
	m = new_game(true)
	await frames(10)
	boss = m.streamer.chunks[lair].things[id].node
	check(boss.hp == 30 and boss.max_hp == 40, "tai lai: trum giu mau")
	boss.hurt(30, 0.0)
	m._kill([boss, m.streamer.chunks[lair], id])
	check(m.stats.scrap == scrap + 15 and not m.streamer.chunks[lair].things.has(id), "ha trum nhan do")


func outpost(old: Node) -> void:
	old.queue_free()
	await frames(3)
	wipe()
	var safe := 4
	while not World.safe_roll(safe) or World.safe_roll(safe - 1):
		safe += 1
	var m := new_game(false)
	await frames(5)
	m.streamer.clear()
	m.streamer.origin = safe
	m.player.position = Vector2(60, -5)
	m.streamer.update(m.player.position.x, true)
	await frames(10)
	check(m.world.is_safe(safe) and find(m, safe, "guard") != "" and find(m, safe, "gturret") != ""
			, "khu an toan co linh va sung")
	var z: Zombie = m._raider("shambler", Vector2(-60, -5), 80.0)
	z.hp = 9999
	var hp: int = m.stats.hp
	await frames(200)
	check(z.position.x < 0.0 and m.stats.hp == hp, "zombie khong vao duoc khu an toan")
	check(z.hp < 9999, "linh va sung ban zombie ngoai cong")


func tap(action: String, hold: int) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)
	await frames(3)


func controls(old: Node) -> void:
	old.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	m.player.position = Vector2(600, -5)
	await frames(30)
	var click := InputMap.action_get_events("attack")
	check(click.size() == 1 and click[0].button_index == MOUSE_BUTTON_LEFT, "chuot trai la tan cong")
	await tap("build2", 2)
	check(m.stats.slot == 1, "phim so doi do")
	var bolts: int = m.stats.bolts
	await tap("attack", 3)
	check(m.stats.bolts == bolts - 1 and m.bolts.size() == 1 and m.bolts[0].dmg == 2, "bam la ban nhe")
	await frames(70)
	Input.action_press("attack")
	await frames(70)
	check(m.stats.bolts == bolts - 1 and m.player.bar.visible, "giu chuot thi gong, chua ban")
	Input.action_release("attack")
	await frames(3)
	check(m.bolts.size() == 1 and m.bolts[0].dmg == 6 and not m.player.bar.visible, "gong day dame to hon")
	await tap("build1", 2)
	await frames(30)
	Input.action_press("attack")
	await frames(3)
	check(m.player.pose.begins_with("act:slash"), "o 1 chem")
	Input.action_release("attack")
	m.hud.menu.visible = true
	await tap("build4", 2)
	check(m.stats.slot == 0, "dang mo bang xay thi phim so khong doi do")
	m.hud.menu.visible = false
	await frames(30)
	Input.action_press("dash")
	await frames(2)
	Input.action_release("dash")
	check(m.player.dash_time > 0.0, "luot")


func fuel(old: Node) -> void:
	old.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	m.player.position = Vector2(1800, -2)
	await frames(10)
	m.interact()
	check(m.player.vehicle == "jeep" and m.stats.fuel == m.FUEL_START, "xe co san xang")
	Input.action_press("right")
	await frames(120)
	check(m.stats.fuel < m.FUEL_START, "chay ton xang")
	m.stats.fuel = 0.0
	await frames(400)
	check(absf(m.player.velocity.x) < 1.0, "het xang thi dung")
	Input.action_release("right")
	m.stats.gas = 1
	m.refuel()
	check(m.stats.fuel == m.CAN_FUEL and m.stats.gas == 0, "do can xang")
	await frames(3)
	m.interact()
	var at: int = m.streamer.chunk_of(m.player.position.x)
	var parked := find(m, at, "jeep")
	check(m.streamer.chunks[at].things[parked].data.fuel == m.CAN_FUEL, "xe do giu nguyen xang")
	m.stats.gas = 0
	m.player.position.x += 300.0
	await frames(5)
	m._add(m.streamer.chunks[m.streamer.chunk_of(m.player.position.x)], "jerrycan",
			m.player.position.x - m.streamer.scene_x(m.streamer.chunk_of(m.player.position.x), 0.0))
	await frames(5)
	check(m.stats.gas == 1, "nhat duoc can xang")
	var city := 0
	var wild := 0
	for i in range(4, 1500):
		var has: bool = World.generate(i).entities.has("%d/fuel" % i)
		if World.zone_of(i) == "city":
			city += int(has)
		elif World.zone_of(i) == "forest":
			wild += int(has)
	check(city > wild * 3 and city > 0, "xang nhieu o khu dan cu")


func features(old: Node) -> void:
	old.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	var x: Extras = m.extras
	m.invulnerable = 99999.0
	await frames(5)
	for type in ["house", "pup", "trader", "bench"]:
		check(find(m, 0, type) != "", "tram co " + type)
	# cho
	await goto(m, 0, 520.0)
	m.interact()
	check(m.stats.dog and m.stats.cans == 1, "nhan nuoi cho")
	var foe: Zombie = m._raider("shambler", Vector2(560, -5), 0.0)
	var hp := foe.hp
	await frames(100)
	check(not is_instance_valid(foe) or foe.hp < hp, "cho can zombie")
	# thuong nhan va ban che tao
	await goto(m, 0, 2100.0)
	m.interact()
	m.stats.caps = 100
	x.choose(5)
	check(x.menu == "trader" and m.stats.shotgun and m.stats.caps == 20, "mua sung")
	x.close()
	await goto(m, 0, 2350.0)
	m.interact()
	m.stats.scrap = 40
	m.stats.wood = 20
	for n in [1, 2, 3, 4]:
		x.choose(n)
	check(m.stats.mods.size() == 4 and Chunk.modded, "do xe du 4 mon")
	x.close()
	# luc nha
	await goto(m, 0, 300.0)
	m.interact()
	check(x.menu == "house" and x.interior.visible, "vao nha")
	var cans: int = m.stats.cans
	x.search(1, 0.9)
	x.search(1, 0.9)
	check(m.stats.cans == cans + 2, "moi cho luc mot lan")
	x.search(0, 0.0)
	check(x.menu == "" and m.raiders.size() >= 2, "bi zombie phuc kich")
	for z in m.raiders:
		z.queue_free()
	m.raiders.clear()
	# vu khi
	await goto(m, 0, 900.0)
	m.player.facing = 1.0
	await frames(70)
	var a: Zombie = m._raider("shambler", Vector2(m.player.position.x + 90.0, -5), 0.0)
	await frames(2)
	x.use(7)
	await frames(2)
	check(not is_instance_valid(a), "sung hoa cai ha zombie")
	await frames(60)
	var b: Zombie = m._raider("shambler", Vector2(m.player.position.x + 220.0, -5), 0.0)
	x.use(8)
	await frames(150)
	check(not is_instance_valid(b) and m.stats.molotovs == 0, "bom xang dot zombie")
	await tap("build7", 2)
	check(m.stats.slot == 6, "doi sang riu")
	# nguoi song sot
	await goto(m, 0, 1100.0)
	m._add(m.streamer.chunks[0], "survivor", 1100.0)
	m.interact()
	check(m.stats.followers.size() == 1, "cuu duoc nguoi")
	await frames(5)
	x.settle()
	check(m.stats.followers.is_empty() and find(m, 0, "resident") != "", "nguoi o lai tram")
	# thoi tiet
	await goto(m, 1, 1280.0)
	m.stats.hp = 5
	x.start_storm()
	x.storm_hurt = Extras.STORM_HURT
	var open := not x.sheltered()
	await frames(2)
	check(not open or m.stats.hp == 4, "bao ngoai troi thi mat tim")
	x.storm_left = 0.01
	await frames(3)
	# radio
	x.start_mission()
	var target := int(m.stats.mission.chunk)
	check(x.marks().size() == 1, "co vach SOS")
	await goto(m, target, 1280.0)
	await frames(5)
	check(m.stats.mission.spawned, "den noi thi co muc tieu")
	var caps: int = m.stats.caps
	m.interact()
	check(m.stats.mission == null and m.stats.caps == caps + 30, "xong nhiem vu")
	# luu va menu
	m.save_game()
	check(Menu.summary(SAVE).begins_with("ngày"), "menu doc duoc ban luu")
	m.queue_free()
	await frames(3)
	m = new_game(true)
	await frames(10)
	check(m.stats.dog and m.stats.shotgun and m.stats.mods.size() == 4, "tai lai: giu do xe, cho, sung")
	m.pause.toggle()
	check(get_tree().paused, "esc tam dung")
	m.pause.toggle()
	Menu.backup(SAVE)
	check(Menu.summary(SAVE) == "", "choi moi thi cat ban cu")
	var folder := SAVE.get_base_dir()
	for f in DirAccess.get_files_at(folder):
		if f.begins_with(SAVE.get_file().get_basename() + "_cu_"):
			DirAccess.remove_absolute(folder.path_join(f))
	for d in DirAccess.get_directories_at(folder):
		if d.begins_with(SAVE.get_file().get_basename() + "_cu_"):
			for f in DirAccess.get_files_at(folder.path_join(d)):
				DirAccess.remove_absolute(folder.path_join(d).path_join(f))
			DirAccess.remove_absolute(folder.path_join(d))


func bare_start() -> void:
	for c in get_children():
		c.queue_free()
	await frames(3)
	wipe()
	var m: Node = load("res://main.tscn").instantiate()
	m.save_path = SAVE
	m.autoload_save = false
	add_child(m)
	m.invulnerable = 99999.0
	await frames(30)
	var carried := 0
	for key in ["bolts", "cans", "scrap", "seeds", "water", "gas", "molotovs", "wood", "caps"]:
		carried += int(m.stats[key])
	check(carried == 0 and range(9).all(func(n): return not m.owned(n)), "choi moi: tay trang")
	check(not m.hud.slot_parts[0][0].visible, "o do trong thi an")
	check(m.streamer.chunks[0].things[find(m, 0, "jeep")].data.fuel == 0.0, "xe tram het xang")
	m.player.facing = 1.0
	var z: Zombie = m._raider("shambler", Vector2(m.player.position.x + 30.0, -5), 0.0)
	var hp := z.hp
	await frames(5)
	m.player.facing = 1.0
	m.player.do_slash()
	await frames(3)
	check(z.hp < hp, "tay khong van dam duoc")
	m.extras.find_gear()
	await frames(2)
	check(m.owned(0) and m.hud.slot_parts[0][0].visible and not m.owned(1), "thung dau co rua")
	m.extras.find_gear()
	check(m.owned(1) and m.stats.bolts == 8, "thung sau co no")
	wipe()


func durability() -> void:
	for c in get_children():
		c.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	await frames(5)
	m.player.position = Vector2(1800, -2)
	await frames(10)
	m.interact()
	check(m.player.vehicle == "jeep" and m.stats.car_hp == 100.0, "xe moi day do ben")
	m._wear(30.0)
	check(m.stats.car_hp == 70.0, "va cham lam hu xe")
	m.stats.scrap = 3
	m.repair()
	check(m.stats.car_hp == 100.0 and m.stats.scrap == 0, "sua xe ton phe lieu")
	m._wear(200.0)
	await frames(3)
	check(m.stats.car_hp == 0.0 and m.player.dry, "xe hong thi khong chay")
	m.interact()
	var at: int = m.streamer.chunk_of(m.player.position.x)
	check(m.streamer.chunks[at].things[find(m, at, "jeep")].data.hp == 0.0, "xe do giu nguyen do hong")
	wipe()


func places() -> void:
	for c in get_children():
		c.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	await frames(5)
	await goto(m, -1, 1200.0)
	await frames(20)
	for n in 3:
		Input.action_press("jump")
		await frames(16)
		Input.action_release("jump")
		await frames(4)
		Input.action_press("jump")
		await frames(4)
		Input.action_release("jump")
		await frames(50)
		if m.player.position.y < -300.0:
			break
	check(absf(m.player.position.y + 349.0) < 8.0, "leo len dinh choi: %d" % m.player.position.y)
	var caps: int = m.stats.caps
	m.interact()
	check(m.stats.caps > caps, "mo thung tren choi")
	await goto(m, 1, 1300.0)
	await frames(10)
	check(m._prompt() == "E  Xuống hầm", "thay mieng ham")
	m.bunker.enter(0.0)
	await frames(20)
	check(m.bunker.inside and absf(m.player.position.y - Bunker.DEPTH) < 10.0, "dung tren san ham")
	check(m.raiders.size() == 2 and m.raiders[0].position.y > 1400.0, "zombie trong ham")
	check(m.extras.sheltered(), "ham tru bao")
	m.save_game()
	check(JSON.parse_string(FileAccess.get_file_as_string(SAVE)).y < 0.0, "luu trong ham thi len mat dat")
	m.player.position.x = m.bunker.position.x + 352.0
	await frames(3)
	var cans: int = m.stats.cans
	m.interact()
	check(m.stats.cans == cans + 3 and m.bunker._spot() < 0, "luc ke do mot lan")
	m.player.position.x = m.bunker.position.x + Bunker.LADDER
	await frames(3)
	m.interact()
	check(not m.bunker.inside and m.player.position.y > -40.0 and m.raiders.is_empty(), "leo len khoi ham")
	wipe()


func stations() -> void:
	for c in get_children():
		c.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	await frames(5)
	check(m.stats.checkpoints == [0] and m.extras.destinations().is_empty(), "moi choi chi co tram 9")
	var far := 5
	while World.checkpoint(far) < 0.0:
		far += 5
	await goto(m, 1, 1000.0)
	m.streamer.clear()
	m.streamer.origin = far
	m.player.position = Vector2(World.checkpoint(far), -10)
	m.streamer.update(m.player.position.x, true)
	await frames(10)
	check(m.stats.checkpoints.has(far) and m.stats.respawn == far, "toi noi thi thap tram")
	m.interact()
	check(m.extras.menu == "travel" and m.extras.destinations() == [0], "mo bang dich chuyen")
	m.extras.choose(0)
	await frames(10)
	check(m.streamer.chunk_of(m.player.position.x) == 0 and m.player.is_on_floor(), "ve tram 9")
	m.teleport(far)
	await frames(10)
	check(m.streamer.chunk_of(m.player.position.x) == far, "dich chuyen di")
	await goto(m, far, 1800.0)
	m.invulnerable = 0.0
	m.die("Thu.")
	await frames(10)
	check(m.streamer.chunk_of(m.player.position.x) == far, "guc thi tinh lai o tram")
	m.stats.clock = m.DAY_LENGTH + 1.0
	m.teleport(0)
	check(m.streamer.chunk_of(m.player.position.x) == far, "ban dem khong dich chuyen")
	m.save_game()
	m.queue_free()
	await frames(3)
	m = new_game(true)
	await frames(10)
	check(Chunk.lit.has(far) and m.extras.destinations().size() == 1, "tai lai giu cac tram")
	var z: Zombie = m._raider("shambler", Vector2(m.player.position.x + 200.0, -5), 0.0)
	z.target = null
	await frames(5)
	var x := z.position.x
	z.hurt(1, 30.0)
	await frames(30)
	check(z.position.x > x + 10.0 and Engine.time_scale == 1.0, "zombie vang ra, het dung hinh")
	wipe()


func blood_moon() -> void:
	for c in get_children():
		c.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	await frames(5)
	check(not m.blood.tonight(), "dem dau binh thuong")
	m._morning(true)
	check(m.stats.nights == 1 and m.blood.tonight(), "dem thu hai trang mau")
	await goto(m, 3, 1280.0)
	m.stats.clock = m.DAY_LENGTH + 3.0
	await frames(10)
	check(m.blood.sky.visible and m.raiders.size() == 4, "xa tram van bi san: %d" % m.raiders.size())
	m.stats.clock = m.DAY_LENGTH + 2.0 + 2 * BloodMoon.GAP
	await frames(30)
	check(m.raiders.any(func(z): return z.boss and z.max_hp == 40), "co trum")
	m.save_game()
	m.queue_free()
	await frames(3)
	m = new_game(true)
	m.invulnerable = 99999.0
	await frames(10)
	check(m.raiders.any(func(z): return z.boss), "tai lai giu trum")
	var caps: int = m.stats.caps
	m.stats.clock = m.DAY_LENGTH + m.NIGHT_LENGTH
	await frames(5)
	check(m.stats.caps == caps + 100 and m.stats.nights == 2 and m.raiders.is_empty(), "song sot duoc thuong")
	check(not m.blood.tonight(), "dem sau tro lai binh thuong")
	wipe()


func npc_and_city() -> void:
	for c in get_children():
		c.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	await frames(10)

	# 1. Nhip do game cham lai
	check(m.DAY_LENGTH >= 200.0 and m.FOOD_DRAIN < 0.15 and Player.SPEED < 280.0,
			"nhip do game cham hon de kham pha")

	# 2. Nong dan o dat nhiem doc (tram 9) khong trong moi
	m.stats.followers = [0]
	m.player.position = Vector2(900.0, -5)
	m.extras.settle()
	await frames(120)
	check(find(m, 0, "crop") == "", "nong dan khong trong cay tren dat nhiem doc")

	# 3. Lao De (mechanic) tu sua may loc khi hu
	m.filter_hp = 20
	await frames(360)
	check(m.filter_hp > 20, "lao de tu di sua may loc khi")

	# 4. Nong dan o khu an toan (dat sach) tu gieo hat va thu hoach
	var safe := 4
	while not World.safe_roll(safe):
		safe += 1
	m.streamer.clear()
	m.streamer.origin = safe
	m.player.position = Vector2(1400.0, -5)
	m.streamer.update(m.player.position.x, true)
	await frames(10)
	m.stats.seeds = 3
	m.stats.followers = [0]
	m.extras.settle()
	await frames(180)
	var crop_id := find(m, safe, "crop")
	check(crop_id != "" and m.stats.seeds < 3, "nong dan tu trong cay tren dat sach")
	# Nong dan tu thu hoach khi cay chin
	var veg_before: int = m.stats.veg
	m.stats.age += m.GROW_TIME + 10.0
	await frames(180)
	check(m.stats.veg >= veg_before + 2, "nong dan tu thu hoach rau")

	# 5. Linh gac tu sua hang rao hong
	m.player.position = Vector2(1850.0, -5)
	await frames(5)
	m.stats.wood = 20
	m.stats.scrap = 10
	m.build(0)
	var fid := find(m, safe, "fence")
	check(fid != "", "xay duoc hang rao de test linh gac")
	m.streamer.chunks[safe].things[fid].data.hp = 4
	m.stats.followers = [1]
	m.extras.settle()
	await frames(260)
	check(int(m.streamer.chunks[safe].things[fid].data.hp) > 4, "linh gac tu sua hang rao")

	# 6. Dau bep tu nau canh
	m.stats.followers = [2]
	m.extras.settle()
	var soup_before: int = m.stats.soup
	m.stats.age += 130.0
	await frames(30)
	check(m.stats.soup > soup_before, "dau bep tu nau canh")

	# 7. Thanh pho lon & kham pha (manh 9, 10, 11)
	var ci := World.city_info(10)
	check(not ci.is_empty() and int(ci.part) == 1 and Terrain.flat(10), "co thanh pho lon bang phang")
	var caps_before: int = m.stats.caps
	m.streamer.clear()
	m.streamer.origin = 10
	m.player.position = Vector2(760.0, -5)
	m.streamer.update(m.player.position.x, true)
	await frames(10)
	check(m.stats.discovered.size() >= 1 and m.stats.caps >= caps_before + 15,
			"kham pha thanh pho duoc thuong nap chai")
	check(find(m, 10, "hospital") != "" and find(m, 10, "market") != "" and find(m, 10, "diary") != "",
			"thanh pho co benh vien, sieu thi, nhat ky")
	check(m.hud.map.marks.any(func(mk): return mk[3] == "city"), "mini map hien bieu tuong thanh pho")

	# Vao benh vien luc tu thuoc
	m.stats.hp = 2
	m.interact()
	check(m.extras.menu == "house" and m.extras.interior.visible, "vao duoc benh vien")
	m.extras.search(0, 1.0)
	check(m.stats.hp == 5 and m.stats.tea >= 1, "luc benh vien hoi mau va nhan tra")
	m.extras.close()

	# Doc nhat ky sinh ton
	var did := find(m, 10, "diary")
	m.player.position = Vector2(float(m.streamer.chunks[10].things[did].data.x), -5)
	await frames(5)
	var d_before: int = m.stats.diaries
	m.interact()
	check(m.stats.diaries == d_before + 1 and find(m, 10, "diary") == "", "doc duoc nhat ky sinh ton")

	# Tram xang o cua ngo thanh pho (manh 9)
	await goto(m, 9, 920.0)
	check(find(m, 9, "gas_station") != "", "cua ngo thanh pho co tram xang")
	var gas_before: int = m.stats.gas
	m.stats.scrap = 5
	m.interact()
	m.extras.search(2, 1.0)
	check(m.stats.gas >= gas_before + 2, "luc tram xang duoc can xang")
	m.extras.close()
	wipe()


func bases_and_maps() -> void:
	for c in get_children():
		c.queue_free()
	await frames(3)
	wipe()
	var m := new_game(false)
	m.invulnerable = 99999.0
	await frames(5)

	# 1. Chiem cu vung bat ky lam Can cu (phim C): bi chan khi con zombie, thanh cong khi da don sach
	var target := 1
	while World.is_water(target) or m.world.is_safe(target) or not World.city_info(target).is_empty() or World.site(target).kind != "":
		target += 1
	await goto(m, target, 1200.0)
	m.stats.wood = 40
	m.stats.scrap = 40
	var z_block: Zombie = m._raider("shambler", Vector2(1400.0, -5), 0.0)
	z_block.target = null
	await frames(3)
	check(not m.bases.claim_territory() and not m.bases.is_base(target), "con zombie thi chua chiem cu duoc")
	# Don sach zombie trong manh
	for entry in m._all_zombies():
		var zb: Zombie = entry[0]
		if m.streamer.chunk_of(zb.global_position.x) == target:
			m._kill(entry)
	await frames(5)
	check(m.bases.claim_territory() and m.bases.is_base(target), "chiem cu duoc vung lam can cu")
	var ch: Chunk = m.streamer.chunks[target]
	check(m.world.is_safe(target) and ch.miasma == null and ch.totems.size() == 2,
			"can cu moi da thanh tay suong doc va dung totem")
	check(find(m, target, "purifier") != "", "can cu co tru thanh tay")
	m.stats.seeds = 3
	await goto(m, target, 1450.0)
	m.farm()
	check(find(m, target, "crop") != "", "trong trot duoc tren dat can cu vua chiem")

	# 2. Chiem cu Thanh Pho lon -> city_base + thu nhap buoi sang
	await goto(m, 10, 1400.0)
	for entry in m._all_zombies():
		var zb: Zombie = entry[0]
		if m.streamer.chunk_of(zb.global_position.x) == 10:
			m._kill(entry)
	await frames(5)
	check(m.bases.claim_territory() and m.bases.get_base(10).type == "city_base",
			"chiem cu duoc thanh pho lam can cu")
	var caps_pre: int = m.stats.caps
	var scrap_pre: int = m.stats.scrap
	var inc: String = m.bases.morning_income()
	check(inc != "" and m.stats.caps >= caps_pre + 10 and m.stats.scrap >= scrap_pre + 2,
			"can cu thanh pho tao thu nhap moi sang")

	# 3. Chiem Ham tru an lam Can cu Ham (bunker)
	var b_idx := 1
	while World.site(b_idx).kind != "bunker" or m.bases.is_base(b_idx):
		b_idx += 1
	await goto(m, b_idx, float(World.site(b_idx).x))
	m.bunker.enter(0.9)  # vao ham khong phuc kich
	await frames(5)
	m.player.position = Vector2(m.bunker.position.x, m.bunker.position.y - 4.0)
	await frames(3)
	m.stats.hp = 2
	m.stats.uv = 20.0
	check(m.bases.claim_bunker() and m.bases.get_base(b_idx).type == "bunker",
			"chiem duoc ham tru an lam can cu")
	check(m.stats.hp == 5 and m.stats.uv == 100.0 and m.world.is_safe(b_idx),
			"can cu ham hoi day mau, UV va thanh tay mat dat phia tren")
	m.bunker.leave()
	await frames(5)

	# 4. Chiem Choi canh lam Tien don (tower) -> lap 2 sung tu dong
	var t_idx := 1
	while World.site(t_idx).kind != "tower" or m.bases.is_base(t_idx):
		t_idx += 1
	await goto(m, t_idx, float(World.site(t_idx).x))
	for entry in m._all_zombies():
		var zb: Zombie = entry[0]
		if m.streamer.chunk_of(zb.global_position.x) == t_idx:
			m._kill(entry)
	await frames(5)
	check(m.bases.claim_tower() and m.bases.get_base(t_idx).type == "tower",
			"chiem duoc choi canh lam tien don")
	var turrets := 0
	for thing in m.streamer.chunks[t_idx].things.values():
		if thing.data.type == "gturret":
			turrets += 1
	check(turrets >= 2, "tien don choi canh tu lap 2 sung phong thu")

	# 5. Dich chuyen nhanh toi can cu da chiem
	var dests: Array = m.extras.destinations()
	check(dests.has(target) and dests.has(10), "danh sach dich chuyen bao gom cac can cu da chiem")
	m.teleport(target)
	await frames(8)
	check(m.streamer.chunk_of(m.player.position.x) == target, "dich chuyen thang toi can cu")

	# 6. Icon mini map moi, Full Map (Tab) & Popup UI
	await frames(4)
	check(m.hud.map.marks.any(func(mk): return mk[3] == "station"), "mini map dung icon rieng cho Tram 9")
	check(m.hud.map.marks.any(func(mk): return mk[3] == "base"), "mini map dung icon rieng cho Can cu")
	m.fullmap.toggle()
	await frames(3)
	check(m.fullmap.visible and m.fullmap.header_info.text.contains("Căn cứ: 4"), "mo duoc ban do lon full map")
	m.fullmap.toggle()
	check(not m.fullmap.visible, "dong duoc ban do lon full map")
	m._show_build_popup()
	check(m.hud.menu_title.text.contains("XÂY DỰNG") and m.hud.menu_footer.text != "", "popup menu xay dung co tieu de va chan trang")
	m.pause.toggle()
	check(m.pause.visible and m.pause.sub.text.contains("Căn cứ: 4"), "popup tam dung hien thong tin can cu")
	m.pause.toggle()
	wipe()
