class_name CoinFlipGame
extends VBoxContainer
## Coin Flip: due monete con moltiplicatore, ne vince una.

const POOL := [2, 3, 5, 5, 8, 10, 10, 15, 20, 40]


class Coin extends Control:
	var value := 0
	var tint: Color = Style.COIN_RED
	var angle := 0.0:
		set(v):
			angle = v
			queue_redraw()
	var dim := false
	var winner := false

	func _init() -> void:
		custom_minimum_size = Vector2(92, 92)

	func _draw() -> void:
		var c := size / 2.0
		var sx := maxf(0.02, absf(cos(deg_to_rad(angle))))
		draw_set_transform(c, 0.0, Vector2(sx, 1.0))
		var col := tint
		if dim:
			col.a = 0.3
		draw_circle(Vector2.ZERO, 46.0, col)
		if winner:
			draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 40, Color.WHITE, 4.0)
		var f := Style.font(true)
		var s := "%d×" % value
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var base := (f.get_ascent(26) - f.get_descent(26)) / 2.0
		draw_string(f, Vector2(-w / 2.0, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, 0.3 if dim else 1.0))


func run(gs: GameState) -> int:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 12)
	add_child(Style.title("Coin Flip", "CF"))

	var r: int = POOL.pick_random()
	var b: int = POOL.pick_random()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	add_child(row)
	var cr := Coin.new()
	cr.value = r
	cr.tint = Style.COIN_RED
	cr.pivot_offset = Vector2(46, 46)
	var cb := Coin.new()
	cb.value = b
	cb.tint = Style.COIN_BLUE
	row.add_child(cr)
	row.add_child(cb)

	var go := Style.cta("Lancia")
	add_child(go)
	await go.pressed
	go.queue_free()

	var t := create_tween().set_parallel(true)
	for c in [cr, cb]:
		t.tween_property(c, "angle", 1800.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await t.finished

	var red_wins: bool = (r >= b) if gs.has_joker("rig") else (randf() < 0.5)
	(cb if red_wins else cr).dim = true
	(cr if red_wins else cb).winner = true
	cr.queue_redraw()
	cb.queue_redraw()

	var ok := Style.cta("Continua")
	add_child(ok)
	await ok.pressed
	return r if red_wins else b
