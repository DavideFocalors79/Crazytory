class_name SegIcon
extends Control
## Icona di un segmento: numero oppure simbolo disegnato a mano (niente emoji, così è identico su ogni PC).

const STAR_OUTER := 1.0
const STAR_INNER := 0.45

var key := ""
var px := 24.0
var ink: Color = Style.TXT


static func make(k: String, size_px: float = 24.0, ink_color: Color = Style.TXT) -> SegIcon:
	var i := SegIcon.new()
	i.key = k
	i.px = size_px
	i.ink = ink_color
	i.custom_minimum_size = Vector2(size_px * (1.4 if k.length() > 1 and not k[0].is_valid_int() else 1.0), size_px)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func _draw() -> void:
	paint(self, key, size / 2.0, px, ink)


static func paint(ci: CanvasItem, k: String, c: Vector2, size_px: float, ink_color: Color) -> void:
	var r := size_px * 0.46
	match k:
		"CF":
			ci.draw_circle(c, r, Style.LINE)
			ci.draw_circle(c, r - 2.0, Color("#ffd23f"))
			ci.draw_arc(c, r * 0.55, 0.0, TAU, 20, Color("#c98a00"), 2.0)
		"PA":
			ci.draw_circle(c, r, Style.LINE)
			ci.draw_circle(c, r - 2.0, Color("#e8334a"))
			ci.draw_circle(c + Vector2(-r, -r) * 0.3, r * 0.25, Color(1, 1, 1, 0.75))
		"CH":
			ci.draw_circle(c, r, Style.LINE)
			ci.draw_circle(c, r - 2.0, Color.WHITE)
			ci.draw_circle(c, r * 0.68, Color("#e8334a"))
			ci.draw_circle(c, r * 0.4, Color.WHITE)
			ci.draw_circle(c, r * 0.18, Color("#e8334a"))
		"CT":
			var pts := PackedVector2Array()
			for i in 10:
				var rad := r * 1.1 * (STAR_OUTER if i % 2 == 0 else STAR_INNER)
				var ang := -PI / 2.0 + i * PI / 5.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			ci.draw_colored_polygon(pts, Color("#ffd23f"))
			pts.append(pts[0])
			ci.draw_polyline(pts, Style.LINE, 2.0)
		_:
			var f := Style.font(true)
			var fs := int(size_px * 0.95)
			var w := f.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var base := c.y + (f.get_ascent(fs) - f.get_descent(fs)) / 2.0
			ci.draw_string(f, Vector2(c.x - w / 2.0, base), k, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink_color)
