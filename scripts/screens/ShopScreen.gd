class_name ShopScreen
extends Control
## Negozio tra un round e l'altro: carte da comprare con prezzo, descrizione al passaggio/tocco.

signal finished

var gs: GameState
var column: VBoxContainer
var scroll: ScrollContainer
var picker: Control
var note := ""
var chose_bought := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color("#0a121499")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	scroll = FlickScroll.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 14
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 30)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	scroll.add_child(margin)
	column = VBoxContainer.new()
	column.custom_minimum_size.x = 500
	column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)


func run(state: GameState) -> void:
	gs = state
	chose_bought = false
	_build()
	position.y = get_viewport_rect().size.y
	create_tween().tween_property(self, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await finished
	var t := create_tween()
	t.tween_property(self, "position:y", get_viewport_rect().size.y, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await t.finished


func _panel() -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Style.LINE, 0, 12, 3, Style.SHADOW, 12, 14))
	var h := HFlowContainer.new()
	h.alignment = FlowContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("h_separation", 14)
	h.add_theme_constant_override("v_separation", 10)
	p.add_child(h)
	return [p, h]


func _build() -> void:
	for ch in column.get_children():
		column.remove_child(ch)
		ch.queue_free()
	if picker != null:
		picker.queue_free()
		picker = null

	# intestazione: titolo + soldi
	var head := HBoxContainer.new()
	column.add_child(head)
	head.add_child(Style.drop_shadow(Style.label("Negozio", 38, Style.GOLD, true), 4))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var money := PanelContainer.new()
	money.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Style.GOLD, 4, 10, 3, Style.SHADOW, 16, 4))
	money.add_child(Style.label("$%d" % gs.money, 32, Style.GOLD, true))
	head.add_child(money)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	column.add_child(bar)
	var next := Style.big("Prossimo round", Style.RED, 22, 62)
	next.pressed.connect(_finish_shop)
	bar.add_child(next)
	var rr := 0 if gs.next_reroll_free else 2 + gs.reroll
	var reroll := Style.big("Nuova offerta  $%d" % rr, Style.GREEN, 18, 62)
	reroll.set_enabled(gs.money >= rr)
	reroll.pressed.connect(_reroll)
	bar.add_child(reroll)
	var lv_btn := Style.big("Ruota", Style.PURPLE, 18, 62)
	lv_btn.pressed.connect(_show_levels)
	bar.add_child(lv_btn)
	if gs.has_joker("maintenance") and gs.maintenance_uses < 3:
		var maintenance := Style.big("Manutenzione %d/3" % gs.maintenance_uses, Style.PURPLE, 17, 62)
		maintenance.pressed.connect(_maintenance_pick_add)
		bar.add_child(maintenance)

	if note != "":
		var nl := Style.wrapped(note, 16, Style.GOLD, true)
		column.add_child(nl)

	# consumabili: premio del boss, offerte e quelli che possiedi
	if gs.boss_reward != "":
		column.add_child(Style.section("Premio del boss: scegli di prenderlo"))
		var bp := _panel()
		column.add_child(bp[0])
		var rd := GameData.cons_card(gs.boss_reward, gs.levels)
		var free := gs.free_cons_slots() > 0
		bp[1].add_child(CardSlot.make(rd, {
			"price": 0, "caption": rd["name"],
			"action": "Prendi" if free else "Slot pieni", "color": Style.GREEN, "enabled": free, "cb": _take_reward,
		}))
	column.add_child(Style.section("Consumabili in vendita · %d/%d" % [gs.consumables.size(), GameData.MAX_CONS]))
	var cp := _panel()
	column.add_child(cp[0])
	if gs.offer_cons.is_empty():
		cp[1].add_child(Style.label("Esaurito", 18, Style.MUTED))
	for id in gs.offer_cons:
		var cd := GameData.cons_card(id, gs.levels)
		var price := gs.price(GameData.cons(id)["p"])
		var can := gs.money >= price and gs.free_cons_slots() > 0
		cp[1].add_child(CardSlot.make(cd, {
			"price": price, "affordable": gs.money >= price, "caption": cd["name"],
			"action": "Compra" if can else ("Slot pieni" if gs.money >= price else "Troppo caro"),
			"color": Style.GREEN, "enabled": can, "cb": _buy_cons.bind(id),
		}))
	if not gs.consumables.is_empty():
		column.add_child(Style.section("I tuoi consumabili"))
		var mp := _panel()
		column.add_child(mp[0])
		var mine_box := ConsUI.slots(gs, Vector2(104, 140), true, _use_cons, _sell_cons)
		mine_box.custom_minimum_size.x = 440
		mine_box.alignment = FlowContainer.ALIGNMENT_CENTER
		mp[1].add_child(mine_box)

	# jolly in vendita
	column.add_child(Style.section("Jolly in vendita · %d/%d" % [gs.jokers.size(), gs.joker_slots]))
	var jp := _panel()
	column.add_child(jp[0])
	if gs.offer_jokers.is_empty():
		jp[1].add_child(Style.label("Esaurito", 18, Style.MUTED))
	for j in gs.offer_jokers:
		var price := _joker_price(j["p"])
		var can := gs.money >= price and gs.jokers.size() < gs.joker_slots
		jp[1].add_child(CardSlot.make(GameData.joker_card(j), {
			"price": price, "affordable": gs.money >= price, "caption": j["n"],
			"action": "Compra" if can else ("Niente slot" if gs.money >= price else "Troppo caro"),
			"color": Style.GREEN, "enabled": can, "cb": _buy.bind(j["id"]),
		}))

	# spicchi della ruota
	column.add_child(Style.section("Spicchi della ruota"))
	var sp2 := _panel()
	column.add_child(sp2[0])
	var any_seg := false
	for i in gs.offer_segs.size():
		var k: String = gs.offer_segs[i]
		if k == "":
			continue
		any_seg = true
		var price := gs.price(GameData.SEG_PRICE[k])
		var cd := GameData.seg_card(k)
		sp2[1].add_child(CardSlot.make(cd, {
			"price": price, "affordable": gs.money >= price, "caption": cd["name"],
			"action": "Compra" if gs.money >= price else "Troppo caro", "color": Style.GREEN,
			"enabled": gs.money >= price, "cb": _seg_pick.bind(i),
		}))
	if not any_seg:
		sp2[1].add_child(Style.label("Esaurito", 18, Style.MUTED))
	var comp := HFlowContainer.new()
	comp.alignment = FlowContainer.ALIGNMENT_CENTER
	comp.add_theme_constant_override("h_separation", 12)
	comp.custom_minimum_size.x = 440
	var counts := gs.counts()
	for k in GameData.KEYS:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 3)
		item.add_child(SegIcon.make(k, 22.0))
		item.add_child(Style.label("×%d" % counts[k], 15, Style.TXT, true))
		comp.add_child(item)
	sp2[1].add_child(comp)

	# potenziamenti
	column.add_child(Style.section("Potenziamenti"))
	var up := _panel()
	column.add_child(up[0])
	for u in GameData.UPGRADES:
		if u["id"] == "reroll" or (u["id"] == "slot" and gs.joker_slots >= 7):
			continue
		var price := gs.price(u["p"])
		up[1].add_child(CardSlot.make(GameData.upgrade_card(u), {
			"price": price, "affordable": gs.money >= price, "caption": u["n"],
			"action": "Compra" if gs.money >= price else "Troppo caro", "color": Style.GREEN,
			"enabled": gs.money >= price, "cb": _upgrade.bind(u["id"], price),
		}))

	# i tuoi jolly
	if not gs.jokers.is_empty():
		column.add_child(Style.section("I tuoi jolly"))
		var mine := _panel()
		column.add_child(mine[0])
		for id in gs.jokers:
			var j := GameData.joker(id)
			mine[1].add_child(CardSlot.make(GameData.joker_card(j), {
				"caption": j["n"], "action": "Vendi $%d" % gs.sell_value(id), "color": Style.ORANGE,
				"enabled": true, "cb": _sell.bind(id),
			}))


func _redo() -> void:
	SaveData.save_run(gs)
	_build.call_deferred()


func _buy_cons(id: String) -> void:
	var price := gs.price(GameData.cons(id)["p"])
	if gs.money < price or gs.free_cons_slots() <= 0:
		return
	gs.money -= price
	gs.add_consumable(id)
	gs.offer_cons.erase(id)
	_shop_purchase()
	_play_sfx("buy")
	note = ""
	_redo()


func _take_reward() -> void:
	if gs.free_cons_slots() <= 0 or gs.boss_reward == "":
		return
	gs.add_consumable(gs.boss_reward)
	gs.boss_reward = ""
	_play_sfx("bonus")
	note = ""
	_redo()


func _use_cons(i: int) -> void:
	var r := gs.use_consumable(i)
	if r.get("pick", false):
		_pick_seal(i, str(r["seal"]))
		return
	gs.round_had_no_cons = false
	gs.ante_had_consumable = true
	_record_unlock("consumables_used")
	note = r["msg"]
	if Card.current != null and is_instance_valid(Card.current):
		Card.current.set_selected(false)
	_redo()


func _pick_seal(cons_index: int, seal_id: String) -> void:
	var sd := GameData.seal(seal_id)
	var o := Overlay.new()
	add_child(o)
	var p := SealPicker.new(gs.slots, gs.seals, sd["name"])
	p.picked.connect(func(wheel_index: int) -> void:
		var result := gs.apply_hanafuda(cons_index, wheel_index)
		o.close()
		o.queue_free()
		note = result.get("msg", "")
		_redo()
	)
	o.show_content(p)


func _sell_cons(i: int) -> void:
	gs.sell_consumable(i)
	_record_unlock("consumables_sold")
	if gs.has_joker("smoke_seller"):
		gs.money += 2
	note = ""
	if Card.current != null and is_instance_valid(Card.current):
		Card.current.set_selected(false)
	_redo()


func _show_levels() -> void:
	if picker != null:
		return
	var o := Overlay.new()
	picker = o
	add_child(o)
	o.show_content(ConsUI.levels_panel(gs, _redo))


func _buy(id: String) -> void:
	var j := GameData.joker(id)
	var price := _joker_price(j["p"])
	if gs.money < price or id in gs.jokers or gs.jokers.size() >= gs.joker_slots:
		return
	gs.money -= price
	gs.jokers.append(id)
	gs.next_vip_free = false
	_record_unlock("jokers_bought")
	_shop_purchase()
	_play_sfx("buy")
	gs.offer_jokers = gs.offer_jokers.filter(func(o: Dictionary) -> bool: return o["id"] != id)
	_redo()


func _sell(id: String) -> void:
	gs.jokers.erase(id)
	gs.money += gs.sell_value(id)
	if id == "anti_boss_shield":
		gs.ignore_next_boss = true
	_redo()


func _upgrade(id: String, price: int) -> void:
	if gs.money < price:
		return
	gs.money -= price
	if id == "chips":
		gs.start += 25
	elif id == "slot":
		gs.joker_slots += 1
	_shop_purchase()
	_play_sfx("buy")
	_redo()


func _reroll() -> void:
	var cost := 0 if gs.next_reroll_free else 2 + gs.reroll
	if gs.money < cost:
		return
	gs.money -= cost
	gs.next_reroll_free = false
	if cost > 0:
		gs.reroll += 1
	gs.roll_offers()
	_redo()


func _joker_price(base: int) -> int:
	if gs.next_vip_free:
		return 0
	var p := gs.price(base)
	if gs.has_joker("dealer_discount"):
		p = maxi(1, p - 1)
	return p


func _shop_purchase() -> void:
	chose_bought = true
	gs.shop_buys_this_visit += 1
	gs.purchases_since_free_joker += 1
	_record_unlock("shop_buys_all")
	if gs.shop_buys_this_visit >= 4:
		_record_unlock("four_shop_buys")
	if gs.purchases_since_free_joker >= 3 and gs.has_joker("vip_customer"):
		gs.next_vip_free = true
		gs.purchases_since_free_joker = 0
	if gs.has_joker("regular_customer") and randf() < 0.5 and gs.free_cons_slots() > 0:
		var briscola := GameData.CONSUMABLES.filter(func(c: Dictionary) -> bool: return c["kind"] != "arcana")
		gs.add_consumable(briscola.pick_random()["id"])


func _finish_shop() -> void:
	if not chose_bought and gs.shop_buys_this_visit == 0:
		_record_unlock("empty_shops")
		if gs.has_joker("deal_hunter"):
			gs.next_reroll_free = true
	if gs.has_joker("stonks") and not gs.consumables.is_empty() and gs.free_cons_slots() > 0:
		gs.add_consumable(gs.consumables.pick_random())
	gs.shop_buys_this_visit = 0
	finished.emit()


func _maintenance_pick_add() -> void:
	picker = Control.new()
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picker)
	var bg := ColorRect.new()
	bg.color = Color("#0a1214ee")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 460
	card.add_theme_stylebox_override("panel", Style.box(Style.PANEL, Style.GOLD, 8, 12, 3, Style.SHADOW, 18, 18))
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	v.add_child(Style.title("Manutenzione"))
	v.add_child(Style.wrapped("Scegli lo spicchio da aggiungere gratuitamente.", 16))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(grid)
	for k in GameData.KEYS:
		var b := PixelButton.make("", {"depth": 4, "radius": 8, "custom_minimum_size": Vector2(96, 84)})
		var inner := VBoxContainer.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(EmblemView.make("seg_" + k, 38.0))
		b.add_child(inner)
		b.pressed.connect(_maintenance_pick_remove.bind(k))
		grid.add_child(b)
	var cancel := Style.big("Annulla", Style.CYAN, 20, 50)
	cancel.pressed.connect(_redo)
	v.add_child(cancel)


func _maintenance_pick_remove(add_k: String) -> void:
	picker.queue_free()
	picker = Control.new()
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picker)
	var bg := ColorRect.new()
	bg.color = Color("#0a1214ee")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 460
	panel.add_theme_stylebox_override("panel", Style.box(Style.PANEL, Style.GOLD, 8, 12, 3, Style.SHADOW, 18, 18))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	v.add_child(Style.title("Sostituisci"))
	v.add_child(Style.wrapped("Scegli lo spicchio da togliere per aggiungere %s." % GameData.display_name(add_k), 16))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(grid)
	for k in GameData.KEYS:
		if k == add_k or gs.cnt[k] <= 1:
			continue
		var b := PixelButton.make("", {"depth": 4, "radius": 8, "custom_minimum_size": Vector2(96, 84)})
		var inner := VBoxContainer.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(EmblemView.make("seg_" + k, 38.0))
		var n := Style.label("×%d" % gs.cnt[k], 14, Style.TXT, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(n)
		b.add_child(inner)
		b.pressed.connect(_maintenance_swap.bind(add_k, k))
		grid.add_child(b)
	var cancel := Style.big("Annulla", Style.CYAN, 20, 50)
	cancel.pressed.connect(_redo)
	v.add_child(cancel)


func _maintenance_swap(add_k: String, remove_k: String) -> void:
	gs.cnt[remove_k] -= 1
	gs.cnt[add_k] += 1
	gs.maintenance_uses += 1
	if gs.maintenance_uses >= 3:
		gs.jokers.erase("maintenance")
	_redo()


func _record_unlock(event: String) -> void:
	for id in SaveData.record_joker_event(event):
		note = "Sbloccato: " + GameData.joker(id).get("n", "???")


func _play_sfx(name: String) -> void:
	var audio := get_node_or_null("/root/Audio")
	if audio != null:
		Style.sfx(name)


func _seg_pick(i: int) -> void:
	var k: String = gs.offer_segs[i]
	if k == "" or gs.money < gs.price(GameData.SEG_PRICE[k]):
		return
	if Card.current != null and is_instance_valid(Card.current):
		Card.current.set_selected(false)
	_show_swap.call_deferred(i)


func _show_swap(i: int) -> void:
	var k: String = gs.offer_segs[i]
	picker = Control.new()
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picker)
	var bg := ColorRect.new()
	bg.color = Color("#0a1214ee")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 460
	card.add_theme_stylebox_override("panel", Style.box(Style.PANEL, Style.GOLD, 8, 12, 3, Style.SHADOW, 18, 18))
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	v.add_child(Style.title("Sostituisci"))
	v.add_child(Style.wrapped("Quale spicchio togli per mettere %s?" % GameData.display_name(k), 17))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(grid)
	for x in GameData.KEYS:
		if x == k or gs.cnt[x] <= 1:
			continue
		var b := PixelButton.make("", {"depth": 4, "radius": 8, "custom_minimum_size": Vector2(96, 84)})
		var inner := VBoxContainer.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 2)
		var ic := EmblemView.make("seg_" + x, 38.0)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(ic)
		var l := Style.label("×%d" % gs.cnt[x], 16, Style.TXT, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(l)
		b.add_child(inner)
		b.pressed.connect(_swap.bind(i, x))
		grid.add_child(b)
	var cancel := Style.big("Annulla", Style.CYAN, 20, 50)
	cancel.pressed.connect(_redo)
	v.add_child(cancel)


func _swap(i: int, x: String) -> void:
	var k: String = gs.offer_segs[i]
	gs.money -= gs.price(GameData.SEG_PRICE[k])
	_shop_purchase()
	gs.cnt[x] -= 1
	gs.cnt[k] += 1
	gs.offer_segs[i] = ""
	_redo()
