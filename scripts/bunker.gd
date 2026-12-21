class_name Bunker
extends Node2D
## Ham duoi long dat: mot hanh lang that nam sau duoi mat dat, di lai va ban nhau duoc.

const DEPTH := 1500.0  # san ham
const HALF := 620.0
const LADDER := -458.0
## [khoa, vi tri, ten]
const SPOTS := [["ammo", -228.0, "Kệ đạn"], ["med", 352.0, "Kệ thuốc và đồ ăn"],
		["gear", 560.0, "Thùng đồ nghề"]]

var main: Main
var inside := false
var site := 0  # manh dang chui xuong


func _ready() -> void:
	visible = false
	z_index = -1
	var back := ColorRect.new()
	back.color = Color("0d0b09")
	back.position = Vector2(-1800, -1400)
	back.size = Vector2(3600, 2200)
	add_child(back)
	var room := Sprite2D.new()
	room.texture = load("res://art/background/bunker.jpg")
	room.centered = false
	room.scale = Vector2.ONE * (1376.0 / room.texture.get_width())
	room.position = Vector2(-688, -600)
	add_child(room)
	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	Art.box(walls, Vector2(HALF * 2 + 200, 200), Vector2(0, 100))
	Art.box(walls, Vector2(80, 600), Vector2(-HALF - 40, -300))
	Art.box(walls, Vector2(80, 600), Vector2(HALF + 40, -300))
	add_child(walls)
	_solid(false)


func _solid(on: bool) -> void:
	for body in get_children():
		if body is StaticBody2D:
			body.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func hatch() -> float:
	## x (toa do canh) cua mieng ham o manh dang dung, INF neu manh nay khong co.
	var i := main.streamer.chunk_of(main.player.position.x)
	var spot := World.site(i)
	return main.streamer.scene_x(i, spot.x) if spot.kind == "bunker" else INF


func _on_ground() -> bool:
	return main.player.vehicle == "" and absf(main.player.position.y) < 40.0


func prompt() -> String:
	if not inside:
		return "E  Xuống hầm" if _on_ground() and absf(main.player.position.x - hatch()) < 70.0 else ""
	var x := main.player.position.x - position.x
	if absf(x - LADDER) < 60.0:
		return "E  Leo lên"
	var spot := _spot()
	if spot >= 0:
		return "E  Lục: " + str(SPOTS[spot][2])
	var bp: String = main.bases.prompt()
	if bp != "":
		return bp
	return ""


func interact() -> bool:
	if not inside:
		if prompt() == "":
			return false
		enter()
		return true
	var x := main.player.position.x - position.x
	if absf(x - LADDER) < 60.0:
		leave()
	elif _spot() >= 0:
		loot(_spot())
	elif main.bases.interact():
		return true
	return true


func _taken() -> Array:
	return main.stats.bunkers.get(str(site), [])


func _spot() -> int:
	var x := main.player.position.x - position.x
	for n in SPOTS.size():
		if absf(x - SPOTS[n][1]) < 70.0 and not _taken().has(SPOTS[n][0]):
			return n
	return -1


func enter(ambush_roll := -1.0) -> void:
	site = main.streamer.chunk_of(main.player.position.x)
	position = Vector2(main.streamer.scene_x(site, World.site(site).x), DEPTH)
	inside = true
	visible = true
	_solid(true)
	main.background.visible = false
	main.weather.visible = false
	main.player.cancel_charge()
	main.player.position = position + Vector2(LADDER, -4)
	main.player.velocity = Vector2.ZERO
	main.player.camera.limit_left = int(position.x) - 688  # khong lo ra ngoai can ham
	main.player.camera.limit_right = int(position.x) + 688
	main.player.camera.reset_smoothing()
	Sound.play("build", -6.0, 0.6)
	main.hud.say("Hầm trú ẩn. Bão và zombie ngoài kia không với tới đây.")
	var roll := randf() if ambush_roll < 0.0 else ambush_roll
	if roll < 0.35 and not _taken().has("cleared"):
		main.hud.say("Trong hầm có zombie!")
		for dx in [250.0, 480.0]:
			main._raider("shambler", position + Vector2(dx, -5), 60.0)
	_remember("cleared")


func leave() -> void:
	if not inside:
		return
	var at := position.x
	for z in main.raiders.duplicate():  # zombie trong ham o lai trong ham
		if z.position.y > 500.0:
			main.raiders.erase(z)
			z.queue_free()
	inside = false
	visible = false
	_solid(false)
	main.background.visible = true
	main.weather.visible = true
	main.player.position = Vector2(at, -4)
	main.player.velocity = Vector2.ZERO
	main.player.camera.limit_left = -10000000
	main.player.camera.limit_right = 10000000
	main.player.camera.reset_smoothing()


func _remember(key: String) -> void:
	var taken: Array = _taken().duplicate()
	if not taken.has(key):
		taken.append(key)
		main.stats.bunkers[str(site)] = taken


func loot(n: int) -> void:
	var s: Dictionary = main.stats
	_remember(SPOTS[n][0])
	Sound.play("crate")
	match str(SPOTS[n][0]):
		"ammo":
			s.bolts += 8
			s.shells += 4
			main.hud.say("+8 tên nỏ, +4 đạn hoa cải")
		"med":
			s.hp = 5
			s.cans += 3
			s.water += 2
			main.hud.say("Băng bó xong. +3 đồ hộp, +2 nước")
		"gear":
			s.gas += 1
			s.scrap += 4
			s.molotovs += 1
			main.hud.say("+1 can xăng, +4 phế liệu, +1 bom xăng")
	main.extras.find_gear()
