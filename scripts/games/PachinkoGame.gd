class_name PachinkoGame
extends VBoxContainer
## Pachinko: pallina su una tavola di Galton, gli slot "×2" raddoppiano e la pallina ricade.

const K := 1.2
const W := 300.0
const H := 236.0
const STEP := 16.67


class Board extends Control:
	var slots: Array = []
	var ball := Vector2(150, 8)

	func _init() -> void:
		custom_minimum_size = Vector2(W * K, H * K)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		draw_style_box(Style.box(Style.LINE, Style.LINE, 0, 10, 0, Style.SHADOW, 0, 0), Rect2(Vector2.ZERO, size))
		for r in 8:
			for j in r + 1:
				draw_circle(Vector2(150 + (2 * j - r) * STEP, r * 22 + 31) * K, 3.0 * K, Color("#a995d6"))
		var f := Style.font(true)
		for i in slots.size():
			var rect := Rect2(i * (W / 9.0) * K, (H - 26.0) * K, (W / 9.0) * K, 26.0 * K)
			draw_rect(rect, Style.LINE)
			draw_rect(rect, Color("#374244"), false, 1.0)
			var v = slots[i]
			var s := "×2" if v is String else "%d×" % v
			var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(f, Vector2(rect.position.x + (rect.size.x - w) / 2.0, rect.position.y + rect.size.y / 2.0 + 4.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Style.GOLD)
		draw_circle(ball * K, 7.0 * K, Style.CYAN)

	func move_ball(p: Vector2, secs: float) -> Tween:
		var t := create_tween()
		t.tween_method(func(v: Vector2) -> void:
			ball = v
			queue_redraw(), ball, p, secs)
		return t


func run(_gs: GameState) -> int:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	add_child(Style.title("Pachinko", "PA"))

	var board := Board.new()
	board.slots = [200, "D", 50, 15, 10, 15, 50, "D", 200]
	add_child(board)
	var msg := Style.wrapped("La pallina cade…", 16)
	add_child(msg)

	while true:
		board.ball = Vector2(150, 8)
		board.queue_redraw()
		await Style.sleep(self, 0.5)
		var n := 0
		for r in 8:
			if randf() < 0.5:
				n += 1
			board.move_ball(Vector2(150 + (2 * n - (r + 1)) * STEP, 39 + r * 22), 0.2)
			await Style.sleep(self, 0.26)
		board.move_ball(Vector2(board.ball.x, 212), 0.2)
		await Style.sleep(self, 0.4)
		var val = board.slots[n]
		if val is String:
			var doubled: Array = []
			for x in board.slots:
				doubled.append(x if x is String else x * 2)
			board.slots = doubled
			board.queue_redraw()
			msg.text = "DOUBLE! I valori raddoppiano e la pallina cade ancora."
			await Style.sleep(self, 1.2)
			continue
		msg.text = "Pallina nello slot %d×" % val
		var ok := Style.cta("Continua")
		add_child(ok)
		await ok.pressed
		return val
	return 0
