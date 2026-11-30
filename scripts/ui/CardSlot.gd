class_name CardSlot
extends VBoxContainer
## Carta + didascalia + pulsante d'azione (compra/vendi) che compare solo quando la carta è selezionata.

var card: Card
var actions_box: HBoxContainer
var action_buttons: Array = []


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
	card.glow = o.get("glow", false)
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

	var acts: Array = o.get("actions", [])
	if o.has("action"):
		acts = [{"text": o["action"], "color": o.get("color", Style.CYAN), "enabled": o.get("enabled", true), "cb": o["cb"]}]
	if not acts.is_empty():
		var wrap := Control.new()
		wrap.custom_minimum_size = Vector2(maxf(sz.x + 14.0, 96.0 if acts.size() > 1 else 0.0), 42)
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		add_child(wrap)
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_bottom = -4
		row.add_theme_constant_override("separation", 4)
		row.visible = false
		wrap.add_child(row)
		actions_box = row
		for a in acts:
			var col: Color = a.get("color", Style.CYAN)
			var b := PixelButton.make(a["text"], {
				"bg": col, "shadow_col": col.darkened(0.45), "depth": 3, "radius": 6, "font_px": 13,
				"dis_bg": Style.RAISED, "dis_shadow": Color("#2a3335"),
				"size_flags_horizontal": Control.SIZE_EXPAND_FILL,
			})
			b.set_enabled(a.get("enabled", true))
			b.pressed.connect(a["cb"])
			row.add_child(b)
			action_buttons.append(b)
		card.selection_changed.connect(_on_selection)


## Abilita o disabilita tutti i pulsanti d'azione (es. durante le animazioni).
func set_actions_enabled(on: bool) -> void:
	for b in action_buttons:
		b.set_enabled(on)


func _on_selection(sel: bool) -> void:
	actions_box.visible = sel
