class_name Menu
extends Control
## Man hinh chinh: tiep tuc ban luu gan nhat, choi moi, thoat.

const SAVE := "user://save.json"


func _ready() -> void:
	get_tree().paused = false
	var art := TextureRect.new()
	art.texture = load("res://art/background/bg_forest.jpg") if ResourceLoader.exists("res://art/background/bg_forest.jpg") \
			else null
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.size = Vector2(1280, 720)
	add_child(art)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.08, 0.14, 0.45)
	shade.size = Vector2(1280, 720)
	add_child(shade)
	add_child(Look.screen(Look.GRADE))
	var box := column(self, Vector2(490, 170))
	var title := Label.new()
	title.text = "TRO VÀ ĐÈN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	box.add_child(title)
	var info := summary(SAVE)
	var resume := button(box, "Tiếp tục" if info == "" else "Tiếp tục   (%s)" % info, _play)
	resume.disabled = info == ""
	var fresh := button(box, "Chơi mới", Callable())
	fresh.pressed.connect(func():
		if info != "" and fresh.text == "Chơi mới":
			fresh.text = "Bấm lần nữa: chơi mới (bản cũ được cất lại)"
			return
		backup(SAVE)
		_play())
	button(box, "Thoát", func(): get_tree().quit())
	(resume if info != "" else fresh).grab_focus()


func _play() -> void:
	get_tree().change_scene_to_file("res://main.tscn")


static func column(parent: Node, at: Vector2) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = at
	box.custom_minimum_size = Vector2(300, 0)
	box.add_theme_constant_override("separation", 14)
	parent.add_child(box)
	return box


static func button(box: VBoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 52)
	b.add_theme_font_size_override("font_size", 20)
	if action.is_valid():
		b.pressed.connect(action)
	box.add_child(b)
	return b


static func summary(path: String) -> String:
	## "Ngay 3 · 1.2 km" cua ban luu, rong neu chua co hoac hong.
	if not FileAccess.file_exists(path):
		return ""
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.has("stats"):
		return ""
	var x: float = float(data.get("origin", 0)) * World.CHUNK_W + float(data.get("x", 600.0))
	return "ngày %d · %.1f km" % [int(data.stats.get("day", 1)),
			absf(x - 600.0) / World.PX_PER_M / 1000.0]


static func backup(path: String) -> void:
	## Choi moi khong xoa ban cu ma doi ten de cat lai.
	var tag := "%s_cu_%d" % [path.get_basename(), int(Time.get_unix_time_from_system())]
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, tag + ".json")
	if DirAccess.dir_exists_absolute(path.get_basename() + "_map"):
		DirAccess.rename_absolute(path.get_basename() + "_map", tag + "_map")
