class_name Extras
extends Node
## Do xe, nguoi song sot, cho dong hanh, luc nha, thoi tiet, thuong nhan, radio, vu khi moi.

const NpcAI = preload("res://scripts/npc.gd")
const ROLES := ["làm vườn", "gác đêm", "nấu ăn"]
const MODS := [  # [khoa, ten, go, phe lieu, tac dung]
	["armor", "Giáp xe", 4, 10, "chạy chậm không bị cắn"],
	["plow", "Lưỡi ủi", 0, 12, "ủi zombie cả khi chạy chậm"],
	["trunk", "Thùng chở đồ", 6, 4, "nhặt rộng, can xăng được gấp đôi"],
	["tank", "Bình xăng lớn", 0, 10, "đỡ tốn một nửa xăng"],
]
const GOODS := [  # [ten, gia nap chai, khoa, so luong]
	["3 hạt giống", 10, "seeds", 3], ["1 can xăng", 20, "gas", 1], ["10 tên nỏ", 12, "bolts", 10],
	["6 đạn hoa cải", 18, "shells", 6], ["2 bom xăng", 20, "molotovs", 2],
	["Súng hoa cải", 80, "shotgun", 1],
]
const SPOTS := ["Tủ quần áo", "Tủ bếp", "Rương khoá (1 phế liệu)"]
const BUILDINGS := {
	"house": {"title": "TRONG NHÀ HOANG", "ask": "E  Vào nhà", "spots": SPOTS},
	"hospital": {"title": "BỆNH VIỆN BỎ HOANG", "ask": "E  Vào Bệnh viện",
			"spots": ["Tủ thuốc cấp cứu", "Phòng trực y tá", "Kho dược phẩm (1 phế liệu)"]},
	"market": {"title": "SIÊU THỊ ĐỔ NÁT", "ask": "E  Vào Siêu thị",
			"spots": ["Kệ đồ hộp", "Tủ nước giải khát", "Kho hàng phía sau (1 phế liệu)"]},
	"police": {"title": "ĐỒN CẢNH SÁT", "ask": "E  Vào Đồn cảnh sát",
			"spots": ["Bàn trực ban", "Phòng tang vật", "Tủ vũ khí (1 phế liệu)"]},
	"gas_station": {"title": "TRẠM XĂNG", "ask": "E  Vào Trạm xăng",
			"spots": ["Quầy thu ngân", "Xưởng sửa xe", "Kho nhiên liệu (1 phế liệu)"]},
}
const DIARIES := [
	"Nhật ký #1: \"Sương độc tràn qua phố chỉ sau một đêm. Chỉ những vùng có totem cổ mới còn đất sạch.\"",
	"Nhật ký #2: \"Nhóm nông dân ở khu Đông bảo chỉ cần đưa họ về đất sạch là họ tự trồng lại vườn rau.\"",
	"Nhật ký #3: \"Đừng đi vội ban đêm. Thành phố lớn cách nhau khoảng 1 km, nhiều đồ nhưng đông quái.\"",
	"Nhật ký #4: \"Bệnh viện cũ vẫn còn tủ thuốc. Ai bị thương nặng nên ghé đó lục trước khi đi xa.\"",
	"Nhật ký #5: \"Trạm xăng đầu thành phố luôn có vài can nhiên liệu giấu trong kho sau.\"",
	"Nhật ký #6: \"Cứ 3 đêm lại có trăng máu. Hầm trú ẩn dưới đất là chỗ yên nhất nếu không kịp về khu an toàn.\"",
	"Nhật ký #7: \"Đồn cảnh sát khóa tủ vũ khí bằng ổ rỉ, chỉ cần 1 mảnh phế liệu là cạy ra được.\"",
	"Nhật ký #8: \"Bếp lửa giúp đầu bếp nấu nhanh hơn hẳn. Có người gác đêm thì hàng rào ít khi đổ.\"",
	"Nhật ký #9: \"Ra tới vùng biển phải đóng thuyền bằng 6 gỗ và 4 phế liệu mới sang được bờ kia.\"",
	"Nhật ký #10: \"Thắp các cột đèn dừng chân để ban ngày dịch chuyển qua lại giữa các vùng nhanh hơn.\"",
	"Nhật ký #11: \"Chó hoang rất trung thành — chỉ cần 1 đồ hộp là nó đi theo sủa báo và tha đồ về.\"",
	"Nhật ký #12: \"Nếu thấy Trạm 9 máy lọc khí hỏng, Lão Đe sẽ tự ra sửa khi có thời gian.\"",
]
const STORMS := {"city": "Mưa axit", "industrial": "Mưa axit", "forest": "Mưa axit",
		"desert": "Bão cát", "snow": "Bão tuyết", "sea": "Bão biển"}
const STORM_LENGTH := 40.0
const STORM_HURT := 10.0

var main: Main
var menu := ""  # "", "bench", "trader" hoac "house"
var house := []  # [chunk, id] dang luc
var followers: Array[Sprite2D] = []
var dog: Sprite2D
var dog_time := 0.0
var bite_wait := 0.0
var bark_wait := 0.0
var tick := 0.0
var radio_wait := 140.0
var storm_wait := 360.0
var storm_left := 0.0
var storm_hurt := 0.0
var fires := []  # vung lua bom xang: {"x", "left", "node", "wait"}
var interior: CanvasLayer
var sky: CanvasLayer
var tint: ColorRect
var drops: CPUParticles2D


func _ready() -> void:
	interior = CanvasLayer.new()
	interior.layer = 1
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.size = Vector2(1280, 720)
	interior.add_child(back)
	var room := TextureRect.new()
	room.texture = load("res://art/background/interior.jpg")
	room.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	room.size = Vector2(1280, 720)
	interior.add_child(room)
	interior.visible = false
	add_child(interior)
	sky = CanvasLayer.new()
	sky.layer = 1
	tint = ColorRect.new()
	tint.size = Vector2(1280, 720)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.add_child(tint)
	drops = Fx.particles(260, 1.2, Color.WHITE, 4.0)
	drops.position = Vector2(760, -20)
	drops.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drops.emission_rect_extents = Vector2(900, 10)
	drops.spread = 6.0
	sky.add_child(drops)
	sky.visible = false
	add_child(sky)


func give_station() -> void:
	## Nha, cho con, thuong nhan, ban che tao co san o tram de thu ngay.
	if main.stats.get("extras_given", false):
		return
	for f in [["house", 300.0], ["pup", 520.0], ["trader", 2100.0], ["bench", 2350.0]]:
		var id := "0/" + str(f[0])
		if not main.world.chunk(0).things.has(id):
			main.world.record(0, id, {"type": f[0], "x": f[1], "y": 0.0})
	main.stats.extras_given = true


# ---------- tuong tac ----------

func _near(types: Array, reach: float) -> Array:
	return main._nearby(types, reach)


func _home_ground() -> bool:
	## Cho co the de nguoi song sot o lai.
	var i := main.streamer.chunk_of(main.player.position.x)
	return i == 0 or main.world.is_safe(i) or not _near(["tent"], 250.0).is_empty()


func prompt() -> String:
	if menu != "":
		return ""
	if _near(["survivor"], 70.0):
		return "E  Cứu người"
	if _near(["pup"], 70.0):
		return "E  Cho chó ăn, nhận nuôi (1 đồ hộp)"
	if _near(["trader"], 70.0):
		return "E  Mua bán"
	if _near(["supply"], 70.0):
		return "E  Mở hàng tiếp tế"
	if _near(["bench"], 70.0):
		return "E  Bàn chế tạo"
	var bld := _near(BUILDINGS.keys(), 90.0)
	if bld:
		return str(BUILDINGS[bld[0].things[bld[1]].data.type].ask)
	if _near(["diary"], 70.0):
		return "E  Đọc nhật ký sinh tồn"
	var camp := _near(["camp"], 80.0)
	if camp and not camp[0].things[camp[1]].data.get("open", false):
		return "E  Lục trại bỏ hoang"
	if _near(["resident"], 70.0):
		return "E  Hỏi thăm người dân"
	if _near(["sign"], 75.0):
		return "E  Đọc biển chỉ đường"
	if main.checkpoint_near(45.0) <= World.MAX_CHUNK and not destinations().is_empty():
		return "E  Dịch chuyển"
	if not main.stats.followers.is_empty() and _home_ground():
		return "V  Cho người ở lại (%d đang theo)" % main.stats.followers.size()
	return ""


func interact() -> bool:
	var found := _near(["survivor"], 70.0)
	if found:
		var data: Dictionary = found[0].things[found[1]].data
		main.stats.followers.append(int(data.get("role", 0)))
		main.hud.say("Đã cứu một người biết %s. Đưa về trạm, lều hoặc khu an toàn rồi bấm V."
				% ROLES[int(data.get("role", 0))])
		_take(found)
		return true
	found = _near(["pup"], 70.0)
	if found:
		if main.stats.cans <= 0:
			main.hud.say("Cần 1 đồ hộp để dụ chó.")
		else:
			main.stats.cans -= 1
			main.stats.dog = true
			main.hud.say("Có bạn đồng hành rồi!")
			Sound.play("bark")
			_take(found)
		return true
	if _near(["trader"], 70.0):
		_open("trader")
		return true
	found = _near(["supply"], 70.0)
	if found:
		main.stats.bolts += 10
		main.stats.shells += 4
		main.stats.molotovs += 1
		Sound.play("crate")
		main.hud.say("+10 tên, +4 đạn hoa cải, +1 bom xăng")
		_take(found)
		return true
	if _near(["bench"], 70.0):
		_open("bench")
		return true
	found = _near(BUILDINGS.keys(), 90.0)
	if found:
		house = [found[0], found[1]]
		interior.visible = true
		_open("house")
		return true
	found = _near(["diary"], 70.0)
	if found:
		var data: Dictionary = found[0].things[found[1]].data
		var note: String = DIARIES[int(data.get("entry", 0)) % DIARIES.size()]
		main.stats.caps += 8
		main.stats.diaries = int(main.stats.get("diaries", 0)) + 1
		Sound.play("pickup")
		main.hud.say(note + " (+8 nắp chai)")
		_take(found)
		return true
	found = _near(["camp"], 80.0)
	if found and not found[0].things[found[1]].data.get("open", false):
		var c: Chunk = found[0]
		var id: String = found[1]
		var data: Dictionary = c.things[id].data.duplicate()
		data.open = true
		c.things[id].data = data
		c.things[id].node.modulate = Color(0.6, 0.58, 0.55)
		main.world.record(c.index, id, data)
		main.stats.wood += 2
		main.stats.scrap += 2
		main.stats.cans += 1
		main.stats.water = mini(main.stats.water + 1, Main.WATER_MAX)
		main.stats.seeds += 1
		Sound.play("crate")
		find_gear()
		main.hud.say("Lục trại hoang: +2 gỗ, +2 phế liệu, +1 đồ hộp, +1 nước, +1 hạt giống")
		return true
	found = _near(["resident"], 70.0)
	if found:
		main.hud.say(NpcAI.describe(main, found[0], found[0].things[found[1]]))
		return true
	found = _near(["sign"], 75.0)
	if found:
		var data: Dictionary = found[0].things[found[1]].data
		var here := main.streamer.chunk_of(main.player.position.x)
		if data.has("city_name"):
			main.hud.say("Chào mừng tới %s — có Bệnh viện, Siêu thị, Đồn cảnh sát, Trạm xăng." % str(data.city_name))
		else:
			var nc := World.nearest_city(here)
			if not nc.is_empty():
				var diff := int(nc.chunk) - here
				var m_dist := int(absf(diff) * World.CHUNK_W / World.PX_PER_M)
				var side := "phía đông" if diff > 0 else ("phía tây" if diff < 0 else "ngay đây")
				main.hud.say("Biển chỉ đường: %s cách %d m về %s." % [nc.info.name, m_dist, side])
			else:
				main.hud.say("Biển chỉ đường đã mờ chữ theo thời gian.")
		return true
	if main.checkpoint_near(45.0) <= World.MAX_CHUNK and not destinations().is_empty():
		_open("travel")
		return true
	return false


func destinations() -> Array:
	## Toi da 9 diem dich chuyen (Tram 9, tram da thap va tat ca can cu da chiem), tru cho dang dung.
	var here := main.streamer.chunk_of(main.player.position.x)
	var seen := {}
	for i in Chunk.lit:
		if int(i) != here:
			seen[int(i)] = true
	for b in main.stats.get("bases", {}).values():
		var bi := int(b.chunk)
		if bi != here:
			seen[bi] = true
	var list := seen.keys()
	list.sort_custom(func(a, b):
		if a == 0 or b == 0:
			return a == 0
		return absi(a - here) < absi(b - here))
	return list.slice(0, 9)


func _take(found: Array) -> void:
	## Lay vat di; neu la muc tieu radio thi tra thuong.
	var c: Chunk = found[0]
	var mission: bool = c.things[found[1]].data.get("mission", false)
	c.forget(found[1])
	main.world.remove(c.index, found[1])
	if mission:
		main.stats.mission = null
		main.stats.caps += 30
		main.stats.gas += 2
		main.hud.say("Xong nhiệm vụ radio: +30 nắp chai, +2 can xăng")


func settle() -> void:
	if main.stats.followers.is_empty() or not _home_ground() or main.player.vehicle != "":
		return
	var x := main.player.position.x
	var i := main.streamer.chunk_of(x)
	var role: int = int(main.stats.followers.pop_back())
	var c: Chunk = main.streamer.chunks[i]
	var id := main._add(c, "resident", x - main.streamer.scene_x(i, 0.0))
	# them vai tro roi dung lai hinh cho dung nguoi
	var data: Dictionary = c.things[id].data
	data.role = role
	data.born = main.stats.age
	c.forget(id)
	c.spawn(id, data)
	main.world.record(i, id, data.duplicate())
	main.hud.say("Người %s đã ở lại đây." % ROLES[role])


func find_gear() -> void:
	## Vu khi nam trong do: thung dau tien co rua, sau do no, roi riu.
	var s: Dictionary = main.stats
	s.looted += 1
	if not s.machete:
		s.machete = true
		s.slot = 0
		main.hud.say("Nhặt được cây rựa!")
	elif not s.crossbow and s.looted >= 2:
		s.crossbow = true
		s.bolts += 8
		main.hud.say("Nhặt được cây nỏ và 8 mũi tên!")
	elif not s.axe and s.looted >= 5:
		s.axe = true
		main.hud.say("Nhặt được cây rìu!")


# ---------- bang chon ----------

func active() -> bool:
	return menu != ""


func _open(kind: String) -> void:
	menu = kind
	main.cooking = false
	main.hud.menu.visible = true
	_redraw()


func close() -> void:
	menu = ""
	interior.visible = false
	main.hud.menu.visible = false


func _redraw() -> void:
	var title := ""
	var lines := []
	match menu:
		"bench":
			title = "BÀN CHẾ TẠO  ·  Gỗ %d · Phế liệu %d" % [main.stats.wood, main.stats.scrap]
			lines = ["[1]   6 tên nỏ   —   2 phế liệu"]
			for n in MODS.size():
				var m: Array = MODS[n]
				var have := "  ✓ đã lắp" if main.stats.mods.has(m[0]) else ""
				lines.append("[%d]   %s   —   %d gỗ, %d phế liệu  (%s)%s" % [n + 2, m[1], m[2], m[3], m[4], have])
		"trader":
			title = "THƯƠNG NHÂN  ·  %d nắp chai" % main.stats.caps
			for n in GOODS.size():
				lines.append("[%d]   %s   —   %d nắp chai" % [n + 1, GOODS[n][0], GOODS[n][1]])
			lines.append("[7]   Bán 2 rau   —   nhận 8 nắp chai")
		"house":
			var kind: String = house[0].things[house[1]].data.type
			var spec: Dictionary = BUILDINGS.get(kind, BUILDINGS.house)
			title = str(spec.title)
			var searched: Array = house[0].things[house[1]].data.get("searched", [])
			var spots: Array = spec.spots
			for n in spots.size():
				var done := "   ✓ đã lục" if searched.any(func(s): return int(s) == n) else ""
				lines.append("[%d]   %s%s" % [n + 1, spots[n], done])
		"travel":
			title = "DỊCH CHUYỂN NHANH"
			var list := destinations()
			for n in list.size():
				var i: int = list[n]
				var km := absf(i * World.CHUNK_W) / World.PX_PER_M / 1000.0
				var base: Dictionary = main.bases.get_base(i)
				var label := "Trạm 9 (Khởi đầu)" if i == 0 else \
						("%s  ·  %s km %s" % [str(base.name), String.num(km, 2), "đông" if i > 0 else "tây"]
						if not base.is_empty() else "%s  ·  %s km %s" % [World.ZONES[World.zone_of(i)].name,
						String.num(km, 2), "phía đông" if i > 0 else "phía tây"])
				lines.append("[%d]   %s" % [n + 1, label])
	main.hud.set_popup(title, lines, "Bấm phím số để chọn   ·   E hoặc B để đóng")


func menu_input() -> void:
	if Input.is_action_just_pressed("use") or Input.is_action_just_pressed("build"):
		close()
		return
	for n in 9:
		if Input.is_action_just_pressed("build%d" % (n + 1)):
			choose(n)
			return


func choose(n: int) -> void:
	match menu:
		"travel":
			var list := destinations()
			if n < list.size():
				main.teleport(list[n])
		"bench":
			if n == 0:
				main.craft()
			elif n <= MODS.size():
				upgrade(n - 1)
		"trader":
			buy(n)
		"house":
			if n < SPOTS.size():
				search(n)
	if menu != "":
		_redraw()


func upgrade(n: int) -> void:
	var m: Array = MODS[n]
	if main.stats.mods.has(m[0]):
		main.hud.say("Đã lắp rồi.")
	elif main.stats.wood < m[2] or main.stats.scrap < m[3]:
		main.hud.say("%s cần %d gỗ, %d phế liệu." % [m[1], m[2], m[3]])
	else:
		main.stats.wood -= m[2]
		main.stats.scrap -= m[3]
		main.stats.mods[m[0]] = true
		Chunk.modded = true
		Sound.play("build")
		main.hud.say("Đã độ " + str(m[1]).to_lower() + ".")


func has_mod(key: String) -> bool:
	return main.stats.mods.has(key)


func buy(n: int) -> void:
	if n == GOODS.size():
		if main.stats.veg < 2:
			main.hud.say("Không đủ rau để bán.")
		else:
			main.stats.veg -= 2
			main.stats.caps += 8
			Sound.play("pickup")
		return
	if n > GOODS.size():
		return
	var g: Array = GOODS[n]
	if g[2] == "shotgun" and main.stats.shotgun:
		main.hud.say("Có súng rồi.")
	elif main.stats.caps < g[1]:
		main.hud.say("Không đủ nắp chai.")
	else:
		main.stats.caps -= g[1]
		if g[2] == "shotgun":
			main.stats.shotgun = true
			main.stats.shells += 4
		else:
			main.stats[g[2]] += g[3]
		Sound.play("pickup")


func search(n: int, ambush_roll := -1.0) -> void:
	var c: Chunk = house[0]
	var id: String = house[1]
	var data: Dictionary = c.things[id].data
	var searched: Array = data.get("searched", [])
	if searched.any(func(s): return int(s) == n):
		main.hud.say("Chỗ này lục rồi.")
		return
	if n == 2:
		if main.stats.scrap < 1:
			main.hud.say("Cần 1 phế liệu để cạy rương.")
			return
		main.stats.scrap -= 1
	searched.append(n)
	data.searched = searched
	main.world.record(c.index, id, data.duplicate(true))
	Sound.play("crate")
	var kind: String = data.type
	match kind:
		"hospital":
			match n:
				0:
					main.stats.hp = 5
					main.stats.tea += 1
					main.hud.say("Băng bó đầy máu, +1 trà thảo mộc!")
				1:
					main.stats.water = mini(main.stats.water + 2, Main.WATER_MAX)
					main.stats.caps += randi_range(8, 16)
					main.hud.say("+2 nước sạch và một ít nắp chai.")
				2:
					main.stats.hp = 5
					main.stats.cans += 2
					main.stats.tea += 2
					main.stats.seeds += 2
					main.hud.say("Kho dược phẩm: hồi đầy máu, +2 trà, +2 đồ hộp, +2 hạt!")
		"market":
			match n:
				0:
					main.stats.cans += 3
					main.stats.veg += 2
					main.hud.say("Kệ đồ hộp: +3 đồ hộp, +2 rau")
				1:
					main.stats.water = mini(main.stats.water + 3, Main.WATER_MAX)
					main.stats.caps += randi_range(6, 14)
					main.hud.say("Tủ nước: +3 nước và nắp chai")
				2:
					main.stats.seeds += 4
					main.stats.wood += 4
					main.stats.cans += 2
					main.hud.say("Kho siêu thị: +4 hạt giống, +4 gỗ, +2 đồ hộp")
		"police":
			match n:
				0:
					main.stats.bolts += 8
					main.stats.caps += randi_range(8, 16)
					main.hud.say("Bàn trực: +8 tên nỏ và nắp chai")
				1:
					main.stats.scrap += 4
					main.stats.molotovs += 1
					main.hud.say("Phòng tang vật: +4 phế liệu, +1 bom xăng")
				2:
					if not main.stats.shotgun:
						main.stats.shotgun = true
						main.stats.shells += 8
						main.hud.say("Tủ vũ khí: súng hoa cải và 8 viên đạn!")
					else:
						main.stats.shells += 8
						main.stats.molotovs += 2
						main.stats.scrap += 3
						main.hud.say("Tủ vũ khí: +8 đạn hoa cải, +2 bom xăng, +3 phế liệu")
		"gas_station":
			match n:
				0:
					main.stats.caps += randi_range(10, 20)
					main.stats.cans += 1
					main.hud.say("Quầy thu ngân: +1 đồ hộp và nhiều nắp chai")
				1:
					main.stats.scrap += 4
					main.stats.wood += 2
					main.hud.say("Xưởng xe: +4 phế liệu, +2 gỗ")
				2:
					main.stats.gas += 2
					main.stats.molotovs += 1
					main.hud.say("Kho nhiên liệu: +2 can xăng, +1 bom xăng!")
		_:
			match n:
				0:
					main.stats.caps += randi_range(5, 15)
					main.stats.wood += 2
					main.hud.say("Thấy ít nắp chai và gỗ.")
				1:
					main.stats.cans += 2
					main.stats.water += 1
					main.stats.seeds += 2
					main.hud.say("+2 đồ hộp, +1 nước, +2 hạt giống")
				2:
					if not main.stats.shotgun:
						main.stats.shotgun = true
						main.stats.shells += 6
						main.hud.say("Trong rương có súng hoa cải và 6 viên đạn!")
					else:
						main.stats.shells += 6
						main.stats.molotovs += 2
						main.hud.say("+6 đạn hoa cải, +2 bom xăng")
	find_gear()
	var roll := randf() if ambush_roll < 0.0 else ambush_roll
	if roll < 0.25:
		close()
		main.hud.say("Có zombie núp trong nhà!")
		for side in [-1.0, 1.0]:
			main._raider("shambler", main.player.position + Vector2(side * 140.0, -5), 70.0)


# ---------- vu khi ----------

func use(slot: int) -> void:
	var p := main.player
	if p.attack_time > 0.0:
		return
	match slot:
		6:  # riu: cham ma manh
			p.attack_time = 0.55
			p.attack = "slash"
			Sound.play("slash", 2.0, 0.7)
			_hit_front(100.0, 3, 40.0)
		7:
			if not main.stats.shotgun:
				main.hud.say("Chưa có súng. Mua của thương nhân hoặc tìm trong nhà.")
			elif main.stats.shells <= 0:
				main.hud.say("Hết đạn hoa cải.")
			else:
				main.stats.shells -= 1
				p.attack_time = 0.8
				p.attack = "shoot"
				Sound.play("shotgun")
				Juice.shake(0.55)
				Fx.puff(main, p.position + Vector2(p.facing * 55, -50 + p.lift), Color("ffd257"), 16)
				_hit_front(240.0, 4, 50.0)
		8:
			if main.stats.molotovs <= 0:
				main.hud.say("Hết bom xăng.")
			else:
				main.stats.molotovs -= 1
				p.attack_time = 0.6
				p.attack = "slash"
				throw_bomb(p.position.x + p.facing * 220.0)


func _hit_front(reach: float, damage: int, push: float) -> void:
	var p := main.player
	for entry in main._all_zombies():
		var z: Zombie = entry[0]
		var dx := (z.global_position.x - p.position.x) * p.facing
		if dx > -20.0 and dx < reach + 20.0 * z.size and absf(z.global_position.y - p.position.y) < 70.0:
			z.hurt(damage, p.facing * push)
			Sound.play("hit")
			if z.hp <= 0:
				main._kill(entry)


func throw_bomb(x: float) -> void:
	var bottle := Sprite2D.new()
	bottle.texture = Art.tex("sprites/items/molotov.png")
	bottle.scale = Vector2.ONE * (30.0 / bottle.texture.get_height())
	bottle.z_index = 4
	bottle.position = main.player.position + Vector2(0, -60 + main.player.lift)
	main.add_child(bottle)
	var at := Vector2(x, _floor(x) - 8.0)
	var fly := bottle.create_tween()
	fly.tween_property(bottle, "position:x", at.x, 0.4)
	fly.parallel().tween_property(bottle, "position:y", at.y - 90.0, 0.2).set_ease(Tween.EASE_OUT)
	fly.parallel().tween_property(bottle, "position:y", at.y, 0.2).set_delay(0.2).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(bottle, "rotation", TAU, 0.4)
	fly.tween_callback(func():
		bottle.queue_free()
		_ignite(x))


func _floor(x: float) -> float:
	return Bunker.DEPTH if main.bunker.inside else Terrain.at(x)


func _ignite(x: float) -> void:
	var fire := Fx.particles(110, 0.8, Color.WHITE, 9.0)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("fff3a0"), Color("ff8a1f"), Color(0.6, 0.1, 0.05, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	fire.color_ramp = ramp
	fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fire.emission_rect_extents = Vector2(70, 4)
	fire.direction = Vector2.UP
	fire.spread = 15.0
	fire.initial_velocity_min = 40.0
	fire.initial_velocity_max = 100.0
	fire.gravity = Vector2(0, -60)
	fire.z_index = 4
	fire.position = Vector2(x, _floor(x) - 4.0)
	main.add_child(fire)
	fires.append({"x": x, "left": 3.0, "node": fire, "wait": 0.0})
	Sound.play("boom")
	Juice.shake(0.8)


# ---------- moi khung hinh ----------

func update(delta: float) -> void:
	if menu != "":
		main.invulnerable = maxf(main.invulnerable, 0.3)  # dang trong bang/nha thi yen
	_update_fires(delta)
	_update_dog(delta)
	_update_followers()
	_update_storm(delta)
	_update_radio(delta)
	NpcAI.update(main, delta)


func shift(amount: float) -> void:
	for f in fires:
		f.x += amount
		f.node.position.x += amount
	if dog:
		dog.position.x += amount
	for s in followers:
		s.position.x += amount


func _update_fires(delta: float) -> void:
	for f in fires.duplicate():
		f.left -= delta
		f.wait -= delta
		if f.wait <= 0.0:
			f.wait = 0.4
			for entry in main._all_zombies():
				var z: Zombie = entry[0]
				if absf(z.global_position.x - f.x) < 90.0:
					z.hurt(1, 0.0)
					if z.hp <= 0:
						main._kill(entry)
		if f.left <= 0.0:
			f.node.queue_free()
			fires.erase(f)


func _update_dog(delta: float) -> void:
	if not main.stats.dog:
		return
	var p := main.player
	if not dog:
		dog = Art.sprite("sprites/people/pup0.png", 46.0)
		dog.z_index = 3
		dog.position = p.position
		main.add_child(dog)
	dog.visible = p.vehicle == ""
	dog_time += delta
	bite_wait -= delta
	if main.bunker.inside:
		return
	bark_wait -= delta
	var foe := []
	var nearest := 600.0
	for entry in main._all_zombies():
		var d := absf(entry[0].global_position.x - dog.position.x)
		if d < nearest:
			nearest = d
			foe = entry
	var goal := p.position.x - p.facing * 62.0
	if foe and nearest < 220.0:  # lao toi can
		goal = foe[0].global_position.x
	var step := clampf(goal - dog.position.x, -340.0 * delta, 340.0 * delta)
	if absf(goal - dog.position.x) > 600.0:
		step = goal - dog.position.x
	dog.position.x += step
	dog.position.y = Terrain.at(dog.position.x)
	var frame := 0
	if absf(step) > 80.0 * delta:
		frame = 1 + int(dog_time * 9.0) % 2
		dog.flip_h = step < 0.0
	elif foe and bark_wait > 1.5:
		frame = 3
	var tex := Art.tex("sprites/people/pup%d.png" % frame)
	if dog.texture != tex:
		dog.texture = tex
		dog.offset = Vector2(0, -tex.get_height() / 2.0)
	if not foe or p.vehicle != "":
		return
	if bark_wait <= 0.0:
		bark_wait = 4.0
		Sound.play("bark")
		main.hud.say("Chó sủa: có zombie gần đây!")
	if nearest < 45.0 and bite_wait <= 0.0:
		bite_wait = 1.2
		var z: Zombie = foe[0]
		z.hurt(1, 0.0)
		if z.hp <= 0:
			main._kill(foe)


func _update_followers() -> void:
	var p := main.player
	while followers.size() > main.stats.followers.size():
		followers.pop_back().queue_free()
	while followers.size() < main.stats.followers.size():
		var s := Art.sprite("sprites/people/p%d.png" % int(main.stats.followers[followers.size()]), 88.0)
		s.z_index = 2
		s.position = p.position
		main.add_child(s)
		followers.append(s)
	for n in followers.size():
		var s := followers[n]
		s.visible = p.vehicle == ""
		var goal := p.position.x - p.facing * (110.0 + n * 46.0)
		var step := clampf(goal - s.position.x, -5.0, 5.0)
		if absf(goal - s.position.x) > 700.0:
			step = goal - s.position.x
		s.position.x += step
		s.position.y = Terrain.at(s.position.x) - (absf(sin(s.position.x * 0.09)) * 3.0 if absf(step) > 1.0 else 0.0)
		if absf(step) > 1.0:
			s.flip_h = step < 0.0


func _update_residents() -> void:
	## Nguoi o lai lam viec khi manh cua ho dang duoc nap.
	for c in main.streamer.chunks.values():
		for id in c.things.keys():
			if not c.things.has(id) or c.things[id].data.type != "resident":
				continue
			var t: Dictionary = c.things[id]
			match int(t.data.get("role", 0)):
				0:
					_farm_work(c)
				1:
					main._shoot(t.node, 380.0, 50.0)
				2:
					if main.stats.age - t.data.born >= 90.0:
						t.data.born = main.stats.age
						main.stats.soup += 1
						main.world.record(c.index, id, t.data.duplicate())
						main.hud.say("Người nấu ăn đưa bạn một phần canh rau.")


func _farm_work(c: Chunk) -> void:
	for id in c.things.keys():
		var t: Dictionary = c.things[id]
		if t.data.type != "crop":
			continue
		if main.ripeness(t.data) >= 1.0:  # hai roi trong lai tai cho
			main.stats.veg += 2
			t.data.born = main.stats.age
			t.data.wet = false
			main.world.record(c.index, id, t.data.duplicate())
		elif not t.data.get("wet", false):
			main._wet(c, id)


func sheltered() -> bool:
	var i := main.streamer.chunk_of(main.player.position.x)
	return main.bunker.inside or main.player.vehicle == "jeep" or menu == "house" or i == 0 or main.world.is_safe(i) \
			or not _near(["tent", "house"], 150.0).is_empty()


func _update_storm(delta: float) -> void:
	var zone := World.zone_of(main.streamer.chunk_of(main.player.position.x))
	if storm_left <= 0.0:
		storm_wait -= delta
		if storm_wait <= 10.0 and storm_wait + delta > 10.0:
			main.hud.say("%s sắp tới! Tìm chỗ trú: lều, nhà hoang, xe, khu an toàn." % STORMS[zone])
		if storm_wait <= 0.0:
			start_storm()
		return
	storm_left -= delta
	sky.visible = menu != "house" and not main.bunker.inside
	_paint_storm(zone)
	if storm_left <= 0.0:
		sky.visible = false
		storm_wait = randf_range(360.0, 520.0)
		main.hud.say("Trời quang rồi.")
		return
	if sheltered():
		storm_hurt = 0.0
		return
	storm_hurt += delta
	if storm_hurt >= STORM_HURT:
		storm_hurt = 0.0
		main.invulnerable = 0.0
		main.damage(1)


func start_storm() -> void:
	storm_left = STORM_LENGTH
	storm_hurt = 0.0


func _paint_storm(zone: String) -> void:
	var look: Array = {"desert": [Color(0.8, 0.55, 0.2, 0.35), Vector2(-1, 0.1), 900.0],
			"snow": [Color(0.8, 0.9, 1.0, 0.35), Vector2(-0.6, 1), 500.0],
			"sea": [Color(0.15, 0.25, 0.45, 0.4), Vector2(-0.5, 1), 1000.0]}.get(zone,
			[Color(0.25, 0.4, 0.15, 0.3), Vector2(-0.25, 1), 800.0])
	tint.color = look[0]
	drops.color = Color(look[0], 0.9).lightened(0.5)
	drops.direction = look[1]
	drops.initial_velocity_min = look[2] * 0.8
	drops.initial_velocity_max = look[2] * 1.2
	drops.gravity = Vector2(0, 100)


func _update_radio(delta: float) -> void:
	var mission = main.stats.mission
	if mission == null:
		radio_wait -= delta
		if radio_wait <= 0.0:
			radio_wait = 280.0
			start_mission()
		return
	var i := int(mission.chunk)
	if not mission.get("spawned", false) and main.streamer.chunks.has(i):
		var c: Chunk = main.streamer.chunks[i]
		var kind: String = mission.kind
		var id := main._add(c, kind, 1280.0)
		var data: Dictionary = c.things[id].data
		data.mission = true
		data.role = randi() % 3
		c.forget(id)
		c.spawn(id, data)
		main.world.record(i, id, data.duplicate())
		mission.spawned = true


func start_mission() -> void:
	var here := main.streamer.chunk_of(main.player.position.x)
	var i := here + (1 if randf() < 0.5 else -1) * randi_range(4, 9)
	while World.is_water(i) or main.world.is_safe(i) or i == 0:
		i += 1
	var rescue := randf() < 0.5
	main.stats.mission = {"chunk": i, "kind": "survivor" if rescue else "supply", "spawned": false}
	var metres := int(absf(i - here) * World.CHUNK_W / World.PX_PER_M)
	main.hud.say("Radio: %s cách đây %d m. Xem vạch đỏ SOS trên mini map."
			% ["có người kêu cứu" if rescue else "có hàng tiếp tế", metres])


func marks() -> Array:
	var mission = main.stats.mission
	if mission == null:
		return []
	return [[(float(mission.chunk) + 0.5) * World.CHUNK_W, Color("ff3b3b"), "SOS"]]
