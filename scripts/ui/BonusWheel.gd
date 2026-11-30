class_name BonusWheel
extends Control
## Ruota del Crazy Time: 24 spicchi con moltiplicatori, tre frecce (blu, verde, gialla) fisse attorno.
## Quello che si ferma sotto la freccia scelta è il premio. Double/Triple moltiplicano tutti i valori.

const COL := {
	"b": Color("#2f6bff"), "g": Color("#22b455"), "y": Color("#f2c200"),
	"D": Color("#e8334a"), "T": Color("#a030ff"),
}
const ARROW_COL := [Color("#2f6bff"), Color("#22b455"), Color("#f2c200")]
# angoli (in senso orario da 12:00) delle tre frecce: tutte nella parte alta, a 30° una dall'altra
const ARROW_ANG := [-PI / 6.0, 0.0, PI / 6.0]

var vals: Array = []
var chosen := -1
var angle := 0.0:
	set(v):
		angle = v
		queue_redraw()
var idle := true
var pulse := 0.0
var sweep := -1.0
var banner := 0.0
var banner_text := ""
var _t := 0.0
var _next := 0
var _mult := 1


func _init(v: Array = []) -> void:
	vals = v.duplicate()
	custom_minimum_size = Vector2(410, 410)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _process(delta: float) -> void:
	_t += delta
	if idle:
		angle += delta * 0.25
	pulse = move_toward(pulse, 0.0, delta * 2.5)
	queue_redraw()


## Indice dello spicchio che si trova sotto la freccia.
func segment_at(arrow: int) -> int:
	var seg := TAU / vals.size()
	return int(fposmod(ARROW_ANG[arrow] - angle, TAU) / seg) % vals.size()


func value_at(arrow: int):
	return vals[segment_at(arrow)]


## Gira e si ferma con lo spicchio `index` sotto la freccia `arrow`.
func spin_to(arrow: int, index: int, secs: float = 5.0) -> void:
	idle = false
	var seg := TAU / vals.size()
	var centre := (index + 0.5 + randf_range(-0.32, 0.32)) * seg
	var base := angle - fposmod(angle, TAU)
	var target := base + TAU * 5.0 + fposmod(ARROW_ANG[arrow] - centre, TAU)
	var t := create_tween()
	t.tween_property(self, "angle", target, secs).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await t.finished


func pulse_hub() -> void:
	pulse = 1.0


## Animazione di Double/Triple: compare il banner, poi un'onda attraversa la ruota e
## ogni valore si trasforma uno dopo l'altro.
func apply_multiplier(m: int) -> void:
	_mult = m
	_next = 0
	banner_text = "DOPPIO ×2" if m == 2 else "TRIPLO ×3"
	pulse_hub()
	var t := create_tween()
	t.tween_property(self, "banner", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished
	await get_tree().create_timer(0.35).timeout
	var s := create_tween()
	s.tween_method(_on_sweep, 0.0, float(vals.size()) + 6.0, 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await s.finished
	sweep = -1.0
	var b := create_tween()
	b.tween_property(self, "banner", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await b.finished


func _on_sweep(p: float) -> void:
	sweep = p
	while _next < vals.size() and p >= _next:
		if vals[_next] is int:
			vals[_next] *= _mult
		_next += 1
	pulse = maxf(pulse, 0.5)


func _hl(i: int) -> float:
	if sweep < 0.0 or sweep < i:
		return 0.0
	return clampf(1.0 - (sweep - i) / 5.0, 0.0, 1.0)


func _seg_color(i: int) -> Color:
	var v = vals[i]
	if v is String:
		return COL[v]
	return COL[["b", "g", "y"][i % 3]]


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 34.0
	var n := vals.size()
	if n == 0:
		return
	var seg := TAU / n

	# cornice con lampadine (lampeggiano più veloci durante l'onda)
	var speed := 14.0 if sweep >= 0.0 else 6.0
	draw_circle(c + Vector2(0, 8), r + 30.0, Style.SHADOW)
	draw_circle(c, r + 30.0, Style.LINE)
	draw_circle(c, r + 26.0, Style.GOLD)
	draw_circle(c, r + 18.0, Color("#14082e"))
	for i in 24:
		var a := TAU * i / 24.0
		var on := (i + int(_t * speed)) % 2 == 0
		draw_circle(c + Vector2(cos(a), sin(a)) * (r + 10.0), 3.4, Color("#fff4c2") if on else Color("#8a6b1f"))

	# spicchi
	for i in n:
		draw_set_transform(c, angle, Vector2.ONE)
		var from := -PI / 2.0 + i * seg
		var pts := PackedVector2Array([Vector2.ZERO])
		for s in 9:
			var a := from + seg * s / 8.0
			pts.append(Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, _seg_color(i))
		var h := _hl(i)
		if h > 0.0:
			draw_colored_polygon(pts, Color(1, 1, 1, 0.55 * h))
		pts.append(Vector2.ZERO)
		draw_polyline(pts, Color("#14082e"), 2.0)

	# valori scritti lungo il raggio, allineati al bordo
	var f := Style.font(true)
	for i in n:
		draw_set_transform(c, angle + (i + 0.5) * seg - PI / 2.0, Vector2.ONE)
		var v = vals[i]
		var h := _hl(i)
		var s: String
		var px: int
		if v is String:
			s = "DOPPIO" if v == "D" else "TRIPLO"
			px = 15
		else:
			s = "%d×" % v
			px = 20 + int(8.0 * h)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var pos := Vector2(r - 12.0 - w, (f.get_ascent(px) - f.get_descent(px)) / 2.0)
		draw_string_outline(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Style.LINE)
		draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE.lerp(Style.GOLD, h))
	draw_set_transform_matrix(Transform2D.IDENTITY)

	# onda d'urto che parte dal centro durante l'animazione
	if sweep >= 0.0:
		var k := clampf(sweep / (n + 6.0), 0.0, 1.0)
		draw_arc(c, r * k, 0.0, TAU, 64, Color(1, 1, 1, 0.6 * (1.0 - k)), 6.0)

	# centro
	var hub := 46.0 * (1.0 + 0.18 * pulse)
	draw_circle(c + Vector2(0, 4), hub + 5.0, Style.SHADOW)
	draw_circle(c, hub + 5.0, Style.GOLD)
	draw_circle(c, hub, Color("#14082e"))
	SegIcon.paint(self, "CT", c, hub * 1.35, Color.WHITE)

	# le tre frecce: la scelta del giocatore pulsa, le altre sono attenuate
	for i in 3:
		var dim := chosen >= 0 and i != chosen
		var col: Color = ARROW_COL[i]
		var al := 0.45 if dim else 1.0
		draw_set_transform(c, ARROW_ANG[i], Vector2.ONE)
		if i == chosen:
			var glow := 0.5 + 0.5 * sin(_t * 6.0)
			draw_circle(Vector2(0, -(r - 4.0)), 24.0 + 6.0 * glow, Color(col.r, col.g, col.b, 0.28))
		var tip := Vector2(0, -(r - 14.0))
		var tri := PackedVector2Array([Vector2(-19, -(r + 36.0)), Vector2(19, -(r + 36.0)), tip])
		var sh := PackedVector2Array([tri[0] + Vector2(0, 5), tri[1] + Vector2(0, 5), tip + Vector2(0, 5)])
		draw_colored_polygon(sh, Color(0, 0, 0, 0.5 * al))
		draw_colored_polygon(tri, Color(col.r, col.g, col.b, al))
		tri.append(tri[0])
		draw_polyline(tri, Color(Style.LINE.r, Style.LINE.g, Style.LINE.b, al), 3.0)
		draw_circle(Vector2(0, -(r + 22.0)), 4.0, Color(1, 1, 1, 0.8 * al))
	draw_set_transform_matrix(Transform2D.IDENTITY)

	# banner Double / Triple
	if banner > 0.01:
		draw_set_transform(c, 0.0, Vector2(banner, banner))
		draw_style_box(Style.box(Color("#14082e"), Style.GOLD, 6, 14, 4, Style.SHADOW, 0, 0), Rect2(-150, -36, 300, 72))
		Style.draw_centered(self, banner_text, Vector2.ZERO, 36, Style.GOLD, 8)
		draw_set_transform_matrix(Transform2D.IDENTITY)
