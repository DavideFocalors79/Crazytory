class_name SaveData
extends RefCounted
## Salvataggio della partita in corso e progressi permanenti (difficoltà sbloccate).

const RUN := "user://run.json"
const META := "user://meta.json"


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}


static func _write(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


static func has_run() -> bool:
	return not _read(RUN).is_empty()


static func save_run(gs: GameState) -> void:
	_write(RUN, gs.to_dict())


static func load_run() -> GameState:
	var d := _read(RUN)
	return GameState.from_dict(d) if not d.is_empty() else null


static func clear_run() -> void:
	if FileAccess.file_exists(RUN):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN))


static func run_summary() -> String:
	var d := _read(RUN)
	if d.is_empty():
		return ""
	var b := int(d.get("b", 0))
	var st := clampi(int(d.get("stake", 0)), 0, GameData.STAKES.size() - 1)
	var ante_total := "/∞" if bool(d.get("endless", false)) else "/8"
	return "Ante %d%s · %s — Difficoltà %s" % [b / 3 + 1, ante_total, GameData.NAMES[b % 3], GameData.STAKES[st]["n"]]


## Difficoltà più alta vinta con questa ruota (-1 = nessuna).
static func wheel_won(wheel_id: String) -> int:
	var m: Dictionary = _read(META).get("won", {})
	return int(m.get(wheel_id, -1))


static func has_completed_any_run() -> bool:
	var won: Dictionary = _read(META).get("won", {})
	for wheel in won:
		if int(won[wheel]) >= 0:
			return true
	return false


static func is_wheel_unlocked(wheel: Dictionary) -> bool:
	var requirement := str(wheel.get("unlock", ""))
	match requirement:
		"":
			return true
		"win_any":
			return has_completed_any_run()
		_:
			var unlocked: Array = _read(META).get("unlocked_wheels", [])
			return unlocked.has(wheel["id"])


static func check_wheel_unlocks(wheel_id: String, counts: Dictionary) -> Array[String]:
	if wheel_id != "normal":
		return []
	var meta := _read(META)
	var unlocked: Array = meta.get("unlocked_wheels", [])
	var newly: Array[String] = []
	if int(counts.get("CH", 0)) >= 6 and not unlocked.has("hunt"):
		unlocked.append("hunt")
		newly.append("hunt")
	if int(counts.get("CF", 0)) >= 10 and not unlocked.has("flip"):
		unlocked.append("flip")
		newly.append("flip")
	meta["unlocked_wheels"] = unlocked
	_write(META, meta)
	return newly


## Indice della difficoltà più alta giocabile: si sblocca vincendo la precedente.
static func unlocked_stake(wheel_id: String) -> int:
	var wheel := GameData.wheel(wheel_id)
	if not is_wheel_unlocked(wheel):
		return -1
	return mini(wheel_won(wheel_id) + 1, GameData.STAKES.size() - 1)


static func record_win(wheel_id: String, stake: int) -> void:
	var meta := _read(META)
	var won: Dictionary = meta.get("won", {})
	won[wheel_id] = maxi(int(won.get(wheel_id, -1)), stake)
	meta["won"] = won
	_write(META, meta)


## I jolly senza campo `unlock` sono sempre disponibili. Per un jolly con unlock:
## {"event":"spins","target":100,"hint":"Gira la ruota 100 volte."}
static func is_joker_unlocked(j: Dictionary) -> bool:
	if not j.has("unlock"):
		return true
	var unlocked: Array = _read(META).get("unlocked_jokers", [])
	return unlocked.has(j["id"])


static func joker_progress(j: Dictionary) -> int:
	if not j.has("unlock"):
		return 0
	var all: Dictionary = _read(META).get("joker_progress", {})
	return mini(int(all.get(j["id"], 0)), int(j["unlock"]["target"]))


## Aggiunge progresso agli sblocchi attivi e restituisce gli ID appena sbloccati.
## Esempio futuro: SaveData.record_joker_event("spins")
static func record_joker_event(event: String, amount: int = 1) -> Array[String]:
	var meta := _read(META)
	var all: Dictionary = meta.get("joker_progress", {})
	var unlocked: Array = meta.get("unlocked_jokers", [])
	var notices: Array = meta.get("unlock_notices", [])
	var newly: Array[String] = []
	for j in GameData.all_jokers():
		if not j.has("unlock"):
			continue
		var id: String = j["id"]
		var req: Dictionary = j["unlock"]
		if unlocked.has(id) or str(req.get("event", "")) != event:
			continue
		var target := maxi(1, int(req.get("target", 1)))
		var value := mini(target, int(all.get(id, 0)) + amount)
		all[id] = value
		if value >= target:
			unlocked.append(id)
			newly.append(id)
			notices.append(id)
	meta["joker_progress"] = all
	meta["unlocked_jokers"] = unlocked
	meta["unlock_notices"] = notices
	_write(META, meta)
	return newly


static func consume_unlock_notices() -> Array[String]:
	var meta := _read(META)
	var raw: Array = meta.get("unlock_notices", [])
	var out: Array[String] = []
	for id in raw:
		if not out.has(str(id)):
			out.append(str(id))
	meta["unlock_notices"] = []
	_write(META, meta)
	return out


static func unlock_notices() -> Array[String]:
	var raw: Array = _read(META).get("unlock_notices", [])
	var out: Array[String] = []
	for id in raw:
		if not out.has(str(id)):
			out.append(str(id))
	return out


static func dismiss_unlock_notice(id: String) -> void:
	var meta := _read(META)
	var notices: Array = meta.get("unlock_notices", [])
	notices.erase(id)
	meta["unlock_notices"] = notices
	_write(META, meta)
