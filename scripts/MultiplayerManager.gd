extends Node
## WebRTC/P2P multiplayer. Solo Web: l'host mantiene lo stato; il signaling server
## smette di essere coinvolto dopo che i peer si sono connessi.

signal lobby_changed
signal connected
signal disconnected(reason: String)
signal game_started
signal error(reason: String)
signal pvp_round_resolved(result: Dictionary)
signal coop_boss_open(result: Dictionary)
signal coop_boss_complete(result: Dictionary)
signal match_finished(result: Dictionary)

const DEFAULT_SIGNALING := "peerjs-cloud"
const SETTINGS := "user://multiplayer.cfg"

var signaling_url := DEFAULT_SIGNALING
var bridge_ready := false
var room_code := ""
var own_id := ""
var host_id := ""
var is_host := false
var mode := "pvp"
var difficulty := 0
var player_name := "Giocatore"
var players: Dictionary = {}
var active := false
var started := false
var pvp_round_results: Dictionary = {}
var boss_waiting: Dictionary = {}
var boss_damage: Dictionary = {}
var connect_started_msec := 0


func _ready() -> void:
	_load_settings()
	if OS.has_feature("web"):
		# I file .js non sono inclusi in ogni preset/PCK. Il sorgente uguale in
		# .txt è una risorsa Godot esportabile, e viene valutato nel browser.
		var source := FileAccess.get_file_as_string("res://web/webrtc_bridge.txt")
		if source.is_empty():
			JavaScriptBridge.eval("console.error('crazyP2P bridge resource missing')")
			return
		JavaScriptBridge.eval(source)
		bridge_ready = true
		set_process(true)
	else:
		set_process(false)


func supported() -> bool:
	return OS.has_feature("web") and bridge_ready


func set_signaling(url: String) -> void:
	signaling_url = url.strip_edges()
	_save_settings()


func create_room(p_mode: String, p_difficulty: int, name: String, wheel: String) -> void:
	if not supported():
		error.emit("Il P2P WebRTC è disponibile nel build Web.")
		return
	mode = "coop" if p_mode == "coop" else "pvp"
	difficulty = clampi(p_difficulty, 0, GameData.STAKES.size() - 1)
	player_name = name.strip_edges()
	if player_name == "":
		player_name = "Host"
	active = true
	connect_started_msec = Time.get_ticks_msec()
	started = false
	players = {}
	save_wheel(wheel)
	_eval_call("create", [signaling_url, player_name, mode, difficulty])


func join_room(code: String, name: String, wheel: String) -> void:
	if not supported():
		error.emit("Il P2P WebRTC è disponibile nel build Web.")
		return
	player_name = name.strip_edges()
	if player_name == "":
		player_name = "Giocatore"
	active = true
	connect_started_msec = Time.get_ticks_msec()
	started = false
	players = {}
	save_wheel(wheel)
	_eval_call("join", [signaling_url, code.to_upper(), player_name])


func leave() -> void:
	if supported():
		JavaScriptBridge.eval("window.crazyP2P && crazyP2P.close();")
	active = false
	started = false
	room_code = ""
	own_id = ""
	host_id = ""
	is_host = false
	players = {}
	lobby_changed.emit()


func set_ready(ready: bool) -> void:
	send_host({"type": "ready", "ready": ready})


func set_wheel(wheel: String) -> void:
	send_host({"type": "wheel", "wheel": wheel})


func send_host(message: Dictionary) -> void:
	message["sender"] = own_id
	send_to(host_id if not is_host else own_id, message)


func broadcast_state() -> void:
	if is_host:
		_broadcast({"type": "lobby", "mode": mode, "difficulty": difficulty, "players": players})


func start_game() -> void:
	if not is_host or players.size() < 2:
		return
	for id in players:
		if not bool(players[id].get("ready", false)):
			error.emit("Tutti i giocatori devono essere pronti.")
			return
	started = true
	var seed := int(Time.get_unix_time_from_system()) ^ int(hash(room_code))
	_broadcast({"type": "start", "seed": seed, "mode": mode, "difficulty": difficulty, "players": players})
	game_started.emit()


func send_round_finished(points: int, chips_left: int, lives: int, round_no: int, details: Dictionary = {}) -> void:
	var msg := {
		"type": "round_finished", "player": own_id, "points": points, "chips": chips_left,
		"lives": lives, "round": round_no, "details": details,
	}
	_broadcast(msg)
	if is_host:
		_host_game_event(own_id, msg)


func send_boss_damage(points: int, round_no: int, needed: int) -> void:
	var msg := {"type": "boss_damage", "player": own_id, "points": points, "round": round_no, "needed": needed}
	_broadcast(msg)
	if is_host:
		_host_game_event(own_id, msg)


func send_at_boss(round_no: int) -> void:
	var msg := {"type": "at_boss", "player": own_id, "round": round_no}
	_broadcast(msg)
	if is_host:
		_host_at_boss(own_id, round_no)


func send_game_state(snapshot: Dictionary) -> void:
	var message := {"type": "game"}
	message.merge(snapshot, true)
	_broadcast(message)


func _process(_delta: float) -> void:
	if not active or not supported():
		return
	# Non lasciare l'interfaccia in "Creazione stanza…" per sempre se l'URL non
	# è raggiungibile (localhost su iPhone, server spento o HTTP non WSS).
	if room_code == "" and connect_started_msec > 0 and Time.get_ticks_msec() - connect_started_msec > 20000:
		connect_started_msec = 0
		active = false
		error.emit("PeerJS non raggiungibile. Controlla Internet e riprova.")
		return
	# poll() restituisce già un array JSON serializzato. Non applicare un
	# secondo JSON.stringify, altrimenti Godot riceve una String anziché un Array.
	var raw: String = JavaScriptBridge.eval("crazyP2P ? crazyP2P.poll() : '[]'")
	var events = JSON.parse_string(raw)
	if events == null or not events is Array:
		return
	for encoded in events:
		var event = JSON.parse_string(encoded)
		if event is Dictionary:
			_handle_event(event)


func _handle_event(event: Dictionary) -> void:
	var type := str(event.get("type", ""))
	match type:
		"room-created":
			room_code = str(event["code"])
			own_id = str(event["playerId"])
			host_id = own_id
			is_host = true
			mode = str(event["mode"])
			difficulty = int(event["difficulty"])
			players[own_id] = _player(player_name, _saved_wheel(), own_id, true)
			connected.emit()
			connect_started_msec = 0
			lobby_changed.emit()
		"joined":
			room_code = str(event["code"])
			own_id = str(event["playerId"])
			host_id = str(event["hostId"])
			is_host = false
			mode = str(event["mode"])
			difficulty = int(event["difficulty"])
			players[own_id] = _player(player_name, _saved_wheel(), own_id, false)
			connected.emit()
			connect_started_msec = 0
			send_host({"type": "profile", "name": player_name, "wheel": _saved_wheel()})
		"peer-joined":
			if is_host:
				players[str(event["peerId"])] = _player(str(event.get("name", "Giocatore")), "", str(event["peerId"]), false)
		"peer-open":
			if is_host:
				broadcast_state()
			else:
				send_host({"type": "hello_player", "name": player_name})
		"peer-left":
			var pid := str(event.get("peerId", ""))
			players.erase(pid)
			lobby_changed.emit()
		"room-closed", "transport-closed":
			active = false
			disconnected.emit(str(event.get("reason", "Connessione chiusa")))
		"error":
			error.emit(str(event.get("reason", "Errore rete")))
		"p2p-message":
			_handle_p2p(str(event.get("from", "")), str(event.get("data", "{}")))


func _handle_p2p(sender: String, encoded: String) -> void:
	var msg = JSON.parse_string(encoded)
	if not msg is Dictionary:
		return
	match str(msg.get("type", "")):
		"lobby":
			mode = str(msg.get("mode", mode))
			difficulty = int(msg.get("difficulty", difficulty))
			players = Dictionary(msg.get("players", {}))
			lobby_changed.emit()
		"hello_player":
			_send_direct(sender, {"type": "request_profile"})
		"request_profile":
			_send_direct(host_id, {"type": "profile", "name": player_name, "wheel": _saved_wheel()})
		"profile", "ready", "wheel":
			if is_host:
				_host_player_update(sender, msg)
		"start":
			mode = str(msg.get("mode", mode))
			difficulty = int(msg.get("difficulty", difficulty))
			players = Dictionary(msg.get("players", players))
			started = true
			seed(int(msg.get("seed", 0)))
			game_started.emit()
		"round_finished", "boss_damage":
			if is_host:
				_host_game_event(sender, msg)
			else:
				_apply_game_event(msg)
		"at_boss":
			if is_host:
				_host_at_boss(sender, int(msg.get("round", 0)))
		"game":
			players = Dictionary(msg.get("players", players))
			lobby_changed.emit()
		"pvp_round_resolved":
			pvp_round_resolved.emit(msg.get("result", {}))
		"coop_boss_open":
			coop_boss_open.emit(msg.get("result", {}))
		"coop_boss_complete":
			coop_boss_complete.emit(msg.get("result", {}))
		"match_finished":
			match_finished.emit(msg.get("result", {}))


func _host_player_update(sender: String, msg: Dictionary) -> void:
	if not players.has(sender):
		players[sender] = _player("Giocatore", "", sender, false)
	var p: Dictionary = players[sender]
	if msg.has("name"):
		p["name"] = str(msg["name"])
	if msg.has("wheel"):
		p["wheel"] = str(msg["wheel"])
	if msg.has("ready"):
		p["ready"] = bool(msg["ready"])
	players[sender] = p
	broadcast_state()
	lobby_changed.emit()


func _host_game_event(sender: String, msg: Dictionary) -> void:
	var p: Dictionary = players.get(sender, {})
	p["last_round"] = int(msg.get("round", 0))
	p["points"] = int(msg.get("points", 0))
	p["chips"] = int(msg.get("chips", 0))
	p["lives"] = int(msg.get("lives", 3))
	p["details"] = msg.get("details", {})
	players[sender] = p
	var kind := str(msg.get("type", ""))
	var round_no := int(msg.get("round", 0))
	if kind == "round_finished":
		pvp_round_results[sender] = msg.duplicate()
		_maybe_resolve_pvp(round_no)
	elif kind == "boss_damage":
		p["boss_needed"] = int(msg.get("needed", 0))
		players[sender] = p
		var key := str(round_no)
		boss_damage[key] = int(boss_damage.get(key, 0)) + int(msg.get("points", 0))
		for id in players:
			var current: Dictionary = players[id]
			current["boss_total"] = int(boss_damage[key])
			players[id] = current
		_maybe_complete_boss(round_no)
	_apply_game_event(msg)
	broadcast_state()


func _host_at_boss(sender: String, round_no: int) -> void:
	boss_waiting[str(sender)] = round_no
	if boss_waiting.size() < players.size():
		broadcast_state()
		return
	for id in players:
		if int(boss_waiting.get(str(id), -1)) != round_no:
			return
	boss_waiting.clear()
	var data := {"round": round_no, "goal": 10}
	_broadcast({"type": "coop_boss_open", "result": data})
	coop_boss_open.emit(data)


func _maybe_resolve_pvp(round_no: int) -> void:
	if mode != "pvp" or players.size() != 2:
		return
	for id in players:
		if not pvp_round_results.has(id):
			return
		if int(pvp_round_results[id].get("round", -1)) != round_no:
			return
	var ids := players.keys()
	ids.sort()
	var a: Dictionary = pvp_round_results[ids[0]]
	var b: Dictionary = pvp_round_results[ids[1]]
	var winner := ""
	if int(a.get("points", 0)) > int(b.get("points", 0)):
		winner = str(ids[0])
	elif int(b.get("points", 0)) > int(a.get("points", 0)):
		winner = str(ids[1])
	if winner != "":
		var loser := str(ids[1] if winner == str(ids[0]) else ids[0])
		var lp: Dictionary = players[loser]
		lp["lives"] = maxi(0, int(lp.get("lives", 3)) - 1)
		players[loser] = lp
	var result := {"round": round_no, "winner": winner, "players": players, "tie": winner == ""}
	pvp_round_results.clear()
	_broadcast({"type": "pvp_round_resolved", "result": result})
	pvp_round_resolved.emit(result)
	# Partita finita se un giocatore arriva a 0 vite.
	for id in players:
		if int(players[id].get("lives", 3)) <= 0:
			var final := {"winner": str(ids[1] if str(id) == str(ids[0]) else ids[0]), "players": players}
			_broadcast({"type": "match_finished", "result": final})
			match_finished.emit(final)
			break
	broadcast_state()


func _maybe_complete_boss(round_no: int) -> void:
	if mode != "coop":
		return
	var needed := 0
	for id in players:
		needed = maxi(needed, int(players[id].get("boss_needed", 0)))
	if needed <= 0:
		needed = int(players.values()[0].get("target", 1)) * 10
	var key := str(round_no)
	if int(boss_damage.get(key, 0)) < needed:
		return
	var result := {"round": round_no, "total": int(boss_damage[key]), "needed": needed}
	boss_damage.erase(key)
	_broadcast({"type": "coop_boss_complete", "result": result})
	coop_boss_complete.emit(result)


func _apply_game_event(_msg: Dictionary) -> void:
	lobby_changed.emit()


func _player(name: String, wheel: String, id: String, host: bool) -> Dictionary:
	return {
		"id": id, "name": name, "wheel": wheel, "ready": host,
		"points": 0, "chips": GameData.START, "lives": 3,
		"round": 0, "boss_total": 0, "host": host,
	}


func _saved_wheel() -> String:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	return str(cfg.get_value("multiplayer", "wheel", "normal"))


func save_wheel(wheel: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("multiplayer", "wheel", wheel)
	cfg.save(SETTINGS)


func _broadcast(message: Dictionary) -> void:
	if not supported():
		return
	_eval_call("broadcast", [JSON.stringify(message)])


func send_to(id: String, message: Dictionary) -> void:
	_send_direct(id, message)


func _send_direct(id: String, message: Dictionary) -> void:
	if not supported() or id == "":
		return
	_eval_call("sendTo", [id, JSON.stringify(message)])


func _eval_call(method: String, args: Array) -> void:
	var json_args := JSON.stringify(args)
	JavaScriptBridge.eval(
		"(()=>{const a=%s; window.crazyP2P && crazyP2P.%s(...a);})()" % [json_args, method]
	)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) != OK:
		return
	signaling_url = str(cfg.get_value("multiplayer", "signaling_url", DEFAULT_SIGNALING))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("multiplayer", "signaling_url", signaling_url)
	cfg.save(SETTINGS)
