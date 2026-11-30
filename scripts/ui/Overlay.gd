class_name Overlay
extends ColorRect
## Finestra modale a tutto schermo con la "card" dorata al centro.

var holder: VBoxContainer


func _init() -> void:
	color = Color("#0a1214ee")
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sc := FlickScroll.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 14
	add_child(sc)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(center)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 24)
	center.add_child(margin)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", Style.box(Style.PANEL, Style.GOLD, 8, 8, 3, Style.SHADOW, 18, 18))
	margin.add_child(card)
	holder = VBoxContainer.new()
	holder.add_theme_constant_override("separation", 8)
	card.add_child(holder)


func show_content(c: Control) -> void:
	if Card.current != null and is_instance_valid(Card.current):
		Card.current.set_selected(false)
	for ch in holder.get_children():
		holder.remove_child(ch)
		ch.queue_free()
	holder.add_child(c)
	visible = true


func close() -> void:
	visible = false
	for ch in holder.get_children():
		holder.remove_child(ch)
		ch.queue_free()
