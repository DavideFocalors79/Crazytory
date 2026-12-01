class_name PixelButton
extends Button
## Bottone con bordo scuro e ombra rialzata che si "schiaccia" quando premuto.

var bg: Color = Style.PANEL
var fg: Color = Style.TXT
var border: Color = Style.LINE
var shadow_col: Color = Style.SHADOW
var dis_bg := Color(0, 0, 0, 0)
var dis_shadow := Color(0, 0, 0, 0)
var depth := 4
var radius := 8
var bw := 3
var bold := true
var font_px := 16
var raise := 0


func _ready() -> void:
	pressed.connect(_play_click)


func _play_click() -> void:
	if not is_inside_tree():
		return
	var audio := get_tree().root.get_node_or_null("Audio")
	if audio != null:
		Style.sfx("click")


static func make(t: String, opts: Dictionary = {}) -> PixelButton:
	var b := PixelButton.new()
	b.text = t
	for k in opts:
		b.set(k, opts[k])
	b.apply()
	return b


func apply() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_font_override("font", Style.font(bold))
	add_theme_font_size_override("font_size", font_px)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color", "font_focus_color"]:
		add_theme_color_override(c, fg)
	add_theme_stylebox_override("normal", _style(bg, depth, 0, shadow_col))
	add_theme_stylebox_override("hover", _style(bg.lightened(0.08), depth, 0, shadow_col))
	add_theme_stylebox_override("pressed", _style(bg, 1, depth - 1, shadow_col))
	add_theme_stylebox_override("disabled", _style(dis_bg if dis_bg.a > 0.0 else bg, depth, 0, dis_shadow if dis_shadow.a > 0.0 else shadow_col))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _style(c: Color, dep: int, push: int, sh: Color) -> StyleBoxFlat:
	var s := Style.box(c, border, dep, radius, bw, sh, 12, 7)
	s.expand_margin_top = raise - push
	s.expand_margin_bottom = push - raise
	s.content_margin_top += push
	s.content_margin_bottom = maxf(0.0, s.content_margin_bottom - push)
	return s


## I bottoni disabilitati sono semi-trasparenti come nell'HTML.
func set_enabled(on: bool) -> void:
	disabled = not on
	modulate.a = 1.0 if on else 0.4
