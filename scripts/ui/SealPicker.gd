class_name SealPicker
extends VBoxContainer
## Ruota cliccabile per scegliere lo spicchio fisico a cui applicare un sigillo Hanafuda.

signal picked(index: int)

var wheel: WheelView
var slots: Array = []
var selection := -1
var hint: Label


func _init(slice_slots: Array = [], seals: Dictionary = {}, apply_name: String = "") -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	slots = slice_slots
	add_child(Style.title("Scegli lo spicchio"))
	hint = Style.wrapped("Tocca uno spicchio fisico per applicare %s. Il nuovo sigillo sostituisce quello già presente." % apply_name, 15)
	add_child(hint)
	wheel = WheelView.new()
	wheel.set_slots(slots, seals)
	wheel.custom_minimum_size = Vector2(330, 330)
	add_child(wheel)
	# Il controllo della ruota riceve il click, mentre il puntatore non intercetta.
	wheel.mouse_filter = Control.MOUSE_FILTER_STOP
	wheel.gui_input.connect(_on_wheel_input)
	var confirm := Style.cta("Applica qui")
	confirm.custom_minimum_size.y = 52
	confirm.set_enabled(false)
	confirm.pressed.connect(func() -> void:
		if selection >= 0:
			picked.emit(selection))
	confirm.set_meta("confirm", true)
	add_child(confirm)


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
	accept_event()
	var p: Vector2 = event.position - wheel.size / 2.0
	if p.length() > wheel.size.x / 2.0 + 2.0:
		return
	var a := fposmod(atan2(p.y, p.x) + PI / 2.0, TAU)
	selection = clampi(int(a / (TAU / slots.size())), 0, slots.size() - 1)
	wheel.highlight(selection)
	hint.text = "Spicchio %d · %s" % [selection + 1, GameData.display_name(slots[selection])]
	for b in find_children("*", "Button", true, false):
		if b.has_meta("confirm"):
			b.set_enabled(true)
