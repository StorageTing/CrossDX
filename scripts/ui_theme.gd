extends RefCounted
class_name UiTheme

## 街机风 UI 规范：深色底、细边框、低圆角、难度色条。
## 布局仍以纸稿为准，这里只统一视觉语言。

const BG := Color(0.043, 0.051, 0.078)
const PANEL := Color(0.067, 0.078, 0.114)
const PANEL_ALT := Color(0.086, 0.102, 0.149)
const BORDER := Color(0.176, 0.200, 0.259)
const TEXT := Color(0.910, 0.933, 0.969)
const MUTED := Color(0.545, 0.592, 0.671)
const CYAN := Color(0.302, 0.890, 1.0)
const PINK := Color(1.0, 0.310, 0.604)
const GREEN := Color(0.298, 0.878, 0.478)

const DIFFICULTY_COLORS := {
	"EASY": Color(0.298, 0.878, 0.478),
	"BASIC": Color(0.247, 0.780, 1.0),
	"ADVANCED": Color(1.0, 0.827, 0.306),
	"EXPERT": Color(1.0, 0.353, 0.353),
	"MASTER": Color(0.722, 0.420, 1.0),
	"Re:MASTER": Color(1.0, 0.843, 0.0),
}


static func panel_style(bg: Color = PANEL, border: Color = BORDER) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = border
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


static func button_style(bg: Color = PANEL_ALT, border: Color = CYAN) -> StyleBoxFlat:
	var style := panel_style(bg, border)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


static func style_button(button: Button, accent: Color = CYAN) -> void:
	button.add_theme_stylebox_override("normal", button_style(PANEL_ALT, accent))
	button.add_theme_stylebox_override("hover", button_style(Color(0.12, 0.15, 0.22), accent))
	button.add_theme_stylebox_override("pressed", button_style(Color(0.06, 0.08, 0.12), accent))
	button.add_theme_stylebox_override("disabled", button_style(Color(0.07, 0.08, 0.11), BORDER))
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_color_override("font_pressed_color", TEXT)
	button.add_theme_color_override("font_disabled_color", MUTED)


static func style_panel(panel: PanelContainer, bg: Color = PANEL, border: Color = BORDER) -> void:
	panel.add_theme_stylebox_override("panel", panel_style(bg, border))


static func label(text: String, size: int, color: Color = TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


static func accent_bar(color: Color) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = color
	bar.custom_minimum_size = Vector2(4, 0)
	return bar


static func difficulty_color(difficulty: String) -> Color:
	return DIFFICULTY_COLORS.get(difficulty, CYAN)
