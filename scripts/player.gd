class_name Player
extends CharacterBody2D

signal slashed
signal shot(direction: float, power: float)  # power 0..1: muc gong

const SPEED := 245.0
const JUMP := -700.0
const DASH := 680.0
const CAR_SPEED := 720.0  # khoang 55 km/h, vua du kham pha
const BOAT_SPEED := 420.0
const CHARGE_TIME := 0.9  # giu chuot chung nay giay la gong day

var lift := 0.0  # do cao doi tai cho dang dung (chi de ve)
var charge := -1.0  # am: khong gong
var bar: ColorRect
var bar_fill: ColorRect

var dry := false  # xe het xang (Main gan)
var vehicle := ""  # "", "jeep" hoac "boat"
var ride: Sprite2D
var foot_shape: CollisionShape2D
var ride_shape: CollisionShape2D
var camera: Camera2D

var facing := 1.0
var jumps := 0
var dash_time := 0.0
var dash_wait := 0.0
var attack_time := 0.0
var attack := ""
var pose := ""
var sprite: Sprite2D
var anim := 0.0
var hurt_time := 0.0
var idle_scale := Vector2.ONE
var was_on_floor := true
var dust: CPUParticles2D
var ghost_wait := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	z_index = 3
	sprite = Art.sprite("sprites/hero/idle.png", 92.0)
	add_child(sprite)
	Art.box(self, Vector2(30, 74), Vector2(0, -37))
	foot_shape = get_child(get_child_count() - 1)
	Art.box(self, Vector2(170, 70), Vector2(0, -35))
	ride_shape = get_child(get_child_count() - 1)
	ride_shape.disabled = true
	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.offset = Vector2(0, -170)
	add_child(cam)
	camera = cam
	dust = Fx.particles(40, 0.7, Color(0.86, 0.78, 0.62, 0.8), 7.0)
	dust.local_coords = false
	dust.direction = Vector2(-1, -0.4)
	dust.spread = 25.0
	dust.initial_velocity_min = 40.0
	dust.initial_velocity_max = 120.0
	dust.gravity = Vector2(0, -40)
	dust.emitting = false
	add_child(dust)
	bar = ColorRect.new()  # thanh gong tren dau
	bar.color = Color(0, 0, 0, 0.65)
	bar.position = Vector2(-27, -112)
	bar.size = Vector2(54, 8)
	bar.visible = false
	add_child(bar)
	bar_fill = ColorRect.new()
	bar_fill.position = Vector2(1, 1)
	bar.add_child(bar_fill)


func _set_pose(name_: String) -> void:
	## Ten dang tinh ("idle", "jump") hoac khung animation ("run:run0", "act:slash1").
	if pose == name_:
		return
	pose = name_
	if ":" in name_:
		var part := name_.split(":")
		Fx.show(sprite, part[0], part[1], "run0" if part[0] == "run" else "shoot0", 92.0)
	else:
		sprite.texture = Art.tex("sprites/hero/%s.png" % name_)
		var k := 92.0 / sprite.texture.get_height()
		sprite.scale = Vector2(k, k)
		sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0)


func flinch() -> void:
	hurt_time = 0.3


func do_slash() -> void:
	if attack_time <= 0.0:
		attack_time = 0.28
		attack = "slash"
		slashed.emit()


func do_shoot(power: float) -> void:
	cancel_charge()
	if attack_time <= 0.0:
		attack_time = 0.35
		attack = "shoot"
		shot.emit(facing, power)


func cancel_charge() -> void:
	charge = -1.0
	if bar:
		bar.visible = false


func set_vehicle(kind: String) -> void:
	cancel_charge()
	vehicle = kind
	velocity = Vector2.ZERO
	sprite.visible = kind == ""
	if ride:
		ride.queue_free()
		ride = null
	if kind != "":
		var path := "sprites/props/%s.png" % ("car" if kind == "jeep" else "boat")
		if kind == "jeep" and Chunk.modded:
			path = "sprites/farm/car_mod.png"
		ride = Art.sprite(path, Chunk.HEIGHTS[kind])
		add_child(ride)
	if dust:
		dust.emitting = false
	foot_shape.set_deferred("disabled", kind != "")
	ride_shape.set_deferred("disabled", kind == "")


func _drive(delta: float) -> void:
	var axis := Input.get_axis("left", "right")
	var car := vehicle == "jeep"
	var top := CAR_SPEED if car else BOAT_SPEED
	if car and dry and signf(velocity.x) != -axis:
		axis = 0.0  # het xang: chi con troi va phanh
	if axis != 0.0:
		var push := 450.0 if car else 400.0
		if signf(velocity.x) == -axis:
			push = 1800.0  # dang phanh
		velocity.x = move_toward(velocity.x, axis * top, push * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	if absf(velocity.x) > 5.0:
		facing = signf(velocity.x)
	elif axis != 0.0:
		facing = signf(axis)
	velocity.y += 1800.0 * delta
	if car and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = -450.0
	move_and_slide()
	ride.flip_h = facing < 0.0
	anim += delta
	var pace := clampf(absf(velocity.x) / 900.0, 0.0, 1.0)
	if car:  # xe nhun theo mat duong, tung bui o banh sau
		ride.position.y = lift + sin(anim * 38.0) * 3.0 * pace
		ride.rotation = sin(anim * 23.0) * 0.015 * pace \
				+ atan2(Terrain.at(position.x + 60.0) - Terrain.at(position.x - 60.0), 120.0)
		dust.color = Color(0.86, 0.78, 0.62, 0.8)
		dust.position = Vector2(-facing * 75.0, -10 + lift)
		dust.emitting = pace > 0.15 and is_on_floor()
	else:  # thuyen nhap nho, re nuoc
		ride.position.y = lift + sin(anim * 2.4) * 4.0
		ride.rotation = sin(anim * 1.7) * 0.035
		dust.color = Color(0.85, 0.97, 1.0, 0.85)
		dust.position = Vector2(-facing * 85.0, -4 + lift)
		dust.emitting = absf(velocity.x) > 60.0
	dust.direction = Vector2(-facing, -0.4)


func _physics_process(delta: float) -> void:
	lift = Terrain.at(position.x)
	bar.position.y = -112.0 + lift
	camera.offset.y = lerpf(camera.offset.y, -170.0 + lift, minf(delta * 8.0, 1.0))
	camera.offset.x = lerpf(camera.offset.x, facing * 260.0 if vehicle == "jeep" else 0.0, delta * 3.0)
	if vehicle != "":
		_drive(delta)
		return
	var axis := Input.get_axis("left", "right")
	if axis != 0.0 and charge < 0.0:  # dang gong thi giu huong ngam
		facing = signf(axis)
	dash_time -= delta
	dash_wait -= delta
	attack_time -= delta
	if is_on_floor():
		jumps = 0
	if Input.is_action_just_pressed("jump") and jumps < 2:
		velocity.y = JUMP
		jumps += 1
	if Input.is_action_just_pressed("dash") and dash_wait <= 0.0:
		dash_time = 0.18
		dash_wait = 0.8
	if Input.is_action_just_pressed("slash"):
		do_slash()
	if Input.is_action_just_pressed("shoot"):
		do_shoot(0.0)
	if charge >= 0.0:
		charge += delta
		var full := clampf(charge / CHARGE_TIME, 0.0, 1.0)
		bar.visible = true
		bar_fill.size = Vector2(52.0 * full, 6)
		bar_fill.color = Color("ff5a3c") if full >= 1.0 else Color("ffd257")

	velocity.x = facing * DASH if dash_time > 0.0 else axis * SPEED * (0.45 if charge >= 0.0 else 1.0)
	velocity.y = 0.0 if dash_time > 0.0 else velocity.y + 1800.0 * delta
	move_and_slide()

	anim += delta
	hurt_time -= delta
	ghost_wait -= delta
	sprite.flip_h = facing < 0.0
	sprite.position.y = lift
	if is_on_floor() and not was_on_floor:
		Fx.puff(get_parent(), position + Vector2(0, lift), Color(0.86, 0.78, 0.62, 0.9), 10)
	was_on_floor = is_on_floor()
	if dash_time > 0.0 and ghost_wait <= 0.0:
		ghost_wait = 0.04
		_ghost()

	if hurt_time > 0.0:
		_set_pose("act:hurt")
	elif attack_time > 0.0 and attack == "slash":
		_set_pose("act:slash%d" % clampi(int((0.28 - attack_time) / 0.094), 0, 2))
	elif attack_time > 0.0:
		_set_pose("act:shoot0" if attack_time > 0.2 else "act:shoot1")
	elif charge >= 0.0:
		_set_pose("act:shoot0")
	elif not is_on_floor():
		_set_pose("jump")
	elif axis != 0.0:
		_set_pose("run:run%d" % [0, 1, 2, 4][int(anim * 11.0) % 4])
		sprite.position.y = lift - absf(sin(anim * 17.0)) * 2.0
	else:
		_set_pose("idle")
		sprite.scale.y = sprite.scale.x * (1.0 + sin(anim * 2.5) * 0.015)  # tho


func _ghost() -> void:
	## Bong mo keo theo khi luot.
	var g := Sprite2D.new()
	g.texture = sprite.texture
	g.scale = sprite.scale
	g.offset = sprite.offset
	g.flip_h = sprite.flip_h
	g.position = position + Vector2(0, lift)
	g.modulate = Color(0.6, 0.8, 1.0, 0.5)
	g.z_index = 2
	get_parent().add_child(g)
	var fade := g.create_tween()
	fade.tween_property(g, "modulate:a", 0.0, 0.25)
	fade.tween_callback(g.queue_free)
