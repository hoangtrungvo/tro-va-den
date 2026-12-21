class_name FullMap
extends CanvasLayer
## Ban do the gioi toan man hinh (phim Tab): keo/cuon de xem cac vung, thanh pho,
## can cu da chiem, ham, choi canh, tram dung chan va bam nut de xem nhanh / dich chuyen.

const BasesScript = preload("res://scripts/bases.gd")
const RANGES := [500.0, 2000.0, 8000.0, 50000.0]  # met ve moi phia
const NAMES := ["500 m", "2 km", "8 km", "50 km"]

var main: Main
var zoom_level := 1
var view_center := 600.0  # toa do that (pixel) tai giua ban do
var dragging := false
var canvas: Control
var header_info: Label
var zoom_lbl: Label
var base_bar: HBoxContainer


func _ready() -> void:
	layer = 4
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.08, 0.82)
	shade.size = Vector2(1280, 720)
	add_child(shade)

	var card := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.09, 0.14, 0.96)
	st.border_color = Color(0.95, 0.82, 0.45, 0.45)
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	st.set_content_margin_all(20)
	st.shadow_color = Color(0, 0, 0, 0.55)
	st.shadow_size = 16
	card.add_theme_stylebox_override("panel", st)
	card.position = Vector2(56, 42)
	card.size = Vector2(1168, 636)
	add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	# Tieu de + thong so kham pha + nut dong
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vbox.add_child(top)

	var title := Label.new()
	title.text = "BẢN ĐỒ THẾ GIỚI"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("ffd257"))
	top.add_child(title)

	header_info = Label.new()
	header_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_info.add_theme_font_size_override("font_size", 15)
	header_info.add_theme_color_override("font_color", Color(0.84, 0.9, 0.98))
	top.add_child(header_info)

	zoom_lbl = Label.new()
	zoom_lbl.add_theme_font_size_override("font_size", 14)
	zoom_lbl.add_theme_color_override("font_color", Color("9fd4ff"))
	top.add_child(zoom_lbl)

	var close_btn := _btn("Đóng (Tab)", toggle)
	top.add_child(close_btn)

	# Khung ve ban do chinh
	canvas = Control.new()
	canvas.custom_minimum_size = Vector2(1124, 370)
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_draw_map)
	canvas.gui_input.connect(_on_canvas_input)
	vbox.add_child(canvas)

	# Hang nut nhanh den cac can cu da chiem
	var base_row := HBoxContainer.new()
	base_row.add_theme_constant_override("separation", 8)
	vbox.add_child(base_row)
	var blbl := Label.new()
	blbl.text = "Căn cứ của bạn:"
	blbl.add_theme_font_size_override("font_size", 14)
	blbl.add_theme_color_override("font_color", Color("ffd257"))
	base_row.add_child(blbl)
	base_bar = HBoxContainer.new()
	base_bar.add_theme_constant_override("separation", 8)
	base_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_row.add_child(base_bar)

	# Thanh nut thao tac nhanh + huong dan
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	vbox.add_child(foot)
	foot.add_child(_btn("Về vị trí bạn (Space)", func():
		view_center = main.streamer.logical_x(main.player.position.x)
		canvas.queue_redraw()))
	foot.add_child(_btn("Thu nhỏ (-)", func(): _step_zoom(1)))
	foot.add_child(_btn("Phóng to (+)", func(): _step_zoom(-1)))
	var hint := Label.new()
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.text = "Kéo chuột / A-D: di chuyển bản đồ  ·  Cuộn chuột / M: thu phóng  ·  Tab / Esc: đóng"
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
	foot.add_child(hint)


func _btn(text: String, call_fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 13)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.14, 0.19, 0.28, 0.95)
	st.border_color = Color(1, 1, 1, 0.24)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(6)
	st.content_margin_left = 10
	st.content_margin_right = 10
	var hover := st.duplicate()
	hover.bg_color = Color(0.22, 0.3, 0.44, 0.98)
	hover.border_color = Color("ffd257")
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.pressed.connect(call_fn)
	return b


func toggle() -> void:
	visible = not visible
	if visible:
		view_center = main.streamer.logical_x(main.player.position.x)
		_refresh_header()
		_rebuild_base_buttons()
		canvas.queue_redraw()


func _step_zoom(delta_step: int) -> void:
	zoom_level = clampi(zoom_level + delta_step, 0, RANGES.size() - 1)
	_refresh_header()
	canvas.queue_redraw()


func _refresh_header() -> void:
	var logical := main.streamer.logical_x(main.player.position.x)
	var km := (logical - 600.0) / World.PX_PER_M / 1000.0
	var bases_n: int = main.stats.get("bases", {}).size()
	var cities_n: int = main.stats.get("discovered", []).size()
	var notes_n := int(main.stats.get("diaries", 0))
	header_info.text = "Vị trí: %+.2f km   ·   Căn cứ: %d   ·   Thành phố: %d   ·   Nhật ký: %d   ·   Ngày %d" \
			% [km, bases_n, cities_n, notes_n, int(main.stats.day)]
	zoom_lbl.text = "Tầm nhìn: ±%s" % NAMES[zoom_level]


func _rebuild_base_buttons() -> void:
	for ch in base_bar.get_children():
		ch.queue_free()
	base_bar.add_child(_btn("Trạm 9", func():
		view_center = 640.0
		canvas.queue_redraw()))
	var bases_dict: Dictionary = main.stats.get("bases", {})
	var count := 0
	for key in bases_dict:
		if count >= 6:
			break
		var b: Dictionary = bases_dict[key]
		var target_x := float(b.chunk) * World.CHUNK_W + float(b.x)
		var label := str(b.get("name", "Căn cứ"))
		base_bar.add_child(_btn(label, func():
			view_center = target_x
			canvas.queue_redraw()))
		count += 1
	if bases_dict.is_empty():
		var tip := Label.new()
		tip.text = "Chưa chiếm căn cứ nào (bấm C trên đất đã dọn sạch, hoặc E trong Hầm / Chòi canh)"
		tip.add_theme_font_size_override("font_size", 13)
		tip.add_theme_color_override("font_color", Color(0.68, 0.74, 0.82))
		base_bar.add_child(tip)


func _on_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_step_zoom(-1)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_step_zoom(1)
	elif event is InputEventMouseMotion and dragging:
		var span: float = RANGES[zoom_level] * World.PX_PER_M
		view_center -= event.relative.x / maxf(canvas.size.x / 2.0, 1.0) * span
		view_center = clampf(view_center, -World.MAX_CHUNK * World.CHUNK_W, World.MAX_CHUNK * World.CHUNK_W)
		canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_TAB:
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not visible:
		return
	var span: float = RANGES[zoom_level] * World.PX_PER_M
	match event.keycode:
		KEY_ESCAPE:
			toggle()
		KEY_M:
			zoom_level = (zoom_level + 1) % RANGES.size()
			_refresh_header()
			canvas.queue_redraw()
		KEY_EQUAL, KEY_KP_ADD:
			_step_zoom(-1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			_step_zoom(1)
		KEY_A, KEY_LEFT:
			view_center -= span * 0.25
			canvas.queue_redraw()
		KEY_D, KEY_RIGHT:
			view_center += span * 0.25
			canvas.queue_redraw()
		KEY_SPACE:
			view_center = main.streamer.logical_x(main.player.position.x)
			canvas.queue_redraw()
		_:
			return
	get_viewport().set_input_as_handled()


func _px(logical: float) -> float:
	var span: float = RANGES[zoom_level] * World.PX_PER_M
	return canvas.size.x / 2.0 + (logical - view_center) / span * canvas.size.x / 2.0


func _draw_text(at: Vector2, text: String, sz: int, col := Color.WHITE) -> void:
	var f := ThemeDB.fallback_font
	canvas.draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(0, 0, 0, 0.9))
	canvas.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func _draw_map() -> void:
	var w := canvas.size.x
	var h := canvas.size.y
	var strip_y := 84.0
	var strip_h := 136.0
	var span: float = RANGES[zoom_level] * World.PX_PER_M
	var font := ThemeDB.fallback_font

	# Nen ban do
	canvas.draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.06, 0.1, 0.95))
	canvas.draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.15), false, 1.0)

	# Dai mau cac vung dia ly
	var segments := []
	for px in range(0, int(w), 3):
		var at := view_center + (px - w / 2.0) / (w / 2.0) * span
		var index := floori(at / World.CHUNK_W)
		var zone := World.zone_of(index)
		var color := Color(World.ZONES[zone].color)
		if World.is_water(index):
			color = Color("1f6f99")
		elif not World.city_info(index).is_empty():
			color = Color("6b6248")
		canvas.draw_rect(Rect2(px, strip_y, 3, strip_h), color.darkened(0.42))
		if segments.is_empty() or segments[-1][2] != zone:
			segments.append([px, px + 3, zone])
		else:
			segments[-1][1] = px + 3

	# Duong luoi & truc giua con duong
	canvas.draw_rect(Rect2(0, strip_y, w, strip_h), Color(1, 1, 1, 0.45), false, 1.5)
	canvas.draw_line(Vector2(0, strip_y + strip_h * 0.5), Vector2(w, strip_y + strip_h * 0.5),
			Color(1, 1, 1, 0.2), 1.5)

	# Thanh da kham pha
	for seen in main.stats.visited:
		var a := clampf(_px(seen[0] * World.CHUNK_W), 0.0, w)
		var b := clampf(_px((seen[1] + 1) * World.CHUNK_W), 0.0, w)
		if b > a:
			canvas.draw_rect(Rect2(a, strip_y + strip_h + 4, b - a, 6), Color("7de2ff"))

	# Ten vung
	for s in segments:
		var zname: String = World.ZONES[s[2]].name
		var wide := font.get_string_size(zname, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		if s[1] - s[0] > wide + 12.0:
			_draw_text(Vector2(s[0] + 6.0, strip_y - 10.0), zname, 14, Color(0.92, 0.95, 1.0))

	# Thuoc do khoang cach
	for step_i in range(-4, 5):
		var gx := w * 0.5 + step_i * (w * 0.125)
		canvas.draw_line(Vector2(gx, strip_y + strip_h), Vector2(gx, strip_y + strip_h + 14),
				Color(1, 1, 1, 0.35), 1.0)
		var world_x := view_center + (step_i * 0.25) * span
		var km := (world_x - 600.0) / World.PX_PER_M / 1000.0
		var lbl := "%+.1f km" % km
		var lw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		_draw_text(Vector2(gx - lw * 0.5, strip_y + strip_h + 28), lbl, 11, Color(0.7, 0.78, 0.88))

	# Thu thap dia diem trong tam nhin
	var left_c := clampi(floori((view_center - span) / World.CHUNK_W) - 1, -World.MAX_CHUNK, World.MAX_CHUNK)
	var right_c := clampi(ceili((view_center + span) / World.CHUNK_W) + 1, -World.MAX_CHUNK, World.MAX_CHUNK)
	var show_detail := right_c - left_c <= 180
	var marks := []  # [logical_x, color, label, shape, row]
	if show_detail:
		for i in range(left_c, right_c + 1):
			var ci := World.city_info(i)
			if not ci.is_empty() and int(ci.part) == 1:
				marks.append([(float(i) + 0.5) * World.CHUNK_W, Color("ffd257"), str(ci.name), "city", 0])
			if main.world.is_safe(i) and not main.bases.is_base(i):
				marks.append([(float(i) + 0.5) * World.CHUNK_W, Color("39e65a"), "Khu an toàn", "safe", 1])
			var spot := World.site(i)
			if spot.kind != "" and not main.bases.is_base(i):
				marks.append([i * World.CHUNK_W + spot.x,
						Color("d9a05b") if spot.kind == "tower" else Color("c9ced6"),
						"Chòi" if spot.kind == "tower" else "Hầm", spot.kind, 0])
	# Luon ve Tram 9, tat ca Can cu da chiem, Tram da thap, Xe, Thuyen, SOS
	marks.append([640.0, Color("5ab0ff"), "Trạm 9", "station", 1])
	for b in main.stats.get("bases", {}).values():
		var bcol: Color = BasesScript.TYPES.get(str(b.type), BasesScript.TYPES.outpost).color
		marks.append([float(b.chunk) * World.CHUNK_W + float(b.x), bcol, str(b.name), "base", 1])
	for i in Chunk.lit:
		if i != 0:
			marks.append([i * World.CHUNK_W + World.checkpoint(i), Color("39e0ff"), "Trạm #%d" % i, "flag", 1])
	if main.stats.car_at != null and main.player.vehicle != "jeep":
		marks.append([float(main.stats.car_at), Color("ff9a3d"), "Xe", "car", 1])
	if main.stats.boat_at != null and main.player.vehicle != "boat":
		marks.append([float(main.stats.boat_at), Color.WHITE, "Thuyền", "boat", 1])
	for em in main.extras.marks():
		marks.append([em[0], em[1], em[2], "sos", 0])

	var last_lbl_x := [-999.0, -999.0]
	marks.sort_custom(func(a, b): return a[0] < b[0])
	for m in marks:
		var x := _px(float(m[0]))
		if x < 12.0 or x > w - 12.0:
			continue
		var row := int(m[4])
		var y := strip_y + (38.0 if row == 0 else 98.0)
		Minimap.draw_icon(canvas, Vector2(x, y), str(m[3]), m[1], 1.35)
		var text := str(m[2])
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		if x - tw * 0.5 > last_lbl_x[row] + 10.0:
			var ty := (strip_y + 18.0) if row == 0 else (strip_y + strip_h - 8.0)
			_draw_text(Vector2(clampf(x - tw * 0.5, 6.0, w - tw - 6.0), ty), text, 12, m[1].lightened(0.25))
			last_lbl_x[row] = x + tw * 0.5

	# Vi tri nguoi choi
	var player_x := _px(main.streamer.logical_x(main.player.position.x))
	if player_x >= 0.0 and player_x <= w:
		canvas.draw_line(Vector2(player_x, strip_y - 4), Vector2(player_x, strip_y + strip_h + 4),
				Color("ff5757"), 2.5)
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(player_x - 8, strip_y - 16), Vector2(player_x + 8, strip_y - 16),
			Vector2(player_x, strip_y - 4)]), Color("ff4747"))
		_draw_text(Vector2(player_x - 14, strip_y - 22), "BẠN", 12, Color("ff8080"))

	# Chu thich (Legend) gon gang phia duoi ban do
	var legend_items := [
		["station", Color("5ab0ff"), "Trạm 9"],
		["base", Color("4df28a"), "Căn cứ của bạn"],
		["city", Color("ffd257"), "Thành phố"],
		["safe", Color("39e65a"), "Khu an toàn"],
		["bunker", Color("c9ced6"), "Hầm trú ẩn"],
		["tower", Color("d9a05b"), "Chòi canh"],
		["flag", Color("39e0ff"), "Trạm dừng"],
		["car", Color("ff9a3d"), "Xe"],
		["boat", Color.WHITE, "Thuyền"],
		["sos", Color("ff4747"), "SOS"],
	]
	var lx := 18.0
	var ly := h - 34.0
	for item in legend_items:
		Minimap.draw_icon(canvas, Vector2(lx, ly), item[0], item[1], 1.0)
		_draw_text(Vector2(lx + 14, ly + 4), item[2], 12, Color(0.88, 0.92, 0.98))
		lx += font.get_string_size(item[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 38.0
