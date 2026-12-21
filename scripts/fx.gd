class_name Fx
extends RefCounted
## Hieu ung chuyen dong: hat, khoi bui, xac nga.

static var _heights := {}


static func frame(set_name: String, name_: String) -> Texture2D:
	return load("res://art/sprites/anim_%s/%s.png" % [set_name, name_])


static func height(set_name: String, name_: String) -> float:
	## Chieu cao phan co hinh cua khung chuan, de moi bo khung cung co trong game.
	var key := set_name + "/" + name_
	if not _heights.has(key):
		_heights[key] = float(frame(set_name, name_).get_image().get_used_rect().size.y)
	return _heights[key]


static func show(sprite: Sprite2D, set_name: String, name_: String, ref: String, tall: float) -> void:
	sprite.texture = frame(set_name, name_)
	var k := tall / height(set_name, ref)
	sprite.scale = Vector2(k, k)
	sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0)


static func particles(amount: int, life: float, color: Color, size: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = life
	p.color = color
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.4
	return p


static func puff(parent: Node, at: Vector2, color: Color, amount := 8) -> void:
	var p := particles(amount, 0.5, color, 5.0)
	p.position = at
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector2.UP
	p.spread = 80.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 130.0
	p.gravity = Vector2(0, 300)
	p.z_index = 4
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.emitting = true
