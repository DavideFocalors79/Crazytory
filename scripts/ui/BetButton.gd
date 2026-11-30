class_name BetButton
extends PixelButton
## Casella di puntata: icona, chip puntati, quota/probabilità e badge del Top Slot.

var key := ""
var tilt := -2.0
var seg_icon: SegIcon
var amount_label: Label
var sub_label: Label
var level_label: Label
var badge: PanelContainer
var badge_label: Label
var content: VBoxContainer
var _on := false


func setup(k: String, index: int) -> BetButton:
	key = k
	# nth-child(even) ruota dall'altra parte
	tilt = 2.0 if index % 2 == 1 else -2.0
	custom_minimum_size = Vector2(0, 90)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	font_px = 14
	apply()

	content = VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 0)
	add_child(content)

	seg_icon = SegIcon.make(k, 26.0)
	seg_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(seg_icon)

	amount_label = Style.label("", 15, Style.GOLD, true)
	amount_label.custom_minimum_size.y = 20
	amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(amount_label)

	sub_label = Style.label("", 12, Style.MUTED)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(sub_label)

	badge = PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", Style.box(Style.GOLD, Style.GOLD, 0, 8, 0, Style.SHADOW, 6, 1))
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.offset_right = 4
	badge.offset_top = -6
	badge_label = Style.label("", 12, Style.INK, true)
	badge_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	badge.add_child(badge_label)
	add_child(badge)

	level_label = Style.label("", 12, Style.GOLD, true)
	level_label.position = Vector2(7, 3)
	level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(level_label)

	resized.connect(func() -> void: pivot_offset = size / 2.0)
	return self


func update_view(amount: int, sub: String, top_mult: int, on: bool, can_bet: bool, level: int = 0) -> void:
	level_label.text = "Lv.%d" % level if level > 0 else ""
	amount_label.text = str(amount) if amount > 0 else ""
	sub_label.text = sub
	badge.visible = top_mult > 0
	badge_label.text = "×%d" % top_mult
	set_enabled(can_bet)
	if on != _on:
		_on = on
		bg = Style.RAISED if on else Style.PANEL
		border = Style.GOLD if on else Style.LINE
		depth = 8 if on else 4
		raise = 6 if on else 0
		apply()
		content.offset_top = -raise
		content.offset_bottom = -raise
		create_tween().tween_property(self, "rotation_degrees", tilt if on else 0.0, 0.12)
