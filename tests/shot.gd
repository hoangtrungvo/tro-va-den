extends Node
## Chup man hinh de kiem tra hinh: godot --path game res://tests/shot.tscn -- <thu muc>


func snap(name_: String) -> void:
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + name_ + ".png")


func _ready() -> void:
	var m: Node = load("res://main.tscn").instantiate()
	m.save_path = "user://shot_save.json"
	m.autoload_save = false
	add_child(m)
	m.invulnerable = 9999.0
	m.player.position = Vector2(1500, -5)
	var title: Control = load("res://menu.tscn").instantiate()
	var layer := CanvasLayer.new()
	layer.layer = 9
	layer.add_child(title)
	add_child(layer)
	await snap("menu_title")
	layer.queue_free()
	await snap("tram")
	m.stats.dog = true
	m.stats.followers = [0, 1, 2]
	m.player.position = Vector2(2100, -2)
	await snap("people")
	m.interact()
	await snap("trader")
	m.extras.close()
	m.player.position = Vector2(300, -2)
	await snap("house")
	m.interact()
	await snap("inside")
	m.extras.close()
	m.stats.mods = {"plow": true}
	Chunk.modded = true
	m.player.position = Vector2(1800, -2)
	for i in 6:
		await get_tree().physics_frame
	m.interact()
	await snap("modcar")
	m.interact()
	m.extras.start_storm()
	await snap("storm")
	m.extras.storm_left = 0.01
	m.stats.followers = []
	m.player.position = Vector2(m.streamer.scene_x(-1, 1200.0), -250)
	await snap("tower")
	m.player.position = Vector2(m.streamer.scene_x(1, 1300.0), -2)
	for i in 40:
		await get_tree().physics_frame
	await snap("hatch")
	m.bunker.enter(0.0)
	await snap("bunker")
	m.bunker.leave()
	m.teleport(0)
	for i in 30:
		await get_tree().physics_frame
	await snap("beacon")
	m.teleport(5 if World.checkpoint(5) >= 0.0 else 10)
	m.interact()
	await snap("travel")
	m.extras.close()
	m.teleport(0)
	m.stats.nights = 1
	m.stats.clock = m.DAY_LENGTH + 3.0
	m.invulnerable = 99999.0
	for i in 330:
		await get_tree().physics_frame
	await snap("bloodmoon")
	m.stats.nights = 0
	m.stats.clock = 0.0
	for z in m.raiders:
		z.queue_free()
	m.raiders.clear()
	m.teleport(0)
	m.look.apply(false)
	m.tint.color = Color.WHITE
	await snap("look_bright")
	m.look.apply(true)
	for i in 120:
		await get_tree().physics_frame
	await snap("look_film")
	var haven := 4
	while not World.safe_roll(haven):
		haven += 1
	m.streamer.clear()
	m.streamer.origin = haven
	m.player.position = Vector2(220, -10)
	m.streamer.update(220.0, true)
	for i in 60:
		await get_tree().physics_frame
	await snap("totem")
	var border := 1
	while World.zone_of(border) == World.zone_of(border - 1) or World.is_water(border):
		border += 1
	m.streamer.clear()
	m.streamer.origin = border
	m.player.position = Vector2(40, -10)
	m.streamer.update(40, true)
	for i in 40:
		await get_tree().physics_frame
	await snap("border")
	m.stats.wood = 40
	m.stats.scrap = 40
	m.invulnerable = 999.0
	for plan in [[200.0, 0], [320.0, 1], [440.0, 2], [580.0, 3], [720.0, 4], [1180.0, 5], [870.0, 6], [1000.0, 7], [1090.0, 8]]:
		m.player.position = Vector2(plan[0], -2)
		for i in 6:
			await get_tree().physics_frame
		m.build(plan[1])
	m.stats.age += 200.0
	m.player.position = Vector2(850, -2)
	await snap("base")
	m.hud.menu.visible = true
	await snap("menu")
	m.hud.menu.visible = false
	m.stats.food = 35.0
	m.stats.water_level = 60.0
	m.stats.veg = 4
	m.player.position = Vector2(1440, -2)
	for i in 6:
		await get_tree().physics_frame
	m.interact()
	await snap("cook")
	m.cooking = false
	m.hud.menu.visible = false
	var at := 150.0
	for plan in [["walker", {"boss": true}], ["shambler", {"elite": true}], ["dog", {}], ["boar", {}]]:
		var z := Zombie.new()
		var data := {"hp": 40, "look": plan[0]}
		data.merge(plan[1])
		z.setup(data)
		z.z_index = 2
		z.position = Vector2(m.player.position.x - 560.0 + at, -5)
		z.chase_range = 0.0
		m.add_child(z)
		at += 230.0
	await snap("mobs")
	var safe := 4
	while not World.safe_roll(safe):
		safe += 1
	m.streamer.clear()
	m.streamer.origin = safe
	m.player.position = Vector2(420, -2)
	m.streamer.update(m.player.position.x, true)
	await snap("safe")
	m.player.position = Vector2(1900, -2)
	await snap("pump")
	m.stats.slot = 1
	m.player.charge = 0.6
	Input.action_press("attack")
	await snap("charge")
	Input.action_release("attack")
	m.hud.help.visible = true
	await snap("help")
	m.hud.help.visible = false
	var first_water := 0
	while not World.is_water(first_water):
		first_water += 1
	for spec in [["forest", 30], ["sea", first_water - 1], ["snow", 112], ["industrial", 142],
			["desert", 182]]:
		m.streamer.clear()
		m.streamer.origin = spec[1]
		m.player.position = Vector2(2300 if spec[0] == "sea" else 1100, -5)
		m.streamer.update(m.player.position.x, true)
		if spec[0] == "sea":
			m.stats.wood = 6
			m.stats.scrap = 4
			for i in 20:
				await get_tree().physics_frame
			m.interact()
		await snap(spec[0])
	DirAccess.remove_absolute("user://shot_save.json")
	get_tree().quit()
