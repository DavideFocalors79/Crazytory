class_name BonusWheel
extends Control
## Ruota del Crazy Time: cornice con lampadine, spicchi che girano e puntatore fisso in alto.

const COL := {
	"b": Color("#2f6bff"), "g": Color("#22b455"), "y": Color("#f2c200"),
	"D": Color("#e8334a"), "T": Color("#a030ff"),
}

var ring: Array = []
var angle := 0.0:
	set(v):
		angle = v
		queue_redraw()
var idle := true
var pulse := 0.0
var _t := 0.0


func _init(r: Array = []) -> void:
	ring = r
	custom_minimum_size = Vector2(410, 410)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _process(delta: float) -> void:
	_t += delta
	if idle:
		angle += delta * 0.25
	pulse = move_toward(pulse, 0.0, delta * 2.5)
	queue_redraw()


## Gira e si ferma con l'indice `index` sotto il puntatore.
func spin_to(index: int, secs: float = 5.0) -> void:
	idle = false
	var seg := TAU / ring.size()
	var centre := (index + 0.5 + randf_range(-0.35, 0.35)) * seg
	var base := angle - fposmod(angle, TAU)
	var target := base + TAU * 5.0 + (TAU - centre)
	var t := create_tween()
	t.tween_property(self, "angle", target, secs).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await t.finished


func pulse_hub() -> void:
	pulse = 1.0


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 34.0
	var n := ring.size()
	if n == 0:
		return
	var seg := TAU / n

	draw_circle(c + Vector2(0, 8), r + 30.0, Style.SHADOW)
	draw_circle(c, r + 30.0, Style.LINE)
	draw_circle(c, r + 26.0, Style.GOLD)
	draw_circle(c, r + 18.0, Color("#14082e"))
	for i in 24:
		var a := TAU * i / 24.0
		var on := (i + int(_t * 6.0)) % 2 == 0
		draw_circle(c + Vector2(cos(a), sin(a)) * (r + 10.0), 3.4, Color("#fff4c2") if on else Color("#8a6b1f"))

	for i in n:
		draw_set_transform(c, angle, Vector2.ONE)
		var from := -PI / 2.0 + i * seg
		var pts := PackedVector2Array([Vector2.ZERO])
		for s in 9:
			var a := from + seg * s / 8.0
			pts.append(Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, COL[ring[i]])
		pts.append(Vector2.ZERO)
		draw_polyline(pts, Color("#14082e"), 2.0)
	for i in n:
		draw_set_transform(c, angle + (i + 0.5) * seg, Vector2.ONE)
		var k: String = ring[i]
		var at := Vector2(0, -r + 34.0)
		if k == "D" or k == "T":
			Style.draw_centered(self, "2×" if k == "D" else "3×", at, 24, Color.WHITE, 6)
		else:
			draw_circle(at, 9.0, Style.LINE)
			draw_circle(at, 6.5, Color.WHITE)
	draw_set_transform_matrix(Transform2D.IDENTITY)

	var hub := 46.0 * (1.0 + 0.18 * pulse)
	draw_circle(c + Vector2(0, 4), hub + 5.0, Style.SHADOW)
	draw_circle(c, hub + 5.0, Style.GOLD)
	draw_circle(c, hub, Color("#14082e"))
	SegIcon.paint(self, "CT", c, hub * 1.35, Color.WHITE)

	var tip := c + Vector2(0, -r + 14.0)
	var base_y := c.y - r - 38.0
	var shadow := PackedVector2Array([Vector2(c.x - 19, base_y + 4), Vector2(c.x + 19, base_y + 4), tip + Vector2(0, 4)])
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.5))
	var tri := PackedVector2Array([Vector2(c.x - 19, base_y), Vector2(c.x + 19, base_y), tip])
	draw_colored_polygon(tri, Style.PINK)
	tri.append(tri[0])
	draw_polyline(tri, Style.LINE, 3.0)
