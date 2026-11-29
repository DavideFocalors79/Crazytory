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
	return "Ante %d · %s — Difficoltà %s" % [b / 3 + 1, GameData.NAMES[b % 3], GameData.STAKES[st]["n"]]


## Difficoltà più alta vinta con questa ruota (-1 = nessuna).
static func wheel_won(wheel_id: String) -> int:
	var m: Dictionary = _read(META).get("won", {})
	return int(m.get(wheel_id, -1))


## Indice della difficoltà più alta giocabile: si sblocca vincendo la precedente.
static func unlocked_stake(wheel_id: String) -> int:
	return mini(wheel_won(wheel_id) + 1, GameData.STAKES.size() - 1)


static func record_win(wheel_id: String, stake: int) -> void:
	var meta := _read(META)
	var won: Dictionary = meta.get("won", {})
	won[wheel_id] = maxi(int(won.get(wheel_id, -1)), stake)
	meta["won"] = won
	_write(META, meta)
