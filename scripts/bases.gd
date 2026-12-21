class_name Bases
extends Node
## He thong chiem cu va quan ly nhieu loai can cu:
## - bunker: Ham tru an duoi long dat (chan bao & trang mau, thanh tay mat dat phia tren)
## - tower: Tien don choi canh (tu lap 2 sung phong thu, mo rong tam nhin ban do)
## - outpost: Chiem cu vung bat ky bang Tru thanh tay (phim C)
## - city_base: Chiem cu ngay trong Thanh Pho lon (co thu nhap phế lieu & nap chai moi sang)

const TYPES := {
	"bunker": {"name": "Căn cứ Hầm", "wood": 6, "scrap": 4, "color": Color("58f2d8")},
	"tower": {"name": "Tiền đồn Chòi Canh", "wood": 6, "scrap": 4, "color": Color("ffb84d")},
	"outpost": {"name": "Căn cứ Chiếm Cứ", "wood": 8, "scrap": 6, "color": Color("4df28a")},
	"city_base": {"name": "Căn cứ Thành Phố", "wood": 8, "scrap": 6, "color": Color("ffe066")},
}

var main: Main


func _init(owner_main: Main) -> void:
	main = owner_main


func all() -> Dictionary:
	return main.stats.get("bases", {})


func is_base(index: int) -> bool:
	return all().has(str(index))


func get_base(index: int) -> Dictionary:
	return all().get(str(index), {})


func zombies_in(index: int, underground := false) -> int:
	var n := 0
	for entry in main._all_zombies():
		var z: Zombie = entry[0]
		if not is_instance_valid(z) or z.hp <= 0:
			continue
		if underground:
			if z.global_position.y > 500.0:
				n += 1
		else:
			if z.global_position.y <= 500.0 and main.streamer.chunk_of(z.global_position.x) == index:
				n += 1
	return n


func prompt() -> String:
	if main.bunker.inside:
		if absf(main.player.position.x - main.bunker.position.x) < 110.0:
			var bi := main.bunker.site
			if is_base(bi):
				return "E  Nghỉ ngơi căn cứ hầm (hồi máu & UV)"
			return "E  Chiếm hầm làm căn cứ (6 gỗ, 4 phế liệu)"
		return ""
	var i := main.streamer.chunk_of(main.player.position.x)
	var spot := World.site(i)
	if spot.kind == "tower" and not is_base(i) and main.player.position.y > -120.0:
		var tx := main.streamer.scene_x(i, spot.x)
		if absf(main.player.position.x - tx) < 120.0:
			return "E  Chiếm chòi canh làm tiền đồn (6 gỗ, 4 phế liệu)"
	if main._nearby(["purifier"], 85.0):
		return "E  Nghỉ ngơi & đặt hồi sinh tại căn cứ"
	return ""


func interact() -> bool:
	if main.bunker.inside:
		if absf(main.player.position.x - main.bunker.position.x) < 110.0:
			var bi := main.bunker.site
			if is_base(bi):
				_rest_at(bi, World.site(bi).x, "Nghỉ ngơi trong căn cứ hầm: đầy máu, đầy UV, đã đặt điểm hồi sinh!")
				return true
			return claim_bunker()
		return false
	var i := main.streamer.chunk_of(main.player.position.x)
	var spot := World.site(i)
	if spot.kind == "tower" and not is_base(i) and main.player.position.y > -120.0:
		var tx := main.streamer.scene_x(i, spot.x)
		if absf(main.player.position.x - tx) < 120.0:
			return claim_tower()
	var pur := main._nearby(["purifier"], 85.0)
	if pur:
		var c: Chunk = pur[0]
		var px := float(c.things[pur[1]].data.x)
		_rest_at(c.index, px, "Nghỉ ngơi bên trụ thanh tẩy: đầy máu, đầy UV, đã đặt điểm hồi sinh!")
		return true
	return false


func claim_bunker() -> bool:
	var i := main.bunker.site
	if is_base(i):
		return false
	var left := zombies_in(i, true)
	if left > 0:
		main.hud.say("Còn %d zombie trong hầm! Dọn sạch trước khi chiếm hầm." % left)
		return true
	if not _pay("bunker"):
		return true
	var label := "Căn cứ Hầm (%d)" % i
	var hx := float(World.site(i).x)
	_register(i, "bunker", label, hx)
	main.stats.hp = 5
	main.stats.uv = 100.0
	main.stats.home = [i, hx]
	Sound.play("build")
	main.hud.say("Đã chiếm %s! An toàn tuyệt đối trước bão & trăng máu, mặt đất phía trên đã sạch." % label)
	return true


func claim_tower() -> bool:
	var i := main.streamer.chunk_of(main.player.position.x)
	if is_base(i):
		return false
	var left := zombies_in(i, false)
	if left > 0:
		main.hud.say("Còn %d zombie quanh chòi! Dọn sạch trước khi chiếm." % left)
		return true
	if not _pay("tower"):
		return true
	var c: Chunk = main.streamer.chunks[i]
	var tx := float(World.site(i).x)
	var label := "Tiền đồn Chòi (%d)" % i
	_register(i, "tower", label, tx)
	# Tu dong lap 2 sung phong thu quanh choi canh
	for off in [-260.0, 260.0]:
		var gx := clampf(tx + off, 200.0, World.CHUNK_W - 200.0)
		main._place(c, "gturret", gx)
	# Mo rong tam nhin ban do quanh choi canh
	for d in range(-5, 6):
		main._visit(i + d)
	main.stats.home = [i, tx]
	Fx.puff(main, main.player.position + Vector2(0, -40), Color("ffb84d"), 18)
	Sound.play("build")
	main.hud.say("Đã chiếm %s! Lắp 2 súng tự động & trinh sát 10 khu lân cận." % label)
	return true


func claim_territory() -> bool:
	## Phim C: Chiem cu mot vung bat ky (hoac khu thanh pho) lam can cu.
	if main.bunker.inside:
		return claim_bunker()
	if main.player.vehicle != "":
		main.hud.say("Xuống phương tiện trước khi dựng trụ chiếm cứ.")
		return false
	var i := main.streamer.chunk_of(main.player.position.x)
	if i == 0:
		main.hud.say("Trạm 9 đã là căn cứ khởi đầu rồi.")
		return false
	if World.is_water(i):
		main.hud.say("Không thể chiếm cứ trên mặt biển.")
		return false
	if is_base(i):
		main.hud.say("Khu vực này đã là căn cứ của bạn rồi.")
		return false
	var left := zombies_in(i, false)
	if left > 0:
		main.hud.say("Còn %d zombie trong khu này! Dọn sạch trước khi chiếm cứ." % left)
		return false
	var city := World.city_info(i)
	var kind := "city_base" if not city.is_empty() else "outpost"
	if not _pay(kind):
		return false
	var c: Chunk = main.streamer.chunks[i]
	var local_x := clampf(main.player.position.x - main.streamer.scene_x(i, 0.0), 260.0, World.CHUNK_W - 260.0)
	var label := "Căn cứ " + str(city.name) if kind == "city_base" \
			else "Căn cứ %s (%d)" % [World.ZONES[World.zone_of(i)].name, i]
	main._place(c, "purifier", local_x)
	_register(i, kind, label, local_x)
	main.stats.home = [i, local_x]
	Fx.puff(main, main.player.position + Vector2(0, -50), TYPES[kind].color, 22)
	Sound.play("build")
	var bonus := " (+10 nắp & +2 phế liệu mỗi sáng!)" if kind == "city_base" else " Đất đã sạch, nông dân có thể trồng cây!"
	main.hud.say("Đã chiếm cứ thành công: %s!%s" % [label, bonus])
	return true


func morning_income() -> String:
	var caps := 0
	var scrap := 0
	var bolts := 0
	var water := 0
	for b in all().values():
		match str(b.get("type", "")):
			"city_base":
				caps += 10
				scrap += 2
			"tower":
				bolts += 3
			"bunker":
				water += 1
	if caps + scrap + bolts + water == 0:
		return ""
	main.stats.caps += caps
	main.stats.scrap += scrap
	main.stats.bolts += bolts
	main.stats.water = mini(main.stats.water + water, Main.WATER_MAX)
	var parts: Array[String] = []
	if caps > 0:
		parts.append("+%d nắp" % caps)
	if scrap > 0:
		parts.append("+%d phế liệu" % scrap)
	if bolts > 0:
		parts.append("+%d tên" % bolts)
	if water > 0:
		parts.append("+%d nước" % water)
	return " Thu hoạch từ các căn cứ: %s." % ", ".join(parts)


func _pay(kind: String) -> bool:
	var spec: Dictionary = TYPES[kind]
	var w := int(spec.wood)
	var s := int(spec.scrap)
	if main.stats.wood < w or main.stats.scrap < s:
		main.hud.say("Cần %d gỗ và %d phế liệu để lập %s." % [w, s, spec.name])
		return false
	main.stats.wood -= w
	main.stats.scrap -= s
	return true


func _register(index: int, kind: String, label: String, local_x: float) -> void:
	main.world.claim(index, kind, label)
	if main.streamer.chunks.has(index):
		main.streamer.chunks[index].purify()
	var bases_dict: Dictionary = main.stats.get("bases", {})
	bases_dict[str(index)] = {"type": kind, "name": label, "x": local_x, "chunk": index}
	main.stats.bases = bases_dict
	main.save_game()


func _rest_at(index: int, local_x: float, msg: String) -> void:
	main.stats.hp = 5
	main.stats.uv = 100.0
	main.stats.home = [index, local_x]
	Sound.play("pickup")
	main.hud.say(msg)
