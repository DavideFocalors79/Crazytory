class_name GradientBar
extends Control
## Barra obiettivo con gradiente ciano → rosa.

var ratio := 0.0:
	set(v):
		ratio = clampf(v, 0.0, 1.0)
		queue_redraw()

var _tex: GradientTexture2D
var _bg := Style.box(Color("#0f1618"), Style.LINE, 0, 6, 3, Style.SHADOW, 0, 0)


func _init() -> void:
	custom_minimum_size = Vector2(0, 22)
	var g := Gradient.new()
	g.set_color(0, Style.CYAN)
	g.set_color(1, Style.PINK)
	_tex = GradientTexture2D.new()
	_tex.gradient = g
	_tex.fill_from = Vector2(0, 0)
	_tex.fill_to = Vector2(1, 0)
	_tex.width = 128
	_tex.height = 4


func animate_to(v: float) -> void:
	create_tween().tween_property(self, "ratio", clampf(v, 0.0, 1.0), 0.6)


func _draw() -> void:
	draw_style_box(_bg, Rect2(Vector2.ZERO, size))
	var inner := Rect2(3, 3, (size.x - 6.0) * ratio, size.y - 6.0)
	if inner.size.x > 0.0:
		draw_texture_rect(_tex, inner, false)
