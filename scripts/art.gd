class_name Art
extends RefCounted


static func tex(path: String) -> Texture2D:
	return load("res://art/" + path)


static func sprite(path: String, height: float) -> Sprite2D:
	## Sprite cao `height` pixel, goc toa do nam o chan.
	var s := Sprite2D.new()
	s.texture = tex(path)
	var k := height / s.texture.get_height()
	s.scale = Vector2(k, k)
	s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	return s


static func box(parent: CollisionObject2D, size: Vector2, at: Vector2, one_way := false) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = at
	shape.one_way_collision = one_way
	parent.add_child(shape)


static var _sets := {}


static func zone_set(zone: String, kind: String) -> Array:
	## Tat ca anh cong trinh ("struct") hoac chi tiet ("detail") cua mot zone.
	var key := zone + "/" + kind
	if not _sets.has(key):
		var list := []
		while ResourceLoader.exists("res://art/sprites/zones/%s/%d.png" % [key, list.size()]):
			list.append(load("res://art/sprites/zones/%s/%d.png" % [key, list.size()]))
		_sets[key] = list
	return _sets[key]
