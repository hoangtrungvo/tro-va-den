class_name Background
extends CanvasLayer
## Nen cuon theo toa do that. Moi zone co nen rieng, mo dan sang nhau o ranh gioi.

var zones := {}  # zone -> {"root": Node2D, "layers": [...]}


func _ready() -> void:
	layer = -10
	for zone in World.ZONES:
		var specs := [["background/bg_%s.jpg" % ("coast" if zone == "sea" else zone), 0.2]]
		if zone == "city":
			specs = [["background/sky.jpg", 0.05], ["background/midground.png", 0.3]]
		var root := Node2D.new()
		add_child(root)
		var layers := []
		for spec in specs:
			var t := Art.tex(spec[0])
			var k := 720.0 / t.get_height()
			var sprites := []
			for i in 4:
				var s := Sprite2D.new()
				s.texture = t
				s.centered = false
				s.scale = Vector2(k, k)
				root.add_child(s)
				sprites.append(s)
			layers.append([sprites, t.get_width() * k, spec[1]])
		zones[zone] = {"root": root, "layers": layers}
	var haze := ColorRect.new()  # lam nen nhat di de canh choi noi len
	haze.color = Color(0.8, 0.9, 1.0, 0.16)
	haze.size = Vector2(1280, 720)
	add_child(haze)


func scroll(logical_x: float) -> void:
	var w := World.CHUNK_W
	var from := World.zone_of(floori((logical_x - w) / w))
	var ahead := floori((logical_x + w) / w)
	var to := World.zone_of(ahead)
	var mix := 1.0
	if from != to:
		var half := World.ZONE_LEN / 2
		var boundary := (floori(float(ahead + half) / World.ZONE_LEN) * World.ZONE_LEN - half) * w
		mix = clampf((logical_x + w - boundary) / (2.0 * w), 0.0, 1.0)
	for zone in zones:
		zones[zone].root.visible = zone == from or zone == to
	zones[from].root.modulate.a = 1.0
	if from != to:
		zones[to].root.modulate.a = mix
		move_child(zones[from].root, 0)
		move_child(zones[to].root, 1)
	for zone in [from, to]:
		for l in zones[zone].layers:
			var width: float = l[1]
			var offset := fposmod(logical_x * l[2], width * 2.0)
			for i in 4:
				var s: Sprite2D = l[0][i]
				s.position.x = i * width - offset
				s.flip_h = i % 2 == 1
