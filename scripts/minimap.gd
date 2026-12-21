class_name Minimap
extends Control
## Ban do nho goc tren phai: dai mau theo vung, icon ro rang tung loai dia diem,
## phim M doi muc thu phong, phim Tab mo ban do lon.

const RANGES := [200.0, 2000.0, 1000000.0]  # met ve moi phia
const NAMES := ["200 m", "2 km", "toàn bộ"]
const LOW := ["flag", "station", "base", "safe", "car", "boat", "sos", "dot"]
const ALWAYS := ["Trạm", "Căn cứ", "Xe", "Thuyền", "SOS"]  # ngoai tam van ghim o mep
var zoom_level := 0
var center := 0.0  # toa do that, pixel
var visited := []
var marks := []  # [toa do that, mau, ten, hinh]


func _ready() -> void:
	size = Vector2(360, 128)


func _middle() -> float:
	return 0.0 if zoom_level == 2 else center


func _x(logical: float) -> float:
	var span: float = RANGES[zoom_level] * World.PX_PER_M
	return size.x / 2.0 + (logical - _middle()) / span * size.x / 2.0


func _words(at: Vector2, words: String, font_size: int, color := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, 0.85))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func draw_icon(canvas: CanvasItem, at: Vector2, shape: String, color: Color, scale := 1.0) -> void:
	## Bo icon vector dong nhat cho ca Mini Map va Full Map.
	canvas.draw_set_transform(at, 0.0, Vector2(scale, scale))
	var dark := Color(0.04, 0.06, 0.1, 0.92)
	var hi := color.lightened(0.35)
	match shape:
		"station":  # Tram 9: mai nha + ang-ten
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(0, -8), Vector2(8, -1), Vector2(6, -1), Vector2(6, 7),
				Vector2(-6, 7), Vector2(-6, -1), Vector2(-8, -1)]), dark)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(0, -6), Vector2(6, -1), Vector2(-6, -1)]), hi)
			canvas.draw_rect(Rect2(Vector2(-4.5, -1), Vector2(9, 6.5)), color)
			canvas.draw_rect(Rect2(Vector2(-1.5, 1.5), Vector2(3, 4)), dark)
		"base":  # Can cu da chiem: khien phao dai + cham sang
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(0, -8.5), Vector2(7.5, -4.5), Vector2(6.5, 2.5),
				Vector2(0, 8.5), Vector2(-6.5, 2.5), Vector2(-7.5, -4.5)]), dark)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(0, -6.5), Vector2(5.5, -3.5), Vector2(4.8, 1.8),
				Vector2(0, 6.5), Vector2(-4.8, 1.8), Vector2(-5.5, -3.5)]), color)
			canvas.draw_circle(Vector2(0, -0.5), 2.1, Color.WHITE)
		"safe":  # Khu an toan tu nhien: thoi xanh + loi sang
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(0, -7.5), Vector2(7, 0), Vector2(0, 7.5), Vector2(-7, 0)]), dark)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(0, -5.5), Vector2(5, 0), Vector2(0, 5.5), Vector2(-5, 0)]), color)
			canvas.draw_circle(Vector2.ZERO, 1.8, hi)
		"city":  # Thanh pho: 3 toa nha + cua so sang
			canvas.draw_rect(Rect2(Vector2(-8, -7), Vector2(16, 14)), dark)
			canvas.draw_rect(Rect2(Vector2(-6.5, -1.5), Vector2(4, 7.5)), color.darkened(0.15))
			canvas.draw_rect(Rect2(Vector2(-2, -5.5), Vector2(4.5, 11.5)), color)
			canvas.draw_rect(Rect2(Vector2(3, -3), Vector2(3.5, 9)), color.darkened(0.1))
			canvas.draw_rect(Rect2(Vector2(-0.8, -3.5), Vector2(2, 2)), dark)
			canvas.draw_rect(Rect2(Vector2(-0.8, 0.5), Vector2(2, 2)), dark)
		"bunker":  # Ham tru an: vom be tong + cua ham
			canvas.draw_rect(Rect2(Vector2(-7.5, -5.5), Vector2(15, 12)), dark)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(-6, 5), Vector2(-6, -1), Vector2(-3.5, -4),
				Vector2(3.5, -4), Vector2(6, -1), Vector2(6, 5)]), color)
			canvas.draw_rect(Rect2(Vector2(-2.5, 0), Vector2(5, 5)), dark)
			canvas.draw_line(Vector2(-2.5, 2.2), Vector2(2.5, 2.2), hi, 1.0)
		"tower":  # Choi canh: khung cao + dai quan sat
			canvas.draw_rect(Rect2(Vector2(-6.5, -7.5), Vector2(13, 4)), dark)
			canvas.draw_line(Vector2(-4.5, -4), Vector2(-6, 7), dark, 3.0)
			canvas.draw_line(Vector2(4.5, -4), Vector2(6, 7), dark, 3.0)
			canvas.draw_line(Vector2(-4, -4), Vector2(-5.5, 6.5), color, 1.6)
			canvas.draw_line(Vector2(4, -4), Vector2(5.5, 6.5), color, 1.6)
			canvas.draw_line(Vector2(-4.5, 2), Vector2(4.5, 2), color, 1.3)
			canvas.draw_rect(Rect2(Vector2(-5.5, -6.5), Vector2(11, 2.8)), hi)
		"flag":  # Tram dung chan: cot co + la co tam giac
			canvas.draw_line(Vector2(-3.5, 7.5), Vector2(-3.5, -8), dark, 3.8)
			canvas.draw_line(Vector2(-3.5, 7.5), Vector2(-3.5, -8), Color.WHITE, 1.8)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(-2.5, -8), Vector2(7.5, -4.2), Vector2(-2.5, -0.5)]), color)
		"car":  # Xe o to: than xe + mui + 2 banh
			canvas.draw_rect(Rect2(Vector2(-8, -3), Vector2(16, 7)), dark)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(-4.5, -6), Vector2(3.5, -6), Vector2(5.5, -2), Vector2(-6.5, -2)]), hi)
			canvas.draw_rect(Rect2(Vector2(-7, -2), Vector2(14, 5)), color)
			canvas.draw_circle(Vector2(-4, 4), 2.3, dark)
			canvas.draw_circle(Vector2(4, 4), 2.3, dark)
			canvas.draw_circle(Vector2(-4, 4), 1.1, Color.WHITE)
			canvas.draw_circle(Vector2(4, 4), 1.1, Color.WHITE)
		"boat":  # Thuyen: than thuyen + buom
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(-7.5, 1), Vector2(7.5, 1), Vector2(4.5, 6), Vector2(-4.5, 6)]), dark)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(-6, 1.8), Vector2(6, 1.8), Vector2(3.8, 5), Vector2(-3.8, 5)]), color)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(-1, 1), Vector2(-1, -7), Vector2(5.5, -1)]), hi)
		"sos":  # Tin hieu SOS: cham do + vong canh bao
			canvas.draw_circle(Vector2.ZERO, 7.5, dark)
			canvas.draw_arc(Vector2.ZERO, 6.2, 0.0, TAU, 16, color, 1.6)
			canvas.draw_circle(Vector2.ZERO, 3.2, hi)
		_:
			canvas.draw_circle(Vector2.ZERO, 5.0, dark)
			canvas.draw_circle(Vector2.ZERO, 3.6, color)
	canvas.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	# Nen khung mini map gon gang
	draw_rect(Rect2(-6, -24, size.x + 12, size.y + 30), Color(0.05, 0.07, 0.12, 0.78))
	draw_rect(Rect2(-6, -24, size.x + 12, size.y + 30), Color(1, 1, 1, 0.18), false, 1.0)

	var span: float = RANGES[zoom_level] * World.PX_PER_M
	var segments := []  # [bat dau, ket thuc, vung]
	for px in range(0, int(size.x), 2):
		var at := _middle() + (px - size.x / 2.0) / (size.x / 2.0) * span
		var index := floori(at / World.CHUNK_W)
		var zone := World.zone_of(index)
		var color := Color(World.ZONES[zone].color)
		if World.is_water(index):
			color = Color("1f6f99")
		draw_rect(Rect2(px, 16, 2, 44), color.darkened(0.45))
		if segments.is_empty() or segments[-1][2] != zone:
			segments.append([px, px + 2, zone])
		else:
			segments[-1][1] = px + 2
	draw_rect(Rect2(0, 16, size.x, 44), Color(1, 1, 1, 0.5), false, 1.0)
	draw_line(Vector2(0, 38), Vector2(size.x, 38), Color(1, 1, 1, 0.16), 1.0)
	for seen in visited:
		var a := clampf(_x(seen[0] * World.CHUNK_W), 0.0, size.x)
		var b := clampf(_x((seen[1] + 1) * World.CHUNK_W), 0.0, size.x)
		if b > a:
			draw_rect(Rect2(a, 62, b - a, 3), Color(0.95, 0.98, 1.0, 0.9))
	var font := ThemeDB.fallback_font
	for s in segments:  # ten vung, chi ghi khi du cho
		var zname: String = World.ZONES[s[2]].name
		var wide := font.get_string_size(zname, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		if s[1] - s[0] > wide + 6.0:
			_words(Vector2(s[0] + 4.0, 12), zname, 12)
	var legend := {}
	for m in marks:
		var x := _x(m[0])
		if x < 8.0 or x > size.x - 8.0:
			if not m[2] in ALWAYS:
				continue
			x = clampf(x, 8.0, size.x - 8.0)
		draw_icon(self, Vector2(x, 49 if m[3] in LOW else 27), m[3], m[1], 1.0)
		legend[m[2]] = m
	var me := _x(center)
	draw_line(Vector2(me, 16), Vector2(me, 60), Color.WHITE, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(me - 6, 4), Vector2(me + 6, 4),
			Vector2(me, 15)]), Color("ff4747"))
	if zoom_level < 2:  # thang do: hai dau dai cach minh bao xa
		var reach: String = NAMES[zoom_level]
		_words(Vector2(0, 76), "< " + reach, 11, Color(1, 1, 1, 0.7))
		var right := reach + " >"
		_words(Vector2(size.x - font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x, 76),
				right, 11, Color(1, 1, 1, 0.7))
	var at := Vector2(10, 96)
	var shown := 0
	for lname in legend:
		if shown >= 8:
			break
		var wide := font.get_string_size(lname, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 26.0
		if at.x + wide > size.x - 2.0:
			at = Vector2(10, at.y + 18.0)
		draw_icon(self, at + Vector2(0, -4), legend[lname][3], legend[lname][1], 0.85)
		_words(at + Vector2(12, 0), lname, 12)
		at.x += wide
		shown += 1
	var hint := "M: %s   ·   Tab: bản đồ lớn" % NAMES[zoom_level]
	_words(Vector2(size.x - font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x, -9),
			hint, 11, Color(0.85, 0.92, 1.0, 0.85))
