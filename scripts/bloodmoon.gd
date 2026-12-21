class_name BloodMoon
extends Node
## Dem trang mau: cu 3 dem mot lan (dem thu 2, 5, 8...). Quai san nguoi o bat cu dau,
## dong dan, co tinh anh va trum. Song toi sang duoc thuong lon.

const WAVES := 5
const GAP := 18.0  # giay giua hai dot
const BOSS_WAVE := 3
const ALIVE_MAX := 18

var main: Main
var sky: CanvasLayer


func _ready() -> void:
	sky = CanvasLayer.new()
	sky.layer = -5  # tren phong nen, duoi the gioi
	var red := ColorRect.new()
	red.color = Color(0.45, 0.0, 0.05, 0.55)
	red.size = Vector2(1280, 720)
	red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.add_child(red)
	var moon := Polygon2D.new()
	moon.polygon = _disc(58.0)
	moon.color = Color("ff5a3c")
	moon.position = Vector2(230, 215)
	var halo := Polygon2D.new()
	halo.polygon = _disc(92.0)
	halo.color = Color(1.0, 0.2, 0.1, 0.22)
	halo.position = moon.position
	sky.add_child(halo)
	sky.add_child(moon)
	for spot in [[-18, -12, 13.0], [20, 16, 9.0], [14, -22, 6.0]]:
		var crater := Polygon2D.new()
		crater.polygon = _disc(spot[2])
		crater.color = Color("d8392a")
		crater.position = moon.position + Vector2(spot[0], spot[1])
		sky.add_child(crater)
	sky.visible = false
	add_child(sky)


func _disc(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 32:
		points.append(Vector2.from_angle(TAU * i / 32.0) * radius)
	return points


func tonight() -> bool:
	## Dem nay (dang dien ra hoac sap toi) co phai trang mau.
	return int(main.stats.nights) % 3 == 1


func active() -> bool:
	return main.is_night() and tonight()


func update() -> void:
	sky.visible = active() and not main.bunker.inside
	if not active():
		return
	var into_night: float = main.stats.clock - main.DAY_LENGTH
	if main.waves_done < WAVES and into_night >= main.waves_done * GAP + 2.0:
		main.waves_done += 1
		wave(main.waves_done)


func _sheltered() -> bool:
	var i := main.streamer.chunk_of(main.player.position.x)
	return main.bunker.inside or main.world.is_safe(i) or World.is_water(i)


func wave(number: int) -> void:
	if _sheltered():
		return
	var at_station := absi(main.streamer.chunk_of(main.player.position.x)) <= 1
	var room := ALIVE_MAX - main.raiders.size()
	for n in mini(3 + number, room):
		var side := -1.0 if n % 2 == 0 else 1.0
		var x := main.player.position.x + side * (720.0 + n * 60.0)
		if main.world.is_safe(main.streamer.chunk_of(x)):  # ben trong totem: khong sinh
			continue
		var elite := n % 4 == 3
		var z := main._raider("runner" if n % 3 == 2 else "shambler", Vector2(x, -5),
				120.0 if n % 3 == 2 else 80.0, {"elite": elite, "hp": 8 if elite else 3})
		# o tram mot phan ba van nham may loc
		z.set_meta("hunt", not at_station or n % 3 != 0)
	if number == BOSS_WAVE:
		var at := main.player.position.x + 760.0
		if main.world.is_safe(main.streamer.chunk_of(at)):
			at -= 1520.0
		var boss := main._raider("shambler", Vector2(at, -5), 55.0,
				{"boss": true, "hp": 40})
		boss.set_meta("hunt", true)
		main.hud.say("TRÙM trăng máu đã tới!")
		Sound.play("roar")
		Juice.shake(0.9)
	else:
		main.hud.say("Trăng máu, đợt %d/%d!" % [number, WAVES])
		Sound.play("alert")


func reward() -> void:
	main.stats.caps += 80
	main.stats.scrap += 8
	main.stats.shells += 6
	main.stats.molotovs += 2
	main.stats.gas += 1
