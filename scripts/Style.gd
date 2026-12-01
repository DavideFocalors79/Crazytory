class_name Style
extends RefCounted
## Palette e helper grafici (stile pixel-art alla Balatro, dal CSS dell'HTML originale).

const BG := Color("#101a1c")
const PANEL := Color("#374244")
const RAISED := Color("#4a5759")
const LINE := Color("#1b2527")
const SHADOW := Color("#0b1213")
const PINK := Color("#fe5f55")
const CYAN := Color("#009dff")
const CYAN_DARK := Color("#00598f")
const GOLD := Color("#eac058")
const GOLD_DARK := Color("#8a6b1f")
const TXT := Color("#ffffff")
const MUTED := Color("#9fb3b5")
const INK := Color("#2a1100")
const COIN_RED := Color("#e8334a")
const COIN_BLUE := Color("#2f6bff")
const PURPLE := Color("#9b6bff")
const GREEN := Color("#35c25f")
const ORANGE := Color("#ff9a2e")
const RED := Color("#fe5f55")

static var _fonts: Dictionary = {}
static var _desktop: int = -1


static func is_desktop() -> bool:
	if _desktop < 0:
		if OS.has_feature("web"):
			_desktop = 1 if str(JavaScriptBridge.eval(
				"(matchMedia('(pointer: fine)').matches && innerWidth >= 900) ? '1' : '0'"
			)) == "1" else 0
		else:
			_desktop = 1 if OS.has_feature("pc") else 0
	return _desktop == 1


## Font del gioco: Pixelify Sans per i testi, Rubik (solo cifre e × + % $ . : /) per i numeri.
## Il font dei numeri è il principale e Pixelify il ripiego, così ogni lettera resta pixel.
static func font(bold: bool = false) -> Font:
	var weight := 700 if bold else 500
	if not _fonts.has(weight):
		var tag := TextServerManager.get_primary_interface().name_to_tag("wght")
		var pixel := FontVariation.new()
		pixel.base_font = load("res://fonts/PixelifySans.ttf")
		pixel.variation_opentype = {tag: weight}
		var nums := FontVariation.new()
		nums.base_font = load("res://fonts/RubikNumbers.ttf")
		nums.variation_opentype = {tag: 700 if bold else 600}
		nums.fallbacks = [pixel]
		_fonts[weight] = nums
	return _fonts[weight]


static func audio() -> Node:
	var loop := Engine.get_main_loop()
	return loop.root.get_node_or_null("/root/Audio") if loop is SceneTree else null


static func sfx(name: String, pitch: float = 1.0, volume_db: float = -5.0) -> void:
	var manager := audio()
	if manager != null:
		manager.play_sfx(name, pitch, volume_db)


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font(false)
	t.default_font_size = 16
	t.set_color("font_color", "Label", TXT)
	# leggero effetto "aberrazione cromatica" del text-shadow originale
	t.set_color("font_shadow_color", "Label", Color(1.0, 0.24, 0.24, 0.3))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 0)
	return t


## Riquadro con bordo e ombra "dura" sotto (box-shadow: 0 Npx 0).
static func box(bg: Color, border: Color = LINE, depth: int = 4, radius: int = 8, bw: int = 3,
		shadow_col: Color = SHADOW, pad_x: int = 10, pad_y: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	if depth > 0:
		s.shadow_color = shadow_col
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, depth)
	return s


static func label(text: String, size: int = 16, color: Color = TXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font(true))
	return l


## Testo con ombra solida sotto (text-shadow: 0 Npx 0).
static func drop_shadow(l: Label, depth: int = 3) -> Label:
	l.add_theme_color_override("font_shadow_color", LINE)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", depth)
	return l


static func wrapped(text: String, size: int = 16, color: Color = TXT, bold: bool = false) -> Label:
	var l := label(text, size, color, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func title(text: String, key: String = "") -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	if key != "":
		h.add_child(SegIcon.make(key, 30.0))
	h.add_child(drop_shadow(label(text, 26, GOLD, true), 3))
	return h


static func section(text: String) -> Label:
	var l := label(text, 16, MUTED)
	l.add_theme_constant_override("line_spacing", 0)
	return l


static func cta(text: String) -> PixelButton:
	return big(text, CYAN, 22, 58)


## Grande pulsante colorato con ombra più scura, come nei menu di Balatro.
static func big(text: String, col: Color, px: int = 22, h: int = 56) -> PixelButton:
	return PixelButton.make(text, {
		"bg": col, "border": LINE, "shadow_col": col.darkened(0.45), "depth": 6, "font_px": px,
		"dis_bg": RAISED, "dis_shadow": Color("#2a3335"), "custom_minimum_size": Vector2(0, h),
		"size_flags_horizontal": Control.SIZE_EXPAND_FILL,
	})


static func gold_button(text: String) -> PixelButton:
	return PixelButton.make(text, {
		"bg": GOLD, "fg": INK, "bw": 0, "radius": 6, "depth": 3, "shadow_col": GOLD_DARK, "font_px": 15,
	})


static func sleep(node: Node, secs: float) -> void:
	await node.get_tree().create_timer(secs).timeout


## Testo centrato in (c) dentro un _draw, con contorno scuro opzionale.
static func draw_centered(ci: CanvasItem, s: String, c: Vector2, px: int, col: Color = Color.WHITE, outline: int = 0) -> void:
	var f := font(true)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var pos := Vector2(c.x - w / 2.0, c.y + (f.get_ascent(px) - f.get_descent(px)) / 2.0)
	if outline > 0:
		ci.draw_string_outline(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, LINE)
	ci.draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


static func fmt(v: float) -> String:
	return str(roundi(v)) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.01))
