class_name PachinkoGame
extends VBoxContainer
## Pachinko con fisica vera: gravità, rimbalzi sui chiodi e slot in fondo.
## Gli slot "×2" raddoppiano i valori e la pallina ricade.

const W := 420.0
const H := 540.0
const N := 9
const SW := W / N
const BALL_R := 8.0
const PEG_R := 5.0
const SLOT_TOP := 468.0
const FLOOR_Y := 530.0
const ROWS := 10
const ROW0_Y := 72.0
const ROW_DY := 37.0
const GRAVITY := 1000.0
const MAX_V := 1000.0
const BOUNCE := 0.3
const DRAG_X := 5.5
const SUBSTEPS := 4


class Board extends Control:
	signal landed(bin: int)

	var slots: Array = [200, "D", 50, 15, 10, 15, 50, "D", 200]
	var pegs := PackedVector2Array()
	var flash := PackedFloat32Array()
	var ball := Vector2(W / 2.0, 22.0)
	var vel := Vector2.ZERO
	var active := false
	var bin := -1
	var hit_bin := -1
	var trail: Array = []
	var _rest := 0.0
	var _stuck := 0.0
	var _t := 0.0
	var high_bias := false

	func _init() -> void:
		custom_minimum_size = Vector2(W, H)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		# file di chiodi sfalsate: l'ultima è proprio sopra i separatori degli slot
		for row in ROWS:
			var y := ROW0_Y + row * ROW_DY
			if (ROWS - 1 - row) % 2 == 0:
				for k in range(1, N):
					pegs.append(Vector2(k * SW, y))
			else:
				for k in N:
					pegs.append(Vector2((k + 0.5) * SW, y))
		flash.resize(pegs.size())

	func drop() -> void:
		ball = Vector2(W / 2.0 + randf_range(-6.0, 6.0), 22.0)
		vel = Vector2(randf_range(-25.0, 25.0), 0.0)
		if high_bias and randf() < 0.55:
			vel.x = (-1.0 if randf() < 0.5 else 1.0) * randf_range(140.0, 220.0)
		bin = -1
		hit_bin = -1
		_rest = 0.0
		_stuck = 0.0
		trail.clear()
		active = true

	func double_slots() -> void:
		var d: Array = []
		for x in slots:
			d.append(x if x is String else x * 2)
		slots = d
		queue_redraw()

	func _physics_process(delta: float) -> void:
		_t += delta
		for i in SUBSTEPS:
			step(delta / SUBSTEPS)
		if active:
			trail.append(ball)
			if trail.size() > 12:
				trail.pop_front()
		queue_redraw()

	func step(dt: float) -> void:
		for i in flash.size():
			if flash[i] > 0.0:
				flash[i] = maxf(0.0, flash[i] - dt * 4.0)
		if not active:
			return
		vel.y = minf(vel.y + GRAVITY * dt, MAX_V)
		vel.x *= maxf(0.0, 1.0 - DRAG_X * dt)
		ball += vel * dt

		if ball.x < BALL_R:
			ball.x = BALL_R
			vel.x = absf(vel.x) * 0.5
		elif ball.x > W - BALL_R:
			ball.x = W - BALL_R
			vel.x = -absf(vel.x) * 0.5

		if bin < 0:
			var min_d := BALL_R + PEG_R
			for i in pegs.size():
				var d := ball - pegs[i]
				var d2 := d.length_squared()
				if d2 >= min_d * min_d:
					continue
				var n := d / sqrt(d2) if d2 > 0.0001 else Vector2.UP
				# piccola irregolarità: evita che la pallina resti in bilico in cima a un chiodo
				n = Vector2(n.x + randf_range(-0.05, 0.05), n.y).normalized()
				ball = pegs[i] + n * min_d
				var vn := vel.dot(n)
				if vn < 0.0:
					vel -= n * (1.0 + BOUNCE) * vn
					vel *= 0.93
					if vn < -80.0:
						flash[i] = 1.0
			if vel.length() < 25.0:
				_stuck += dt
				if _stuck > 1.0:
					vel = Vector2(randf_range(-160.0, 160.0), -90.0)
					_stuck = 0.0
			else:
				_stuck = 0.0
			if ball.y + BALL_R >= SLOT_TOP:
				bin = clampi(int(ball.x / SW), 0, N - 1)
		else:
			var lo := bin * SW + BALL_R + 2.0
			var hi := (bin + 1) * SW - BALL_R - 2.0
			if ball.x < lo:
				ball.x = lo
				vel.x = absf(vel.x) * 0.3
			elif ball.x > hi:
				ball.x = hi
				vel.x = -absf(vel.x) * 0.3
			if ball.y > FLOOR_Y - BALL_R:
				ball.y = FLOOR_Y - BALL_R
				vel.y = -vel.y * 0.35 if vel.y > 60.0 else 0.0
				vel.x *= 0.8
			if ball.y >= FLOOR_Y - BALL_R - 0.5 and vel.length() < 60.0:
				_rest += dt
			else:
				_rest = 0.0
			if _rest > 0.35:
				active = false
				hit_bin = bin
				landed.emit(bin)

	func _slot_color(v) -> Color:
		if v is String:
			return Style.PINK
		if v >= 100:
			return Style.GOLD
		if v >= 25:
			return Style.CYAN
		return Style.RAISED

	func _draw() -> void:
		draw_style_box(Style.box(Color("#0f191b"), Style.LINE, 0, 12, 3, Style.SHADOW, 0, 0), Rect2(Vector2.ZERO, size))

		for i in N:
			var rect := Rect2(i * SW + 2.0, SLOT_TOP, SW - 4.0, H - SLOT_TOP - 4.0)
			var col := _slot_color(slots[i])
			var lit := hit_bin == i and fmod(_t, 0.5) < 0.3
			draw_rect(rect, col.darkened(0.55) if not lit else col)
			draw_rect(rect, col, false, 2.0)
			var s: String = "×2" if slots[i] is String else "%d×" % slots[i]
			Style.draw_centered(self, s, rect.get_center() + Vector2(0, 10), 15, Color.WHITE if not lit else Style.INK, 3 if not lit else 0)
		for k in range(0, N + 1):
			draw_line(Vector2(k * SW, SLOT_TOP), Vector2(k * SW, H - 3.0), Color("#b9c8cb"), 4.0)

		for i in pegs.size():
			var f := flash[i]
			if f > 0.0:
				draw_circle(pegs[i], PEG_R + 5.0 * f, Color(1.0, 0.82, 0.25, 0.35 * f))
			draw_circle(pegs[i], PEG_R + 1.5, Style.LINE)
			draw_circle(pegs[i], PEG_R, Color("#ffd23f") if f > 0.3 else Color("#d8e4e6"))
			draw_circle(pegs[i] + Vector2(-1.5, -1.5), 1.6, Color(1, 1, 1, 0.8))

		for i in trail.size():
			draw_circle(trail[i], BALL_R * (0.3 + 0.5 * i / trail.size()), Color(0.0, 0.62, 1.0, 0.05 + 0.2 * i / trail.size()))
		draw_circle(ball + Vector2(2, 3), BALL_R, Color(0, 0, 0, 0.35))
		draw_circle(ball, BALL_R + 1.5, Style.LINE)
		draw_circle(ball, BALL_R, Style.CYAN)
		draw_circle(ball + Vector2(-2.5, -2.5), 2.6, Color(1, 1, 1, 0.85))


func run(gs: GameState) -> int:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	add_child(Style.title("Pachinko", "PA"))

	var board := Board.new()
	board.high_bias = gs.has_joker("c_moon")
	if gs.has_joker("extra_bounce"):
		for i in board.slots.size():
			if board.slots[i] is int and board.slots[i] == 10:
				board.slots[i] += 10
	add_child(board)
	var msg := Style.wrapped("La pallina sta per cadere…", 16)
	add_child(msg)

	await Style.sleep(self, 0.9)
	while true:
		board.drop()
		msg.text = "La pallina cade…"
		var b: int = await board.landed
		Style.sfx("wheel_land")
		var val = board.slots[b]
		if val is int and val == 10:
			_record_unlock("pa_min_hits")
		if val is String:
			board.double_slots()
			Style.sfx("double")
			msg.text = "DOUBLE! I valori raddoppiano e la pallina cade ancora."
			await Style.sleep(self, 1.4)
			continue
		msg.text = "Pallina nello slot %d×" % val
		if val >= 200:
			_record_unlock("pa_max")
		var ok := Style.cta("Continua")
		add_child(ok)
		await ok.pressed
		return val
	return 0


func _record_unlock(event: String) -> void:
	SaveData.record_joker_event(event)
