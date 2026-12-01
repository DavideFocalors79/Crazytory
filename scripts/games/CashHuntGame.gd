class_name CashHuntGame
extends VBoxContainer
## Cash Hunt: 108 premi nascosti sotto forme colorate che cambiano posizione, poi scegli dove colpire.

signal chosen(index: int)

const DIST := [[2, 10], [5, 22], [8, 20], [10, 18], [15, 12], [25, 10], [50, 8], [100, 5], [200, 2], [500, 1]]
const COLS := 12
const ROWS := 9
const CELL := 32.0
const PITCH := 35.0
const SHAPES := 6
const TINTS := [Color("#ff5d73"), Color("#4da3ff"), Color("#5be37d"), Color("#ffd23f"), Color("#b583ff"), Color("#ff9a2e")]

var _cells: Array = []
var _hint: Label


class Cell extends Control:
	signal picked(index: int)

	var index := 0
	var value := 0
	var shape := 0
	var tint: Color = Color.WHITE
	var mode := "idle"  # idle | target | hit | miss
	var hot := false
	# 0 = mostra il premio, 1 = mostra la forma (si gira come una carta)
	var flip := 0.0:
		set(v):
			flip = v
			queue_redraw()

	func _init() -> void:
		size = Vector2(CELL, CELL)
		custom_minimum_size = size
		pivot_offset = size / 2.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		mouse_entered.connect(_set_hot.bind(true))
		mouse_exited.connect(_set_hot.bind(false))

	func _set_hot(v: bool) -> void:
		if mode != "target":
			return
		hot = v
		scale = Vector2(1.2, 1.2) if v else Vector2.ONE
		z_index = 5 if v else 0
		queue_redraw()

	func make_target() -> void:
		mode = "target"
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _gui_input(e: InputEvent) -> void:
		if mode == "target" and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			picked.emit(index)

	func _draw() -> void:
		var sx := maxf(absf(cos(flip * PI)), 0.04)
		draw_set_transform(size / 2.0, 0.0, Vector2(sx, 1.0))
		var r := Rect2(-size / 2.0, size)
		if flip <= 0.5:
			var bg := Style.PINK if mode == "hit" else Color("#4a5759")
			draw_style_box(Style.box(bg, Style.LINE, 0, 4, 2, Style.SHADOW, 0, 0), r)
			var col := Color.WHITE if mode == "hit" else (Color("#ff9ab0") if value >= 100 else Style.GOLD)
			Style.draw_centered(self, str(value), Vector2.ZERO, 13, col)
		else:
			draw_style_box(Style.box(Color("#1b2527"), Color("#374244"), 0, 5, 2, Style.SHADOW, 0, 0), r)
			_draw_shape()
		if hot:
			draw_rect(r.grow(1.0), Color.WHITE, false, 2.0)

	func _draw_shape() -> void:
		var u := 11.0
		var pts := PackedVector2Array()
		match shape:
			0:
				pts = _ngon(24, u)
			1:
				pts = PackedVector2Array([Vector2(-u, -u), Vector2(u, -u), Vector2(u, u), Vector2(-u, u)])
			2:
				pts = PackedVector2Array([Vector2(0, -u * 1.1), Vector2(u * 1.05, u * 0.8), Vector2(-u * 1.05, u * 0.8)])
			3:
				pts = PackedVector2Array([Vector2(0, -u * 1.2), Vector2(u * 0.95, 0), Vector2(0, u * 1.2), Vector2(-u * 0.95, 0)])
			4:
				for i in 10:
					var rad := u * 1.15 * (1.0 if i % 2 == 0 else 0.45)
					var a := -PI / 2.0 + i * PI / 5.0
					pts.append(Vector2(cos(a), sin(a)) * rad)
			_:
				pts = _ngon(6, u * 1.05)
		draw_colored_polygon(pts, tint)
		var outline := pts.duplicate()
		outline.append(outline[0])
		draw_polyline(outline, tint.darkened(0.5), 2.0)
		draw_circle(Vector2(-u * 0.35, -u * 0.35), 2.0, Color(1, 1, 1, 0.7))

	func _ngon(n: int, rad: float) -> PackedVector2Array:
		var p := PackedVector2Array()
		for i in n:
			var a := -PI / 2.0 + TAU * i / n
			p.append(Vector2(cos(a), sin(a)) * rad)
		return p


func _slot_pos(slot: int) -> Vector2:
	return Vector2((slot % COLS) * PITCH, (slot / COLS) * PITCH)


func run(gs: GameState) -> int:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	add_child(Style.title("Cash Hunt", "CH"))
	_hint = Style.wrapped("Memorizza i premi!", 16)
	add_child(_hint)

	var values: Array = []
	for d in DIST:
		for i in d[1]:
			values.append(d[0])
	values.shuffle()

	var field := Control.new()
	field.custom_minimum_size = Vector2(COLS * PITCH - (PITCH - CELL), ROWS * PITCH - (PITCH - CELL))
	field.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(field)
	for i in values.size():
		var c := Cell.new()
		c.index = i
		c.value = values[i]
		c.shape = randi() % SHAPES
		c.tint = TINTS.pick_random()
		c.position = _slot_pos(i)
		c.picked.connect(func(idx: int) -> void: chosen.emit(idx))
		field.add_child(c)
		_cells.append(c)

	await Style.sleep(self, 2.2)

	_hint.text = "I premi si nascondono sotto le forme…"
	var t := create_tween().set_parallel(true)
	for c in _cells:
		t.tween_property(c, "flip", 1.0, 0.45).set_delay(randf() * 0.3)
	await t.finished
	await Style.sleep(self, 0.5)

	_hint.text = "Le forme si rimescolano!"
	for round in 6:
		var perm: Array = range(_cells.size())
		perm.shuffle()
		var mv := create_tween().set_parallel(true)
		for k in _cells.size():
			mv.tween_property(_cells[k], "position", _slot_pos(perm[k]), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await mv.finished
		await Style.sleep(self, 0.12)

	_hint.text = "Scegli una forma da colpire."
	for c in _cells:
		c.make_target()
	var idx: int = await chosen
	Style.sfx("pick")

	var chosen_set: Array = [idx]
	if gs.has_joker("lucky_hand"):
		_hint.text = "Mano Fortunata: scegli una seconda forma."
		_cells[idx].hot = true
		_cells[idx].queue_redraw()
		var idx2: int = await chosen
		while chosen_set.has(idx2):
			idx2 = await chosen
		chosen_set.append(idx2)
		_cells[idx].hot = false

	for c in _cells:
		c.mode = "hit" if chosen_set.has(c.index) else "miss"
		c.hot = false
		c.scale = Vector2.ONE
		c.z_index = 0
		if not chosen_set.has(c.index):
			c.modulate.a = 0.5
	var best := idx
	for v in chosen_set:
		if values[v] > values[best]:
			best = v
		field.move_child(_cells[v], -1)
	var rv := create_tween().set_parallel(true)
	for c in _cells:
		rv.tween_property(c, "flip", 0.0, 0.4).set_delay(randf() * 0.2)
	for v in chosen_set:
		rv.tween_property(_cells[v], "scale", Vector2(1.6, 1.6), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await rv.finished
	_hint.text = "Hai colpito %d×" % values[best]
	Style.sfx("win", 1.0, -11.0)

	var ok := Style.cta("Continua")
	add_child(ok)
	await ok.pressed
	return values[best]
