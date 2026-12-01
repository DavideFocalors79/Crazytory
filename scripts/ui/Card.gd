class_name Card
extends Control
## Carta stile Balatro: si solleva e si inclina verso il cursore, mostra il tooltip al passaggio
## del mouse o dopo un tocco (su telefono), con eventuale cartellino del prezzo.

signal clicked
signal selection_changed(is_selected: bool)

static var current: Card = null

var data: Dictionary = {}
var price := -1
var affordable := true
var selectable := true
var highlight := false
var glow := false
var interactive := true
var tip_enabled := true
var wobble := false
var base_rot := 0.0
var phase := 0.0

var hovered := false
var selected := false
var lift := 0.0
var _press := Vector2.ZERO


static func make(d: Dictionary, sz: Vector2 = Vector2(104, 140), p: int = -1) -> Card:
	var c := Card.new()
	c.data = d
	c.price = p
	c.custom_minimum_size = sz
	c.size = sz
	return c


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS if interactive else Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pivot_offset = size / 2.0
	resized.connect(_on_resized)
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)
	set_process_input(false)
	rotation_degrees = base_rot


func _on_resized() -> void:
	pivot_offset = size / 2.0


func _on_enter() -> void:
	hovered = true
	_sync_tip()


func _on_exit() -> void:
	hovered = false
	_sync_tip()


func _exit_tree() -> void:
	if current == self:
		current = null
	var tl := _tips()
	if tl != null:
		tl.hide_for(self)


func _tips() -> TipLayer:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("tips") as TipLayer


func _sync_tip() -> void:
	var tl := _tips()
	if tl == null:
		return
	if tip_enabled and interactive and (hovered or selected):
		tl.show_for(self)
	else:
		tl.hide_for(self)


func set_selected(v: bool) -> void:
	if v == selected:
		return
	if v and current != null and is_instance_valid(current) and current != self:
		current.set_selected(false)
	selected = v
	if v:
		current = self
	elif current == self:
		current = null
	set_process_input(v)
	_sync_tip()
	queue_redraw()
	selection_changed.emit(v)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = e.position
		elif e.position.distance_to(_press) < 14.0 and Rect2(Vector2.ZERO, size).has_point(e.position):
			Audio.play_sfx("click")
			clicked.emit()
			if selectable:
				set_selected(not selected)


# Un tocco fuori dalla carta (e dai suoi pulsanti) la deseleziona.
func _input(e: InputEvent) -> void:
	if selected and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var h := get_viewport().gui_get_hovered_control()
		if h != self and not (h is BaseButton):
			set_selected(false)


func _process(delta: float) -> void:
	phase += delta
	var want := 1.0 if (hovered or selected) else 0.0
	var prev := lift
	lift = move_toward(lift, want, delta * 9.0)
	if lift != prev:
		var s := 1.0 + 0.07 * lift
		scale = Vector2(s, s)
		queue_redraw()
	if glow:
		queue_redraw()
	var target := base_rot
	if hovered and interactive:
		target += clampf(get_local_mouse_position().x / maxf(size.x, 1.0) - 0.5, -0.5, 0.5) * 16.0
	elif wobble:
		target += sin(phase * TAU / 3.0) * 2.5
	rotation_degrees = lerpf(rotation_degrees, target, minf(1.0, delta * 12.0))


func _draw() -> void:
	var s := size
	var o := Vector2(0, -8.0 * lift)
	var tint: Color = data.get("tint", Color("#4a5759"))
	if glow:
		var pulse := 0.5 + 0.5 * sin(phase * 4.0)
		for i in 4:
			var g := 4.0 + i * 5.0 * (0.6 + 0.4 * pulse)
			draw_style_box(Style.box(Color(1.0, 0.82, 0.3, 0.22 - i * 0.04), Color(0, 0, 0, 0), 0, 14, 0, Style.SHADOW, 0, 0), Rect2(o - Vector2(g, g), s + Vector2(g, g) * 2.0))
	draw_style_box(Style.box(Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), 0, 10, 0, Style.SHADOW, 0, 0), Rect2(Vector2(0, 6.0 + 5.0 * lift), s))
	var border := Style.GOLD if (highlight or selected) else Style.LINE
	draw_style_box(Style.box(tint.darkened(0.55), border, 0, 10, 3, Style.SHADOW, 0, 0), Rect2(o, s))
	var inset := s.x * 0.07
	var win := Rect2(o + Vector2(inset, inset), s - Vector2(inset, inset) * 2.0)
	draw_style_box(Style.box(tint, Color(0, 0, 0, 0.35), 0, 7, 2, Style.SHADOW, 0, 0), win)
	draw_colored_polygon(PackedVector2Array([win.position + Vector2(6, 2), win.position + Vector2(win.size.x - 6, 2), win.position + Vector2(6, win.size.y * 0.5)]), Color(1, 1, 1, 0.1))
	var tag_col: Color = data.get("tag_col", Style.MUTED)
	draw_style_box(Style.box(tag_col, tag_col, 0, 3, 0, Style.SHADOW, 0, 0), Rect2(win.position + Vector2(8, win.size.y - 12), Vector2(win.size.x - 16, 5)))
	Emblem.paint(self, str(data.get("emblem", "")), o + Vector2(s.x / 2.0, s.y * 0.45), s.x * 0.33)

	if price >= 0:
		var tag := Rect2(o + Vector2(s.x / 2.0 - 29.0, s.y - 13.0), Vector2(58, 24))
		draw_style_box(Style.box(Style.GOLD if affordable else Style.RAISED, Style.LINE, 0, 8, 2, Style.SHADOW, 0, 0), tag)
		var f := Style.font(true)
		var txt := "$%d" % price if price > 0 else "Gratis"
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(f, tag.position + Vector2((tag.size.x - w) / 2.0, 17.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Style.INK if affordable else Style.MUTED)
