class_name CrazyTimeGame
extends VBoxContainer
## Crazy Time: scegli una delle tre frecce (blu, verde, gialla). La ruota gira e vale solo lo spicchio
## che si ferma sotto la tua freccia. Se è Double/Triple, tutti i valori della ruota si moltiplicano
## con un'animazione e la ruota gira ancora.

const FLAPS := [[Color("#2f6bff"), "Blu"], [Color("#22b455"), "Verde"], [Color("#f2c200"), "Giallo"]]
# 24 spicchi: 21 moltiplicatori, 2 Double e 1 Triple
const RING := [10, 25, 15, "D", 20, 100, 50, 15, 25, 10, 20, "T", 15, 10, 25, 50, 20, 100, "D", 10, 200, 20, 25, 15]

var _panels: Array = []
var _labels: Array = []


func run(gs: GameState) -> int:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	add_child(Style.title("Crazy Time", "CT"))
	var hint := Style.wrapped("Scegli una freccia: vale ciò che si ferma sotto di lei.", 16)
	add_child(hint)

	var vals: Array = RING.duplicate()
	if gs.has_joker("gold"):
		for i in vals.size():
			if vals[i] is int:
				vals[i] *= 2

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

	var wheel := BonusWheel.new(vals)
	add_child(wheel)

	while choice[0] < 0:
		await get_tree().process_frame
	var ch: int = choice[0]
	wheel.chosen = ch

	for c in flap_row.get_children():
		flap_row.remove_child(c)
		c.queue_free()
	_make_panels(flap_row, ch)
	hint.text = "Hai scelto la freccia %s. La ruota sta per girare…" % FLAPS[ch][1].to_lower()
	await Style.sleep(self, 1.0)

	while true:
		var landing := randi() % vals.size()
		hint.text = "La ruota gira…"
		_set_results(wheel, true)
		Audio.play_sfx("wheel_spin")
		await wheel.spin_to(ch, landing)
		Audio.play_sfx("wheel_land")
		_set_results(wheel, false)
		var v = wheel.value_at(ch)
		if v is String:
			var m := 2 if v == "D" else 3
			hint.text = "%s! I valori della ruota si moltiplicano per %d e si gira ancora." % ["DOPPIO" if m == 2 else "TRIPLO", m]
			Audio.play_sfx("double")
			await Style.sleep(self, 0.8)
			await wheel.apply_multiplier(m)
			_set_results(wheel, false)
			await Style.sleep(self, 0.7)
			continue
		hint.text = "La tua freccia paga %d×" % v
		Audio.play_sfx("win", 1.0, -10.0)
		var ok := Style.cta("Continua")
		add_child(ok)
		await ok.pressed
		return v
	return 0


func _make_panels(row: HBoxContainer, ch: int) -> void:
	for i in 3:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.modulate.a = 1.0 if i == ch else 0.5
		p.add_theme_stylebox_override("panel", Style.box(FLAPS[i][0], Color.WHITE if i == ch else Style.LINE, 3, 8, 3, Style.SHADOW, 6, 10))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		p.add_child(v)
		var nm := Style.label(FLAPS[i][1] + (" · tua" if i == ch else ""), 13, Color(1, 1, 1, 0.9))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		var l := Style.label("—", 24, Color.WHITE, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		row.add_child(p)
		_panels.append(p)
		_labels.append(l)


## Mostra cosa c'è sotto ciascuna freccia (le altre due servono solo a far vedere cosa sarebbe uscito).
func _set_results(wheel: BonusWheel, spinning: bool) -> void:
	for i in 3:
		if spinning:
			_labels[i].text = "…"
			continue
		var v = wheel.value_at(i)
		_labels[i].text = ("DOPPIO" if v == "D" else "TRIPLO") if v is String else "%d×" % v
		_labels[i].add_theme_font_size_override("font_size", 18 if v is String else 24)
