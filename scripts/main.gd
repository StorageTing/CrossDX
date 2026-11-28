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
var monitor_labels: Dictionary = {}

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

	var title := _make_label("", 24)
	var score := _make_label("SCORE 0", 20)
	var combo := _make_label("COMBO 0", 20)
	var judge := _make_label("", 22)
	for label in [title, score, combo, judge]:
		vbox.add_child(label)

	monitor_labels[id] = {
		"title": title,
		"score": score,
		"combo": combo,
		"judge": judge,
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
	var file := FileAccess.open("res://resources/charts/demo.smai", FileAccess.READ)
	if file == null:
		push_error("无法读取示例谱面")
		return
	chart = SimaiParser.parse(file.get_as_text())
	file.close()
	playfield.setup(chart.get("notes", []))

	audio_player = AudioStreamPlayer.new()
	var stream := load("res://resources/audio/demo.wav")
	if stream != null:
		audio_player.stream = stream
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
		sub_monitor.visible = false
		long_press_button.visible = true
		playfield.top_offset_ratio = 0.0
		_set_anchors(overlay_sub_monitor, 0.28, 0.20, 0.72, 0.55)
		overlay_sub_monitor.visible = long_press_active and hold_timer >= LONG_PRESS_TIME
	else:
		sub_monitor.visible = true
		long_press_button.visible = false
		overlay_sub_monitor.visible = false
		playfield.top_offset_ratio = 0.28
		_set_anchors(sub_monitor, 0.0, 0.0, 1.0, 0.28)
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
		playfield.update_time(maxf(0.0, t))


func _update_monitors() -> void:
	for id in monitor_labels.keys():
		var refs: Dictionary = monitor_labels[id]
		refs["title"].text = str(chart.get("title", "Untitled"))
		refs["score"].text = "SCORE %d" % playfield.get_score()
		refs["combo"].text = "COMBO %d" % playfield.get_combo()
		refs["judge"].text = playfield.get_judgement()
