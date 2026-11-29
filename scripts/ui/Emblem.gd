class_name Emblem
extends RefCounted
## Illustrazioni disegnate col codice per jolly, potenziamenti, ruote e difficoltà.

const TINTS := {
	"coin": "#c9962e", "bank": "#c2587a", "tilt": "#3a7bd5", "hat": "#6a4c93", "fan": "#d9822b",
	"ins": "#2f8f6b", "hot": "#c8452f", "tip": "#2f9e55", "lucky": "#3f9b4a", "lure": "#b03a48",
	"rich": "#2c8a62", "wide": "#2a8fb5", "focus": "#8a3a3a", "rig": "#7a4cc2", "gold": "#b8932b",
	"top5": "#d1a02a", "chips": "#2a7fb8", "slot": "#5b6f73", "reroll": "#2f9e55", "wheel_normal": "#2d6b78",
	"wheel_hunt": "#8a3a3a", "wheel_flip": "#b8732b", "refund": "#3a6f9e",
}

const WHEEL_COLS := ["#ffd23f", "#29d3ff", "#ff7ad9", "#7dff6b", "#ff8a3d", "#a98bff", "#ff4d4d", "#ffffff"]


static func tint(id: String) -> Color:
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
		"bank":
			_ellipse(ci, c + Vector2(-r * 0.05, r * 0.1), r * 0.9, r * 0.68, Color("#ff9ab0"))
			_poly(ci, c, r, [[-0.45, -0.45], [-0.1, -0.62], [-0.05, -0.3]], Color("#ff7f9d"))
			_ellipse(ci, c + Vector2(r * 0.85, r * 0.15), r * 0.2, r * 0.26, Color("#ff7f9d"))
			_rect(ci, Rect2(c + Vector2(-r * 0.55, r * 0.55), Vector2(r * 0.28, r * 0.35)), Color("#ff7f9d"))
			_rect(ci, Rect2(c + Vector2(r * 0.25, r * 0.55), Vector2(r * 0.28, r * 0.35)), Color("#ff7f9d"))
			ci.draw_circle(c + Vector2(r * 0.5, -r * 0.12), r * 0.08, Style.LINE)
			ci.draw_line(c + Vector2(-r * 0.25, -r * 0.5), c + Vector2(r * 0.15, -r * 0.5), Style.LINE, 3.0)
			_disc(ci, c + Vector2(-r * 0.05, -r * 0.88), r * 0.22, Color("#ffd23f"))
		"tilt", "wheel_normal", "wheel_hunt", "wheel_flip":
			var cols: Array = ["#ffd23f", "#29d3ff", "#ff7ad9", "#7dff6b", "#ff8a3d", "#a98bff"]
			if id == "wheel_normal":
				cols = WHEEL_COLS
			elif id == "wheel_hunt":
				cols = ["#ffd23f", "#ff4d4d", "#ffd23f", "#29d3ff", "#ff4d4d", "#ff7ad9", "#ff4d4d", "#ffd23f"]
			elif id == "wheel_flip":
				cols = ["#ffd23f", "#ff8a3d", "#ffd23f", "#ff8a3d", "#ffd23f", "#ff8a3d", "#ffd23f", "#ff8a3d"]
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
		"ins":
			_poly(ci, c, r, [[-0.75, -0.75], [0.75, -0.75], [0.75, 0.1], [0.0, 0.95], [-0.75, 0.1]], Color("#3a8bff"))
			_rect(ci, Rect2(c + Vector2(-r * 0.12, -r * 0.5), Vector2(r * 0.24, r * 0.8)), Color.WHITE)
			_rect(ci, Rect2(c + Vector2(-r * 0.4, -r * 0.22), Vector2(r * 0.8, r * 0.24)), Color.WHITE)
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
		"refund":
			_cw_arrow(ci, c, r * 0.9, -PI * 0.75, PI * 0.95, Color("#e8eef0"), r * 0.2)
			_disc(ci, c, r * 0.5, Color("#ffd23f"), 3.0)
			_text(ci, "1", c, int(r * 0.7), Color("#8a6b1f"))
		"lock":
			ci.draw_arc(c + Vector2(0, -r * 0.2), r * 0.45, PI, TAU, 16, Style.LINE, r * 0.34)
			ci.draw_arc(c + Vector2(0, -r * 0.2), r * 0.45, PI, TAU, 16, Style.MUTED, r * 0.18)
			_rect(ci, Rect2(c + Vector2(-r * 0.65, -r * 0.2), Vector2(r * 1.3, r * 1.0)), Style.MUTED)
			ci.draw_circle(c + Vector2(0, r * 0.3), r * 0.14, Style.LINE)
		_:
			_disc(ci, c, r, Color("#4a5759"))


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
