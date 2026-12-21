class_name Zombie
extends CharacterBody2D

var hp := 3
var speed := 55.0
var look := "shambler"
var target: Node2D  # do Main gan moi khung hinh
var chase_range := 420.0
var bite_cooldown := 0.0
var sprite: Sprite2D
var time := randf() * 10.0
var attack_time := 0.0
var hurt_time := 0.0
var pose := ""
var blocked := false  # dang bi hang rao chan
var slow := 1.0  # den pha lam cham
var elite := false
var boss := false
var size := 1.0  # he so to hon binh thuong
var tall := 84.0
var power := 1  # so tim mat moi nhat can
var base_tint := Color.WHITE
var bar: ColorRect
var bar_back: ColorRect
var knock := 0.0
var lift := 0.0  # do cao doi tai cho dang dung (chi de ve)


func setup(data: Dictionary) -> void:
	hp = int(data.hp)
	look = data.look
	speed = {"runner": 85.0, "riot": 34.0, "spitter": 38.0}.get(look, 46.0)
	speed = {"dog": 105.0, "boar": 68.0}.get(look, speed)
	tall = {"dog": 58.0, "boar": 76.0}.get(look, 84.0)
	elite = data.get("elite", false)
	boss = data.get("boss", false)
	if look == "boar":
		power = 2
	if elite:
		size = 1.35
		speed *= 1.15
		power = 2
		base_tint = Color(1.0, 0.85, 0.35)
	if boss:
		size = 2.2
		speed = 42.0
		power = 2
		look = "boss"  # bo khung rieng
	tall *= size
	collision_layer = 4
	collision_mask = 1
	sprite = Sprite2D.new()
	add_child(sprite)
	_pose("walk0")
	sprite.modulate = base_tint
	Art.box(self, Vector2(30, 70) if tall >= 70.0 else Vector2(30, tall), Vector2(0, -minf(tall, 70.0) / 2.0))
	if elite or boss:
		_bar(int(data.hp) if not data.has("max") else int(data.max))


var max_hp := 1


func _bar(full: int) -> void:
	max_hp = maxi({true: 40, false: full}[boss], 1)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.6)
	back.size = Vector2(50.0 * size, 7)
	back.position = Vector2(-25.0 * size, -tall - 14.0)
	add_child(back)
	bar_back = back
	bar = ColorRect.new()
	bar.color = Color("ff4d4d") if boss else Color("ffc43a")
	bar.position = Vector2(1, 1)
	bar.size = Vector2(back.size.x - 2.0, 5)
	back.add_child(bar)


func _pose(name_: String) -> void:
	if pose != name_:
		pose = name_
		Fx.show(sprite, look, name_, "walk0", tall)


func bite(wait: float) -> void:
	bite_cooldown = wait
	attack_time = 0.35


func hurt(amount: int, push: float) -> void:
	hp -= amount
	knock = push * 14.0 / (size * size)  # vang ra roi cham dan
	Juice.text(get_parent(), position + Vector2(0, -tall - 6.0 + lift), str(amount),
			Color("ffffff") if amount < 3 else Color("ff9a3d"), amount >= 3)
	Juice.stop(3 if amount < 3 else 5)
	if bar:
		bar.size.x = (50.0 * size - 2.0) * clampf(float(hp) / max_hp, 0.0, 1.0)
	hurt_time = 0.25
	sprite.modulate = Color(2, 0.6, 0.6)
	Fx.puff(get_parent(), position + Vector2(0, -50 + lift), Color("8fbf4a"), 7)


func _physics_process(delta: float) -> void:
	time += delta
	lift = Terrain.at(global_position.x)
	sprite.position.y = lift
	if bar_back:
		bar_back.position.y = -tall - 14.0 + lift
	bite_cooldown -= delta
	attack_time -= delta
	hurt_time -= delta
	sprite.modulate = sprite.modulate.lerp(base_tint, delta * 8.0)
	velocity.x = 0.0
	if target and absf(target.global_position.x - global_position.x) < chase_range:
		var dir := signf(target.global_position.x - global_position.x)
		if absf(target.global_position.x - global_position.x) > 24.0:
			velocity.x = dir * speed * slow
		if blocked:
			velocity.x = 0.0
		if dir != 0.0:
			sprite.flip_h = dir < 0  # khung animation quay sang phai
	if absf(knock) > 20.0:
		velocity.x = knock
	knock = move_toward(knock, 0.0, 2600.0 * delta)
	velocity.y += 1800.0 * delta
	move_and_slide()

	if hurt_time > 0.0:
		_pose("hurt")
	elif attack_time > 0.0:
		_pose("attack")
	elif velocity.x != 0.0:
		_pose("walk%d" % (int(time * speed / 11.0) % 4))
	else:
		_pose("walk0")
