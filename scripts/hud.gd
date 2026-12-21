class_name Hud
extends CanvasLayer
## Giao dien gon: mau va pin goc trai, ngay dem o giua, mini map goc phai.

const RESOURCES := [["bolts", "bolt"], ["cans", "canned_food"], ["caps", "bottle_cap"],
		["wood", "wood"], ["scrap", "scrap"], ["seeds", "seed"], ["veg", "veg"],
		["water", "water"], ["meal", "meal"],
		["gas", "jerrycan"]]
const INK := Color(0.07, 0.1, 0.16, 0.62)

var hearts := []
var uv: ProgressBar
var food_bar: ProgressBar
var water_bar: ProgressBar
var counts := {}
var day_label: Label
var clock_bar: ProgressBar
var map := Minimap.new()
var place: Label
var message_box: PanelContainer
var message: Label
var message_time := 0.0
var prompt_box: PanelContainer
var prompt: Label
var speed: Label
var help: Control
var menu: Control
var menu_title: Label
var menu_text: Label
var menu_footer: Label
var slots := []
var slot_parts := []  # moi o: [khung, hinh, so]
var fuel_bar: ProgressBar
var fuel_label: Label
var car_bar: ProgressBar
var car_label: Label


func _ready() -> void:
	layer = 2
	# trai tren: mau, pin, tai nguyen
	_panel(Rect2(12, 12, 172, 100))
	for i in 5:
		hearts.append(_icon("heart_full", Rect2(22 + i * 31, 20, 27, 25)))
	_icon("battery", Rect2(22, 51, 12, 20))
	uv = _bar(Rect2(40, 56, 134, 10), Color("b36bff"))
	_icon("canned_food", Rect2(19, 72, 17, 17))
	food_bar = _bar(Rect2(40, 75, 134, 10), Color("ffa23e"))
	_icon("water", Rect2(19, 90, 17, 17))
	water_bar = _bar(Rect2(40, 94, 134, 10), Color("4cc3ff"))
	_panel(Rect2(12, 118, 590, 34))
	for i in RESOURCES.size():
		var x := 20.0 + i * 58.0
		_icon(RESOURCES[i][1], Rect2(x, 124, 22, 22))
		counts[RESOURCES[i][0]] = _label(Rect2(x + 23, 123, 34, 24), 17, HORIZONTAL_ALIGNMENT_LEFT)

	# giua tren: ngay, thanh thoi gian (ban dem: do ben may loc)
	_panel(Rect2(540, 12, 200, 48))
	day_label = _label(Rect2(540, 13, 200, 24), 17, HORIZONTAL_ALIGNMENT_CENTER)
	clock_bar = _bar(Rect2(560, 42, 160, 8), Color("ffd257"))

	# phai tren: mini map
	_panel(Rect2(894, 10, 376, 178))
	place = _label(Rect2(906, 12, 230, 22), 14, HORIZONTAL_ALIGNMENT_LEFT)
	map.position = Vector2(904, 52)
	add_child(map)

	var toast := _toast(68, 20)
	message_box = toast[0]
	message = toast[1]
	var ask := _toast(600, 19)
	prompt_box = ask[0]
	prompt = ask[1]

	for i in Main.SLOTS.size():  # thanh do phia duoi
		var x := 379.0 + i * 58.0
		var box := Panel.new()
		box.position = Vector2(x, 656)
		box.size = Vector2(52, 52)
		add_child(box)
		slots.append(box)
		var icon = _icon(Main.SLOTS[i][1], Rect2(x + 9, 666, 34, 34))
		var number := _label(Rect2(x + 4, 655, 20, 18), 12, HORIZONTAL_ALIGNMENT_LEFT)
		number.text = str(i + 1)
		slot_parts.append([box, icon, number])

	fuel_bar = _bar(Rect2(1100, 638, 160, 10), Color("ff7a3a"))
	fuel_label = _label(Rect2(1040, 614, 220, 22), 14, HORIZONTAL_ALIGNMENT_RIGHT)

	car_bar = _bar(Rect2(1100, 598, 160, 10), Color("7ddc6a"))
	car_label = _label(Rect2(960, 574, 300, 22), 14, HORIZONTAL_ALIGNMENT_RIGHT)

	speed = _label(Rect2(1040, 650, 220, 40), 32, HORIZONTAL_ALIGNMENT_RIGHT)
	_label(Rect2(880, 690, 388, 22), 13, HORIZONTAL_ALIGNMENT_RIGHT).text = "Tab bản đồ   ·   C chiếm cứ   ·   B xây   ·   H phím"

	# Popup Huong dan phim (can giua, 2 cot keycap ro rang)
	help = _modal_root()
	var help_box := _modal_card(help, "HƯỚNG DẪN ĐIỀU KHIỂN", 760.0)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 8)
	help_box.add_child(grid)
	var controls_list := [
		["A / D", "Đi bộ, lái xe, chèo thuyền"],
		["Space", "Nhảy (bấm 2 lần nhảy đôi)"],
		["Q", "Lướt né nhanh"],
		["Chuột trái", "Đánh / bắn (nỏ: giữ để gồng)"],
		["1 - 9", "Đổi vũ khí & vật phẩm"],
		["E", "Mở, nói chuyện, vào nhà, lên xe"],
		["B", "Mở bảng xây dựng"],
		["C", "Chiếm vùng / thành phố làm căn cứ"],
		["V", "Cho người cứu được ở lại căn cứ"],
		["G", "Gieo hạt (trên đất sạch)"],
		["R / F", "Uống nước (đổ xăng) / Đặt bẫy (sửa xe)"],
		["Tab / M", "Bản đồ toàn cảnh / Zoom mini map"],
		["N / F5", "Tắt bật tiếng / Lưu nhanh"],
		["Esc", "Tạm dừng & lưu game"],
	]
	for pair in controls_list:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var cap := PanelContainer.new()
		var cap_st := _style(Color(0.16, 0.22, 0.34, 0.95), 4)
		cap_st.content_margin_left = 8
		cap_st.content_margin_right = 8
		cap_st.border_color = Color("ffd257")
		cap.add_theme_stylebox_override("panel", cap_st)
		cap.custom_minimum_size = Vector2(96, 0)
		var cl := Label.new()
		cl.text = pair[0]
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.add_theme_font_size_override("font_size", 14)
		cl.add_theme_color_override("font_color", Color("ffe38a"))
		cap.add_child(cl)
		row.add_child(cap)
		var dl := Label.new()
		dl.text = pair[1]
		dl.add_theme_font_size_override("font_size", 15)
		dl.add_theme_color_override("font_color", Color(0.9, 0.94, 0.98))
		row.add_child(dl)
		grid.add_child(row)
	var hfoot := Label.new()
	hfoot.text = "Bấm H hoặc Esc để đóng bảng này"
	hfoot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hfoot.add_theme_font_size_override("font_size", 13)
	hfoot.add_theme_color_override("font_color", Color(0.68, 0.75, 0.84))
	help_box.add_child(hfoot)

	# Popup Menu da nang (Xay dung, Nau an, Ban che tao, Thuong nhan, Luc nha, Dich chuyen)
	menu = _modal_root()
	var menu_box := _modal_card(menu, "", 560.0)
	menu_title = menu_box.get_child(0)
	menu_text = Label.new()
	menu_text.add_theme_font_size_override("font_size", 17)
	menu_text.add_theme_constant_override("line_spacing", 7)
	menu_text.add_theme_color_override("font_color", Color(0.93, 0.96, 1.0))
	menu_box.add_child(menu_text)
	var sep2 := ColorRect.new()
	sep2.custom_minimum_size = Vector2(0, 1)
	sep2.color = Color(1, 1, 1, 0.14)
	menu_box.add_child(sep2)
	menu_footer = Label.new()
	menu_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_footer.add_theme_font_size_override("font_size", 13)
	menu_footer.add_theme_color_override("font_color", Color(0.7, 0.78, 0.88))
	menu_box.add_child(menu_footer)


func _modal_root() -> Control:
	var root := Control.new()
	root.size = Vector2(1280, 720)
	root.visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.08, 0.58)
	shade.size = Vector2(1280, 720)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	add_child(root)
	return root


func _modal_card(root: Control, title_text: String, min_w: float) -> VBoxContainer:
	var center := CenterContainer.new()
	center.size = Vector2(1280, 720)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var card := PanelContainer.new()
	var st := _style(Color(0.06, 0.09, 0.15, 0.96), 22)
	st.set_corner_radius_all(14)
	st.set_border_width_all(2)
	st.border_color = Color(0.95, 0.82, 0.45, 0.5)
	st.shadow_color = Color(0, 0, 0, 0.55)
	st.shadow_size = 16
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(min_w, 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("ffd257"))
	box.add_child(title)
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.95, 0.82, 0.45, 0.35)
	box.add_child(sep)
	return box


func set_popup(title_str: String, body_lines: Array, footer_str := "") -> void:
	menu_title.text = title_str
	menu_text.text = "\n".join(body_lines)
	menu_footer.text = footer_str
	menu_footer.visible = footer_str != ""


func _style(color: Color, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(10)
	s.set_border_width_all(1)
	s.border_color = Color(1, 1, 1, 0.22)
	s.set_content_margin_all(margin)
	return s


func _panel(r: Rect2) -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _style(INK, 0))
	p.position = r.position
	p.size = r.size
	add_child(p)


func _icon(file: String, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Art.tex("sprites/items/%s.png" % file)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.position = r.position
	t.size = r.size
	add_child(t)
	return t


func _bar(r: Rect2, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	var back := _style(Color(0, 0, 0, 0.5), 0)
	var fill := _style(color, 0)
	fill.set_border_width_all(0)
	for s in [back, fill]:
		s.set_corner_radius_all(4)
	b.add_theme_stylebox_override("background", back)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_font_size_override("font_size", 1)
	b.position = r.position
	b.size = r.size
	add_child(b)
	return b


func _label(r: Rect2, size: int, align: int) -> Label:
	var l := Label.new()
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	add_child(l)
	return l


func _toast(y: float, size: int) -> Array:
	## Khung chu tu co theo noi dung, luon nam giua man hinh.
	var row := CenterContainer.new()
	row.position = Vector2(0, y)
	row.size = Vector2(1280, 40)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var box := PanelContainer.new()
	var style := _style(INK, 14)
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", style)
	box.visible = false
	row.add_child(box)
	var text := Label.new()
	text.add_theme_font_size_override("font_size", size)
	box.add_child(text)
	return [box, text]


func say(text: String) -> void:
	message.text = text
	message_time = 3.0


func ask(text: String) -> void:
	## Goi y thao tac ngay tai cho; chuoi rong thi an.
	prompt.text = text
	prompt_box.visible = text != ""


func show_slots(owned: Callable) -> void:
	for i in slot_parts.size():
		var on: bool = owned.call(i)
		for part in slot_parts[i]:
			part.visible = on


func refresh(s: Dictionary, night: bool, progress: float, delta: float) -> void:
	for i in slots.size():
		var style := _style(INK, 0)
		if i == int(s.slot):
			style.border_color = Color("ffd257")
			style.set_border_width_all(3)
		slots[i].add_theme_stylebox_override("panel", style)
	for i in 5:
		hearts[i].texture = Art.tex("sprites/items/heart_%s.png" % ("full" if i < s.hp else "empty"))
	uv.value = s.uv
	food_bar.value = s.food
	water_bar.value = s.water_level
	for key in counts:
		counts[key].text = str(int(s.soup + s.stew + s.tea if key == "meal" else s[key]))
	day_label.text = "Ngày %d/7  ·  %s" % [s.day, "Đêm, giữ máy lọc" if night else "Ban ngày"]
	clock_bar.value = progress * 100.0
	(clock_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = \
			Color("ff5d5d") if night else Color("ffd257")
	message_time -= delta
	message_box.visible = message_time > 0.0
	message_box.modulate.a = clampf(message_time * 2.0, 0.0, 1.0)
