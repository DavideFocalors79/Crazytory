class_name CrazyTimeGame
extends VBoxContainer
## Crazy Time: scegli un flapper, la ruota gira e i ×2 / ×3 moltiplicano i valori.

const FLAPS := [[Color("#2f6bff"), "Blu"], [Color("#22b455"), "Verde"], [Color("#f2c200"), "Giallo"]]
const POOL := [10, 10, 15, 20, 25, 25, 50, 50, 100, 200]
const RING := ["b", "g", "y", "b", "g", "y", "D", "b", "g", "y", "b", "g", "y", "T", "b", "g", "y", "b", "g", "D"]
const RING_COL := {"b": Color("#2f6bff"), "g": Color("#22b455"), "y": Color("#f2c200"), "D": Color("#e8334a"), "T": Color("#a030ff")}


class RingCell extends Control:
	var kind := "b"
	var on := false:
		set(v):
			on = v
			modulate.a = 1.0 if v else 0.45
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(36, 30)
		modulate.a = 0.45

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), RING_COL[kind])
		if kind == "D" or kind == "T":
			var f := Style.font(true)
			var s := "×2" if kind == "D" else "×3"
			var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string(f, Vector2((size.x - w) / 2.0, size.y / 2.0 + 5.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
		else:
			draw_circle(size / 2.0, 4.0, Color.WHITE)
		if on:
			draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color.WHITE, false, 3.0)


func run(gs: GameState) -> int:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	add_child(Style.title("Crazy Time", "CT"))
	var hint := Style.wrapped("Scegli un flapper: deciderà il tuo moltiplicatore.", 16)
	add_child(hint)

	var vals: Array = []
	for i in 3:
		vals.append(POOL.pick_random())

	var flap_row := HBoxContainer.new()
	flap_row.add_theme_constant_override("separation", 8)
	add_child(flap_row)
	var choice := [-1]
	for i in 3:
		var b := PixelButton.make(FLAPS[i][1], {
			"bg": FLAPS[i][0], "depth": 3, "font_px": 20,
			"custom_minimum_size": Vector2(0, 54), "size_flags_horizontal": Control.SIZE_EXPAND_FILL,
		})
		b.pressed.connect(func() -> void: choice[0] = i)
		flap_row.add_child(b)
	while choice[0] < 0:
		await get_tree().process_frame
	var ch: int = choice[0]

	var mu := 2 if gs.has_joker("gold") else 1
	var show_flaps := func() -> void:
		for c in flap_row.get_children():
			flap_row.remove_child(c)
			c.queue_free()
		for i in 3:
			var p := PanelContainer.new()
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			p.modulate.a = 1.0 if i == ch else 0.5
			p.add_theme_stylebox_override("panel", Style.box(FLAPS[i][0], Color.WHITE if i == ch else Style.LINE, 3, 8, 3, Style.SHADOW, 6, 14))
			var l := Style.label("%d×" % (vals[i] * mu), 20, Color.WHITE, true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			p.add_child(l)
			flap_row.add_child(p)
	show_flaps.call()
	hint.text = "La ruota gira…"

	var grid := GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(grid)
	var cells: Array = []
	for k in RING:
		var c := RingCell.new()
		c.kind = k
		cells.append(c)
		grid.add_child(c)

	var pos := 0
	while true:
		var landing := randi() % 20
		var steps := 30 + ((landing - pos + 20) % 20)
		for t in range(1, steps + 1):
			cells[pos].on = false
			pos = (pos + 1) % 20
			cells[pos].on = true
			await Style.sleep(self, (25.0 + t * t / 30.0) / 1000.0)
		var x: String = RING[pos]
		if x == "D" or x == "T":
			mu *= 2 if x == "D" else 3
			show_flaps.call()
			hint.text = "DOUBLE! Valori ×2, la ruota gira ancora." if x == "D" else "TRIPLE! Valori ×3, la ruota gira ancora."
			await Style.sleep(self, 1.2)
			hint.text = "La ruota gira…"
			continue
		var val: int = vals[ch] * mu
		hint.text = "Il tuo flapper paga %d×" % val
		var ok := Style.cta("Continua")
		add_child(ok)
		await ok.pressed
		return val
	return 0
