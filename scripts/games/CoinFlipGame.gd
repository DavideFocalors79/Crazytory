class_name CoinFlipGame
extends VBoxContainer
## Coin Flip: una sola moneta con due facce (rossa e blu), ognuna con il suo moltiplicatore.

const POOL := [2, 3, 5, 5, 8, 10, 10, 15, 20, 40]


class Coin extends Control:
	const R := 84.0
	const THICK := 14.0

	var red_value := 0
	var blue_value := 0
	var winner := false
	var angle := 0.0:
		set(v):
			angle = v
			queue_redraw()
	var lift := 0.0:
		set(v):
			lift = v
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(320, 340)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var ground := Vector2(size.x / 2.0, size.y - 30.0)
		var shrink := clampf(1.0 - lift / 320.0, 0.4, 1.0)
		draw_set_transform(ground, 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, R * shrink, Color(0, 0, 0, 0.35 * shrink))

		var cs := cos(deg_to_rad(angle))
		var sy := maxf(absf(cs), 0.05)
		var front_red := cs >= 0.0
		var face := Style.COIN_RED if front_red else Style.COIN_BLUE
		var edge := face.darkened(0.45)
		var centre := Vector2(size.x / 2.0, ground.y - R - THICK - 8.0 - lift)
		var tv := THICK * sqrt(maxf(0.0, 1.0 - cs * cs))
		for i in 8:
			draw_set_transform(centre + Vector2(0, tv * i / 7.0), 0.0, Vector2(1.0, sy))
			draw_circle(Vector2.ZERO, R, edge)
		draw_set_transform(centre, 0.0, Vector2(1.0, sy))
		draw_circle(Vector2.ZERO, R, Style.LINE)
		draw_circle(Vector2.ZERO, R - 5.0, face)
		draw_arc(Vector2.ZERO, R - 16.0, 0.0, TAU, 48, face.lightened(0.35), 3.0)
		Style.draw_centered(self, "%d×" % (red_value if front_red else blue_value), Vector2.ZERO, 54, Color.WHITE, 8)
		if winner:
			draw_arc(Vector2.ZERO, R + 4.0, 0.0, TAU, 48, Color.WHITE, 4.0)


func _side(title: String, value: int, col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.set_meta("col", col)
	p.add_theme_stylebox_override("panel", Style.box(col.darkened(0.25), col, 4, 10, 3, Style.SHADOW, 10, 6))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var t := Style.label(title, 14, Color(1, 1, 1, 0.85))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var l := Style.label("%d×" % value, 30, Color.WHITE, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return p


func run(gs: GameState) -> int:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 12)
	add_child(Style.title("Coin Flip", "CF"))

	var r: int = POOL.pick_random()
	var b: int = POOL.pick_random()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	var pr := _side("Faccia rossa", r, Style.COIN_RED)
	var pb := _side("Faccia blu", b, Style.COIN_BLUE)
	row.add_child(pr)
	row.add_child(pb)

	var coin := Coin.new()
	coin.red_value = r
	coin.blue_value = b
	add_child(coin)
	var msg := Style.wrapped("Rosso o blu? Lancia la moneta!", 17)
	add_child(msg)

	var go := Style.cta("Lancia")
	add_child(go)
	await go.pressed
	go.queue_free()
	msg.text = "La moneta vola…"
	Audio.play_sfx("coin")

	var red_wins: bool = (r >= b) if gs.has_joker("rig") else (randf() < 0.5)
	# mezzi giri pari = esce il rosso, dispari = esce il blu
	var total := 1800.0 if red_wins else 1980.0
	var t := create_tween()
	t.tween_method(func(p: float) -> void:
		coin.angle = total * (1.0 - pow(1.0 - p, 3.0))
		coin.lift = sin(p * PI) * 170.0, 0.0, 1.0, 2.2)
	await t.finished
	coin.angle = total
	coin.lift = 0.0
	var bounce := create_tween()
	bounce.tween_property(coin, "lift", 16.0, 0.09).set_ease(Tween.EASE_OUT)
	bounce.tween_property(coin, "lift", 0.0, 0.09).set_ease(Tween.EASE_IN)
	await bounce.finished

	coin.winner = true
	coin.queue_redraw()
	Audio.play_sfx("wheel_land")
	var win_p: PanelContainer = pr if red_wins else pb
	var lose_p: PanelContainer = pb if red_wins else pr
	lose_p.modulate.a = 0.35
	win_p.add_theme_stylebox_override("panel", Style.box(win_p.get_meta("col").darkened(0.25), Color.WHITE, 4, 10, 3, Style.SHADOW, 10, 6))
	var val: int = r if red_wins else b
	msg.text = "Uscito %s: %d×" % ["ROSSO" if red_wins else "BLU", val]

	var ok := Style.cta("Continua")
	add_child(ok)
	await ok.pressed
	return val
