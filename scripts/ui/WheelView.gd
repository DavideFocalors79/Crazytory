class_name WheelView
extends Control
## Ruota di CrazyTime: cornice fissa, disco che ruota, puntatore.

const SIZE := 340.0

var disc: Disc
var pointer: Pointer
var glow := false:
	set(v):
		glow = v
		set_process(v)
		queue_redraw()
var _t := 0.0
var _last_sector := -1
var spinning := false
var result_index := -1


class Disc extends Control:
	var slots: Array = []
	var seals: Dictionary = {}
	var selected_index := -1

	func _draw() -> void:
		var n := slots.size()
		if n == 0:
			return
		var r := size.x / 2.0
		var c := size / 2.0
		var a := TAU / n
		var k := r / 330.0
		for i in n:
			var key: String = slots[i]
			var from := i * a - PI / 2.0
			var pts := PackedVector2Array([c])
			for s in 9:
				var ang := from + a * s / 8.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * r)
			var col: Color = GameData.SEG[key]["col"]
			var light := col.lightened(0.12 if i % 2 == 0 else 0.03)
			draw_colored_polygon(pts, light)
			# fascia interna più scura: dà profondità senza separare la ruota dal layout.
			var inner_pts := PackedVector2Array([c])
			for s in 9:
				var ang := from + a * s / 8.0
				inner_pts.append(c + Vector2(cos(ang), sin(ang)) * r * 0.34)
			draw_colored_polygon(inner_pts, col.darkened(0.13))
			draw_polyline(pts + PackedVector2Array([c]), Color("#14082e"), 1.5)
			draw_set_transform(c, (i + 0.5) * a, Vector2.ONE)
			SegIcon.paint(self, key, Vector2(0, -r + 34.0 * k), 30.0 * k, Color("#1a0838"))
			var seal_id := str(seals.get(str(i), ""))
			if seal_id != "":
				var sd := GameData.seal(seal_id)
				var marker := Vector2(0, -r + 62.0 * k)
				draw_circle(marker, 10.0 * maxf(k, 0.65), Style.LINE)
				draw_circle(marker, 7.5 * maxf(k, 0.65), sd["color"])
				Style.draw_centered(self, sd["short"], marker, int(11.0 * maxf(k, 0.65)), Style.INK if seal_id == "gold" else Color.WHITE, 3)
			if selected_index == i:
				draw_arc(Vector2(0, 0), r - 6.0, -PI / 2.0 - (i + 0.5) * a, -PI / 2.0 - (i - 0.5) * a, 4, Color.WHITE, 6.0)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_circle(c, 48.0 * k + 3.0, Style.GOLD)
		draw_circle(c, 48.0 * k - 3.0, Color("#14082e"))


class Pointer extends Control:
	var kick := 0.0:
		set(v):
			kick = v
			queue_redraw()
	var glow := 0.0

	func _draw() -> void:
		var cx := size.x / 2.0
		draw_set_transform(Vector2(cx, 8.0), kick, Vector2.ONE)
		if glow > 0.0:
			draw_circle(Vector2(0, 8), 28.0 * glow, Color(1.0, 0.82, 0.2, 0.22 * glow))
		var outline := PackedVector2Array([Vector2(-17, -10), Vector2(17, -10), Vector2(0, 24)])
		draw_colored_polygon(outline, Style.LINE)
		draw_colored_polygon(PackedVector2Array([Vector2(-12, -7), Vector2(12, -7), Vector2(0, 18)]), Style.PINK)
		draw_line(Vector2(-7, -4), Vector2(0, 10), Color(1, 1, 1, 0.6), 2.0)
		draw_circle(Vector2(0, -4), 3.5, Style.GOLD)


func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	disc = Disc.new()
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(disc)
	pointer = Pointer.new()
	pointer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pointer)
	resized.connect(func() -> void: disc.pivot_offset = size / 2.0)
	set_process(true)


func _draw() -> void:
	var c := size / 2.0
	var r := size.x / 2.0
	if glow:
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		for i in 4:
			draw_circle(c, r + 12.0 + i * 7.0 * (0.7 + 0.3 * pulse), Color(1.0, 0.82, 0.3, 0.2 - i * 0.04))
	draw_circle(c + Vector2(0, 8), r + 9.0, Style.SHADOW)
	draw_circle(c, r + 9.0, Style.GOLD)
	draw_circle(c, r + 5.0, Style.LINE)
	for i in 36:
		var ang := TAU * i / 36.0
		var on := ((i + int(_t * (18.0 if spinning else 4.0))) % 2 == 0)
		draw_circle(c + Vector2(cos(ang), sin(ang)) * (r + 4.0), 2.3, Color("#fff1aa") if on else Color("#735f2c"))


func _process(delta: float) -> void:
	_t += delta
	if spinning and not disc.slots.is_empty():
		var n := disc.slots.size()
		var sector := int(fposmod(-disc.rotation, TAU) / (TAU / n)) % n
		if sector != _last_sector:
			_last_sector = sector
			pointer.kick = -0.22
			var t := create_tween()
			t.tween_property(pointer, "kick", 0.0, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			pointer.glow = 1.0
		pointer.glow = move_toward(pointer.glow, 0.0, delta * 7.0)
	pointer.queue_redraw()
	queue_redraw()


func set_slots(s: Array, seal_map: Dictionary = {}) -> void:
	disc.slots = s
	disc.seals = seal_map
	disc.rotation = 0.0
	disc.queue_redraw()


func set_seals(seal_map: Dictionary) -> void:
	disc.seals = seal_map
	disc.queue_redraw()


func highlight(index: int) -> void:
	disc.selected_index = index
	disc.queue_redraw()


func spin_to(deg: float, secs: float = 4.0) -> void:
	spinning = true
	result_index = -1
	_last_sector = -1
	pivot_offset = size / 2.0
	create_tween().tween_property(self, "scale", Vector2(1.035, 1.035), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var t := create_tween()
	t.tween_property(disc, "rotation_degrees", deg, secs).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	# Il fermo si avvicina: piccolo zoom senza spostare l'interfaccia, poi ritorno netto.
	t.parallel().tween_property(self, "scale", Vector2(1.07, 1.07), 0.65).set_delay(maxf(0.0, secs - 0.85)).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	t.tween_callback(_finish_spin)


func _finish_spin() -> void:
	spinning = false
	pointer.kick = -0.34
	pointer.glow = 1.0
	var t := create_tween().set_parallel(true)
	t.tween_property(pointer, "kick", 0.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(pointer, "glow", 0.0, 0.5)
	t.tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
