class_name CrazyTimeGame
extends VBoxContainer
## Crazy Time: scegli un flapper, la ruota gira e i ×2 / ×3 moltiplicano i valori dei flapper.

const FLAPS := [[Color("#2f6bff"), "Blu"], [Color("#22b455"), "Verde"], [Color("#f2c200"), "Giallo"]]
const POOL := [10, 10, 15, 20, 25, 25, 50, 50, 100, 200]
const RING := ["b", "g", "y", "b", "g", "y", "D", "b", "g", "y", "b", "g", "y", "T", "b", "g", "y", "b", "g", "D"]

var _labels: Array = []
var _panels: Array = []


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

	var wheel := BonusWheel.new(RING)
	add_child(wheel)

	while choice[0] < 0:
		await get_tree().process_frame
	var ch: int = choice[0]

	var mu := 2 if gs.has_joker("gold") else 1
	for c in flap_row.get_children():
		flap_row.remove_child(c)
		c.queue_free()
	_make_panels(flap_row, ch, vals, mu)
	hint.text = "Il tuo flapper è %s. La ruota sta per girare…" % FLAPS[ch][1].to_lower()
	await Style.sleep(self, 1.0)

	while true:
		var landing := randi() % RING.size()
		hint.text = "La ruota gira…"
		await wheel.spin_to(landing)
		var x: String = RING[landing]
		if x == "D" or x == "T":
			mu *= 2 if x == "D" else 3
			_set_values(vals, mu)
			wheel.pulse_hub()
			hint.text = "DOUBLE! Valori ×2, la ruota gira ancora." if x == "D" else "TRIPLE! Valori ×3, la ruota gira ancora."
			await Style.sleep(self, 1.5)
			continue
		var val: int = vals[ch] * mu
		hint.text = "Il tuo flapper paga %d×" % val
		var ok := Style.cta("Continua")
		add_child(ok)
		await ok.pressed
		return val
	return 0


func _make_panels(row: HBoxContainer, ch: int, vals: Array, mu: int) -> void:
	_labels.clear()
	_panels.clear()
	for i in 3:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.modulate.a = 1.0 if i == ch else 0.5
		p.add_theme_stylebox_override("panel", Style.box(FLAPS[i][0], Color.WHITE if i == ch else Style.LINE, 3, 8, 3, Style.SHADOW, 6, 12))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		p.add_child(v)
		var nm := Style.label(FLAPS[i][1], 13, Color(1, 1, 1, 0.85))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		var l := Style.label("%d×" % (vals[i] * mu), 24, Color.WHITE, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		p.resized.connect(func() -> void: p.pivot_offset = p.size / 2.0)
		row.add_child(p)
		_panels.append(p)
		_labels.append(l)


func _set_values(vals: Array, mu: int) -> void:
	for i in 3:
		_labels[i].text = "%d×" % (vals[i] * mu)
		var p: Control = _panels[i]
		var t := create_tween()
		t.tween_property(p, "scale", Vector2(1.18, 1.18), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(p, "scale", Vector2.ONE, 0.2)
