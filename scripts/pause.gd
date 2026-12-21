class_name PauseMenu
extends CanvasLayer
## Esc: tam dung, luu game, doi do hoa, ve menu chinh.

var main: Main
var note: Label
var sub: Label
var first: Button
var style: Button


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.08, 0.74)
	shade.size = Vector2(1280, 720)
	add_child(shade)

	var center := CenterContainer.new()
	center.size = Vector2(1280, 720)
	add_child(center)

	var card := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.09, 0.15, 0.96)
	st.border_color = Color(0.95, 0.82, 0.45, 0.5)
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	st.set_content_margin_all(26)
	st.shadow_color = Color(0, 0, 0, 0.6)
	st.shadow_size = 18
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(380, 0)
	center.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	note = Label.new()
	note.text = "TẠM DỪNG"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 30)
	note.add_theme_color_override("font_color", Color("ffd257"))
	box.add_child(note)

	sub = Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.76, 0.83, 0.92))
	box.add_child(sub)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.95, 0.82, 0.45, 0.35)
	box.add_child(sep)

	first = Menu.button(box, "Tiếp tục", toggle)
	Menu.button(box, "Lưu game", func():
		main.save_game()
		note.text = "ĐÃ LƯU")
	style = Menu.button(box, "", func():
		main.stats.cinematic = not main.look.on
		main.look.apply(main.stats.cinematic)
		_label())
	Menu.button(box, "Lưu và về menu chính", func():
		main.save_game()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://menu.tscn"))
	Menu.button(box, "Lưu và thoát", func():
		main.save_game()
		get_tree().quit())


func _label() -> void:
	style.text = "Đồ họa: điện ảnh" if main.look.on else "Đồ họa: màu sáng"


func toggle() -> void:
	_label()
	visible = not visible
	note.text = "TẠM DỪNG"
	if visible and main:
		var bases_n: int = main.stats.get("bases", {}).size()
		var cities_n: int = main.stats.get("discovered", []).size()
		sub.text = "Ngày %d  ·  Căn cứ: %d  ·  Thành phố: %d" % [int(main.stats.day), bases_n, cities_n]
	get_tree().paused = visible
	if visible:
		first.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if main and main.fullmap and main.fullmap.visible:
			main.fullmap.toggle()
			get_viewport().set_input_as_handled()
			return
		if main and main.hud and main.hud.help.visible:
			main.hud.help.visible = false
			get_viewport().set_input_as_handled()
			return
		toggle()
		get_viewport().set_input_as_handled()
