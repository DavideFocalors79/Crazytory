class_name SealPicker
extends VBoxContainer
## Ruota cliccabile per scegliere lo spicchio fisico a cui applicare un sigillo Hanafuda.

signal picked(index: int)

var wheel: WheelView
var slots: Array = []
var selection := -1
var hint: Label
var forbidden_key := ""
var can_select_all := true


func _init(slice_slots: Array = [], seals: Dictionary = {}, apply_name: String = "", forbidden: String = "") -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_STOP
	slots = slice_slots
	forbidden_key = forbidden
	can_select_all = forbidden_key == ""
	add_child(Style.title("Scegli lo spicchio"))
	var intro := "Tocca uno spicchio fisico per applicare %s. Il nuovo sigillo sostituisce quello già presente." % apply_name
	if not can_select_all:
		intro = "Tocca lo spicchio fisico da sostituire con %s. Qualsiasi sigillo resta sulla stessa posizione." % apply_name
	hint = Style.wrapped(intro, 15)
	add_child(hint)
	wheel = WheelView.new()
	wheel.set_slots(slots, seals)
	wheel.custom_minimum_size = Vector2(330, 330)
	wheel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(wheel)
	# Il controllo della ruota riceve il click, mentre il puntatore non intercetta.
	wheel.mouse_filter = Control.MOUSE_FILTER_STOP
	wheel.gui_input.connect(_on_wheel_input)
	var confirm := Style.cta("Sostituisci qui" if not can_select_all else "Applica qui")
	confirm.custom_minimum_size.y = 52
	confirm.set_enabled(false)
	confirm.pressed.connect(func() -> void:
		if selection >= 0:
			picked.emit(selection))
	confirm.set_meta("confirm", true)
	add_child(confirm)


func _input(event: InputEvent) -> void:
	# Il FlickScroll che contiene l'overlay vede gli InputEventScreenTouch.
	# Catturiamo touch/click mentre il dito è dentro la ruota e lasciamo il gesto
	# "finito" senza propagare al contenitore dello scroll.
	if event is InputEventScreenDrag:
		if wheel and wheel.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
		return
	var is_touch := event is InputEventScreenTouch
	var is_mouse := event is InputEventMouseButton
	if not is_touch and not is_mouse:
		return
	if not event.pressed:
		return
	if wheel and wheel.get_global_rect().has_point(event.position):
		_select_at(wheel.get_global_rect().get_center(), event.position)
		get_viewport().set_input_as_handled()


func _on_wheel_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		accept_event()
		return
	var is_touch := event is InputEventScreenTouch
	var is_mouse := event is InputEventMouseButton
	if not is_touch and not is_mouse:
		return
	if event.pressed == false:
		accept_event()
		return
	if is_mouse and event.button_index != MOUSE_BUTTON_LEFT:
		return
	_select_at(wheel.get_global_rect().get_center(), event.position)


func _select_at(center: Vector2, global_point: Vector2) -> void:
	var p: Vector2 = global_point - center
	if p.length() > wheel.size.x / 2.0 + 2.0:
		return
	var a := fposmod(atan2(p.y, p.x) + PI / 2.0, TAU)
	selection = clampi(int(a / (TAU / slots.size())), 0, slots.size() - 1)
	if not can_select_all and slots[selection] == forbidden_key:
		selection = -1
		wheel.highlight(-1)
		hint.text = "Non puoi sostituire questo tipo: scegli un altro spicchio."
		return
	wheel.highlight(selection)
	hint.text = "Spicchio %d · %s" % [selection + 1, GameData.display_name(slots[selection])]
	for b in find_children("*", "Button", true, false):
		if b.has_meta("confirm"):
			b.set_enabled(true)
			get_viewport().set_input_as_handled()
