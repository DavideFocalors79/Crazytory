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
var multiplayer_snapshot: Dictionary = {}
var mp_active := false
var mp_mode := ""
var mp_lives := 3
var pvp_result: Dictionary = {}
var pvp_waiting := false
var coop_boss_waiting := false
var coop_boss_completed := false
var coop_result: Dictionary = {}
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
var pending_unlocks: Array = []
var pending_end: Array = []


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
	column.custom_minimum_size.x = 980 if Style.is_desktop() else 500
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

	var play_left: VBoxContainer = column
	var play_right: VBoxContainer = column
	if Style.is_desktop():
		var body := HBoxContainer.new()
		body.add_theme_constant_override("separation", 28)
		column.add_child(body)
		play_left = VBoxContainer.new()
		play_left.custom_minimum_size.x = 500
		play_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		play_left.add_theme_constant_override("separation", 8)
		body.add_child(play_left)
		play_right = VBoxContainer.new()
		play_right.custom_minimum_size.x = 450
		play_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		play_right.add_theme_constant_override("separation", 8)
		body.add_child(play_right)

	top_row = HFlowContainer.new()
	top_row.alignment = FlowContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("h_separation", 6)
	play_left.add_child(top_row)

	var wm := MarginContainer.new()
	wm.add_theme_constant_override("margin_top", 16)
	wm.add_theme_constant_override("margin_bottom", 14)
	play_left.add_child(wm)
	wheel = WheelView.new()
	wm.add_child(wheel)

	log_label = Style.drop_shadow(Style.wrapped("", 18, Style.GOLD, true), 2)
	log_label.custom_minimum_size.y = 44
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	play_left.add_child(log_label)

	# stato dell'Arcano attivo: carta con bagliore + "Prossimo giro: X"
	forced_banner = PanelContainer.new()
	forced_banner.visible = false
	forced_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	forced_banner.add_theme_stylebox_override("panel", Style.box(Color("#2b2040"), Style.GOLD, 4, 12, 3, Style.SHADOW, 12, 8))
	forced_holder = HBoxContainer.new()
	forced_holder.add_theme_constant_override("separation", 12)
	forced_banner.add_child(forced_holder)
	forced_label = Style.label("", 20, Style.GOLD, true)
	play_left.add_child(forced_banner)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	play_right.add_child(chips)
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
	play_right.add_child(gm)
	for i in GameData.KEYS.size():
		var k: String = GameData.KEYS[i]
		var b := BetButton.new().setup(k, i)
		b.pressed.connect(_toggle.bind(k))
		grid.add_child(b)
		bet_buttons[k] = b

	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 6)
	play_right.add_child(acts)
	for a in [["Annulla", _undo], ["Azzera", _clear_bets], ["Ripeti", _repeat]]:
		var b := PixelButton.make(a[0], {
			"depth": 3, "font_px": 14, "custom_minimum_size": Vector2(0, 36),
			"size_flags_horizontal": Control.SIZE_EXPAND_FILL,
		})
		b.pressed.connect(a[1])
		acts.add_child(b)

	spin_button = Style.cta("Punta sulle caselle")
	spin_button.pressed.connect(_spin)
	play_right.add_child(spin_button)

	var jm := MarginContainer.new()
	jm.add_theme_constant_override("margin_top", 14)
	play_right.add_child(jm)
	jokers_title = Style.section("Jolly")
	jm.add_child(jokers_title)
	var jb := MarginContainer.new()
	jb.add_theme_constant_override("margin_top", 6)
	jb.add_theme_constant_override("margin_bottom", 10)
	play_right.add_child(jb)
	jokers_box = HFlowContainer.new()
	jokers_box.add_theme_constant_override("h_separation", 8)
	jokers_box.add_theme_constant_override("v_separation", 12)
	jb.add_child(jokers_box)

	cons_title = Style.section("Consumabili")
	play_right.add_child(cons_title)
	cons_holder = MarginContainer.new()
	cons_holder.add_theme_constant_override("margin_top", 6)
	cons_holder.add_theme_constant_override("margin_bottom", 10)
	play_right.add_child(cons_holder)


# ---------------------------------------------------------------- flusso

func begin(state: GameState) -> void:
	gs = state
	mp_active = not multiplayer_snapshot.is_empty() and Multiplayer.active
	mp_mode = str(multiplayer_snapshot.get("mode", ""))
	mp_lives = 3
	Multiplayer.pvp_round_resolved.connect(_on_pvp_round)
	Multiplayer.coop_boss_open.connect(_on_coop_boss_open)
	Multiplayer.coop_boss_complete.connect(_on_coop_boss_complete)
	Multiplayer.match_finished.connect(_on_match_finished)
	stake_view.set_id("stake_%d" % gs.stake)
	if gs.phase == "shop":
		_after_blind_started(false)
		busy = true
		_shop_then_next()
	else:
		_after_blind_started(gs.pts == 0 and gs.chips == gs.start)
		SaveData.save_run(gs)
	_consume_unlock_notices()
	_show_next_unlock.call_deferred()


## Chiamare questa funzione quando avviene una condizione di sblocco futura.
## I requisiti si definiscono in GameData.JOKERS; questo metodo gestisce popup e salvataggio.
func record_joker_event(event: String, amount: int = 1) -> void:
	SaveData.record_joker_event(event, amount)
	for id in SaveData.unlock_notices():
		if not pending_unlocks.has(id):
			pending_unlocks.append(id)
	_show_next_unlock.call_deferred()


func _consume_unlock_notices() -> void:
	for id in SaveData.unlock_notices():
		if not pending_unlocks.has(id):
			pending_unlocks.append(id)


func _show_next_unlock() -> void:
	if pending_unlocks.is_empty() or overlay.visible or busy:
		return
	var id: String = pending_unlocks.pop_front()
	var j := GameData.joker(id)
	if j.is_empty():
		return
	SaveData.dismiss_unlock_notice(id)
	Style.sfx("bonus")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(Style.title("Jolly sbloccato!"))
	var slot := CardSlot.make(GameData.joker_card(j), {"size": Vector2(132, 176)})
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(slot)
	v.add_child(Style.wrapped(j["n"], 22, Style.GOLD, true))
	v.add_child(Style.wrapped(j["d"], 16))
	var ok := Style.big("Fantastico!", Style.CYAN, 20, 52)
	ok.pressed.connect(func() -> void:
		overlay.close()
		if pending_unlocks.is_empty() and not pending_end.is_empty():
			_show_pending_end.call_deferred()
		else:
			_show_next_unlock.call_deferred())
	v.add_child(ok)
	overlay.show_content(v)


func _after_blind_started(intro: bool = true) -> void:
	cur = 0.0
	wheel.set_slots(gs.slots, gs.seals)
	overlay.close()
	_msg("Boss: " + gs.boss["t"] if gs.boss != null else "Scegli dove puntare e quanto.")
	_render()
	if _is_coop_boss():
		_wait_for_coop_boss()
	elif intro:
		_show_intro()


func _is_coop_boss() -> bool:
	return mp_active and mp_mode == "coop" and gs.b % 3 == 2


func _is_pvp_boss() -> bool:
	return mp_active and mp_mode == "pvp" and gs.b % 3 == 2


func _wait_for_coop_boss() -> void:
	coop_boss_waiting = true
	coop_boss_completed = false
	busy = true
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(Style.title("Boss Co-op"))
	v.add_child(Style.wrapped("In attesa che tutti i giocatori raggiungano il boss.", 17))
	v.add_child(Style.wrapped("Obiettivo condiviso: %d punti" % (gs.target() * 10), 20, Style.GOLD, true))
	overlay.show_content(v)
	Multiplayer.send_at_boss(gs.b)


func _on_coop_boss_open(data: Dictionary) -> void:
	if not _is_coop_boss() or int(data.get("round", -1)) != gs.b:
		return
	coop_boss_waiting = false
	busy = false
	overlay.close()
	_msg("Boss aperto! Danno condiviso ×10.")


func _on_coop_boss_complete(data: Dictionary) -> void:
	if not _is_coop_boss() or int(data.get("round", -1)) != gs.b:
		return
	coop_boss_completed = true
	coop_result = data
	busy = false
	overlay.close()
	await _round_won()


func _on_pvp_round(data: Dictionary) -> void:
	pvp_result = data
	pvp_waiting = false


func _on_match_finished(data: Dictionary) -> void:
	_end_screen("Partita conclusa", "Vince %s!" % Multiplayer.players.get(str(data.get("winner", "")), {}).get("name", "il tuo avversario"), false)


func _show_intro() -> void:
	if gs.boss != null and gs.has_joker("countermeasure"):
		_show_boss_choice()
		return
	_show_intro_banner()


func _show_boss_choice() -> void:
	var choices: Array = [gs.boss]
	var pool: Array = GameData.BOSSES.duplicate()
	pool.erase(gs.boss)
	pool.shuffle()
	choices.append(pool[0])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(Style.title("Contromisura"))
	v.add_child(Style.wrapped("Scegli quale effetto boss affrontare.", 16))
	for boss in choices:
		var b := Style.big(boss["t"], Style.RED if boss["id"] != gs.boss["id"] else Style.ORANGE, 18, 58)
		b.pressed.connect(_pick_boss.bind(boss))
		v.add_child(b)
	overlay.show_content(v)


func _pick_boss(boss: Dictionary) -> void:
	gs.boss = boss
	gs.ban = ""
	if boss["id"] == "ban":
		gs.ban = gs.live_keys().pick_random()
	gs.roll_top()
	overlay.close()
	_render()
	_show_intro_banner.call_deferred()


func _show_intro_banner() -> void:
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
	v.add_child(Style.wrapped("Ante %d/%s" % [gs.b / 3 + 1, "∞" if gs.endless else "8"], 18, Style.MUTED, true))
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


func _spin(free: bool = false) -> void:
	if busy or gs.tot() == 0:
		return
	busy = true
	gs.round_spins += 1
	gs.spin_was_started_low = gs.chips < 25
	# Una partita non può conservare un requisito di puntata massima se un giro lo viola.
	for k in gs.bets:
		gs.ante_bet_types[k] = 1
		var amount := int(gs.bets[k])
		gs.round_max_bet = maxi(gs.round_max_bet, amount)
		gs.round_bet_types[k] = 1
		if amount > 10:
			gs.round_violation_max10 = true
		if amount > 5:
			gs.round_violation_max5 = true
		if gs.round_max_bet == amount:
			gs.round_max_bet_key = k
	if gs.bets.size() != 1:
		gs.round_violation_single_slot = true
		gs.ante_single_slot = false
	if gs.round_spins == 5 and gs.pts * 2 < gs.target() and gs.chips < 250:
		gs.round_comeback_ready = true
	if gs.round_spins == 1:
		gs.cycles_repeats = 0
	# Prestito lampo: una volta per partita, prima di puntare il giro.
	if gs.has_joker("flash_loan") and not gs.loan_used and gs.chips < 10:
		gs.chips += 20
		gs.loan_used = true
		gs.loan_round = gs.b
	gs.last = gs.bets.duplicate()
	# Top Slot Assicurato e Bussola agiscono prima del giro.
	var top_key := str(gs.top.keys()[0]) if not gs.top.is_empty() else ""
	if top_key != "" and not gs.bets.has(top_key):
		_record("unbet_top")
		if gs.has_joker("safe_top"):
			gs.add_round_money(1, "Top Slot Assicurato")
		gs.round_hit_unbet_spin = true
	if gs.has_joker("lure") and gs.top.size() > 0:
		var kk: String = gs.top.keys()[0]
		var best := ""
		for k in gs.bets:
			if best == "" or gs.bets[k] > gs.bets[best]:
				best = k
		if best != "" and best != kk:
			gs.top = {best: gs.top[kk]}
	if not free:
		gs.chips -= gs.tot()
	gs.round_became_low = gs.round_became_low or gs.chips < 10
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
	# Freno d'Emergenza: una sola correzione nel round, sotto 25 chip.
	elif gs.has_joker("emergency_brake") and not gs.emergency_used and gs.chips < 25:
		var wanted := true
		for k in gs.bets:
			if gs.slots[i] == k:
				wanted = false
				break
		if wanted and not gs.bets.is_empty():
			var candidates: Array = []
			var key := ""
			for k in gs.bets:
				if key == "" or gs.bets[k] > gs.bets[key]:
					key = k
			for j in n:
				if gs.slots[j] == key:
					candidates.append(j)
			if not candidates.is_empty():
				i = candidates.pick_random()
				gs.emergency_used = true
	wheel.glow = rigged
	var a := 360.0 / n
	var ctr := (i + 0.5) * a + (randf() - 0.5) * a * 0.7
	cur = cur - fposmod(cur, 360.0) + 360.0 * 6.0 + (360.0 - ctr)
	Style.sfx("wheel_spin")
	wheel.spin_to(cur)
	_msg("Il tarocco guida la ruota…" if rigged else "Si gira…")
	await Style.sleep(self, 4.2)
	Style.sfx("wheel_land")
	wheel.glow = false
	await _resolve(gs.slots[i], i)
	busy = false
	gs.roll_top()
	await _after()


func _resolve(k: String, landed_index: int = -1) -> void:
	_trigger_seal(landed_index)
	var s: Dictionary = GameData.SEG[k]
	var st: int = int(gs.bets.get(k, 0))
	var lost: int = gs.tot() - st
	var nm := GameData.display_name(k)
	if st == 0:
		gs.streak = 0
		Style.sfx("lose", 1.0, -9.0)
		gs.round_losses += 1
		gs.round_loss_streak += 1
		gs.round_max_loss_streak = maxi(gs.round_max_loss_streak, gs.round_loss_streak)
		gs.loss_streak += 1
		gs.consecutive_bonus_wins = 0
		gs.numeric_win_streak = 0
		gs.big_win_streak = 0
		gs.last_unbet_result = k
		gs.round_became_low = gs.round_became_low or gs.chips < 10
		if gs.has_joker("minimum_cover") and gs.bets.size() >= 4:
			gs.chips += 5 * gs.bets.size()
		if gs.bets.size() == 6:
			gs.round_six_bet_nonwin = true
		# Penalty dei due jolly ad alto rischio.
		if gs.has_joker("dry_bet") and gs.bets.size() == 1:
			gs.chips -= floori(gs.chips * 0.1)
		elif gs.has_joker("all_in_red") and gs.bets.size() == 1:
			gs.chips -= floori(gs.chips * 0.2)
		_msg("Uscito %s. Perso %d." % [nm, lost])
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
		m = _number_base(k)
		if gs.boss != null and gs.boss["id"] == "nonum":
			m = maxf(1.0, m - 1.0)
		if gs.has_joker("lucky") and randf() < 0.2:
			m *= 2.0
	m *= float(gs.top.get(k, 1))
	m *= _joker_score_factor(k, st)
	# Top Slot su più caselle.
	var top_value := int(gs.top.values()[0]) if not gs.top.is_empty() else 0
	if top_value > 0 and gs.has_joker("silver_hack") and not (k in gs.top):
		m *= float(top_value)
	elif top_value > 0 and k in gs.top:
		# Il Top Slot normale è già incluso in m sopra.
		pass
	elif top_value > 0 and gs.has_joker("double_jackpot") and not gs.double_jackpot_used:
		var sorted_keys := gs.bets.keys()
		sorted_keys.sort_custom(func(a, b): return int(gs.bets[a]) > int(gs.bets[b]))
		if sorted_keys.size() > 1 and str(gs.top.keys()[0]) == sorted_keys[0] and k == sorted_keys[1]:
			m *= float(top_value)
			gs.double_jackpot_used = true
	# Nagito paga x4 o niente.
	if gs.has_joker("nagito"):
		m = m * 4.0 if randf() < 0.5 else 0.0

	var win := roundi(st * m * jm)
	gs.pts += win
	if gs.has_joker("minimum_cover") and gs.bets.size() >= 4:
		gs.chips += 5 * (gs.bets.size() - 1)
	# Mancia paga una volta per giro vinto, mai per un risultato da 0 punti.
	if gs.has_joker("tip") and win > 0:
		gs.add_round_money(1, "Mancia")
	var lvl_txt := " Liv.%d" % lvl if lvl > 0 else ""
	_msg("%s%s: %d × %s%s = +%d punti%s" % [nm, lvl_txt, st, Style.fmt(m), (" × %.2f" % jm) if jm > 1.0 else "", win, (" · perso %d" % lost) if lost > 0 else ""])
	_track_win(k, win)
	gs.clear_bets()
	_render()
	_fx(win)


func _play_bonus(k: String) -> int:
	Style.sfx("bonus")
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


func _record(event: String, amount: int = 1) -> void:
	record_joker_event(event, amount)


func _number_base(k: String) -> float:
	var m := gs.number_pay(k)
	if k == "2" and gs.has_joker("two_faces"):
		m += 1.0
	elif k == "5" and gs.has_joker("five_fold"):
		m += 1.0
	elif k == "10" and gs.has_joker("perfect_ten"):
		m += 2.0
	return m


func _joker_score_factor(k: String, _stake: int) -> float:
	var f := 1.0
	var is_number := not GameData.is_bonus(k)
	var keys: Array = gs.bets.keys()
	if is_number and gs.has_joker("number_hunter_c"):
		f += 0.20
	if is_number and gs.has_joker("number_hunter_u"):
		f += gs.number_hunt_bonus
	if keys.size() == 1 and gs.has_joker("specialist"):
		f += 0.35
	if is_number and ["1", "2", "5", "10"].all(func(x): return gs.bets.has(x)) and gs.has_joker("rising_scale"):
		f += 0.50
	var numeric_keys: Array = keys.filter(func(x): return not GameData.is_bonus(x))
	if is_number and numeric_keys.size() == 2 and gs.live_keys().filter(func(x): return not GameData.is_bonus(x)).size() / 2 == numeric_keys.size() and gs.has_joker("loaded_die"):
		f += 0.25
	if is_number and (k == "2" or k == "10") and keys.all(func(x): return x == "2" or x == "10") and gs.has_joker("even_time"):
		f += 0.20
	if is_number and gs.has_joker("hot_number"):
		f += 0.20 * gs.numeric_win_streak
	if k in gs.lucky_slices and gs.has_joker("lucky_slice_plus"):
		f += 0.50
	if gs.has_joker("violet_carrot") or gs.has_joker("carrot"):
		f *= 1.5 if gs.has_joker("violet_carrot") else 1.0
		f *= 2.0 if gs.has_joker("carrot") else 1.0
	if keys.size() == 1 and gs.has_joker("dry_bet"):
		f += 0.50
	if keys.size() == 1 and gs.has_joker("all_in_red"):
		f *= 30.0
	var max_bet := 0
	for value in gs.bets.values():
		max_bet = maxi(max_bet, int(value))
	if max_bet <= 10 and gs.has_joker("prudent_double"):
		f += 1.0
	if max_bet <= 5 and gs.has_joker("minimum_bet"):
		f += 0.75
	var highest_key := ""
	for key in gs.bets:
		if highest_key == "" or int(gs.bets[key]) > int(gs.bets[highest_key]):
			highest_key = key
	if k == highest_key and gs.has_joker("heavy_hand"):
		f += 0.20
	if k == "CF" and gs.has_joker("cf_fan"):
		f += 0.25
	if k == "CH" and gs.has_joker("treasure_hunt"):
		f += 0.30
	if k == "PA" and gs.has_joker("gold_ball"):
		f += 0.30
	if k == "CT" and gs.has_joker("showtime"):
		f += 0.25
	if GameData.is_bonus(k):
		if gs.has_joker("chain_bonus") and gs.round_bonus_types.size() > 0:
			f += 0.25
		if gs.has_joker("bonus_fanatics"):
			f += minf(1.20, 0.30 * gs.round_bonus_types.size())
		if gs.has_joker("house_wins"):
			f += 0.20
		if gs.has_joker("inception"):
			f += 0.20 * gs.run_bonus_types.get("CT", 0)
	elif gs.has_joker("house_wins"):
		f -= 0.10
	if gs.has_joker("bonus_return") and gs.loss_streak >= 1:
		f += 1.20
	if top_value_for(k) >= 10 and gs.has_joker("historic_max"):
		f += 0.25
	if keys.size() <= 3 and gs.has_joker("tight_net"):
		f += 0.50
	if gs.has_joker("full_wheel") and gs.counts().values().all(func(x): return int(x) > 0):
		f += 0.20
	if gs.big_win_streak >= 3 and gs.has_joker("unstoppable"):
		f += 0.50
	if gs.chips < 50 and gs.has_joker("last_spin"):
		f += 1.50
	if gs.round_comeback_ready and gs.has_joker("comeback"):
		f += 0.30
	if gs.b % 3 == 1 and gs.has_joker("long_round"):
		f += 0.50
	elif gs.b % 3 == 0 and gs.has_joker("long_round"):
		f -= 0.30
	if gs.b % 3 == 2 and gs.has_joker("boss_tax"):
		f += 0.30
	elif gs.b % 3 != 2 and gs.has_joker("boss_tax"):
		f -= 0.10
	if gs.has_joker("solo_leveling"):
		f += 0.15 * gs.bosses_won_run
	return maxf(0.0, f)


func top_value_for(k: String) -> int:
	if k in gs.top:
		return int(gs.top[k])
	return 0


func _track_win(k: String, win: int) -> void:
	var prior_losses := gs.loss_streak
	gs.round_loss_streak = 0
	gs.round_win_types[k] = 1
	gs.run_win_types[k] = 1
	gs.round_last_win_bonus = GameData.is_bonus(k)
	if _is_coop_boss() and win > 0:
		Multiplayer.send_boss_damage(win, gs.b, gs.target() * 10)
	if GameData.is_bonus(k):
		gs.numeric_win_streak = 0
		gs.round_bonus_types[k] = 1
		gs.run_bonus_types[k] = int(gs.run_bonus_types.get(k, 0)) + 1
		gs.run_bonus_wins += 1
		gs.consecutive_bonus_wins += 1
		_record("cf_wins") if k == "CF" else 0
		_record("ch_wins") if k == "CH" else 0
		_record("pa_wins") if k == "PA" else 0
		_record("ct_wins") if k == "CT" else 0
		if gs.has_joker("coin_collector") and k == "CF":
			gs.add_round_money(3, "Collezionista di Monete")
		if gs.has_joker("gold_ticket"):
			gs.add_round_money(2, "Biglietto Dorato")
		_record("cf_win_rich") if k == "CF" and gs.money >= 20 else 0
		_record("ct_wins_run15") if k == "CT" and int(gs.run_bonus_types.get("CT", 0)) >= 15 else 0
		_record("three_bonus_streak") if gs.consecutive_bonus_wins >= 3 else 0
		if gs.has_joker("free_spin") and gs.run_bonus_wins % 3 == 0:
			gs.pending_free_repeats += 1
	else:
		gs.consecutive_bonus_wins = 0
		gs.numeric_win_streak += 1
		gs.number_hunt_bonus += 0.05 if gs.has_joker("number_hunter_u") else 0.0
		_record("numeric_wins")
		_record("numeric_caselle_wins")
		_record("numeric_streak_2") if gs.numeric_win_streak >= 2 else 0
		_record("win_spin_%s" % k) if k in ["5", "10"] else 0
	if gs.bets.size() == 4 and ["1", "2", "5", "10"].all(func(x): return gs.bets.has(x)):
		gs.round_scale_condition_met = true
	if gs.bets.size() == 2 and gs.bets.keys().all(func(x): return not GameData.is_bonus(x)):
		gs.round_two_numbers_condition_met = true
	if gs.bets.keys().all(func(x): return x == "2" or x == "10"):
		gs.round_even_only_condition_met = true
	gs.big_win_streak = gs.big_win_streak + 1 if win >= 100 else 0
	_record("four_100_wins") if gs.big_win_streak >= 4 else 0
	if gs.numeric_win_streak == 0 and win < 100:
		gs.big_win_streak = 0
	if k in gs.top:
		var tm := int(gs.top[k])
		_record("top_slot_hits")
		_record("top10_win") if tm >= 10 else 0
		_record("top50_win") if tm >= 50 else 0
		_record("top100_win") if tm >= 100 else 0
		_record("top200_win") if tm >= 200 else 0
	else:
		gs.round_only_top = false
	_record("two_bonuses_round") if gs.round_bonus_types.size() >= 2 else 0
	_record("two_bonus_types_round") if gs.round_bonus_types.size() >= 2 else 0
	_record("three_bonus_types_round") if gs.round_bonus_types.size() >= 3 else 0
	_record("five_types_run") if gs.run_win_types.size() >= 5 else 0
	_record("two_losses_then_bonus") if GameData.is_bonus(k) and prior_losses >= 2 else 0
	gs.loss_streak = 0
	# 33,550,336 Cycles vale per qualsiasi tipo di casella del Top Slot:
	# numeri o bonus. Deve reagire alla vittoria del giro, non al round completato.
	if win > 0 and k in gs.top and gs.has_joker("cycles") and gs.cycles_repeats < 3:
		gs.pending_free_repeats += 1
		gs.cycles_repeats += 1
		if log_label != null:
			log_label.text += " · Cycles: giro Top Slot gratuito!"
	# Il giro che ha iniziato sotto 25 chip e vince.
	_record("win_started_under25") if gs.spin_was_started_low else 0


func _after() -> void:
	_render()
	if _is_coop_boss():
		if not coop_boss_completed:
			SaveData.save_run(gs)
			return
		await _round_won()
		return
	if _is_pvp_boss():
		# Il boss PvP sostituisce il target: si giocano al massimo tutti i 500 chip.
		if gs.chips > 0:
			SaveData.save_run(gs)
			return
		await _finish_pvp_boss()
		return
	if gs.pending_free_repeats > 0:
		gs.pending_free_repeats -= 1
		gs.bets = gs.last.duplicate()
		await get_tree().create_timer(0.6).timeout
		await _spin(true)
	elif gs.pts >= gs.target():
		await _round_won()
	elif gs.chips < 1:
		Style.sfx("lose")
		SaveData.clear_run()
		_end_screen("Bancarotta", "Hai finito i chip al round %d%s." % [gs.b + 1, "" if gs.endless else " su 24"], false)
	else:
		SaveData.save_run(gs)
		_consume_unlock_notices()
		_show_next_unlock.call_deferred()


func _round_won() -> void:
	busy = true
	Style.sfx("win")
	_record_round_unlocks()
	_msg("Round superato!")
	confetti.burst(Vector2(size.x / 2.0, size.y * 0.55))
	await Style.sleep(self, 1.2)

	var cash_rows: Array = [{"n": "Round %s" % GameData.NAMES[gs.b % 3], "v": [3, 4, 5][gs.b % 3]}]
	var deferred_total := int(cash_rows[0]["v"])
	if gs.has_joker("rich"):
		var rich_gain := mini(5, floori(gs.chips / 100.0))
		if rich_gain > 0:
			cash_rows.append({"n": "Banchiere", "v": rich_gain})
			deferred_total += rich_gain
	# Il vettore è già aggregato per fonte; lo deduplichiamo anche qui per i
	# vecchi salvataggi creati prima dell'aggregazione.
	var grouped := {}
	for row in gs.round_cashout_rows:
		grouped[row["n"]] = int(grouped.get(row["n"], 0)) + int(row["v"])
	for source in grouped:
		cash_rows.append({"n": source, "v": grouped[source]})
	if gs.has_joker("restructuring") and gs.b % 3 == 2:
		cash_rows.append({"n": "Ristrutturazione", "v": 5})
		deferred_total += 5
	if gs.has_joker("wear"):
		cash_rows.append({"n": "Usura", "v": 5})
		deferred_total += 5
	# Ricompense economiche condizionate dal round appena completato.
	if gs.has_joker("energy_saving") and gs.chips * 2 >= gs.round_start_chips:
		cash_rows.append({"n": "Risparmio Energetico", "v": 2})
		deferred_total += 2
	if gs.has_joker("patience") and gs.round_spins >= 6:
		cash_rows.append({"n": "Pazienza", "v": 2})
		deferred_total += 2
	if gs.has_joker("miracle") and gs.pts * 2 >= gs.target() * 3:
		cash_rows.append({"n": "Miracolo", "v": 3})
		deferred_total += 3
	var panel := CashoutPanel.new()
	overlay.show_content(panel)
	await panel.run(gs, cash_rows)
	overlay.close()
	# Le righe di round_cashout_rows sono già state accreditate nel round; qui
	# aggiungiamo solo premio base e ricompense calcolate a fine round.
	gs.money += deferred_total
	# Carota Viola: 20% di deteriorarsi alla fine del round.
	if "violet_carrot" in gs.jokers and not gs.violet_break_checked and randf() < 0.2:
		gs.jokers.erase("violet_carrot")
		gs.violet_break_checked = true
		_record("violet_carrot_broke")
	gs.reroll = 0
	gs.roll_offers()
	# dopo un boss si può scegliere un consumabile in regalo nel negozio
	gs.boss_reward = gs.random_consumable() if gs.b % 3 == 2 else ""
	gs.phase = "shop"
	if gs.b == 23 and not gs.endless:
		var continue_run := await _offer_endless()
		if not continue_run:
			_victory()
			return
		gs.endless = true
		SaveData.record_win(gs.wheel_id, gs.stake)
		_record("run_wins")
		_consume_unlock_notices()
	SaveData.save_run(gs)
	await _shop_then_next()


func _finish_pvp_boss() -> void:
	pvp_waiting = true
	pvp_result = {}
	Multiplayer.send_round_finished(gs.pts, gs.chips, mp_lives, gs.b, {"target": gs.target()})
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(Style.title("Duello boss"))
	v.add_child(Style.wrapped("Hai fatto %d punti con i tuoi 500 chip. Attendi l'altro giocatore…" % gs.pts, 17))
	overlay.show_content(v)
	while pvp_waiting:
		await get_tree().process_frame
	overlay.close()
	var pp: Dictionary = pvp_result.get("players", {})
	var mine: Dictionary = pp.get(Multiplayer.own_id, {"lives": mp_lives})
	mp_lives = int(mine.get("lives", mp_lives))
	if mp_lives <= 0:
		_end_screen("Sconfitta PvP", "Hai perso tutte e 3 le vite.", false)
		return
	var duel_text := "Pareggio: nessuna vita persa."
	if bool(pvp_result.get("tie", false)) == false:
		duel_text = "Hai vinto il duello!" if str(pvp_result.get("winner", "")) == Multiplayer.own_id else "Hai perso il duello: ti resta %d❤." % mp_lives
	_msg(duel_text)
	await _round_won()


func _offer_endless() -> bool:
	var choice := [null]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(Style.title("Ante 8 completata"))
	v.add_child(Style.wrapped("Hai battuto tutti e 24 i round. Puoi terminare la partita o entrare nella modalità infinita: Ante 9, 10, 11… senza limite.", 17))
	var endless_btn := Style.big("Continua all'infinito", Style.CYAN, 21, 58)
	endless_btn.pressed.connect(func() -> void: choice[0] = true)
	v.add_child(endless_btn)
	var stop_btn := Style.big("Vinci e termina", Style.ORANGE, 20, 54)
	stop_btn.pressed.connect(func() -> void: choice[0] = false)
	v.add_child(stop_btn)
	overlay.show_content(v)
	while choice[0] == null:
		await get_tree().process_frame
	overlay.close()
	return bool(choice[0])


func _record_round_unlocks() -> void:
	_record("round_win")
	_record("round_32_finished") if gs.b == 31 else 0
	_record("win_round_2") if "2" in gs.round_win_types else 0
	_record("four_numbers_round") if gs.round_scale_condition_met else 0
	_record("two_numbers_round") if gs.round_two_numbers_condition_met else 0
	_record("even_only_win") if gs.round_even_only_condition_met else 0
	_record("six_nonwinning_bets") if gs.round_six_bet_nonwin else 0
	_record("single_slot_round") if not gs.round_violation_single_slot and gs.round_bet_types.size() == 1 else 0
	_record("one_spin_single_bet_round") if gs.round_spins == 1 and gs.round_bet_types.size() == 1 else 0
	_record("round_max10") if not gs.round_violation_max10 else 0
	_record("max5_fast_round") if not gs.round_violation_max5 and gs.round_spins < 7 else 0
	_record("heavy_bet_round") if gs.round_max_bet >= 450 else 0
	_record("narrow_round") if gs.round_bet_types.size() <= 3 else 0
	_record("full_wheel_round") if gs.round_bet_types.size() >= 8 else 0
	_record("three_losses_round_win") if gs.round_losses >= 3 else 0
	_record("five_losses_round") if gs.round_max_loss_streak >= 5 else 0
	_record("half_chips_round") if gs.chips * 2 >= gs.round_start_chips else 0
	_record("six_spins_round") if gs.round_spins >= 6 else 0
	_record("round_target_150") if gs.pts * 2 >= gs.target() * 3 else 0
	_record("boss_last_round_win") if gs.round_last_win_bonus else 0
	_record("bonus_last_round_win") if gs.round_last_win_bonus else 0
	_record("top_only_round") if gs.round_only_top else 0
	_record("comeback_round") if gs.round_comeback_ready else 0
	_record("win_after_under10") if gs.round_became_low else 0
	_record("ch12_wheel") if gs.counts().get("CH", 0) >= 12 and gs.b == 23 else 0
	_record("single_slot_ante_no_cons") if gs.b % 3 == 2 and gs.ante_single_slot and gs.ante_bet_types.size() == 1 and not gs.ante_had_consumable else 0
	_record("rounds_won_run_6") if (gs.b + 1) >= 6 else 0
	if gs.b % 3 == 1:
		_record("big_rounds")
	if gs.b % 3 == 2:
		gs.bosses_won_run += 1
		_record("boss_rounds_2")
		_record("boss_rounds_24")  # in realtà contatore permanente, il target è 24
		_record("boss_rounds_30")
		_record("boss_rounds_50")
		_record("boss_rounds_won_24")
		_record("boss_350") if gs.chips > 350 else 0
		_record("boss_under50") if gs.chips < 50 else 0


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
	_consume_unlock_notices()
	_show_next_unlock.call_deferred()


func _victory() -> void:
	var prev := SaveData.wheel_won(gs.wheel_id)
	SaveData.record_win(gs.wheel_id, gs.stake)
	SaveData.record_joker_event("run_wins")
	_consume_unlock_notices()
	SaveData.clear_run()
	confetti.burst(Vector2(size.x / 2.0, size.y * 0.5), 160)
	var text := "Hai battuto tutti e 24 i round."
	if gs.stake > prev and gs.stake + 1 < GameData.STAKES.size():
		text += "\nDifficoltà %s sbloccata!" % GameData.STAKES[gs.stake + 1]["n"]
	_end_screen("Hai vinto!", text, true)


func _end_screen(title: String, text: String, won: bool) -> void:
	pending_end = [title, text, won]
	if not pending_unlocks.is_empty():
		busy = false
		_show_next_unlock.call_deferred()
		return
	_show_pending_end()


func _show_pending_end() -> void:
	if pending_end.is_empty():
		return
	var data: Array = pending_end
	pending_end = []
	var title: String = data[0]
	var text: String = data[1]
	var won: bool = data[2]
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
	if r.get("pick", false):
		_pick_seal(i, str(r["seal"]))
		return
	if r["ok"]:
		gs.round_had_no_cons = false
		gs.ante_had_consumable = true
		record_joker_event("consumables_used")
	if r["msg"] != "":
		_msg(r["msg"])
	if r["ok"]:
		confetti.burst(Vector2(size.x / 2.0, size.y * 0.6), 30)
		SaveData.save_run(gs)
	_render()


func _pick_seal(cons_index: int, seal_id: String) -> void:
	var sd := GameData.seal(seal_id)
	var picker := SealPicker.new(gs.slots, gs.seals, sd["name"])
	picker.picked.connect(func(wheel_index: int) -> void:
		var result := gs.apply_hanafuda(cons_index, wheel_index)
		overlay.close()
		if result["msg"] != "":
			_msg(result["msg"])
		SaveData.save_run(gs)
		_render()
	)
	overlay.show_content(picker)


func _trigger_seal(index: int) -> void:
	if index < 0:
		return
	var seal_id := gs.seal_at(index)
	if seal_id == "":
		return
	match seal_id:
		"red":
			gs.pending_free_repeats += 1
			_msg("Sigillo Rosso: giro gratuito in arrivo!")
		"purple":
			gs.grant_random_consumable("arcana")
		"blue":
			gs.grant_random_consumable("briscola")
		"cyan":
			gs.grant_random_consumable("hanafuda")
		"gold":
				gs.add_round_money(5, "Sigillo Oro")
	# Mantiene visibile il nuovo consumabile e l'importo senza aspettare il prossimo render.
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
	Style.sfx("win", 1.0 + minf(float(win) / 2000.0, 0.2), -10.0)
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
	wheel.set_seals(gs.seals)
	var target := gs.target()
	var n := gs.slots.size()
	var c := gs.counts()
	var left := gs.chips if busy else gs.left()

	round_label.text = "%s · obiettivo %d" % [gs.round_name(), target]
	score_label.text = "%d punti" % gs.pts
	bar.animate_to(float(gs.pts) / target)
	stats_label.text = "%d chip · $%d" % [left, gs.money]
	if mp_active:
		if mp_mode == "pvp":
			stats_label.text += " · %d❤" % mp_lives
		elif _is_coop_boss():
			var shared := 0
			for id in Multiplayer.players:
				shared = maxi(shared, int(Multiplayer.players[id].get("boss_total", 0)))
			stats_label.text += " · Boss %d/%d" % [shared, gs.target() * 10]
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
		bb.visible = c[k] > 0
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
