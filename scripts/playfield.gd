extends Control
class_name Playfield

## 游玩区：负责音符渲染、音频时钟驱动的判定与输入。

signal note_hit(key: int, judgement: String)

const LANES := 9
const DEFAULT_APPROACH_TIME := 1.6
const HIT_WINDOW_PERFECT := 0.06
const HIT_WINDOW_GOOD := 0.12
const JUDGE_LINE_RATIO := 0.82

var notes: Array = []
var note_states: Dictionary = {}
var current_time := 0.0
var top_offset_ratio := 0.0

var approach_time := DEFAULT_APPROACH_TIME
var score := 0
var combo := 0
var max_combo := 0
var judgement := ""
var judgement_until := 0.0
var judgement_counts := {"PERFECT": 0, "GOOD": 0, "MISS": 0}


func setup(p_notes: Array) -> void:
	notes = p_notes
	note_states.clear()
	for i in range(notes.size()):
		note_states[i] = "pending"
	score = 0
	combo = 0
	max_combo = 0
	judgement_counts = {"PERFECT": 0, "GOOD": 0, "MISS": 0}
	judgement = ""
	judgement_until = 0.0
	current_time = 0.0
	queue_redraw()


func set_note_speed(speed: float) -> void:
	approach_time = DEFAULT_APPROACH_TIME / maxf(speed, 0.1)


func update_time(t: float) -> void:
	current_time = t
	var missed := false
	for i in range(notes.size()):
		if note_states.get(i, "pending") != "pending":
			continue
		if float(notes[i]["time"]) < t - HIT_WINDOW_GOOD:
			note_states[i] = "miss"
			judgement_counts["MISS"] = int(judgement_counts["MISS"]) + 1
			combo = 0
			missed = true
	if missed:
		judgement = "MISS"
		judgement_until = t + 0.35
	if t > judgement_until:
		judgement = ""
	queue_redraw()


func get_score() -> int:
	return score


func get_combo() -> int:
	return combo


func get_max_combo() -> int:
	return max_combo


func get_judgement_counts() -> Dictionary:
	return judgement_counts.duplicate()


func get_accuracy() -> float:
	var total := maxi(notes.size(), 1)
	var perfect := int(judgement_counts.get("PERFECT", 0))
	var good := int(judgement_counts.get("GOOD", 0))
	return float(perfect + good * 0.6) / float(total)


func get_judgement() -> String:
	return judgement


func get_play_rect() -> Rect2:
	var rect := get_rect()
	var margin_x := rect.size.x * 0.05
	var margin_y := rect.size.y * 0.05
	var y0 := rect.size.y * top_offset_ratio + margin_y
	var h := rect.size.y - y0 - margin_y
	if h <= 0.0:
		h = rect.size.y * 0.5
	return Rect2(margin_x, y0, maxf(rect.size.x - margin_x * 2.0, 1.0), h)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var text := event.as_text()
		if text.length() == 1 and text.is_valid_int():
			_try_hit(int(text))
	elif event is InputEventScreenTouch and event.pressed:
		var local: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if _is_in_play_area(local):
			_try_hit(_x_to_lane(local.x))


func _is_in_play_area(pos: Vector2) -> bool:
	return get_play_rect().has_point(pos)


func _x_to_lane(x: float) -> int:
	var play_rect := get_play_rect()
	if play_rect.size.x <= 0.0:
		return 0
	var ratio := clampf((x - play_rect.position.x) / play_rect.size.x, 0.0, 0.999)
	var lane := int(floor(ratio * float(LANES))) + 1
	return clampi(lane, 1, LANES)


func _try_hit(key: int) -> void:
	var best_idx := -1
	var best_diff := INF
	for i in range(notes.size()):
		if note_states.get(i, "pending") != "pending":
			continue
		if int(notes[i]["key"]) != key:
			continue
		var diff: float = absf(float(notes[i]["time"]) - current_time)
		if diff < best_diff:
			best_diff = diff
			best_idx = i

	if best_idx < 0:
		combo = 0
		judgement = "MISS"
		judgement_until = current_time + 0.3
		return

	if best_diff <= HIT_WINDOW_PERFECT:
		note_states[best_idx] = "hit"
		score += 1000
		combo += 1
		max_combo = maxi(max_combo, combo)
		judgement_counts["PERFECT"] = int(judgement_counts["PERFECT"]) + 1
		judgement = "PERFECT"
		note_hit.emit(key, "PERFECT")
	elif best_diff <= HIT_WINDOW_GOOD:
		note_states[best_idx] = "hit"
		score += 500
		combo += 1
		max_combo = maxi(max_combo, combo)
		judgement_counts["GOOD"] = int(judgement_counts["GOOD"]) + 1
		judgement = "GOOD"
		note_hit.emit(key, "GOOD")
	else:
		combo = 0
		judgement = "MISS"

	judgement_until = current_time + 0.4
	queue_redraw()


func _draw() -> void:
	var play_rect := get_play_rect()
	var top := play_rect.position.y
	var judge_y := top + play_rect.size.y * JUDGE_LINE_RATIO
	var lane_w := play_rect.size.x / float(LANES)
	var radius := minf(play_rect.size.x, play_rect.size.y) * 0.22

	_draw_rounded_rect(play_rect, radius, Color(0.043, 0.051, 0.078, 0.88), true)
	_draw_rounded_rect(play_rect, radius, Color(0.302, 0.890, 1.0, 0.38), false)

	for i in range(LANES):
		var x0 := play_rect.position.x + lane_w * float(i)
		draw_rect(Rect2(x0, top, lane_w, play_rect.size.y), Color(1, 1, 1, 0.025), true)
		if i > 0:
			draw_line(Vector2(x0, top), Vector2(x0, top + play_rect.size.y), Color(1, 1, 1, 0.06), 1.0)

	draw_line(
		Vector2(play_rect.position.x, judge_y),
		Vector2(play_rect.position.x + play_rect.size.x, judge_y),
		Color(1, 1, 1, 0.55), 2.0
	)

	for i in range(notes.size()):
		if note_states.get(i, "pending") != "pending":
			continue
		var note: Dictionary = notes[i]
		var dt := float(note["time"]) - current_time
		if dt > approach_time:
			continue
		var y := judge_y - (dt / approach_time) * (judge_y - top)
		var x := play_rect.position.x + lane_w * (float(note["key"]) - 0.5)
		var note_radius := minf(lane_w, 80.0) * 0.32

		if note["type"] == "hold":
			var tail_y := y - (float(note["duration"]) / approach_time) * (judge_y - top)
			tail_y = maxf(tail_y, top)
			draw_rect(Rect2(x - note_radius * 0.5, tail_y, note_radius, y - tail_y), Color(0.3, 0.85, 0.6, 0.35), true)

		draw_circle(Vector2(x, y), note_radius, Color(0.35, 0.82, 1.0))
		draw_arc(Vector2(x, y), note_radius, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.5)

	if judgement != "":
		draw_string(
			ThemeDB.fallback_font,
			Vector2(play_rect.position.x + play_rect.size.x * 0.5, top + 48.0),
			judgement, HORIZONTAL_ALIGNMENT_CENTER, -1, 32, Color(1.0, 0.310, 0.604, 0.98)
		)

	for i in range(LANES):
		var label := str(i + 1)
		var x := play_rect.position.x + lane_w * (float(i) + 0.5)
		draw_string(
			ThemeDB.fallback_font,
			Vector2(x, top + play_rect.size.y - 14.0),
			label, HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(1, 1, 1, 0.45)
		)


func _draw_rounded_rect(rect: Rect2, corner: float, color: Color, filled: bool) -> void:
	var rad := clampf(corner, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	var right := rect.position.x + rect.size.x
	var bottom := rect.position.y + rect.size.y
	if filled:
		draw_rect(Rect2(rect.position.x + rad, rect.position.y, rect.size.x - rad * 2.0, rect.size.y), color)
		draw_rect(Rect2(rect.position.x, rect.position.y + rad, rect.size.x, rect.size.y - rad * 2.0), color)
		draw_circle(rect.position + Vector2(rad, rad), rad, color)
		draw_circle(Vector2(right - rad, rect.position.y + rad), rad, color)
		draw_circle(Vector2(rect.position.x + rad, bottom - rad), rad, color)
		draw_circle(Vector2(right - rad, bottom - rad), rad, color)
	else:
		var width := 2.0
		draw_arc(rect.position + Vector2(rad, rad), rad, PI, PI * 1.5, 12, color, width)
		draw_arc(Vector2(right - rad, rect.position.y + rad), rad, PI * 1.5, TAU, 12, color, width)
		draw_arc(Vector2(right - rad, bottom - rad), rad, 0.0, PI * 0.5, 12, color, width)
		draw_arc(Vector2(rect.position.x + rad, bottom - rad), rad, PI * 0.5, PI, 12, color, width)
		draw_line(Vector2(rect.position.x + rad, rect.position.y), Vector2(right - rad, rect.position.y), color, width)
		draw_line(Vector2(rect.position.x + rad, bottom), Vector2(right - rad, bottom), color, width)
		draw_line(Vector2(rect.position.x, rect.position.y + rad), Vector2(rect.position.x, bottom - rad), color, width)
		draw_line(Vector2(right, rect.position.y + rad), Vector2(right, bottom - rad), color, width)
