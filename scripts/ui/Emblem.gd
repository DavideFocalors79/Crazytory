class_name Emblem
extends RefCounted
## Illustrazioni disegnate col codice per jolly, potenziamenti, ruote e difficoltà.

const TINTS := {
	"coin": "#c9962e", "tilt": "#3a7bd5", "hat": "#6a4c93", "fan": "#d9822b",
	"hot": "#c8452f", "tip": "#2f9e55", "lucky": "#3f9b4a", "lure": "#b03a48",
	"rich": "#2c8a62", "wide": "#2a8fb5", "focus": "#8a3a3a", "rig": "#7a4cc2", "gold": "#b8932b",
	"top5": "#d1a02a", "chips": "#2a7fb8", "slot": "#5b6f73", "reroll": "#2f9e55", "wheel_normal": "#2d6b78",
	"wheel_hunt": "#8a3a3a", "wheel_flip": "#b8732b", "wheel_twentyone": "#c65b2d",
}

const WHEEL_COLS := ["#ffd23f", "#29d3ff", "#ff7ad9", "#7dff6b", "#ff8a3d", "#a98bff", "#ff4d4d", "#ffffff"]


static func tint(id: String) -> Color:
	if id.begins_with("hana_"):
		return GameData.seal(id.substr(5))["color"].darkened(0.35)
	if id.begins_with("brisc_"):
		return GameData.SUITS[id.get_slice("_", 2)]["col"].darkened(0.35)
	if id.begins_with("arc_"):
		return Color("#4b3a7a")
	if TINTS.has(id):
		return Color(TINTS[id])
	if id.begins_with("seg_"):
		return GameData.SEG[id.substr(4)]["col"].darkened(0.4)
	return Color("#4a5759")


# ---------------------------------------------------------------- primitive

static func _disc(ci: CanvasItem, c: Vector2, r: float, fill: Color, w: float = 2.0) -> void:
	ci.draw_circle(c, r, Style.LINE)
	ci.draw_circle(c, maxf(r - w, 0.5), fill)


static func _ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, fill: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	ci.draw_polyline(pts, Style.LINE, 2.0)


static func _poly(ci: CanvasItem, c: Vector2, r: float, unit: Array, fill: Color, outline: bool = true) -> void:
	var pts := PackedVector2Array()
	for p in unit:
		pts.append(c + Vector2(p[0], p[1]) * r)
	ci.draw_colored_polygon(pts, fill)
	if outline:
		pts.append(pts[0])
		ci.draw_polyline(pts, Style.LINE, 2.0)


static func _rect(ci: CanvasItem, rect: Rect2, fill: Color) -> void:
	ci.draw_rect(rect, fill)
	ci.draw_rect(rect, Style.LINE, false, 2.0)


static func _text(ci: CanvasItem, s: String, c: Vector2, px: int, col: Color) -> void:
	var f := Style.font(true)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var base := c.y + (f.get_ascent(px) - f.get_descent(px)) / 2.0
	# contorno scuro per leggere bene sopra ogni sfondo
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(0, 2)]:
		ci.draw_string(f, Vector2(c.x - w / 2.0, base) + o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Style.LINE)
	ci.draw_string(f, Vector2(c.x - w / 2.0, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


static func _wedges(ci: CanvasItem, c: Vector2, r: float, cols: Array) -> void:
	var n := cols.size()
	ci.draw_circle(c, r + 2.0, Style.LINE)
	for i in n:
		var pts := PackedVector2Array([c])
		for s in 7:
			var a := -PI / 2.0 + TAU * (i + s / 6.0) / n
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		ci.draw_colored_polygon(pts, Color(cols[i]))
	ci.draw_arc(c, r, 0.0, TAU, 40, Style.GOLD, 3.0)
	_disc(ci, c, r * 0.22, Color("#14082e"))


static func _cw_arrow(ci: CanvasItem, c: Vector2, rad: float, a0: float, a1: float, col: Color, w: float) -> void:
	ci.draw_arc(c, rad, a0, a1, 20, col, w)
	var n := Vector2(cos(a1), sin(a1))
	var t := Vector2(-sin(a1), cos(a1))
	var p := c + n * rad
	ci.draw_colored_polygon(PackedVector2Array([p + t * w * 1.5, p + n * w * 1.1, p - n * w * 1.1]), col)


# ---------------------------------------------------------------- disegno

static func paint(ci: CanvasItem, id: String, c: Vector2, r: float) -> void:
	# I jolly nuovi che non hanno un'icona dedicata ricevono un pittogramma
	# deterministico: colore, forma, anello e cifra cambiano dall'ID.
	# Così le carte restano distinguibili anche senza asset esterni.
	if _is_generated_joker_id(id):
		_generated_joker(ci, id, c, r)
		return
	if id.begins_with("hana_"):
		_hanafuda(ci, c, r, id.substr(5))
		return
	if id.begins_with("brisc_"):
		_briscola(ci, c, r, id.get_slice("_", 1), id.get_slice("_", 2))
		return
	if id.begins_with("arc_"):
		_arcana(ci, c, r, id.substr(4))
		return
	if id.begins_with("seg_"):
		var k := id.substr(4)
		_disc(ci, c, r, GameData.SEG[k]["col"], 3.0)
		SegIcon.paint(ci, k, c, r * 1.5, Color("#1a0838"))
		return
	if id.begins_with("stake_"):
		_stake(ci, c, r, int(id.substr(6)))
		return
	match id:
		"coin":
			_disc(ci, c, r, Color("#ffd23f"), 3.0)
			ci.draw_arc(c, r * 0.72, 0.0, TAU, 28, Color("#c98a00"), 2.0)
			_text(ci, "2", c, int(r * 1.1), Color.WHITE)
		"tilt", "wheel_normal", "wheel_hunt", "wheel_flip", "wheel_twentyone":
			var cols: Array = ["#ffd23f", "#29d3ff", "#ff7ad9", "#7dff6b", "#ff8a3d", "#a98bff"]
			if id == "wheel_normal":
				cols = WHEEL_COLS
			elif id == "wheel_hunt":
				cols = ["#ffd23f", "#ff4d4d", "#ffd23f", "#29d3ff", "#ff4d4d", "#ff7ad9", "#ff4d4d", "#ffd23f"]
			elif id == "wheel_flip":
				cols = ["#ffd23f", "#ff8a3d", "#ffd23f", "#ff8a3d", "#ffd23f", "#ff8a3d", "#ffd23f", "#ff8a3d"]
			elif id == "wheel_twentyone":
				cols = ["#ffd23f", "#29d3ff", "#ff7ad9", "#7dff6b", "#ff9d3d", "#ff9d3d", "#ffd23f", "#ff9d3d"]
			_wedges(ci, c, r * 0.95, cols)
			_poly(ci, c + Vector2(0, -r * 0.95), r * 0.3, [[-0.5, -0.6], [0.5, -0.6], [0, 0.6]], Style.PINK)
		"hat":
			_rect(ci, Rect2(c + Vector2(-r * 0.5, -r * 0.85), Vector2(r, r * 1.3)), Color("#2a2733"))
			_rect(ci, Rect2(c + Vector2(-r * 0.5, r * 0.05), Vector2(r, r * 0.28)), Color("#e8334a"))
			_rect(ci, Rect2(c + Vector2(-r * 0.95, r * 0.42), Vector2(r * 1.9, r * 0.3)), Color("#2a2733"))
			ci.draw_line(c + Vector2(-r * 0.3, -r * 0.7), c + Vector2(-r * 0.3, -r * 0.2), Color(1, 1, 1, 0.25), 3.0)
		"fan":
			SegIcon.paint(ci, "CT", c + Vector2(0, -r * 0.12), r * 1.9, Style.TXT)
			_text(ci, "×2", c + Vector2(r * 0.45, r * 0.62), int(r * 0.9), Style.CYAN)
		"hot":
			_poly(ci, c, r, [[0.0, -1.0], [0.3, -0.5], [0.65, -0.15], [0.6, 0.5], [0.2, 0.92], [-0.3, 0.92], [-0.65, 0.45], [-0.6, -0.1], [-0.3, -0.35], [-0.2, -0.7]], Color("#ff7a2f"))
			_poly(ci, c + Vector2(0, r * 0.28), r * 0.55, [[0.0, -0.8], [0.4, 0.0], [0.4, 0.55], [0.0, 0.85], [-0.4, 0.55], [-0.4, 0.0]], Color("#ffd23f"), false)
		"tip":
			_disc(ci, c, r, Color("#35c25f"), 3.0)
			ci.draw_arc(c, r * 0.72, 0.0, TAU, 28, Color("#1d7a3a"), 2.0)
			_text(ci, "$", c, int(r * 1.3), Color.WHITE)
		"lucky":
			for o in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				_disc(ci, c + o * r * 0.38, r * 0.42, Color("#3fcf5a"))
			ci.draw_circle(c, r * 0.22, Color("#2a9a45"))
			ci.draw_line(c + Vector2(r * 0.1, r * 0.2), c + Vector2(r * 0.55, r * 0.95), Style.LINE, 5.0)
			ci.draw_line(c + Vector2(r * 0.1, r * 0.2), c + Vector2(r * 0.55, r * 0.95), Color("#2a9a45"), 2.5)
		"lure":
			ci.draw_arc(c + Vector2(0, r * 0.1), r * 0.62, PI, TAU, 24, Style.LINE, r * 0.5)
			ci.draw_arc(c + Vector2(0, r * 0.1), r * 0.62, PI, TAU, 24, Color("#ff4d4d"), r * 0.34)
			for sx in [-1.0, 1.0]:
				_rect(ci, Rect2(c + Vector2(r * 0.62 * sx - r * 0.17, r * 0.1), Vector2(r * 0.34, r * 0.5)), Color("#ff4d4d"))
				_rect(ci, Rect2(c + Vector2(r * 0.62 * sx - r * 0.17, r * 0.6), Vector2(r * 0.34, r * 0.28)), Color("#e8eef0"))
		"rich":
			_rect(ci, Rect2(c + Vector2(-r * 0.95, -r * 0.55), Vector2(r * 1.9, r * 1.1)), Color("#4ccf7d"))
			_disc(ci, c, r * 0.36, Color("#2a9a55"))
			_text(ci, "$", c, int(r * 0.7), Color.WHITE)
			_disc(ci, c + Vector2(r * 0.72, r * 0.55), r * 0.3, Color("#ffd23f"))
		"wide":
			_disc(ci, c, r, Color("#1f6f93"), 3.0)
			for i in range(-2, 3):
				var x := i * r * 0.36
				var h := sqrt(maxf(r * r - x * x, 0.0)) - 3.0
				ci.draw_line(c + Vector2(x, -h), c + Vector2(x, h), Color("#9fe6ff"), 1.5)
				ci.draw_line(c + Vector2(-h, x), c + Vector2(h, x), Color("#9fe6ff"), 1.5)
		"focus":
			_disc(ci, c, r * 0.8, Color("#e8eef0"), 3.0)
			_disc(ci, c, r * 0.5, Color("#e8334a"), 2.0)
			_disc(ci, c, r * 0.22, Color("#e8eef0"), 2.0)
			ci.draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), Style.LINE, 3.0)
			ci.draw_line(c + Vector2(0, -r), c + Vector2(0, r), Style.LINE, 3.0)
		"rig":
			ci.draw_circle(c, r, Style.LINE)
			for side in [0, 1]:
				var pts := PackedVector2Array()
				for s in 13:
					var a := (-PI / 2.0 if side == 1 else PI / 2.0) + PI * s / 12.0
					pts.append(c + Vector2(cos(a), sin(a)) * (r - 2.0))
				ci.draw_colored_polygon(pts, Color("#e8334a") if side == 0 else Color("#2f6bff"))
			ci.draw_arc(c, r - 2.0, 0.0, TAU, 32, Style.GOLD, 2.0)
			_text(ci, "?", c, int(r * 1.0), Color.WHITE)
		"gold":
			var cs := [Color("#2f6bff"), Color("#22b455"), Color("#f2c200")]
			for i in 3:
				var h := r * (1.1 if i == 1 else 0.85)
				_rect(ci, Rect2(c + Vector2(-r * 0.95 + i * r * 0.66, r * 0.8 - h), Vector2(r * 0.58, h)), cs[i])
			SegIcon.paint(ci, "CT", c + Vector2(0, -r * 0.5), r * 1.0, Style.TXT)
		"top5":
			_rect(ci, Rect2(c + Vector2(-r * 0.85, -r * 0.6), Vector2(r * 1.7, r * 1.2)), Color("#ffd23f"))
			_rect(ci, Rect2(c + Vector2(-r * 0.62, -r * 0.38), Vector2(r * 1.24, r * 0.76)), Color("#14082e"))
			_text(ci, "×5", c, int(r * 0.9), Color("#ffd23f"))
		"chips":
			var cols := [Color("#ff7ad9"), Color("#eac058"), Color("#29d3ff")]
			for i in 3:
				_ellipse(ci, c + Vector2(0, r * (0.62 - i * 0.28)), r * 0.85, r * 0.3, cols[i])
			_text(ci, "+25", c + Vector2(0, -r * 0.5), int(r * 0.85), Color.WHITE)
		"slot":
			_rect(ci, Rect2(c + Vector2(-r * 0.55, -r * 0.85), Vector2(r * 1.1, r * 1.7)), Color("#8aa0a4"))
			_rect(ci, Rect2(c + Vector2(-r * 0.12, -r * 0.45), Vector2(r * 0.24, r * 0.9)), Color("#35c25f"))
			_rect(ci, Rect2(c + Vector2(-r * 0.4, -r * 0.12), Vector2(r * 0.8, r * 0.24)), Color("#35c25f"))
		"reroll":
			_cw_arrow(ci, c, r * 0.62, -PI * 0.9, PI * 0.1, Color("#4ce08a"), r * 0.26)
			_cw_arrow(ci, c, r * 0.62, PI * 0.1, PI * 1.1, Color("#4ce08a"), r * 0.26)
		"lock":
			ci.draw_arc(c + Vector2(0, -r * 0.2), r * 0.45, PI, TAU, 16, Style.LINE, r * 0.34)
			ci.draw_arc(c + Vector2(0, -r * 0.2), r * 0.45, PI, TAU, 16, Style.MUTED, r * 0.18)
			_rect(ci, Rect2(c + Vector2(-r * 0.65, -r * 0.2), Vector2(r * 1.3, r * 1.0)), Style.MUTED)
			ci.draw_circle(c + Vector2(0, r * 0.3), r * 0.14, Style.LINE)
		_:
			_disc(ci, c, r, Color("#4a5759"))


static func _is_generated_joker_id(id: String) -> bool:
	return not GameData.joker(id).is_empty() and not TINTS.has(id) and not id.begins_with("seg_")


static func _hash_id(s: String) -> int:
	var h := 2166136261
	for b in s.to_utf8_buffer():
		h = int((h ^ b) * 16777619) & 0x7fffffff
	return h


static func _generated_joker(ci: CanvasItem, id: String, c: Vector2, r: float) -> void:
	var h := _hash_id(id)
	var hue := fmod(float(h % 360), 360.0) / 360.0
	var col := Color.from_hsv(hue, 0.68, 0.92)
	var bg := col.darkened(0.62)
	_disc(ci, c, r, bg)
	ci.draw_arc(c, r * 0.82, 0.0, TAU, 30, col.lightened(0.18), 2.0)

	# Numeri, moltiplicatori e puntate.
	match id:
		"two_faces":
			_number_disc(ci, c, r, "2", col, 2)
		"five_fold", "minimum_bet":
			_number_disc(ci, c, r, "5", col, 1)
		"perfect_ten":
			_number_disc(ci, c, r, "10", col, 1)
		"prudent_double":
			_number_disc(ci, c - Vector2(r * 0.22, 0), r * 0.65, "10", col, 1)
			_number_disc(ci, c + Vector2(r * 0.28, r * 0.18), r * 0.5, "2×", col.lightened(0.18), 0)
		"loaded_die":
			_die(ci, c, r * 0.72, Color.WHITE, col, 6)
		"even_time":
			_number_disc(ci, c - Vector2(r * 0.32, 0), r * 0.48, "2", col, 0)
			_number_disc(ci, c + Vector2(r * 0.32, 0), r * 0.48, "10", col, 0)
		"number_hunter_c", "number_hunter_u":
			_target(ci, c, r, col, "123")
		"specialist", "tight_net":
			_target(ci, c, r, col, "")
		"rising_scale":
			_four_numbers_stairs(ci, c, r, col)
		"heavy_hand":
			_fist(ci, c, r, col)
		"dry_bet", "all_in_red":
			_single_chip(ci, c, r, "×30" if id == "all_in_red" else "", col, Style.PINK)
		"hot_number", "inception", "unstoppable":
			_flame(ci, c, r, col, id == "inception")
		"minimum_cover", "full_wheel", "lucky_slice_plus":
			_coverage(ci, c, r, col, 2 if id == "lucky_slice_plus" else 8)

		# Bonus.
		"cf_fan", "coin_collector":
			_coin_pair(ci, c, r, col, id == "coin_collector")
		"treasure_hunt", "lucky_hand":
			_target(ci, c, r, col, "CH")
			_star(ci, c + Vector2(r * 0.35, -r * 0.35), r * 0.18, Style.GOLD)
		"gold_ball", "extra_bounce", "c_moon":
			_pachinko(ci, c, r, col, id == "c_moon")
		"showtime":
			_star_wheel(ci, c, r, col)
		"gold_ticket":
			_ticket(ci, c, r, col, "$")
		"chain_bonus", "bonus_fanatics", "bonus_return", "free_spin":
			_bonus_chain(ci, c, r, col, id)
		"house_wins":
			_house(ci, c, r, col, "20")

		# Top Slot e round.
		"historic_max", "safe_top", "double_jackpot", "rising_fortune", "jackpot_risk", "silver_hack":
			_top_slot(ci, c, r, col, id)
		"compass", "last_spin", "comeback":
			_compass(ci, c, r, col, id)
		"long_round", "patience":
			_hourglass(ci, c, r, col)
		"boss_tax", "boss_debt", "anti_boss_shield", "countermeasure", "solo_leveling":
			_boss_icon(ci, c, r, col, id)
		"miracle", "nagito", "cycles":
			_magic_loop(ci, c, r, col, id)

		# Economia/shop.
		"dealer_discount":
			_ticket(ci, c, r, col, "-1")
		"regular_customer", "vip_customer":
			_house(ci, c, r, col, "VIP" if id == "vip_customer" else "50")
		"smoke_seller":
			_smoke_bag(ci, c, r, col)
		"energy_saving":
			_lightning(ci, c, r, col, true)
		"deal_hunter":
			_bag(ci, c, r, col, "%")
		"stonks":
			_chart(ci, c, r, col)
		"restructuring", "maintenance", "wear":
			_tools(ci, c, r, col, id)
		"emergency_brake":
			_brake(ci, c, r, col)
		"flash_loan":
			_bolt_chip(ci, c, r, col)

		# Rischio e deterioramento.
		"violet_carrot", "carrot":
			_carrot(ci, c, r, col, id == "carrot")
		_: 
			# Per qualsiasi futuro jolly: pittogramma tematico della categoria
			_fallback_semantic(ci, id, c, r, col)


static func _number_disc(ci: CanvasItem, c: Vector2, r: float, text: String, col: Color, plus: int) -> void:
	_disc(ci, c, r, col.darkened(0.18))
	_text(ci, text, c, int(r * (1.0 if text.length() <= 2 else 0.72)), Color.WHITE)
	if plus > 0:
		_text(ci, "+" + str(plus), c + Vector2(r * 0.35, -r * 0.45), int(r * 0.36), Style.GOLD)


static func _star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rad := r * (1.0 if i % 2 == 0 else 0.42)
		pts.append(c + Vector2(cos(-PI / 2.0 + i * PI / 5.0), sin(-PI / 2.0 + i * PI / 5.0)) * rad)
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0]); ci.draw_polyline(pts, Style.LINE, 2.0)


static func _die(ci: CanvasItem, c: Vector2, r: float, bg: Color, col: Color, dot_n: int) -> void:
	_poly(ci, c, r, [[-0.75,-0.75],[0.75,-0.75],[0.75,0.75],[-0.75,0.75]], bg)
	var spots := [Vector2(-0.4,-0.4),Vector2(0.4,0.4),Vector2(-0.4,0.4),Vector2(0.4,-0.4),Vector2(0,0),Vector2(0,-0.55)]
	for p in spots.slice(0, dot_n):
		ci.draw_circle(c + p * r, r * 0.08, col)


static func _target(ci: CanvasItem, c: Vector2, r: float, col: Color, txt: String) -> void:
	_disc(ci, c, r * 0.76, Color("#e8eef0"))
	_disc(ci, c, r * 0.5, Style.PINK)
	_disc(ci, c, r * 0.25, Color("#e8eef0"))
	ci.draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), col, 3.0)
	ci.draw_line(c + Vector2(0, -r), c + Vector2(0, r), col, 3.0)
	if txt != "":
		_text(ci, txt, c + Vector2(0, r * 0.55), int(r * 0.28), col)


static func _four_numbers_stairs(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	for i in 4:
		var x := c.x - r * 0.68 + i * r * 0.44
		var h := r * (0.28 + i * 0.18)
		ci.draw_rect(Rect2(x, c.y + r * 0.55 - h, r * 0.34, h), col.lightened(i * 0.08))
		ci.draw_rect(Rect2(x, c.y + r * 0.55 - h, r * 0.34, h), Style.LINE, false, 2.0)
	_text(ci, "↑", c - Vector2(r * 0.42, r * 0.15), int(r * 0.7), Color.WHITE)


static func _fist(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	_rect(ci, Rect2(c + Vector2(-r * 0.52, -r * 0.15), Vector2(r * 1.04, r * 0.65)), col)
	for i in 4:
		_rect(ci, Rect2(c + Vector2((-0.52 + i * 0.27) * r, -r * 0.62), Vector2(r * 0.24, r * 0.62)), col.lightened(i * 0.03))
	_poly(ci, c + Vector2(r * 0.55, 0), r * 0.35, [[-0.9,-0.5],[0.7,-0.3],[0.4,0.7],[-0.7,0.8]], col)


static func _single_chip(ci: CanvasItem, c: Vector2, r: float, txt: String, col: Color, edge: Color) -> void:
	_disc(ci, c, r * 0.65, col)
	ci.draw_arc(c, r * 0.5, 0.0, TAU, 28, edge, 4.0)
	_text(ci, txt if txt != "" else "1", c, int(r * 0.55), Color.WHITE)


static func _flame(ci: CanvasItem, c: Vector2, r: float, col: Color, spiral: bool) -> void:
	_poly(ci, c, r * 0.82, [[0,-1],[0.32,-0.45],[0.65,-0.1],[0.5,0.58],[0.1,0.95],[-0.5,0.7],[-0.7,0.15],[-0.35,-0.35],[-0.2,-0.75]], Color("#ff7a2f"))
	_poly(ci, c + Vector2(0,r*0.22), r * 0.42, [[0,-0.8],[0.4,0],[0.25,0.75],[-0.28,0.75],[-0.4,0]], col)
	if spiral:
		ci.draw_arc(c, r * 0.72, PI * 0.2, PI * 1.8, 22, Color.WHITE, 2.5)


static func _coverage(ci: CanvasItem, c: Vector2, r: float, col: Color, n: int) -> void:
	for i in range(0, n):
		var a := TAU * i / maxf(float(n), 1.0)
		var p := c + Vector2(cos(a), sin(a)) * r * 0.56
		_disc(ci, p, r * 0.2, col.lightened(0.08 * i))
	_star(ci, c, r * 0.18, Style.GOLD)


static func _coin_pair(ci: CanvasItem, c: Vector2, r: float, col: Color, reward: bool) -> void:
	_disc(ci, c - Vector2(r * 0.3, 0), r * 0.56, col)
	_disc(ci, c + Vector2(r * 0.3, r * 0.18), r * 0.56, Color("#2f6bff"))
	_text(ci, "$" if reward else "×2", c, int(r * 0.62), Color.WHITE)


static func _pachinko(ci: CanvasItem, c: Vector2, r: float, col: Color, moon: bool) -> void:
	for i in 3:
		for j in i + 1:
			ci.draw_circle(c + Vector2((j - i / 2.0) * r * 0.38, (i - 0.6) * r * 0.35), r * 0.07, Color("#e8eef0"))
	_disc(ci, c + Vector2(0, r * 0.7), r * 0.18, Color("#29d3ff"))
	if moon:
		ci.draw_circle(c + Vector2(r * 0.42, -r * 0.55), r * 0.3, Color("#e8eef0"))
		ci.draw_circle(c + Vector2(r * 0.56, -r * 0.62), r * 0.3, col.darkened(0.5))


static func _star_wheel(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	_wedges(ci, c, r * 0.72, ["#2f6bff","#22b455","#f2c200","#e8334a","#a98bff"])
	_star(ci, c, r * 0.28, Color.WHITE)


static func _ticket(ci: CanvasItem, c: Vector2, r: float, col: Color, text: String) -> void:
	_rect(ci, Rect2(c + Vector2(-r*0.78,-r*0.48), Vector2(r*1.56,r*0.96)), col)
	ci.draw_line(c + Vector2(-r*0.55,-r*0.2), c + Vector2(r*0.55,-r*0.2), Color.WHITE, 2.0)
	ci.draw_line(c + Vector2(-r*0.55,r*0.2), c + Vector2(r*0.55,r*0.2), Color.WHITE, 2.0)
	_text(ci, text, c, int(r * 0.5), Color.WHITE)


static func _bonus_chain(ci: CanvasItem, c: Vector2, r: float, col: Color, id: String) -> void:
	for i in 3:
		_star(ci, c + Vector2((i - 1) * r * 0.52, (i % 2 - 0.5) * r * 0.3), r * 0.28, col.lightened(i * 0.1))
	_cw_arrow(ci, c, r * 0.7, -PI * 0.8, PI * 0.9, Color.WHITE, 3.0)
	if id == "free_spin":
		_text(ci, "3", c, int(r * 0.55), Style.GOLD)


static func _house(ci: CanvasItem, c: Vector2, r: float, col: Color, text: String) -> void:
	_poly(ci, c + Vector2(0,r*0.1), r * 0.68, [[-0.8,0],[0,-0.9],[0.8,0],[0.65,0.85],[-0.65,0.85]], col)
	_rect(ci, Rect2(c + Vector2(-r*0.12,r*0.18), Vector2(r*0.24,r*0.5)), Style.GOLD)
	_text(ci, text, c + Vector2(0,-r*0.18), int(r * 0.3), Color.WHITE)


static func _top_slot(ci: CanvasItem, c: Vector2, r: float, col: Color, id: String) -> void:
	_rect(ci, Rect2(c + Vector2(-r*0.72,-r*0.55), Vector2(r*1.44,r*1.1)), col.darkened(0.15))
	_rect(ci, Rect2(c + Vector2(-r*0.5,-r*0.35), Vector2(r,r*0.7)), Color("#151b1d"))
	var t := id
	t = "500" if t == "jackpot_risk" else ("2×" if t == "double_jackpot" else ("+5" if t == "rising_fortune" else "10+"))
	_text(ci, t, c, int(r * 0.32 if t.length() > 2 else r * 0.45), Style.GOLD)


static func _compass(ci: CanvasItem, c: Vector2, r: float, col: Color, id: String) -> void:
	_disc(ci, c, r * 0.72, Color("#e8eef0"))
	_poly(ci, c, r * 0.62, [[0,-1],[0.28,0],[0,1],[-0.28,0]], col)
	_disc(ci, c, r * 0.12, Style.GOLD)
	if id == "comeback":
		_cw_arrow(ci, c, r * 0.88, PI * 0.8, PI * 1.9, Style.GOLD, 3.0)


static func _hourglass(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	_poly(ci, c, r * 0.66, [[-0.65,-0.8],[0.65,-0.8],[0.2,-0.1],[0.65,0.8],[-0.65,0.8],[-0.2,-0.1]], col)
	ci.draw_line(c + Vector2(-r*0.55,-r*0.8), c + Vector2(r*0.55,-r*0.8), Style.LINE, 3.0)
	ci.draw_line(c + Vector2(-r*0.55,r*0.8), c + Vector2(r*0.55,r*0.8), Style.LINE, 3.0)


static func _boss_icon(ci: CanvasItem, c: Vector2, r: float, col: Color, id: String) -> void:
	if id == "anti_boss_shield":
		_poly(ci, c, r * 0.82, [[-0.7,-0.7],[0.7,-0.7],[0.7,0.1],[0,0.95],[-0.7,0.1]], col)
		_text(ci, "✓", c, int(r * 0.72), Color.WHITE)
		return
	_poly(ci, c, r * 0.68, [[-0.8,-0.5],[-0.45,-0.9],[0,-0.55],[0.45,-0.9],[0.8,-0.5],[0.65,0.65],[-0.65,0.65]], Color("#8f2f3a"))
	ci.draw_circle(c + Vector2(-r*0.25,-r*0.12), r*0.12, Color.WHITE)
	ci.draw_circle(c + Vector2(r*0.25,-r*0.12), r*0.12, Color.WHITE)
	_poly(ci, c + Vector2(0,r*0.35), r*0.4, [[-0.8,-0.2],[0.8,-0.2],[0.4,0.5],[-0.4,0.5]], Color.WHITE)
	if id == "solo_leveling":
		ci.draw_line(c + Vector2(-r*0.05,-r), c + Vector2(-r*0.05,r*0.55), Color("#cfe8ff"), 5.0)


static func _magic_loop(ci: CanvasItem, c: Vector2, r: float, col: Color, id: String) -> void:
	ci.draw_arc(c, r*0.66, 0.2, TAU*0.94, 30, col, 6.0)
	ci.draw_arc(c, r*0.38, PI, TAU+PI, 24, Color.WHITE, 4.0)
	_star(ci, c, r*0.2, Style.GOLD)
	if id == "nagito":
		_disc(ci, c + Vector2(-r*0.52,0), r*0.18, col)
		_disc(ci, c + Vector2(r*0.52,0), r*0.18, Style.PINK)


static func _bag(ci: CanvasItem, c: Vector2, r: float, col: Color, txt: String) -> void:
	_poly(ci, c, r*0.7, [[-0.5,-0.55],[-0.25,-0.8],[0.25,-0.8],[0.5,-0.55],[0.75,0.75],[-0.75,0.75]], col)
	_text(ci, txt, c, int(r*0.5), Color.WHITE)


static func _smoke_bag(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	_bag(ci, c + Vector2(0,r*0.2), r*0.72, col, "$")
	for i in 3:
		ci.draw_circle(c + Vector2((i-1)*r*0.25,-r*0.35-i%2*r*0.18), r*(0.14+0.03*i), Color("#d8e4e6"))


static func _lightning(ci: CanvasItem, c: Vector2, r: float, col: Color, eco: bool) -> void:
	_poly(ci, c, r*0.8, [[0.1,-1],[-0.55,-0.1],[-0.05,-0.1],[-0.3,1],[0.7,0.05],[0.15,0.05]], Color("#ffd23f"))
	if eco:
		_cw_arrow(ci, c, r*0.8, PI*0.2, PI*1.25, col, 3.0)


static func _chart(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_line(c + Vector2(-r*0.72,r*0.55), c + Vector2(r*0.72,-r*0.55), col, 5.0)
	ci.draw_line(c + Vector2(r*0.38,-r*0.68), c + Vector2(r*0.72,-r*0.55), col, 5.0)
	ci.draw_line(c + Vector2(r*0.72,-r*0.55), c + Vector2(r*0.58,-r*0.15), col, 5.0)
	_text(ci, "$", c + Vector2(-r*0.35,-r*0.35), int(r*0.55), Color.WHITE)


static func _tools(ci: CanvasItem, c: Vector2, r: float, col: Color, id: String) -> void:
	ci.draw_line(c + Vector2(-r*0.55,-r*0.55), c + Vector2(r*0.55,r*0.55), col, 7.0)
	ci.draw_line(c + Vector2(r*0.55,-r*0.55), c + Vector2(-r*0.55,r*0.55), col, 7.0)
	_disc(ci, c, r*0.22, Style.GOLD)
	if id == "wear":
		ci.draw_line(c, c + Vector2(r*0.68,r*0.05), Style.PINK, 5.0)


static func _brake(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	_disc(ci, c, r*0.62, col)
	ci.draw_arc(c, r*0.45, 0.0, TAU, 30, Style.LINE, 6.0)
	ci.draw_line(c, c + Vector2(0,-r*0.42), Color.WHITE, 3.0)
	_poly(ci, c + Vector2(-r*0.2,r*0.5), r*0.38, [[-0.9,0],[0.5,-0.4],[0.9,0.4],[-0.5,0.7]], Style.GOLD)


static func _bolt_chip(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	_disc(ci, c + Vector2(-r*0.1,r*0.12), r*0.55, col)
	_poly(ci, c + Vector2(r*0.3,-r*0.2), r*0.55, [[0.2,-1],[-0.6,-0.1],[0,-0.1],[-0.2,1],[0.7,0.1],[0.15,0.1]], Color("#ffd23f"))


static func _carrot(ci: CanvasItem, c: Vector2, r: float, col: Color, double: bool) -> void:
	_poly(ci, c, r*0.72, [[-0.5,-0.55],[0.55,-0.55],[0.18,0.95],[-0.18,0.95]], Color("#a98bff") if not double else Color("#ffd23f"))
	for i in [-1,0,1]:
		ci.draw_line(c + Vector2(i*r*0.16,-r*0.45), c + Vector2(i*r*0.26-r*0.12,-r), Color("#35c25f"), 5.0)
	if double:
		_text(ci, "2×", c, int(r*0.42), Color.WHITE)


static func _fallback_semantic(ci: CanvasItem, id: String, c: Vector2, r: float, col: Color) -> void:
	if "boss" in id:
		_boss_icon(ci, c, r, col, id)
	elif "bonus" in id or "show" in id or "flip" in id:
		_star_wheel(ci, c, r, col)
	elif "shop" in id or "customer" in id or "buy" in id:
		_bag(ci, c, r, col, "$")
	else:
		_coverage(ci, c, r, col, 5)


static func _stake(ci: CanvasItem, c: Vector2, r: float, level: int) -> void:
	var col: Color = GameData.STAKES[clampi(level, 0, GameData.STAKES.size() - 1)]["col"]
	_disc(ci, c, r, col, 3.0)
	for i in 8:
		var a := TAU * i / 8.0
		var p0 := c + Vector2(cos(a), sin(a)) * r * 0.72
		var p1 := c + Vector2(cos(a), sin(a)) * r * 0.97
		ci.draw_line(p0, p1, Color.WHITE if level != 0 else Color("#8aa0a4"), maxf(r * 0.2, 2.0))
	ci.draw_arc(c, r * 0.52, 0.0, TAU, 24, Style.LINE, 2.0)
	ci.draw_circle(c, r * 0.4, col.lightened(0.15))


static func _hanafuda(ci: CanvasItem, c: Vector2, r: float, seal_id: String) -> void:
	_paper(ci, c, r, true)
	var col: Color = GameData.seal(seal_id)["color"]
	# cielo notturno e fiore/uccello stilizzati, senza immagini esterne
	ci.draw_circle(c + Vector2(r * 0.18, -r * 0.55), r * 0.28, Color("#f4eee0"))
	ci.draw_line(c + Vector2(-r * 0.75, r * 0.35), c + Vector2(r * 0.72, r * 0.35), col, 5.0)
	for dx in [-0.55, -0.2, 0.15, 0.5]:
		var pet := c + Vector2(dx, 0.05) * r
		for a in 5:
			var ang := TAU * a / 5.0
			ci.draw_circle(pet + Vector2(cos(ang), sin(ang)) * r * 0.16, r * 0.12, col)
		ci.draw_circle(pet, r * 0.1, Color("#ffd23f"))
	Style.draw_centered(ci, GameData.seal(seal_id)["short"], c + Vector2(0, r * 0.78), int(r * 0.7), Color.WHITE, 5)


# ---------------------------------------------------------------- carte di briscola e arcani

static func _xpoly(ci: CanvasItem, c: Vector2, r: float, unit: Array, ang: float, fill: Color, outline: bool = true) -> void:
	var pts := PackedVector2Array()
	for p in unit:
		pts.append(c + Vector2(p[0], p[1]).rotated(ang) * r)
	ci.draw_colored_polygon(pts, fill)
	if outline:
		pts.append(pts[0])
		ci.draw_polyline(pts, Style.LINE, 2.0)


static func _paper(ci: CanvasItem, c: Vector2, r: float, dark: bool = false) -> void:
	var rect := Rect2(c - Vector2(r * 0.95, r * 1.3), Vector2(r * 1.9, r * 2.6))
	ci.draw_rect(rect, Color("#1b1630") if dark else Color("#f3e6c4"))
	ci.draw_rect(rect, Style.LINE, false, 3.0)
	ci.draw_rect(rect.grow(-4.0), Color("#d4a93c") if dark else Color("#c9b27a"), false, 1.5)


static func _suit(ci: CanvasItem, suit: String, c: Vector2, r: float) -> void:
	match suit:
		"d":
			_disc(ci, c, r, Color("#f2c14e"), 2.5)
			ci.draw_arc(c, r * 0.64, 0.0, TAU, 28, Color("#b07d12"), 2.0)
			_xpoly(ci, c, r * 0.4, [[0, -1], [0.29, -0.4], [0.95, -0.31], [0.47, 0.15], [0.59, 0.81], [0, 0.5], [-0.59, 0.81], [-0.47, 0.15], [-0.95, -0.31], [-0.29, -0.4]], 0.0, Color("#b07d12"), false)
		"c":
			var red := Color("#d9434f")
			_xpoly(ci, c, r, [[-0.8, -0.75], [0.8, -0.75], [0.72, -0.2], [0.42, 0.2], [0.12, 0.34], [-0.12, 0.34], [-0.42, 0.2], [-0.72, -0.2]], 0.0, red)
			_xpoly(ci, c, r, [[-0.1, 0.34], [0.1, 0.34], [0.12, 0.7], [-0.12, 0.7]], 0.0, red)
			_xpoly(ci, c, r, [[-0.45, 0.7], [0.45, 0.7], [0.45, 0.95], [-0.45, 0.95]], 0.0, red)
			ci.draw_line(c + Vector2(-0.55, -0.55) * r, c + Vector2(-0.45, -0.25) * r, Color(1, 1, 1, 0.55), 3.0)
		"s":
			_xpoly(ci, c, r, [[0, -1], [0.15, -0.82], [0.15, 0.38], [-0.15, 0.38], [-0.15, -0.82]], 0.6, Color("#dfe7ea"))
			_xpoly(ci, c, r, [[-0.5, 0.38], [0.5, 0.38], [0.5, 0.55], [-0.5, 0.55]], 0.6, Color("#e0a82e"))
			_xpoly(ci, c, r, [[-0.09, 0.55], [0.09, 0.55], [0.09, 0.88], [-0.09, 0.88]], 0.6, Color("#7a4a2a"))
		"b":
			_xpoly(ci, c, r, [[-0.2, -0.95], [0.2, -0.95], [0.3, -0.55], [0.15, 0.95], [-0.15, 0.95], [-0.3, -0.55]], -0.55, Color("#8a6a34"))
			for p in [Vector2(-0.05, -0.55), Vector2(0.06, -0.1), Vector2(-0.04, 0.4)]:
				ci.draw_circle(c + (p * r).rotated(-0.55), r * 0.07, Color("#4a3414"))


static func _briscola(ci: CanvasItem, c: Vector2, r: float, rank: String, suit: String) -> void:
	_paper(ci, c, r)
	_suit(ci, suit, c + Vector2(0, r * 0.12), r * (0.66 if rank == "A" else 0.5))
	if rank == "3":
		for o in [Vector2(-0.46, -0.78), Vector2(0.46, -0.78)]:
			_suit(ci, suit, c + o * r, r * 0.3)
	var f := Style.font(true)
	var px := int(r * 0.62)
	ci.draw_string(f, c + Vector2(-r * 0.78, -r * 0.82), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("#3a2a10"))


static func _arcana(ci: CanvasItem, c: Vector2, r: float, key: String) -> void:
	_paper(ci, c, r, true)
	var gold := Color("#e0b44a")
	var num: String = GameData.cons("arc_" + key).get("num", "")
	Style.draw_centered(ci, num, c + Vector2(0, -r * 1.05), int(r * 0.5), gold, 4)
	var s := c + Vector2(0, r * 0.2)
	var q := r * 0.8
	match key:
		"1":
			_xpoly(ci, s, q, [[-0.08, -0.9], [0.08, -0.9], [0.08, 0.9], [-0.08, 0.9]], 0.7, Color("#e8e0ff"))
			_xpoly(ci, s, q, [[-0.1, -0.9], [0.1, -0.9], [0.1, -0.6], [-0.1, -0.6]], 0.7, gold)
			_xpoly(ci, s, q, [[-0.1, 0.6], [0.1, 0.6], [0.1, 0.9], [-0.1, 0.9]], 0.7, gold)
			_xpoly(ci, s + Vector2(-q * 0.1, -q * 0.7), q * 0.45, [[0, -1], [0.3, -0.3], [1, 0], [0.3, 0.3], [0, 1], [-0.3, 0.3], [-1, 0], [-0.3, -0.3]], 0.0, Color("#ffd23f"), false)
		"2":
			_xpoly(ci, s, q, [[-0.7, -0.8], [0.7, -0.8], [0.7, 0.8], [-0.7, 0.8]], 0.0, Color("#6a4cc2"))
			_xpoly(ci, s, q, [[-0.7, -0.8], [-0.55, -0.8], [-0.55, 0.8], [-0.7, 0.8]], 0.0, Color("#3d2a80"), false)
			_xpoly(ci, s, q, [[-0.08, -0.5], [0.08, -0.5], [0.08, 0.5], [-0.08, 0.5]], 0.0, gold, false)
			_xpoly(ci, s + Vector2(q * 0.05, -q * 0.15), q, [[-0.3, -0.08], [0.3, -0.08], [0.3, 0.08], [-0.3, 0.08]], 0.0, gold, false)
		"5":
			for bar in [[-0.75, 0.35], [-0.4, 0.5], [-0.05, 0.65]]:
				_xpoly(ci, s, q, [[-bar[1], bar[0] - 0.09], [bar[1], bar[0] - 0.09], [bar[1], bar[0] + 0.09], [-bar[1], bar[0] + 0.09]], 0.0, gold)
			_xpoly(ci, s, q, [[-0.1, -0.9], [0.1, -0.9], [0.1, 0.95], [-0.1, 0.95]], 0.0, gold)
		"10":
			_wedges(ci, s, q * 0.95, ["#e8334a", "#ffd23f", "#2f6bff", "#22b455", "#e8334a", "#ffd23f", "#2f6bff", "#22b455"])
		"CF":
			ci.draw_line(s + Vector2(0, -q * 0.85), s + Vector2(0, q * 0.8), gold, 4.0)
			ci.draw_line(s + Vector2(-q * 0.9, -q * 0.5), s + Vector2(q * 0.9, -q * 0.5), gold, 4.0)
			for sx in [-1.0, 1.0]:
				ci.draw_line(s + Vector2(sx * q * 0.9, -q * 0.5), s + Vector2(sx * q * 0.6, q * 0.05), Color("#e8eef0"), 2.0)
				ci.draw_line(s + Vector2(sx * q * 0.9, -q * 0.5), s + Vector2(sx * q * 1.2, q * 0.05), Color("#e8eef0"), 2.0)
				_xpoly(ci, s + Vector2(sx * q * 0.9, q * 0.12), q, [[-0.4, 0], [0.4, 0], [0.3, 0.2], [-0.3, 0.2]], 0.0, gold)
			_xpoly(ci, s + Vector2(0, q * 0.85), q, [[-0.4, 0], [0.4, 0], [0.4, 0.15], [-0.4, 0.15]], 0.0, gold, false)
		"CH":
			ci.draw_circle(s + Vector2(0, q * 0.05), q * 0.95, Color(1.0, 0.85, 0.3, 0.2))
			ci.draw_arc(s + Vector2(0, -q * 0.75), q * 0.25, PI, TAU, 12, gold, 3.0)
			_xpoly(ci, s, q, [[-0.35, -0.5], [0.35, -0.5], [0.5, -0.2], [-0.5, -0.2]], 0.0, Color("#5a4a30"))
			_xpoly(ci, s, q, [[-0.4, -0.2], [0.4, -0.2], [0.4, 0.55], [-0.4, 0.55]], 0.0, Color("#ffe58a"))
			_xpoly(ci, s, q, [[-0.5, 0.55], [0.5, 0.55], [0.5, 0.75], [-0.5, 0.75]], 0.0, Color("#5a4a30"))
		"PA":
			_xpoly(ci, s, q, [[-0.55, -0.55], [-0.55, -0.85], [-0.3, -0.85], [-0.3, -0.7], [-0.1, -0.7], [-0.1, -0.85], [0.1, -0.85], [0.1, -0.7], [0.3, -0.7], [0.3, -0.85], [0.55, -0.85], [0.55, -0.55], [0.45, 0.9], [-0.45, 0.9]], 0.0, Color("#9a8fb8"))
			_xpoly(ci, s, q, [[0.15, -0.55], [-0.25, 0.05], [0.0, 0.05], [-0.2, 0.7], [0.3, -0.1], [0.05, -0.1], [0.3, -0.55]], 0.0, Color("#ffd23f"))
		"CT":
			for p in [[-0.75, -0.5], [0.0, -0.95], [0.75, -0.5]]:
				_xpoly(ci, s, q, [[p[0] * 0.4, 0.2], [p[0], p[1]], [p[0] * 0.4 + 0.45, 0.2]], 0.0, Color("#e8334a") if p[0] != 0.0 else Color("#2f6bff"))
				ci.draw_circle(s + Vector2(p[0], p[1]) * q, q * 0.13, gold)
			_xpoly(ci, s, q, [[-0.55, 0.15], [0.55, 0.15], [0.45, 0.45], [-0.45, 0.45]], 0.0, Color("#2f6bff"))
		_:
			_disc(ci, s, q * 0.6, gold)
