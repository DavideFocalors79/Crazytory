class_name GameScreen
extends Control
## Partita: HUD, ruota, puntate e flusso spin → bonus → incasso → negozio. Salva da sola.

signal exit_menu
signal play_again(wheel_id: String, stake: int)

const CARD_SIZE := Vector2(76, 104)

var pending: GameState
var gs: GameState
var busy := false
var cur := 0.0

var shaker: Control
var column: VBoxContainer
var stats_label: Label
var round_label: Label
var score_label: Label
var stake_view: EmblemView
var menu_button: PixelButton
var levels_button: PixelButton
var forced_banner: PanelContainer
var forced_holder: HBoxContainer
var forced_label: Label
var cons_title: Label
var cons_box: HFlowContainer
var cons_holder: MarginContainer
var _cons_sig := ""
var _forced_sig := "?"
var bar: GradientBar
var boss_label: Label
var top_row: HFlowContainer
var wheel: WheelView
var log_label: Label
var chip_buttons: Dictionary = {}
var bet_buttons: Dictionary = {}
var spin_button: PixelButton
var jokers_title: Label
var jokers_box: HFlowContainer
var overlay: Overlay
var confetti: Confetti
var _jokers_sig := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	confetti = Confetti.new()
	add_child(confetti)
	overlay = Overlay.new()
	add_child(overlay)
	begin(pending)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and not busy and not overlay.visible:
		_pause()


func _build_ui() -> void:
	shaker = Control.new()
	shaker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shaker)
	var scroll := FlickScroll.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 14
	shaker.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 30)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	scroll.add_child(margin)
	column = VBoxContainer.new()
	column.custom_minimum_size.x = 500
	column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)

	# menu + chip/soldi
	var top := HBoxContainer.new()
	column.add_child(top)
	menu_button = PixelButton.make("Menu", {
		"bg": Style.ORANGE, "shadow_col": Style.ORANGE.darkened(0.45), "depth": 4, "font_px": 16,
		"custom_minimum_size": Vector2(86, 40),
	})
	menu_button.pressed.connect(_pause)
	top.add_child(menu_button)
	levels_button = PixelButton.make("Ruota", {
		"bg": Style.PURPLE, "shadow_col": Style.PURPLE.darkened(0.45), "depth": 4, "font_px": 16,
		"custom_minimum_size": Vector2(86, 40),
	})
	levels_button.pressed.connect(_show_levels)
	top.add_child(levels_button)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	stats_label = Style.label("", 20, Style.TXT, true)
	stats_label.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(stats_label)

	# riquadro round + punti
	var score := PanelContainer.new()
	score.add_theme_stylebox_override("panel", Style.box(Style.PANEL, Style.LINE, 4, 8, 3, Style.SHADOW, 10, 6))
	column.add_child(score)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	score.add_child(sh)
	stake_view = EmblemView.make("stake_0", 28.0)
	sh.add_child(stake_view)
	round_label = Style.label("", 16, Style.TXT, true)
	round_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	round_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sh.add_child(round_label)
	score_label = Style.label("", 18, Style.TXT, true)
	sh.add_child(score_label)

	bar = GradientBar.new()
	column.add_child(bar)

	boss_label = Style.wrapped("", 16, Style.PINK, true)
	column.add_child(boss_label)

	top_row = HFlowContainer.new()
	top_row.alignment = FlowContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("h_separation", 6)
	column.add_child(top_row)

	var wm := MarginContainer.new()
	wm.add_theme_constant_override("margin_top", 16)
	wm.add_theme_constant_override("margin_bottom", 14)
	column.add_child(wm)
	wheel = WheelView.new()
	wm.add_child(wheel)

	log_label = Style.drop_shadow(Style.wrapped("", 18, Style.GOLD, true), 2)
	log_label.custom_minimum_size.y = 44
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(log_label)

	# stato dell'Arcano attivo: carta con bagliore + "Prossimo giro: X"
	forced_banner = PanelContainer.new()
	forced_banner.visible = false
	forced_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	forced_banner.add_theme_stylebox_override("panel", Style.box(Color("#2b2040"), Style.GOLD, 4, 12, 3, Style.SHADOW, 12, 8))
	forced_holder = HBoxContainer.new()
	forced_holder.add_theme_constant_override("separation", 12)
	forced_banner.add_child(forced_holder)
	forced_label = Style.label("", 20, Style.GOLD, true)
	column.add_child(forced_banner)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	column.add_child(chips)
	for v in GameData.SIZES:
		var b := PixelButton.make(str(v), {
			"depth": 3, "radius": 8, "font_px": 16, "custom_minimum_size": Vector2(0, 38),
			"size_flags_horizontal": Control.SIZE_EXPAND_FILL,
		})
		b.pressed.connect(func() -> void:
			gs.chip = v
			_render())
		chips.add_child(b)
		chip_buttons[v] = b

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 12)
	var gm := MarginContainer.new()
	gm.add_theme_constant_override("margin_top", 10)
	gm.add_theme_constant_override("margin_bottom", 6)
	gm.add_child(grid)
	column.add_child(gm)
	for i in GameData.KEYS.size():
		var k: String = GameData.KEYS[i]
		var b := BetButton.new().setup(k, i)
		b.pressed.connect(_toggle.bind(k))
		grid.add_child(b)
		bet_buttons[k] = b

	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 6)
	column.add_child(acts)
	for a in [["Annulla", _undo], ["Azzera", _clear_bets], ["Ripeti", _repeat]]:
		var b := PixelButton.make(a[0], {
			"depth": 3, "font_px": 14, "custom_minimum_size": Vector2(0, 36),
			"size_flags_horizontal": Control.SIZE_EXPAND_FILL,
		})
		b.pressed.connect(a[1])
		acts.add_child(b)

	spin_button = Style.cta("Punta sulle caselle")
	spin_button.pressed.connect(_spin)
	column.add_child(spin_button)

	var jm := MarginContainer.new()
	jm.add_theme_constant_override("margin_top", 14)
	column.add_child(jm)
	jokers_title = Style.section("Jolly")
	jm.add_child(jokers_title)
	var jb := MarginContainer.new()
	jb.add_theme_constant_override("margin_top", 6)
	jb.add_theme_constant_override("margin_bottom", 10)
	column.add_child(jb)
	jokers_box = HFlowContainer.new()
	jokers_box.add_theme_constant_override("h_separation", 8)
	jokers_box.add_theme_constant_override("v_separation", 12)
	jb.add_child(jokers_box)

	cons_title = Style.section("Consumabili")
	column.add_child(cons_title)
	cons_holder = MarginContainer.new()
	cons_holder.add_theme_constant_override("margin_top", 6)
	cons_holder.add_theme_constant_override("margin_bottom", 10)
	column.add_child(cons_holder)


# ---------------------------------------------------------------- flusso

func begin(state: GameState) -> void:
	gs = state
	stake_view.set_id("stake_%d" % gs.stake)
	if gs.phase == "shop":
		_after_blind_started(false)
		busy = true
		_shop_then_next()
	else:
		_after_blind_started(gs.pts == 0 and gs.chips == gs.start + (50 if gs.has_joker("bank") else 0))
		SaveData.save_run(gs)


func _after_blind_started(intro: bool = true) -> void:
	cur = 0.0
	wheel.set_slots(gs.slots)
	overlay.close()
	_msg("Boss: " + gs.boss["t"] if gs.boss != null else "Scegli dove puntare e quanto.")
	_render()
	if intro:
		_show_intro()


func _show_intro() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size.x = 340
	p.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Style.GOLD, 8, 12, 3, Style.SHADOW, 26, 16))
	holder.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	v.add_child(Style.wrapped("Ante %d/8" % (gs.b / 3 + 1), 18, Style.MUTED, true))
	v.add_child(Style.drop_shadow(Style.wrapped(GameData.NAMES[gs.b % 3], 40, [Style.CYAN, Style.ORANGE, Style.PINK][gs.b % 3], true), 4))
	v.add_child(Style.wrapped("Obiettivo: %d punti" % gs.target(), 20, Style.GOLD, true))
	if gs.boss != null:
		var bl := Style.wrapped(gs.boss["t"], 16, Style.PINK, true)
		bl.custom_minimum_size.x = 300
		v.add_child(bl)
	p.pivot_offset = Vector2(170, 70)
	holder.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(holder, "modulate:a", 1.0, 0.2)
	t.parallel().tween_property(p, "scale", Vector2.ONE, 0.3).from(Vector2(0.6, 0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.3)
	t.tween_property(holder, "modulate:a", 0.0, 0.3)
	t.tween_callback(holder.queue_free)


func _msg(t: String) -> void:
	log_label.text = t


func _toggle(k: String) -> void:
	if busy:
		return
	var err := gs.add_bet(k)
	if err != "":
		_msg(err)
	_render()


func _undo() -> void:
	if busy:
		return
	gs.undo()
	_render()


func _clear_bets() -> void:
	if busy:
		return
	gs.clear_bets()
	_render()


func _repeat() -> void:
	if busy:
		return
	var err := gs.repeat_bets()
	if err != "":
		_msg(err)
	_render()


func _spin() -> void:
	if busy or gs.tot() == 0:
		return
	busy = true
	gs.last = gs.bets.duplicate()
	if gs.has_joker("lure") and gs.top.size() > 0:
		var kk: String = gs.top.keys()[0]
		var best := ""
		for k in gs.bets:
			if best == "" or gs.bets[k] > gs.bets[best]:
				best = k
		if best != "" and best != kk:
			gs.top = {best: gs.top[kk]}
	gs.chips -= gs.tot()
	_render()

	var n := gs.slots.size()
	var i := randi() % n
	# Arcano attivo: la ruota si ferma davvero su uno spicchio del tipo scelto
	var rigged := false
	if gs.forced != "":
		var cands: Array = []
		for j in n:
			if gs.slots[j] == gs.forced:
				cands.append(j)
		if not cands.is_empty():
			i = cands.pick_random()
			rigged = true
		gs.forced = ""
	wheel.glow = rigged
	var a := 360.0 / n
	var ctr := (i + 0.5) * a + (randf() - 0.5) * a * 0.7
	cur = cur - fposmod(cur, 360.0) + 360.0 * 6.0 + (360.0 - ctr)
	Audio.play_sfx("wheel_spin")
	wheel.spin_to(cur)
	_msg("Il tarocco guida la ruota…" if rigged else "Si gira…")
	await Style.sleep(self, 4.2)
	Audio.play_sfx("wheel_land")
	wheel.glow = false
	await _resolve(gs.slots[i])
	busy = false
	gs.roll_top()
	await _after()


func _resolve(k: String) -> void:
	var s: Dictionary = GameData.SEG[k]
	var st: int = int(gs.bets.get(k, 0))
	var lost: int = gs.tot() - st
	var nm := GameData.display_name(k)
	var ins := 0
	if gs.has_joker("ins") and lost > 0:
		ins = floori(lost * 0.25)
		gs.chips += ins
	if st == 0:
		gs.streak = 0
		Audio.play_sfx("lose", 1.0, -9.0)
		_msg("Uscito %s. Perso %d%s." % [nm, lost, " (rimborso %d)" % ins if ins > 0 else ""])
		gs.clear_bets()
		_render()
		return

	gs.streak += 1
	var jm := gs.win_bonus()
	var m: float
	var lvl := gs.level(k)
	if GameData.is_bonus(k):
		m = await _play_bonus(k) * gs.bonus_level_mult(k)
		if gs.has_joker("fan"):
			m *= 2.0
		if gs.boss != null and gs.boss["id"] == "half":
			m /= 2.0
	else:
		m = gs.number_pay(k)
		if gs.boss != null and gs.boss["id"] == "nonum":
			m = maxf(1.0, m - 1.0)
		if gs.has_joker("lucky") and randf() < 0.2:
			m *= 2.0
	m *= float(gs.top.get(k, 1))

	var win := roundi(st * m * jm)
	# i chip sono un budget da spendere: la vincita dà solo punti. Con la Cauzione torna la puntata vincente.
	gs.chips += st if gs.has_joker("refund") else 0
	gs.pts += win
	if gs.has_joker("tip"):
		gs.money += 1
	var lvl_txt := " Liv.%d" % lvl if lvl > 0 else ""
	_msg("%s%s: %d × %s%s = +%d punti%s" % [nm, lvl_txt, st, Style.fmt(m), (" × %.2f" % jm) if jm > 1.0 else "", win, (" · perso %d" % lost) if lost > 0 else ""])
	gs.clear_bets()
	_render()
	_fx(win)


func _play_bonus(k: String) -> int:
	Audio.play_sfx("bonus")
	var game: Control
	match k:
		"CF": game = CoinFlipGame.new()
		"CH": game = CashHuntGame.new()
		"PA": game = PachinkoGame.new()
		_: game = CrazyTimeGame.new()
	overlay.show_content(game)
	var v: int = await game.run(gs)
	overlay.close()
	return v


func _after() -> void:
	_render()
	if gs.pts >= gs.target():
		await _round_won()
	elif gs.chips < 1:
		Audio.play_sfx("lose")
		SaveData.clear_run()
		_end_screen("Bancarotta", "Hai finito i chip al round %d su 24." % (gs.b + 1), false)
	else:
		SaveData.save_run(gs)


func _round_won() -> void:
	busy = true
	Audio.play_sfx("win")
	if gs.b == 23:
		_victory()
		return
	_msg("Round superato!")
	confetti.burst(Vector2(size.x / 2.0, size.y * 0.55))
	await Style.sleep(self, 1.2)

	var rows: Array = [{"n": "Round %s" % GameData.NAMES[gs.b % 3], "v": [3, 4, 5][gs.b % 3]}]
	if gs.has_joker("rich"):
		rows.append({"n": "Banchiere", "v": mini(5, floori(gs.chips / 100.0))})
	var panel := CashoutPanel.new()
	overlay.show_content(panel)
	var total: int = await panel.run(gs, rows)
	overlay.close()

	gs.money += total
	gs.reroll = 0
	gs.roll_offers()
	# dopo un boss si può scegliere un consumabile in regalo nel negozio
	gs.boss_reward = gs.random_consumable() if gs.b % 3 == 2 else ""
	gs.phase = "shop"
	SaveData.save_run(gs)
	await _shop_then_next()


func _shop_then_next() -> void:
	shaker.visible = false
	var shop := ShopScreen.new()
	add_child(shop)
	await shop.run(gs)
	shop.queue_free()
	shaker.visible = true
	gs.b += 1
	gs.start_blind()
	gs.phase = "blind"
	busy = false
	_after_blind_started(true)
	SaveData.save_run(gs)


func _victory() -> void:
	var prev := SaveData.wheel_won(gs.wheel_id)
	SaveData.record_win(gs.wheel_id, gs.stake)
	SaveData.clear_run()
	confetti.burst(Vector2(size.x / 2.0, size.y * 0.5), 160)
	var text := "Hai battuto tutti e 24 i round."
	if gs.stake > prev and gs.stake + 1 < GameData.STAKES.size():
		text += "\nDifficoltà %s sbloccata!" % GameData.STAKES[gs.stake + 1]["n"]
	_end_screen("Hai vinto!", text, true)


func _end_screen(title: String, text: String, won: bool) -> void:
	busy = true
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(Style.title(title))
	v.add_child(Style.wrapped(text, 17))
	var again := Style.big("Gioca ancora", Style.CYAN, 22, 58)
	again.pressed.connect(func() -> void: play_again.emit(gs.wheel_id, gs.stake))
	v.add_child(again)
	var menu := Style.big("Menu principale", Style.ORANGE, 20, 52)
	menu.pressed.connect(func() -> void: exit_menu.emit())
	v.add_child(menu)
	overlay.show_content(v)


func _show_levels() -> void:
	if busy or overlay.visible:
		return
	overlay.show_content(ConsUI.levels_panel(gs, overlay.close))


func _use_cons(i: int) -> void:
	if busy:
		return
	var r := gs.use_consumable(i)
	if r["msg"] != "":
		_msg(r["msg"])
	if r["ok"]:
		confetti.burst(Vector2(size.x / 2.0, size.y * 0.6), 30)
		SaveData.save_run(gs)
	_render()


func _sell_cons(i: int) -> void:
	if busy:
		return
	gs.sell_consumable(i)
	SaveData.save_run(gs)
	_render()


func _pause() -> void:
	if busy or overlay.visible:
		return
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(Style.title("Pausa"))
	var resume := Style.big("Riprendi", Style.CYAN, 22, 58)
	resume.pressed.connect(overlay.close)
	v.add_child(resume)
	var save := Style.big("Salva ed esci", Style.ORANGE, 20, 52)
	save.pressed.connect(func() -> void:
		SaveData.save_run(gs)
		exit_menu.emit())
	v.add_child(save)
	var quit := Style.big("Abbandona partita", Style.RED, 20, 52)
	quit.pressed.connect(func() -> void:
		SaveData.clear_run()
		exit_menu.emit())
	v.add_child(quit)
	overlay.show_content(v)


# ---------------------------------------------------------------- effetti

func _fx(win: int) -> void:
	Audio.play_sfx("win", 1.0 + minf(float(win) / 2000.0, 0.2), -10.0)
	score_label.pivot_offset = score_label.size / 2.0
	var t := create_tween()
	t.tween_property(score_label, "scale", Vector2(1.35, 1.35), 0.17)
	t.parallel().tween_property(score_label, "modulate", Style.GOLD, 0.17)
	t.tween_property(score_label, "scale", Vector2.ONE, 0.17)
	t.parallel().tween_property(score_label, "modulate", Color.WHITE, 0.17)
	log_label.pivot_offset = log_label.size / 2.0
	log_label.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(log_label, "scale", Vector2.ONE, 0.3)
	if win >= 100:
		shaker.pivot_offset = shaker.size / 2.0
		var s := create_tween().set_loops(2)
		s.tween_property(shaker, "position", Vector2(-6, 3), 0.08)
		s.parallel().tween_property(shaker, "rotation_degrees", -0.5, 0.08)
		s.tween_property(shaker, "position", Vector2(6, -3), 0.08)
		s.parallel().tween_property(shaker, "rotation_degrees", 0.5, 0.08)
		s.tween_property(shaker, "position", Vector2.ZERO, 0.08)
		s.parallel().tween_property(shaker, "rotation_degrees", 0.0, 0.08)


# ---------------------------------------------------------------- render

func _render() -> void:
	var target := gs.target()
	var n := gs.slots.size()
	var c := gs.counts()
	var left := gs.chips if busy else gs.left()

	round_label.text = "%s · obiettivo %d" % [gs.round_name(), target]
	score_label.text = "%d punti" % gs.pts
	bar.animate_to(float(gs.pts) / target)
	stats_label.text = "%d chip · $%d" % [left, gs.money]
	menu_button.set_enabled(not busy)

	for ch in top_row.get_children():
		top_row.remove_child(ch)
		ch.queue_free()
	top_row.add_child(Style.label("Top Slot", 16, Style.TXT, true))
	for k in gs.top:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", Style.box(Style.RAISED, Style.GOLD, 0, 8, 3, Style.SHADOW, 10, 2))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.add_child(SegIcon.make(k, 20.0))
		h.add_child(Style.label("×%d" % gs.top[k], 16, Style.TXT, true))
		chip.add_child(h)
		top_row.add_child(chip)

	for v in chip_buttons:
		var b: PixelButton = chip_buttons[v]
		var on: bool = gs.chip == v
		b.bg = Style.CYAN if on else Style.PANEL
		b.border = Color.WHITE if on else Style.LINE
		b.apply()

	for k in GameData.KEYS:
		var sub := "bonus" if GameData.is_bonus(k) else "%s:1" % Style.fmt(gs.number_pay(k))
		if GameData.is_bonus(k) and gs.level(k) > 0:
			sub = "bonus ×%s" % Style.fmt(gs.bonus_level_mult(k))
		sub += " · %d%%" % roundi(float(c[k]) / n * 100.0)
		var bb: BetButton = bet_buttons[k]
		bb.update_view(int(gs.bets.get(k, 0)), sub, int(gs.top.get(k, 0)), gs.bets.has(k), not busy and gs.ban != k and c[k] > 0, gs.level(k))

	spin_button.set_enabled(not busy and gs.tot() > 0)
	spin_button.text = "Gira · punti %d" % gs.tot() if gs.tot() > 0 else "Punta sulle caselle"
	levels_button.set_enabled(not busy)
	_render_forced()
	_render_consumables()

	jokers_title.text = "Jolly %d/%d" % [gs.jokers.size(), gs.joker_slots]
	if gs.boss != null:
		boss_label.text = "Boss: " + gs.boss["t"] + ((" " + GameData.display_name(gs.ban)) if gs.ban != "" else "")
	boss_label.visible = gs.boss != null

	# le carte si ricreano solo se cambiano, così il tooltip aperto non sparisce a ogni puntata
	var sig := ",".join(gs.jokers)
	if sig != _jokers_sig:
		_jokers_sig = sig
		for ch in jokers_box.get_children():
			jokers_box.remove_child(ch)
			ch.queue_free()
		if gs.jokers.is_empty():
			jokers_box.add_child(Style.label("Nessuno: li compri nel negozio.", 15, Style.MUTED))
		for i in gs.jokers.size():
			var card := Card.make(GameData.joker_card(GameData.joker(gs.jokers[i])), CARD_SIZE)
			card.wobble = true
			card.phase = i * 1.7
			jokers_box.add_child(card)


## Banner "Prossimo giro: X" con la carta dell'Arcano che brilla.
func _render_forced() -> void:
	# durante il giro l'arcano è già stato consumato ma la ruota brilla ancora: il banner sparisce
	var sig := gs.forced
	if sig == _forced_sig:
		return
	_forced_sig = sig
	for ch in forced_holder.get_children():
		forced_holder.remove_child(ch)
		ch.queue_free()
	forced_banner.visible = sig != ""
	if sig == "":
		return
	var data := GameData.cons_card("arc_" + sig)
	var card := Card.make(data, Vector2(54, 76))
	card.interactive = false
	card.glow = true
	forced_holder.add_child(card)
	var lab := Style.label("Prossimo giro: %s" % GameData.display_name(sig), 20, Style.GOLD, true)
	lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	forced_holder.add_child(lab)


func _render_consumables() -> void:
	cons_title.text = "Consumabili %d/%d" % [gs.consumables.size(), GameData.MAX_CONS]
	var sig := ",".join(gs.consumables) + "|" + ",".join(gs.levels.keys().map(func(k: String) -> String: return "%s%d" % [k, gs.levels[k]]))
	if sig != _cons_sig:
		_cons_sig = sig
		for ch in cons_holder.get_children():
			cons_holder.remove_child(ch)
			ch.queue_free()
		cons_box = ConsUI.slots(gs, CARD_SIZE, not busy, _use_cons, _sell_cons)
		cons_holder.add_child(cons_box)
	ConsUI.set_usable(cons_box, not busy)
