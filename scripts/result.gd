extends Control

## 结算页：按纸稿先做核心字段，判定矩阵/DX 分数暂用占位。

func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.05, 0.085)
	add_child(bg)
	_set_anchors(bg, 0.0, 0.0, 1.0, 1.0)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	add_child(columns)
	_set_anchors(columns, 0.06, 0.08, 0.94, 0.92)

	columns.add_child(_build_left_panel())
	columns.add_child(_build_right_panel())


func _build_left_panel() -> PanelContainer:
	var panel := _make_panel()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var r: Dictionary = GameState.last_result
	var song: Dictionary = GameState.selected_song
	var achievement := float(r.get("accuracy", 0.0)) * 100.0

	vbox.add_child(_make_label("RESULT", 30))
	vbox.add_child(_make_label(str(song.get("title", "Untitled")), 22))
	vbox.add_child(_make_label(str(song.get("artist", "Unknown")), 16))
	vbox.add_child(_make_label("ACHIEVEMENT  %.4f%%" % achievement, 26))
	vbox.add_child(_make_label("RANK  %s" % str(r.get("rank", "-")), 22))
	vbox.add_child(_make_label("MAX COMBO  %d" % int(r.get("max_combo", 0)), 20))
	vbox.add_child(_make_label("DX SCORE  0（占位）", 16))
	vbox.add_child(_make_label("RATING  %.2f" % float(r.get("rating", 0.0)), 18))
	vbox.add_child(_make_label("", 8))
	vbox.add_child(_make_label("CRIT  0    PERF  0", 16))
	vbox.add_child(_make_label("GREAT 0    GOOD  %d" % int(r.get("good", 0)), 16))
	vbox.add_child(_make_label("MISS  %d" % int(r.get("miss", 0)), 16))
	return panel


func _build_right_panel() -> PanelContainer:
	var panel := _make_panel()
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	vbox.add_child(_make_label("玩家排名", 22))
	var record_key := str(GameState.selected_song.get("hash", GameState.selected_song.get("id", "")))
	var rating := float(GameState.get_record(record_key).get("rating", 0.0))
	vbox.add_child(_make_label("1  Player  RATING %.0f" % rating, 17))
	vbox.add_child(_make_label("", 8))
	vbox.add_child(_make_label("判定详情矩阵（占位）", 18))
	vbox.add_child(_make_label("CRIT / PERF / GREAT / GOOD / MISS", 14))
	vbox.add_child(_make_label("TAP / HOLD / SLIDE / BREAK / TOUCH", 14))

	var next := Button.new()
	next.text = "下一步"
	next.custom_minimum_size = Vector2(200, 48)
	vbox.add_child(next)
	next.pressed.connect(_on_next_pressed)

	var back := Button.new()
	back.text = "返回曲库"
	back.custom_minimum_size = Vector2(200, 48)
	vbox.add_child(back)
	back.pressed.connect(_on_back_pressed)
	return panel


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return panel


func _make_label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


func _on_next_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Loading.tscn")


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/SongSelect.tscn")


func _set_anchors(node: Control, l: float, t: float, r: float, b: float) -> void:
	node.anchor_left = l
	node.anchor_top = t
	node.anchor_right = r
	node.anchor_bottom = b
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0
