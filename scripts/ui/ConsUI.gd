class_name ConsUI
extends RefCounted
## Slot dei consumabili (carte con "Usa" e "Vendi") e pannello dei livelli dei segmenti.


## Riga con i 3 slot. on_use(i) e on_sell(i) sono chiamati dai pulsanti della carta selezionata.
static func slots(gs: GameState, card_size: Vector2, usable: bool, on_use: Callable, on_sell: Callable) -> HFlowContainer:
	var box := HFlowContainer.new()
	box.alignment = FlowContainer.ALIGNMENT_BEGIN
	box.add_theme_constant_override("h_separation", 10)
	box.add_theme_constant_override("v_separation", 10)
	for i in GameData.MAX_CONS:
		if i < gs.consumables.size():
			var id: String = gs.consumables[i]
			var data := GameData.cons_card(id, gs.levels)
			box.add_child(CardSlot.make(data, {
				"size": card_size,
				"actions": [
					{"text": "Usa", "color": Style.GREEN, "enabled": usable, "cb": on_use.bind(i)},
					{"text": "Vendi $%d" % gs.cons_sell_value(id), "color": Style.ORANGE, "enabled": true, "cb": on_sell.bind(i)},
				],
			}))
		else:
			var e := PanelContainer.new()
			e.custom_minimum_size = card_size
			e.add_theme_stylebox_override("panel", Style.box(Color(0, 0, 0, 0.25), Color("#4a5759"), 0, 10, 2, Style.SHADOW, 4, 4))
			var l := Style.label("Vuoto", 14, Style.MUTED)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			e.add_child(l)
			box.add_child(e)
	return box


## Calcola se i pulsanti "Usa" devono essere attivi e li aggiorna senza ricreare le carte.
static func set_usable(box: Control, on: bool) -> void:
	for slot in box.get_children():
		if slot is CardSlot and slot.action_buttons.size() > 0:
			slot.action_buttons[0].set_enabled(on)


## Pannello consultabile con il livello di ogni segmento (come il catalogo delle mani di Balatro).
static func levels_panel(gs: GameState, on_close: Callable) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(Style.title("Ruota"))
	v.add_child(Style.wrapped("Livello di ogni segmento. Si alza con le carte di briscola.", 14, Style.MUTED))
	var counts := gs.counts()
	for k in GameData.KEYS:
		var lvl := gs.level(k)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Style.GOLD if lvl > 0 else Style.LINE, 0, 8, 2, Style.SHADOW, 10, 6))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		p.add_child(h)
		var ic := EmblemView.make("seg_" + k, 36.0)
		h.add_child(ic)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(col)
		col.add_child(Style.label(GameData.display_name(k), 16, Style.TXT, true))
		var eff := ""
		if GameData.is_bonus(k):
			eff = "bonus ×%s" % Style.fmt(gs.bonus_level_mult(k))
		else:
			eff = "paga %s:1" % Style.fmt(gs.number_pay(k))
		col.add_child(Style.label("%s · spicchi %d" % [eff, counts[k]], 13, Style.MUTED))
		var lv := Style.label("Liv. %d" % lvl, 18, Style.GOLD if lvl > 0 else Style.MUTED, true)
		h.add_child(lv)
		v.add_child(p)
	var close := Style.big("Chiudi", Style.CYAN, 20, 50)
	close.pressed.connect(on_close)
	v.add_child(close)
	return v
