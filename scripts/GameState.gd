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
	joker_slots = 4 if stake >= 4 else 5
	reroll = 0
	cnt = {}
	var w := GameData.wheel(wheel_id)
	for k in GameData.KEYS:
		cnt[k] = int(w["cnt"][k]) if w.has("cnt") else GameData.SEG[k]["n"]
	start_blind()


func start_blind() -> void:
	pts = 0
	chips = start + (50 if has_joker("bank") else 0)
	streak = 0
	bets = {}
	hist = []
	ban = ""
	boss = null
	if b % 3 == 2:
		boss = GameData.BOSSES.pick_random()
		if boss["id"] == "ban":
			ban = live_keys().pick_random()
	roll_top()
	build_wheel()


func has_joker(id: String) -> bool:
	return jokers.has(id)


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
	return roundi(GameData.BASE[b / 3] * GameData.MULT[b % 3] * f / 5.0) * 5


## Prezzo di negozio con l'effetto della difficoltà (la Nera costa +25%).
func price(base: int) -> int:
	return ceili(base * 1.25) if stake >= 3 else base


func round_name() -> String:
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


func build_wheel() -> void:
	var c := counts()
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


func roll_top() -> void:
	top = {}
	if boss != null and boss["id"] == "notop":
		return
	var keys: Array = live_keys()
	keys.shuffle()
	var m := _pick_top()
	top[keys[0]] = maxi(5, m) if has_joker("top5") else m


func _pick_top() -> int:
	var total := 0.0
	for w in GameData.TOP_WEIGHTS:
		total += w[1]
	var r := randf() * total
	for w in GameData.TOP_WEIGHTS:
		r -= w[1]
		if r < 0.0:
			return w[0]
	return 2


func roll_offers() -> void:
	var pool: Array = []
	for j in GameData.JOKERS:
		if not has_joker(j["id"]):
			pool.append(j)
	pool.shuffle()
	offer_jokers = pool.slice(0, 3)
	offer_segs = [GameData.KEYS.pick_random(), GameData.KEYS.pick_random()]
	var cp: Array = GameData.CONSUMABLES.map(func(c: Dictionary) -> String: return c["id"])
	cp.shuffle()
	offer_cons = cp.slice(0, 3)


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
	g.jokers = Array(d.get("jokers", []))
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
