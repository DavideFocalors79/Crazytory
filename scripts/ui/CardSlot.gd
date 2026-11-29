class_name CardSlot
extends VBoxContainer
## Carta + didascalia + pulsante d'azione (compra/vendi) che compare solo quando la carta è selezionata.

var card: Card
var action: PixelButton


## opts: size, price, affordable, caption, action (testo), color, enabled, cb (Callable), wobble
static func make(data: Dictionary, opts: Dictionary = {}) -> CardSlot:
	var s := CardSlot.new()
	s._build(data, opts)
	return s


func _build(data: Dictionary, o: Dictionary) -> void:
	add_theme_constant_override("separation", 4)
	var sz: Vector2 = o.get("size", Vector2(104, 140))
	var price: int = o.get("price", -1)
	card = Card.make(data, sz, price)
	card.affordable = o.get("affordable", true)
	card.wobble = o.get("wobble", false)
	card.phase = o.get("phase", 0.0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(card)

	if price >= 0:
		var pad := Control.new()
		pad.custom_minimum_size.y = 10
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pad)

	if o.has("caption"):
		var cap := Style.label(o["caption"], 13, Style.TXT, true)
		cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.custom_minimum_size = Vector2(sz.x, 34)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cap)

	if o.has("action"):
		var wrap := Control.new()
		wrap.custom_minimum_size = Vector2(sz.x + 14, 42)
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(wrap)
		var col: Color = o.get("color", Style.CYAN)
		action = PixelButton.make(o["action"], {
			"bg": col, "shadow_col": col.darkened(0.45), "depth": 3, "radius": 6, "font_px": 14,
			"dis_bg": Style.RAISED, "dis_shadow": Color("#2a3335"),
		})
		action.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		action.offset_bottom = -4
		action.visible = false
		action.set_enabled(o.get("enabled", true))
		action.pressed.connect(o["cb"])
		wrap.add_child(action)
		card.selection_changed.connect(_on_selection)


func _on_selection(sel: bool) -> void:
	action.visible = sel
