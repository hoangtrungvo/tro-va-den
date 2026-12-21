class_name Juice
extends Node
## Cam giac danh: dung hinh, rung man, so sat thuong.

static var me: Juice

var camera: Camera2D
var frozen := 0  # so khung hinh con dung
var trauma := 0.0


func _ready() -> void:
	me = self


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if me == self:
		me = null


func _process(_delta: float) -> void:
	if frozen > 0:
		frozen -= 1
		if frozen == 0:
			Engine.time_scale = 1.0
	if camera:
		var power := trauma * trauma * 14.0  # binh phuong: cu nhe gan nhu khong rung
		camera.position = Vector2(randf_range(-power, power), randf_range(-power, power))
		trauma = maxf(trauma - 0.06, 0.0)


static func stop(count: int) -> void:
	if me:
		me.frozen = maxi(me.frozen, count)
		Engine.time_scale = 0.05


static func shake(amount: float) -> void:
	if me:
		me.trauma = minf(me.trauma + amount, 1.0)


static func text(parent: Node, at: Vector2, words: String, color: Color, big := false) -> void:
	var label := Label.new()
	label.text = words
	label.position = at + Vector2(randf_range(-22.0, 6.0), 0)
	label.z_index = 8
	label.add_theme_font_size_override("font_size", 26 if big else 18)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 5)
	parent.add_child(label)
	var rise := label.create_tween()
	rise.tween_property(label, "position:y", label.position.y - 46.0, 0.6).set_ease(Tween.EASE_OUT)
	rise.parallel().tween_property(label, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	rise.tween_callback(label.queue_free)
