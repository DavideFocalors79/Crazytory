class_name CashoutPanel
extends VBoxContainer
## "Round superato": le ricompense compaiono una alla volta e poi si incassa, come in Balatro.


class Token extends Control:
	var col: Color = Style.CYAN
	var label := ""

	func _init() -> void:
		custom_minimum_size = Vector2(70, 70)

	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c + Vector2(0, 4), 33.0, Style.SHADOW)
		draw_circle(c, 33.0, Style.LINE)
		draw_circle(c, 30.0, col)
		draw_arc(c, 22.0, 0.0, TAU, 32, Color(1, 1, 1, 0.5), 2.0)
		var f := Style.font(true)
		var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(f, Vector2(c.x - w / 2.0, c.y + 6.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


## rows: [{"n": testo, "v": dollari}]. Ritorna il totale incassato.
func run(gs: GameState, rows: Array) -> int:
	add_theme_constant_override("separation", 12)
	add_child(Style.title("Round superato"))

	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 14)
	add_child(head)
	var tk := Token.new()
	tk.col = [Style.CYAN, Style.ORANGE, Style.PINK][gs.b % 3]
	tk.label = str(gs.target())
	head.add_child(tk)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_child(Style.label("Ante %d/%s · %s" % [gs.b / 3 + 1, "∞" if gs.endless else "8", GameData.NAMES[gs.b % 3]], 20, Style.TXT, true))
	info.add_child(Style.label("%d punti su %d" % [gs.pts, gs.target()], 16, Style.MUTED))
	head.add_child(info)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	var lp := PanelContainer.new()
	lp.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Style.LINE, 0, 10, 3, Style.SHADOW, 14, 12))
	lp.add_child(list)
	add_child(lp)

	var total := 0
	for r in rows:
		total += int(r["v"])

	var btn := Style.big("Incassa $0", Style.ORANGE, 24, 62)
	btn.set_enabled(false)
	add_child(btn)

	var running := 0
	for r in rows:
		await Style.sleep(self, 0.45)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(Style.label(r["n"], 18, Style.TXT, true))
		var dots := Style.label(". ".repeat(60), 14, Style.MUTED)
		dots.clip_text = true
		dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(dots)
		row.add_child(Style.label("$%d" % int(r["v"]), 20, Style.GOLD, true))
		list.add_child(row)
		row.modulate.a = 0.0
		row.pivot_offset = Vector2(0, 12)
		var t := create_tween().set_parallel(true)
		t.tween_property(row, "modulate:a", 1.0, 0.2)
		t.tween_property(row, "scale", Vector2.ONE, 0.25).from(Vector2(1.25, 1.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		running += int(r["v"])
		btn.text = "Incassa $%d" % running

	await Style.sleep(self, 0.3)
	btn.set_enabled(true)
	await btn.pressed
	Style.sfx("buy")
	return total
