extends Control

## CrossDX 客户端原型入口：
## - 竖屏：上方 sub-monitor + 下方游玩区
## - 横屏：只显示游玩区，长按按钮临时显示 sub-monitor
## - 使用音频播放时钟驱动谱面判定

const LONG_PRESS_TIME := 0.45

var chart: Dictionary = {}
var audio_player: AudioStreamPlayer
var song_started := false

var playfield: Playfield
var sub_monitor: PanelContainer
var overlay_sub_monitor: PanelContainer
var long_press_button: Button
var start_button: Button
var back_button: Button
var monitor_labels: Dictionary = {}
var judge_offset_sec := 0.0

var is_landscape := false
var long_press_active := false
var hold_timer := 0.0


func _ready() -> void:
	_build_ui()
	_load_chart()
	get_window().size_changed.connect(_on_window_resized)
	_on_window_resized()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.05, 0.085)
	add_child(bg)
	_set_anchors(bg, 0.0, 0.0, 1.0, 1.0)

	playfield = Playfield.new()
	add_child(playfield)
	_set_anchors(playfield, 0.0, 0.0, 1.0, 1.0)

	sub_monitor = _create_sub_monitor("main")
	add_child(sub_monitor)

	overlay_sub_monitor = _create_sub_monitor("overlay")
	overlay_sub_monitor.visible = false
	add_child(overlay_sub_monitor)

	long_press_button = Button.new()
	long_press_button.text = "长按显示信息"
	long_press_button.custom_minimum_size = Vector2(170, 52)
	long_press_button.position = Vector2(20, 20)
	add_child(long_press_button)
	long_press_button.button_down.connect(_on_long_press_down)
	long_press_button.button_up.connect(_on_long_press_up)

	start_button = Button.new()
	start_button.text = "开始游玩"
	start_button.custom_minimum_size = Vector2(260, 60)
	start_button.set_anchors_preset(Control.PRESET_CENTER)
	add_child(start_button)
	start_button.pressed.connect(start_song)

	back_button = Button.new()
	back_button.text = "返回曲库"
	back_button.custom_minimum_size = Vector2(140, 44)
	back_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	back_button.position = Vector2(-20, 20)
	add_child(back_button)
	back_button.pressed.connect(_on_back_pressed)


func _create_sub_monitor(id: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.16, 0.94)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title := _make_label("", 22)
	var achievement := _make_label("ACHIEVEMENT 0.0000%", 18)
	var combo := _make_label("COMBO 0", 20)
	var judge := _make_label("", 20)
	var rating := _make_label("PLAYER RATING 0", 14)
	vbox.add_child(title)
	vbox.add_child(achievement)
	vbox.add_child(combo)
	vbox.add_child(_make_label("CRIT 0   PERF 0", 14))
	vbox.add_child(_make_label("GREAT 0  GOOD 0", 14))
	vbox.add_child(_make_label("MISS 0", 14))
	vbox.add_child(_make_label("FAST 0   LATE 0", 14))
	vbox.add_child(rating)
	vbox.add_child(judge)

	monitor_labels[id] = {
		"title": title,
		"achievement": achievement,
		"combo": combo,
		"judge": judge,
		"rating": rating,
	}
	return panel


func _make_label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


func _set_anchors(node: Control, l: float, t: float, r: float, b: float) -> void:
	node.anchor_left = l
	node.anchor_top = t
	node.anchor_right = r
	node.anchor_bottom = b
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0


func _load_chart() -> void:
	var song: Dictionary = GameState.selected_song
	var chart_path := str(song.get("chart_path", song.get("chart", "res://resources/charts/demo.smai")))
	var audio_path := str(song.get("audio_path", song.get("audio", "res://resources/audio/demo.wav")))

	var file := FileAccess.open(chart_path, FileAccess.READ)
	if file == null:
		push_error("无法读取谱面: %s" % chart_path)
		return
	chart = SimaiParser.parse(file.get_as_text())
	file.close()
	playfield.setup(chart.get("notes", []))
	playfield.set_note_speed(float(GameState.get_setting("note_speed", 1.0)))
	judge_offset_sec = float(GameState.get_setting("judge_offset_ms", 0.0)) / 1000.0

	audio_player = AudioStreamPlayer.new()
	var stream := load(audio_path)
	if stream != null:
		audio_player.stream = stream
	audio_player.volume_db = linear_to_db(maxf(float(GameState.get_setting("music_volume", 0.8)), 0.001))
	audio_player.finished.connect(_on_audio_finished)
	add_child(audio_player)


func start_song() -> void:
	if song_started:
		return
	song_started = true
	start_button.visible = false
	if audio_player != null:
		audio_player.play()


func restart_song() -> void:
	song_started = false
	long_press_active = false
	overlay_sub_monitor.visible = false
	playfield.setup(chart.get("notes", []))
	if audio_player != null:
		audio_player.stop()
	start_button.visible = true


func _on_audio_finished() -> void:
	finish_song()


func finish_song() -> void:
	if not song_started:
		return
	song_started = false
	if audio_player != null:
		audio_player.stop()

	var counts := playfield.get_judgement_counts()
	var total := maxi(notes_total(), 1)
	var perfect := int(counts.get("PERFECT", 0))
	var good := int(counts.get("GOOD", 0))
	var miss := int(counts.get("MISS", 0))
	var accuracy := float(perfect + good * 0.6) / float(total)
	var score := playfield.get_score()
	var rank := "D"
	if accuracy >= 0.98:
		rank = "S"
	elif accuracy >= 0.94:
		rank = "A"
	elif accuracy >= 0.85:
		rank = "B"
	elif accuracy >= 0.70:
		rank = "C"

	var record_key := str(GameState.selected_song.get("hash", GameState.selected_song.get("id", "")))
	var result := {
		"song_id": record_key,
		"hash": record_key,
		"score": score,
		"max_combo": playfield.get_max_combo(),
		"perfect": perfect,
		"good": good,
		"miss": miss,
		"accuracy": accuracy,
		"rank": rank,
		"rating": 0.0,
	}
	GameState.submit_result(record_key, result)
	get_tree().change_scene_to_file("res://scenes/Result.tscn")


func notes_total() -> int:
	return chart.get("notes", []).size()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/SongSelect.tscn")


func _on_long_press_down() -> void:
	long_press_active = true
	hold_timer = 0.0


func _on_long_press_up() -> void:
	long_press_active = false
	hold_timer = 0.0
	overlay_sub_monitor.visible = false


func _on_window_resized() -> void:
	var size := get_viewport_rect().size
	is_landscape = size.x > size.y

	if is_landscape:
		sub_monitor.visible = true
		_set_anchors(sub_monitor, 0.0, 0.0, 0.32, 1.0)
		_set_anchors(playfield, 0.32, 0.0, 1.0, 1.0)
		playfield.top_offset_ratio = 0.0
		long_press_button.visible = true
		long_press_button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		long_press_button.position = Vector2(20, -70)
		_set_anchors(overlay_sub_monitor, 0.34, 0.20, 0.75, 0.60)
		overlay_sub_monitor.visible = long_press_active and hold_timer >= LONG_PRESS_TIME
	else:
		sub_monitor.visible = true
		_set_anchors(sub_monitor, 0.0, 0.0, 1.0, 0.28)
		_set_anchors(playfield, 0.0, 0.0, 1.0, 1.0)
		playfield.top_offset_ratio = 0.28
		long_press_button.visible = false
		overlay_sub_monitor.visible = false
	playfield.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			restart_song()
		elif not song_started and event.keycode in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]:
			start_song()


func _process(delta: float) -> void:
	if is_landscape and long_press_active:
		hold_timer += delta
		if hold_timer >= LONG_PRESS_TIME:
			overlay_sub_monitor.visible = true

	_update_monitors()

	if song_started and audio_player != null:
		var t := audio_player.get_playback_position()
		t += AudioServer.get_time_since_last_mix()
		t -= AudioServer.get_output_latency()
		t += judge_offset_sec
		playfield.update_time(maxf(0.0, t))


func _update_monitors() -> void:
	var record_key := str(GameState.selected_song.get("hash", GameState.selected_song.get("id", "")))
	var rating := float(GameState.get_record(record_key).get("rating", 0.0))
	for id in monitor_labels.keys():
		var refs: Dictionary = monitor_labels[id]
		refs["title"].text = str(chart.get("title", "Untitled"))
		refs["achievement"].text = "ACHIEVEMENT %.4f%%" % (playfield.get_accuracy() * 100.0)
		refs["combo"].text = "COMBO %d" % playfield.get_combo()
		refs["rating"].text = "PLAYER RATING %.0f" % rating
		refs["judge"].text = playfield.get_judgement()
