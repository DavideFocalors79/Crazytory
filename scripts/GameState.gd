class_name GameState
extends RefCounted
## Stato e regole della run. Nessuna UI qui dentro: così è facile estenderlo e salvarlo.

var wheel_id := "normal"
var stake := 0
var phase := "blind"  # "blind" = round in corso, "shop" = negozio dopo un round vinto

var b := 0
var pts := 0
var chips := GameData.START
var start := GameData.START
var bets: Dictionary = {}
var hist: Array = []
var last: Dictionary = {}
var chip := 10
var money := 4
var jokers: Array = []
var joker_slots := 5
var streak := 0
var slots: Array = []
var cnt: Dictionary = {}
var boss = null
var ban := ""
var reroll := 0
var offer_jokers: Array = []
var offer_segs: Array = []
var top: Dictionary = {}

# consumabili (3 slot condivisi), livelli dei segmenti, arcano attivo e offerte del negozio
var consumables: Array = []
var levels: Dictionary = {}
var forced := ""
var offer_cons: Array = []
var boss_reward := ""
## Sigilli applicati agli spicchi fisici: {"indice": "red"}
var seals: Dictionary = {}
var endless := false

# Tracker run/round usati dai jolly e dagli unlock
var round_spins := 0
var round_losses := 0
var round_loss_streak := 0
var round_max_loss_streak := 0
var round_bet_types: Dictionary = {}
var round_win_types: Dictionary = {}
var round_bonus_types: Dictionary = {}
var run_win_types: Dictionary = {}
var run_bonus_types: Dictionary = {}
var run_bonus_wins := 0
var numeric_win_streak := 0
var big_win_streak := 0
var loss_streak := 0
var consecutive_bonus_wins := 0
var number_hunt_bonus := 0.0
var bosses_won_run := 0
var round_start_chips := 500
var round_hit_unbet_spin := false
var round_became_low := false
var round_comeback_ready := false
var round_only_top := true
var round_last_win_bonus := false
var round_had_no_cons := true
var round_max_bet := 0
var round_max_bet_key := ""
var round_violation_single_slot := false
var round_violation_max10 := false
var round_violation_max5 := false
var spin_was_started_low := false
var emergency_used := false
var loan_used := false
var loan_round := -1
var double_jackpot_used := false
var violet_break_checked := false
var inactive_joker := ""
var maintenance_uses := 0
var lucky_slices: Array = []
var pending_free_repeats := 0
var next_reroll_free := false
var shop_buys_this_visit := 0
var purchases_since_free_joker := 0
var next_vip_free := false
var last_unbet_result := ""
var all_top_modes := false
var cycles_repeats := 0
var ignore_next_boss := false
var round_scale_condition_met := false
var round_two_numbers_condition_met := false
var round_even_only_condition_met := false
var round_six_bet_nonwin := false
var round_cashout_rows: Array = []
var ante_single_slot := true
var ante_had_consumable := false
var ante_bet_types: Dictionary = {}


func new_run(wheel: String = "normal", stake_level: int = 0) -> void:
	wheel_id = wheel
	stake = stake_level
	phase = "blind"
	b = 0
	start = GameData.START - (100 if stake >= 2 else 0)
	chips = start
	last = {}
	chip = 10
	money = 4
	jokers = []
	consumables = []
	levels = {}
	forced = ""
	offer_cons = []
	boss_reward = ""
	seals = {}
	endless = false
	round_spins = 0
	round_losses = 0
	round_loss_streak = 0
	round_max_loss_streak = 0
	round_bet_types = {}
	round_win_types = {}
	round_bonus_types = {}
	run_win_types = {}
	run_bonus_types = {}
	run_bonus_wins = 0
	numeric_win_streak = 0
	big_win_streak = 0
	loss_streak = 0
	consecutive_bonus_wins = 0
	number_hunt_bonus = 0.0
	bosses_won_run = 0
	round_became_low = false
	round_comeback_ready = false
	round_only_top = true
	round_last_win_bonus = false
	round_had_no_cons = true
	spin_was_started_low = false
	emergency_used = false
	loan_used = false
	loan_round = -1
	double_jackpot_used = false
	violet_break_checked = false
	inactive_joker = ""
	maintenance_uses = 0
	lucky_slices = []
	pending_free_repeats = 0
	cycles_repeats = 0
	round_scale_condition_met = false
	round_two_numbers_condition_met = false
	round_even_only_condition_met = false
	round_six_bet_nonwin = false
	round_cashout_rows = []
	next_reroll_free = false
	shop_buys_this_visit = 0
	purchases_since_free_joker = 0
	next_vip_free = false
	joker_slots = 4 if stake >= 4 else 5
	reroll = 0
	cnt = {}
	var w := GameData.wheel(wheel_id)
	for k in GameData.KEYS:
		cnt[k] = int(w["cnt"].get(k, GameData.SEG[k]["n"])) if w.has("cnt") else GameData.SEG[k]["n"]
	start_blind()


func start_blind() -> void:
	if b % 3 == 0:
		ante_single_slot = true
		ante_had_consumable = false
		ante_bet_types = {}
	pts = 0
	chips = start
	round_start_chips = chips
	round_spins = 0
	round_losses = 0
	round_loss_streak = 0
	round_max_loss_streak = 0
	round_bet_types = {}
	round_win_types = {}
	round_bonus_types = {}
	round_became_low = false
	round_comeback_ready = false
	round_only_top = true
	round_last_win_bonus = false
	round_had_no_cons = true
	round_max_bet = 0
	round_max_bet_key = ""
	round_violation_single_slot = false
	round_violation_max10 = false
	round_violation_max5 = false
	emergency_used = false
	double_jackpot_used = false
	violet_break_checked = false
	lucky_slices = []
	pending_free_repeats = 0
	shop_buys_this_visit = 0
	if has_joker("boss_debt") and b % 3 == 2:
		chips += 100
		round_start_chips = chips
	# Usura: un jolly casuale resta inattivo per tutto il round, ogni terzo round.
	inactive_joker = ""
	if has_joker("wear") and (b + 1) % 3 == 0 and jokers.size() > 1:
		var candidates: Array = jokers.duplicate()
		candidates.erase("wear")
		inactive_joker = candidates.pick_random() if not candidates.is_empty() else ""
	streak = 0
	bets = {}
	hist = []
	ban = ""
	boss = null
	if b % 3 == 2:
		boss = GameData.BOSSES.pick_random()
		if boss["id"] == "ban":
			ban = live_keys().pick_random()
		if ignore_next_boss:
			boss = null
			ban = ""
			ignore_next_boss = false
	roll_top()
	build_wheel()
	roll_lucky_slices()


func joker_active(id: String) -> bool:
	return has_joker(id) and inactive_joker != id


func has_joker(id: String) -> bool:
	return jokers.has(id) and inactive_joker != id


func tot() -> int:
	var s := 0
	for v in bets.values():
		s += int(v)
	return s


func left() -> int:
	return chips - tot()


func target() -> int:
	var f := 1.0
	if stake >= 1:
		f += 0.15
	if stake >= 5:
		f += 0.15
	var ante := b / 3
	var base: float
	if ante < GameData.BASE.size():
		base = float(GameData.BASE[ante])
	else:
		# Dall'Ante 9 in poi: 30% in più a ogni ante successiva.
		base = float(GameData.BASE[-1]) * pow(1.3, ante - (GameData.BASE.size() - 1))
	var out: float = base * GameData.MULT[b % 3] * f
	if joker_active("flash_loan") and loan_used and b > loan_round:
		out *= 1.15
	if joker_active("boss_debt") and b % 3 == 2:
		out *= 1.15
	return roundi(out / 5.0) * 5


## Prezzo di negozio con l'effetto della difficoltà (la Nera costa +25%).
func price(base: int) -> int:
	return ceili(base * 1.25) if stake >= 3 else base


func round_name() -> String:
	if endless:
		return "Ante %d/∞ · %s (#%d)" % [b / 3 + 1, GameData.NAMES[b % 3], b + 1]
	return "Ante %d/8 · %s (%d/24)" % [b / 3 + 1, GameData.NAMES[b % 3], b + 1]


func counts() -> Dictionary:
	var c := cnt.duplicate()
	if has_joker("tilt"):
		c["5"] += 3
		c["10"] += 2
	return c


## Segmenti presenti sulla ruota (alcune ruote ne hanno a zero spicchi).
func live_keys() -> Array:
	var c := counts()
	return GameData.KEYS.filter(func(k: String) -> bool: return c[k] > 0)


func can_offer_segment(k: String) -> bool:
	if k == "21":
		return wheel_id == "twentyone"
	if wheel_id == "twentyone" and GameData.is_bonus(k):
		return false
	return true


func build_wheel() -> void:
	var c := counts()
	# L'ordine è scelto una sola volta a inizio run. I sigilli sono legati
	# all'indice fisico e non devono spostarsi tra un round e l'altro.
	if not slots.is_empty():
		_sync_wheel_counts(c)
		return
	var nums: Array = []
	var bon: Array = []
	for k in GameData.KEYS:
		for i in int(c[k]):
			(bon if GameData.is_bonus(k) else nums).append(k)
	nums.shuffle()
	bon.shuffle()
	var total := nums.size() + bon.size()
	# i bonus vengono distribuiti in modo uniforme lungo la ruota
	var pos := {}
	for i in bon.size():
		pos[floori((i + 0.5) * total / bon.size())] = true
	var a := 0
	var bi := 0
	slots = []
	for i in total:
		if pos.has(i):
			slots.append(bon[bi])
			bi += 1
		else:
			slots.append(nums[a])
			a += 1


func _sync_wheel_counts(target: Dictionary) -> void:
	var actual := {}
	for k in slots:
		actual[k] = int(actual.get(k, 0)) + 1
	# Quando un effetto aggiunge spicchi, li appende in fondo. Se vengono tolti,
	# togliamo da destra: gli indici precedenti (e i loro sigilli) restano fermi.
	for k in GameData.KEYS:
		var missing := int(target[k]) - int(actual.get(k, 0))
		for i in maxi(0, missing):
			slots.append(k)
	for k in GameData.KEYS:
		var extra := int(actual.get(k, 0)) - int(target[k])
		var i := slots.size() - 1
		while extra > 0 and i >= 0:
			if slots[i] == k:
				slots.remove_at(i)
				seals.erase(str(i))
				extra -= 1
			i -= 1
	SaveData.check_wheel_unlocks(wheel_id, counts())


func roll_top() -> void:
	top = {}
	if boss != null and boss["id"] == "notop":
		return
	var keys: Array = live_keys()
	if has_joker("compass") and last_unbet_result != "":
		var filtered: Array = keys.filter(func(k): return k != last_unbet_result)
		if not filtered.is_empty():
			keys = filtered
	keys.shuffle()
	var m := _pick_top()
	if joker_active("rising_fortune"):
		m += 5
	top[keys[0]] = maxi(5, m) if has_joker("top5") else m
	last_unbet_result = ""


func roll_lucky_slices() -> void:
	lucky_slices = []
	if not joker_active("lucky_slice_plus"):
		return
	var keys := live_keys()
	keys.shuffle()
	lucky_slices = keys.slice(0, 2)


func _pick_top() -> int:
	var total := 0.0
	for w in GameData.TOP_WEIGHTS:
		var weight: float = w[1]
		if has_joker("jackpot_risk") and (w[0] == 2 or w[0] == 3):
			weight *= 4.0
		if has_joker("silver_hack") and w[0] >= 100:
			weight *= 0.25
		total += weight
	var r := randf() * total
	for w in GameData.TOP_WEIGHTS:
		var weight: float = w[1]
		if has_joker("jackpot_risk") and (w[0] == 2 or w[0] == 3):
			weight *= 4.0
		if has_joker("silver_hack") and w[0] >= 100:
			weight *= 0.25
		r -= weight
		if r < 0.0:
			return w[0]
	return 2


func roll_offers() -> void:
	var pool: Array = []
	for j in GameData.all_jokers():
		if SaveData.is_joker_unlocked(j) and j["id"] not in jokers and _joker_available(j["id"]):
			pool.append(j)
	pool.shuffle()
	offer_jokers = pool.slice(0, 3)
	var valid_segs: Array = live_keys()
	# Il 21 non può uscire o essere acquistato su altre ruote; i bonus non
	# possono essere introdotti nella Ruota Ventuno.
	valid_segs = valid_segs.filter(func(k: String) -> bool:
		return (k != "21" or wheel_id == "twentyone") and (wheel_id != "twentyone" or not GameData.is_bonus(k)))
	valid_segs.shuffle()
	offer_segs = [valid_segs[0], valid_segs[1]] if valid_segs.size() > 1 else valid_segs.duplicate()
	var standard: Array = GameData.CONSUMABLES.filter(func(c: Dictionary) -> bool: return c["kind"] != "hanafuda").map(func(c: Dictionary) -> String: return c["id"])
	standard.shuffle()
	offer_cons = standard.slice(0, 2)
	if randf() < 0.35:
		var hana: Array = GameData.CONSUMABLES.filter(func(c: Dictionary) -> bool: return c["kind"] == "hanafuda").map(func(c: Dictionary) -> String: return c["id"])
		hana.shuffle()
		offer_cons.append(hana[0])
	else:
		offer_cons.append_array(standard.slice(2, 3))


func _joker_available(id: String) -> bool:
	# Carota compare solo dopo che Carota Viola si è deteriorata nella stessa partita.
	if id == "carrot":
		return violet_break_checked
	return true


func random_consumable() -> String:
	return GameData.CONSUMABLES.pick_random()["id"]


# ---------------------------------------------------------------- consumabili e livelli

func level(k: String) -> int:
	return int(levels.get(k, 0))


## Pagamento di un numero con livello (il 5 al livello 1 paga 5,5:1).
func number_pay(k: String) -> float:
	var base := 2.0 if (k == "1" and has_joker("coin")) else float(GameData.SEG[k]["m"])
	return base + GameData.NUMBER_LEVEL * level(k)


## Moltiplicatore del livello sul risultato di un bonus (+15% per livello).
func bonus_level_mult(k: String) -> float:
	return 1.0 + GameData.BONUS_LEVEL * level(k)


func free_cons_slots() -> int:
	return GameData.MAX_CONS - consumables.size()


func add_consumable(id: String) -> bool:
	if free_cons_slots() <= 0:
		return false
	consumables.append(id)
	return true


func cons_sell_value(id: String) -> int:
	return GameData.cons(id)["p"] >> 1


func sell_consumable(i: int) -> void:
	if i < 0 or i >= consumables.size():
		return
	money += cons_sell_value(consumables[i])
	consumables.remove_at(i)


## Usa il consumabile nello slot i. Ritorna {"ok": bool, "msg": String}.
func use_consumable(i: int) -> Dictionary:
	if i < 0 or i >= consumables.size():
		return {"ok": false, "msg": ""}
	var c := GameData.cons(consumables[i])
	if c["kind"] == "hanafuda":
		return {"ok": false, "pick": true, "slot": i, "seal": c["seal"], "msg": "Scegli uno spicchio per %s." % c["n"]}
	var k: String = c["target"]
	var nm := GameData.display_name(k)
	if c["kind"] == "arcana":
		if forced != "":
			return {"ok": false, "msg": "C'è già un Arcano attivo: usa prima quello."}
		if int(counts()[k]) <= 0:
			return {"ok": false, "msg": "Sulla ruota non c'è nessuno spicchio %s." % nm}
		forced = k
		consumables.remove_at(i)
		return {"ok": true, "msg": "%s: il prossimo giro si fermerà su %s!" % [c["n"], nm]}
	levels[k] = level(k) + 1
	consumables.remove_at(i)
	return {"ok": true, "msg": "%s: %s sale al livello %d!" % [c["n"], nm, level(k)]}


func apply_hanafuda(i: int, wheel_index: int) -> Dictionary:
	if i < 0 or i >= consumables.size() or wheel_index < 0 or wheel_index >= slots.size():
		return {"ok": false, "msg": ""}
	var c := GameData.cons(consumables[i])
	if c["kind"] != "hanafuda":
		return {"ok": false, "msg": ""}
	var seal_id: String = c["seal"]
	seals[str(wheel_index)] = seal_id
	consumables.remove_at(i)
	return {"ok": true, "msg": "%s applicato allo spicchio %d (%s)." % [GameData.seal(seal_id)["name"], wheel_index + 1, GameData.display_name(slots[wheel_index])]}


func seal_at(index: int) -> String:
	return str(seals.get(str(index), ""))


func grant_random_consumable(kind: String = "") -> bool:
	if free_cons_slots() <= 0:
		return false
	var pool: Array = GameData.CONSUMABLES
	if kind == "arcana":
		pool = pool.filter(func(c: Dictionary) -> bool: return c["kind"] == "arcana")
	elif kind == "briscola":
		pool = pool.filter(func(c: Dictionary) -> bool: return c["kind"] == "ace" or c["kind"] == "three")
	elif kind == "hanafuda":
		pool = pool.filter(func(c: Dictionary) -> bool: return c["kind"] == "hanafuda")
	add_consumable(pool.pick_random()["id"])
	return true


func add_round_money(amount: int, source: String) -> void:
	if amount <= 0 or source == "":
		return
	money += amount
	# Una riga per fonte nel riepilogo: Mancia 3 volte diventa "Mancia $3",
	# non tre righe da $1.
	for row in round_cashout_rows:
		if row["n"] == source:
			row["v"] = int(row["v"]) + amount
			return
	round_cashout_rows.append({"n": source, "v": amount})


## Ritorna un messaggio d'errore, oppure "" se la puntata è stata piazzata.
func add_bet(k: String) -> String:
	var lf := left()
	if lf <= 0:
		return "Chip finiti."
	if ban == k:
		return "Casella bloccata dal boss."
	var cap := 1000000000
	if boss != null and boss["id"] == "cap":
		cap = 60
	if tot() >= cap:
		return "Boss: puntata massima 60 chip."
	var a := mini(mini(chip, lf), cap - tot())
	bets[k] = int(bets.get(k, 0)) + a
	hist.append([k, a])
	return ""


func undo() -> void:
	if hist.is_empty():
		return
	var h: Array = hist.pop_back()
	bets[h[0]] -= h[1]
	if bets[h[0]] == 0:
		bets.erase(h[0])


func clear_bets() -> void:
	bets = {}
	hist = []


func repeat_bets() -> String:
	var sum := 0
	for v in last.values():
		sum += int(v)
	if sum == 0:
		return ""
	if sum > chips:
		return "Non hai chip per ripetere."
	bets = last.duplicate()
	bets.erase(ban)
	if boss != null and boss["id"] == "cap" and tot() > 60:
		bets = {}
		return "Boss: puntata massima 60 chip."
	hist = []
	for k in bets:
		hist.append([k, bets[k]])
	return ""


## Bonus percentuale dei jolly sulle vincite (1.0 = nessun bonus).
func win_bonus() -> float:
	var jm := 1.0
	if has_joker("hat"):
		jm += 0.25
	if has_joker("hot"):
		jm += 0.1 * (streak - 1)
	if has_joker("wide") and bets.size() >= 3:
		jm += 0.3
	if has_joker("focus") and bets.size() == 1:
		jm += 0.5
	return jm


func sell_value(id: String) -> int:
	return GameData.joker(id)["p"] >> 1


# ---------------------------------------------------------------- salvataggio

func to_dict() -> Dictionary:
	var oj: Array = []
	for j in offer_jokers:
		oj.append(j["id"])
	return {
		"wheel": wheel_id, "stake": stake, "phase": phase, "b": b, "pts": pts, "chips": chips, "start": start,
		"last": last, "chip": chip, "money": money, "jokers": jokers, "joker_slots": joker_slots,
		"streak": streak, "slots": slots, "cnt": cnt, "boss": boss["id"] if boss != null else "", "ban": ban,
		"reroll": reroll, "offer_jokers": oj, "offer_segs": offer_segs, "top": top,
		"cons": consumables, "levels": levels, "forced": forced, "offer_cons": offer_cons, "boss_reward": boss_reward,
		"seals": seals, "endless": endless,
		"tracker": {
			"round_spins": round_spins, "round_losses": round_losses, "round_loss_streak": round_loss_streak,
			"round_max_loss_streak": round_max_loss_streak, "round_bet_types": round_bet_types,
			"round_win_types": round_win_types, "round_bonus_types": round_bonus_types,
			"run_win_types": run_win_types, "run_bonus_types": run_bonus_types,
			"run_bonus_wins": run_bonus_wins, "numeric_win_streak": numeric_win_streak,
			"big_win_streak": big_win_streak, "loss_streak": loss_streak, "consecutive_bonus_wins": consecutive_bonus_wins,
			"number_hunt_bonus": number_hunt_bonus, "bosses_won_run": bosses_won_run, "round_start_chips": round_start_chips,
			"round_became_low": round_became_low, "round_comeback_ready": round_comeback_ready,
			"round_only_top": round_only_top, "round_last_win_bonus": round_last_win_bonus,
			"round_had_no_cons": round_had_no_cons, "round_max_bet": round_max_bet, "round_max_bet_key": round_max_bet_key,
			"round_violation_single_slot": round_violation_single_slot, "round_violation_max10": round_violation_max10,
			"round_violation_max5": round_violation_max5, "spin_was_started_low": spin_was_started_low,
			"emergency_used": emergency_used, "loan_used": loan_used, "double_jackpot_used": double_jackpot_used,
			"loan_round": loan_round,
			"violet_break_checked": violet_break_checked, "inactive_joker": inactive_joker, "maintenance_uses": maintenance_uses,
			"lucky_slices": lucky_slices, "pending_free_repeats": pending_free_repeats,
			"cycles_repeats": cycles_repeats,
			"round_scale_condition_met": round_scale_condition_met,
			"round_two_numbers_condition_met": round_two_numbers_condition_met,
			"round_even_only_condition_met": round_even_only_condition_met,
			"round_six_bet_nonwin": round_six_bet_nonwin,
			"round_cashout_rows": round_cashout_rows,
			"ante_single_slot": ante_single_slot, "ante_had_consumable": ante_had_consumable,
			"ante_bet_types": ante_bet_types,
			"next_reroll_free": next_reroll_free, "shop_buys_this_visit": shop_buys_this_visit,
			"purchases_since_free_joker": purchases_since_free_joker, "last_unbet_result": last_unbet_result,
					"next_vip_free": next_vip_free, "ignore_next_boss": ignore_next_boss,
		},
	}


static func from_dict(d: Dictionary) -> GameState:
	var g := GameState.new()
	g.wheel_id = str(d.get("wheel", "normal"))
	g.stake = int(d.get("stake", 0))
	g.phase = str(d.get("phase", "blind"))
	g.b = int(d.get("b", 0))
	g.pts = int(d.get("pts", 0))
	g.chips = int(d.get("chips", GameData.START))
	g.start = int(d.get("start", GameData.START))
	g.chip = int(d.get("chip", 10))
	g.money = int(d.get("money", 4))
	g.joker_slots = int(d.get("joker_slots", 5))
	g.streak = int(d.get("streak", 0))
	g.reroll = int(d.get("reroll", 0))
	g.ban = str(d.get("ban", ""))
	g.jokers = Array(d.get("jokers", [])).filter(func(id) -> bool: return not GameData.joker(str(id)).is_empty())
	g.slots = Array(d.get("slots", []))
	g.offer_segs = Array(d.get("offer_segs", []))
	g.last = _ints(d.get("last", {}))
	g.cnt = _ints(d.get("cnt", {}))
	g.top = _ints(d.get("top", {}))
	g.consumables = Array(d.get("cons", []))
	g.levels = _ints(d.get("levels", {}))
	g.forced = str(d.get("forced", ""))
	g.offer_cons = Array(d.get("offer_cons", []))
	g.boss_reward = str(d.get("boss_reward", ""))
	g.seals = _string_map(d.get("seals", {}))
	g.endless = bool(d.get("endless", false))
	var t: Dictionary = d.get("tracker", {})
	g.round_spins = int(t.get("round_spins", 0))
	g.round_losses = int(t.get("round_losses", 0))
	g.round_loss_streak = int(t.get("round_loss_streak", 0))
	g.round_max_loss_streak = int(t.get("round_max_loss_streak", 0))
	g.round_bet_types = _ints(t.get("round_bet_types", {}))
	g.round_win_types = _ints(t.get("round_win_types", {}))
	g.round_bonus_types = _ints(t.get("round_bonus_types", {}))
	g.run_win_types = _ints(t.get("run_win_types", {}))
	g.run_bonus_types = _ints(t.get("run_bonus_types", {}))
	g.run_bonus_wins = int(t.get("run_bonus_wins", 0))
	g.numeric_win_streak = int(t.get("numeric_win_streak", 0))
	g.big_win_streak = int(t.get("big_win_streak", 0))
	g.loss_streak = int(t.get("loss_streak", 0))
	g.consecutive_bonus_wins = int(t.get("consecutive_bonus_wins", 0))
	g.number_hunt_bonus = float(t.get("number_hunt_bonus", 0.0))
	g.bosses_won_run = int(t.get("bosses_won_run", 0))
	g.round_start_chips = int(t.get("round_start_chips", g.start))
	g.round_became_low = bool(t.get("round_became_low", false))
	g.round_comeback_ready = bool(t.get("round_comeback_ready", false))
	g.round_only_top = bool(t.get("round_only_top", true))
	g.round_last_win_bonus = bool(t.get("round_last_win_bonus", false))
	g.round_had_no_cons = bool(t.get("round_had_no_cons", true))
	g.round_max_bet = int(t.get("round_max_bet", 0))
	g.round_max_bet_key = str(t.get("round_max_bet_key", ""))
	g.round_violation_single_slot = bool(t.get("round_violation_single_slot", false))
	g.round_violation_max10 = bool(t.get("round_violation_max10", false))
	g.round_violation_max5 = bool(t.get("round_violation_max5", false))
	g.spin_was_started_low = bool(t.get("spin_was_started_low", false))
	g.emergency_used = bool(t.get("emergency_used", false))
	g.loan_used = bool(t.get("loan_used", false))
	g.loan_round = int(t.get("loan_round", -1))
	g.double_jackpot_used = bool(t.get("double_jackpot_used", false))
	g.violet_break_checked = bool(t.get("violet_break_checked", false))
	g.inactive_joker = str(t.get("inactive_joker", ""))
	g.maintenance_uses = int(t.get("maintenance_uses", 0))
	g.lucky_slices = Array(t.get("lucky_slices", []))
	g.pending_free_repeats = int(t.get("pending_free_repeats", 0))
	g.cycles_repeats = int(t.get("cycles_repeats", 0))
	g.round_scale_condition_met = bool(t.get("round_scale_condition_met", false))
	g.round_two_numbers_condition_met = bool(t.get("round_two_numbers_condition_met", false))
	g.round_even_only_condition_met = bool(t.get("round_even_only_condition_met", false))
	g.round_six_bet_nonwin = bool(t.get("round_six_bet_nonwin", false))
	g.round_cashout_rows = Array(t.get("round_cashout_rows", []))
	g.ante_single_slot = bool(t.get("ante_single_slot", true))
	g.ante_had_consumable = bool(t.get("ante_had_consumable", false))
	g.ante_bet_types = _ints(t.get("ante_bet_types", {}))
	g.next_reroll_free = bool(t.get("next_reroll_free", false))
	g.shop_buys_this_visit = int(t.get("shop_buys_this_visit", 0))
	g.purchases_since_free_joker = int(t.get("purchases_since_free_joker", 0))
	g.next_vip_free = bool(t.get("next_vip_free", false))
	g.ignore_next_boss = bool(t.get("ignore_next_boss", false))
	g.last_unbet_result = str(t.get("last_unbet_result", ""))
	for id in d.get("offer_jokers", []):
		var j := GameData.joker(str(id))
		if not j.is_empty():
			g.offer_jokers.append(j)
	var bid := str(d.get("boss", ""))
	for bb in GameData.BOSSES:
		if bb["id"] == bid:
			g.boss = bb
	return g


static func _ints(src: Dictionary) -> Dictionary:
	var out := {}
	for k in src:
		out[str(k)] = int(src[k])
	return out


static func _string_map(src: Dictionary) -> Dictionary:
	var out := {}
	for k in src:
		out[str(k)] = str(src[k])
	return out
