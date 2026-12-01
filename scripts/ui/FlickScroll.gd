class_name FlickScroll
extends ScrollContainer
## ScrollContainer con scorrimento "a trascinamento" e inerzia, pensato per il touch.
## Se il dito parte sopra un pulsante e poi trascina, il tocco sul pulsante viene annullato.

const DEADZONE := 10.0
const FRICTION := 4.0
const STOP_SPEED := 25.0

var _down := false
var _moved := false
var _start := Vector2.ZERO
var _last := Vector2.ZERO
var _last_ms := 0
var _vel := 0.0
var _pos := 0.0
var _synthetic := false


func _ready() -> void:
	add_to_group("flick")
	# il trascinamento lo gestisce questa classe: quello nativo sul web non scorre col dito
	scroll_deadzone = 100000
	set_process(false)


## Solo la scroll più in alto sotto al dito risponde (es. la finestra sopra alla partita).
func _topmost_at(p: Vector2) -> bool:
	var best: Node = null
	for n in get_tree().get_nodes_in_group("flick"):
		var s := n as FlickScroll
		if s.is_visible_in_tree() and s.get_global_rect().has_point(p):
			best = s
	return best == self


func _input(e: InputEvent) -> void:
	if _synthetic:
		return
	# Un picker modale (Hanafuda) gestisce lui stesso touch e click sulla ruota.
	# Non iniziare l'inerzia dello scroll in quel caso.
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered != null and (
		hovered is LineEdit
		or hovered is SealPicker
		or _ancestor_named(hovered, "SealPicker")
	):
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if is_visible_in_tree() and _topmost_at(e.position):
				_down = true
				_moved = false
				_start = e.position
				_last = e.position
				_last_ms = Time.get_ticks_msec()
				_vel = 0.0
				_pos = float(scroll_vertical)
				set_process(false)
		elif _down:
			_down = false
			if _moved:
				get_viewport().set_input_as_handled()
				if Time.get_ticks_msec() - _last_ms > 90:
					_vel = 0.0
				set_process(absf(_vel) > STOP_SPEED)
	elif e is InputEventMouseMotion and _down:
		if not _moved and e.position.distance_to(_start) > DEADZONE:
			_moved = true
			_cancel_press()
		if _moved:
			var now := Time.get_ticks_msec()
			var dt := maxf(0.001, (now - _last_ms) / 1000.0)
			var dy: float = e.position.y - _last.y
			_scroll_by(-dy)
			_vel = lerpf(_vel, dy / dt, 0.5)
			_last = e.position
			_last_ms = now
			get_viewport().set_input_as_handled()


func _ancestor_named(node: Node, class_hint: String) -> bool:
	var p := node as Node
	while p != null:
		if p.get_script() and str(p.get_script().get_global_name()) == class_hint:
			return true
		p = p.get_parent()
	return false


## Rilascia il pulsante sotto il dito fuori dallo schermo: così non scatta il click.
func _cancel_press() -> void:
	_synthetic = true
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = Vector2(-9999, -9999)
	up.global_position = up.position
	get_viewport().push_input(up)
	_synthetic = false


func _scroll_by(d: float) -> void:
	var bar := get_v_scroll_bar()
	var max_v := maxf(0.0, bar.max_value - bar.page)
	_pos = clampf(_pos + d, 0.0, max_v)
	scroll_vertical = roundi(_pos)


func _process(delta: float) -> void:
	if _down:
		return
	_scroll_by(-_vel * delta)
	_vel *= exp(-FRICTION * delta)
	var bar := get_v_scroll_bar()
	var at_edge := _pos <= 0.0 or _pos >= bar.max_value - bar.page
	if absf(_vel) < STOP_SPEED or at_edge:
		_vel = 0.0
		set_process(false)
