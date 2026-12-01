class_name MultiplayerScreen
extends Control

signal back
signal start_game(snapshot: Dictionary)

var status: Label
var name_edit: LineEdit
var code_edit: LineEdit
var players_box: VBoxContainer
var action: HBoxContainer
var mode_selector: OptionButton
var difficulty_selector: OptionButton
var wheel_selector: OptionButton
var room_panel: PanelContainer
var main_panel: VBoxContainer
var create_btn: PixelButton
var join_btn: PixelButton
var ready_btn: PixelButton
var start_btn: PixelButton
var available_wheels: Array[String] = []
var web_inputs_ready := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var scroll := FlickScroll.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.custom_minimum_size.x = 500
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	main_panel = VBoxContainer.new()
	main_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_panel.add_theme_constant_override("separation", 12)
	scroll.add_child(main_panel)
	main_panel.add_child(Style.title("Multiplayer P2P"))
	status = Style.wrapped("Crea una stanza o inserisci il codice. PeerJS serve solo a trovare l'altro dispositivo; dopo la connessione il gioco passa direttamente via WebRTC.", 15, Style.MUTED)
	main_panel.add_child(status)

	name_edit = LineEdit.new()
	_row("Nome", name_edit, "Giocatore")
	code_edit = LineEdit.new()
	_row("Codice stanza", code_edit, "")
	code_edit.max_length = 6
	name_edit.max_length = 24
	name_edit.focus_mode = Control.FOCUS_ALL
	code_edit.focus_mode = Control.FOCUS_ALL
	name_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	code_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	code_edit.text_changed.connect(func(text: String) -> void:
		var digits := ""
		for i in text.length():
			var ch := text.substr(i, 1)
			if "0123456789".contains(ch):
				digits += ch
		if digits != text:
			code_edit.text = digits
	)
	_setup_web_inputs()

	wheel_selector = OptionButton.new()
	var wi := 0
	for w in GameData.WHEELS:
		if SaveData.is_wheel_unlocked(w):
			available_wheels.append(w["id"])
			wheel_selector.add_item(w["n"])
			wi += 1
	wheel_selector.item_selected.connect(func(index: int) -> void:
		Multiplayer.save_wheel(available_wheels[index])
		Multiplayer.set_wheel(available_wheels[index]))
	_panel_select("Ruota", wheel_selector)

	mode_selector = OptionButton.new()
	mode_selector.add_item("PvP · 2 giocatori", 0)
	mode_selector.add_item("Co-op · fino a 4", 1)
	_panel_select("Modalità", mode_selector)

	difficulty_selector = OptionButton.new()
	for s in GameData.STAKES:
		difficulty_selector.add_item(s["n"])
	difficulty_selector.select(0)
	_panel_select("Difficoltà host", difficulty_selector)

	action = HBoxContainer.new()
	action.add_theme_constant_override("separation", 10)
	main_panel.add_child(action)
	create_btn = Style.big("Crea stanza", Style.CYAN, 18, 54)
	create_btn.pressed.connect(_create)
	action.add_child(create_btn)
	join_btn = Style.big("Entra", Style.GREEN, 18, 54)
	join_btn.pressed.connect(_join)
	action.add_child(join_btn)

	room_panel = PanelContainer.new()
	room_panel.visible = false
	room_panel.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Style.GOLD, 5, 12, 3, Style.SHADOW, 16, 14))
	main_panel.add_child(room_panel)
	players_box = VBoxContainer.new()
	players_box.add_theme_constant_override("separation", 8)
	room_panel.add_child(players_box)

	var lower := HBoxContainer.new()
	lower.add_theme_constant_override("separation", 10)
	main_panel.add_child(lower)
	ready_btn = Style.big("Pronto", Style.GREEN, 18, 52)
	ready_btn.visible = false
	ready_btn.pressed.connect(func() -> void: Multiplayer.set_ready(not bool(Multiplayer.players.get(Multiplayer.own_id, {}).get("ready", false))))
	lower.add_child(ready_btn)
	start_btn = Style.big("Avvia partita", Style.CYAN, 18, 52)
	start_btn.visible = false
	start_btn.pressed.connect(Multiplayer.start_game)
	lower.add_child(start_btn)
	var back_btn := Style.big("Indietro", Style.RED, 18, 52)
	back_btn.pressed.connect(_back)
	lower.add_child(back_btn)

	Multiplayer.lobby_changed.connect(_render)
	Multiplayer.connected.connect(_render)
	Multiplayer.error.connect(_error)
	Multiplayer.game_started.connect(_started)
	_render()


func _process(_delta: float) -> void:
	if not web_inputs_ready:
		return
	var raw: String = JavaScriptBridge.eval(
		"window.crazytoryWebInput ? crazytoryWebInput.read() : '{}'"
	)
	var values = JSON.parse_string(raw)
	if not values is Dictionary:
		return
	var active := str(values.get("active", ""))
	var current: Dictionary = values.get("values", {})
	if active == "name":
		_apply_web_text(name_edit, str(current.get("name", name_edit.text)))
	elif active == "code":
		_apply_web_text(code_edit, str(current.get("code", code_edit.text)).left(6))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and web_inputs_ready:
		JavaScriptBridge.eval("window.crazytoryWebInput && crazytoryWebInput.close()")


func _setup_web_inputs() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
	(() => {
		if (window.crazytoryWebInput) return;
		const api = { values: {name: "", code: ""}, active: "", nodes: {}, enabled: true };
		function node(kind) {
			let input = api.nodes[kind];
			if (input && input.isConnected) return input;
			input = document.createElement("input");
			input.id = `crazytory-web-input-${kind}`;
			input.autocomplete = "off";
			input.spellcheck = false;
			input.style.cssText = "position:fixed;z-index:10000;opacity:0.01;" +
				"background:transparent;color:transparent;border:0;outline:0;" +
				"caret-color:transparent;font-size:24px;padding:0;pointer-events:auto";
			input.addEventListener("focus", () => api.active = kind);
			input.addEventListener("input", () => {
				let value = input.value;
				if (kind === "code") value = value.replace(/[^0-9]/g, "").slice(0, 6);
				api.values[kind] = input.value = value;
			});
			document.body.appendChild(input);
			api.nodes[kind] = input;
			return input;
		}
		api.rects = {};
		api.place = (kind, value, rect, mode, maxLength) => {
			const input = node(kind);
			const canvas = document.querySelector("canvas");
			const box = canvas ? canvas.getBoundingClientRect() : {
				left: 0, top: 0, width: innerWidth, height: innerHeight
			};
			input.type = "text";
			input.inputMode = mode;
			input.maxLength = maxLength;
			input.value = api.values[kind] = value;
			input.style.left = `${box.left + rect.x * box.width}px`;
			input.style.top = `${box.top + rect.y * box.height}px`;
			input.style.width = `${Math.max(1, rect.w * box.width)}px`;
			input.style.height = `${Math.max(1, rect.h * box.height)}px`;
			input.style.display = api.enabled ? "block" : "none";
			api.rects[kind] = {rect, mode, maxLength};
		};
		api.focus = (kind, value, rect, mode, maxLength) => {
			api.place(kind, value, rect, mode, maxLength);
			const input = api.nodes[kind];
			input.focus({preventScroll: true});
			try { input.setSelectionRange(input.value.length, input.value.length); } catch (_) {}
		};
		api.read = () => JSON.stringify({active: api.active, values: api.values});
		api.setEnabled = (enabled) => {
			api.enabled = enabled;
			for (const input of Object.values(api.nodes)) {
				input.disabled = !enabled;
				input.style.display = enabled ? "block" : "none";
			}
		};
		api.close = () => {
			for (const input of Object.values(api.nodes)) input.remove();
			api.nodes = {};
			delete window.crazytoryWebInput;
		};
		const reposition = () => {
			for (const [kind, saved] of Object.entries(api.rects)) {
				api.place(kind, api.values[kind], saved.rect, saved.mode, saved.maxLength);
			}
		};
		addEventListener("resize", reposition);
		visualViewport?.addEventListener("resize", reposition);
		window.crazytoryWebInput = api;
	})();
	""")
	name_edit.focus_entered.connect(_focus_web_name)
	code_edit.focus_entered.connect(_focus_web_code)
	web_inputs_ready = true
	set_process(true)
	call_deferred("_refresh_web_input_positions")


func _place_web_inputs() -> void:
	_place_web_input("name", name_edit, "text", 24)
	_place_web_input("code", code_edit, "numeric", 6)


func _refresh_web_input_positions() -> void:
	await get_tree().process_frame
	_place_web_inputs()
	await get_tree().create_timer(0.45).timeout
	if is_inside_tree():
		_place_web_inputs()


func _focus_web_name() -> void:
	_focus_web_input("name", name_edit, "text", 24)


func _focus_web_code() -> void:
	_focus_web_input("code", code_edit, "numeric", 6)


func _place_web_input(kind: String, edit: LineEdit, mode: String, max_length: int) -> void:
	_call_web_input("place", kind, edit, mode, max_length)


func _focus_web_input(kind: String, edit: LineEdit, mode: String, max_length: int) -> void:
	_call_web_input("focus", kind, edit, mode, max_length)


func _call_web_input(method: String, kind: String, edit: LineEdit, mode: String, max_length: int) -> void:
	if not web_inputs_ready:
		return
	var viewport_size := get_viewport_rect().size
	var global_rect := edit.get_global_rect()
	var normalized := {
		"x": global_rect.position.x / viewport_size.x,
		"y": global_rect.position.y / viewport_size.y,
		"w": global_rect.size.x / viewport_size.x,
		"h": global_rect.size.y / viewport_size.y,
	}
	JavaScriptBridge.eval(
		"window.crazytoryWebInput.%s(%s,%s,%s,%s,%d)" %
		[method, JSON.stringify(kind), JSON.stringify(edit.text), JSON.stringify(normalized), JSON.stringify(mode), max_length]
	)


func _apply_web_text(edit: LineEdit, value: String) -> void:
	if edit.text != value:
		edit.text = value


func _row(label: String, edit: LineEdit, value: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Style.LINE, 0, 10, 2, Style.SHADOW, 12, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(Style.label(label, 14, Style.MUTED, true))
	edit.text = value
	edit.custom_minimum_size.y = 38
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.caret_blink = true
	edit.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(edit)
	main_panel.add_child(p)


func _panel_select(label: String, select: OptionButton) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Style.LINE, 0, 10, 2, Style.SHADOW, 12, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(Style.label(label, 14, Style.MUTED, true))
	select.custom_minimum_size.y = 40
	v.add_child(select)
	main_panel.add_child(p)


func _create() -> void:
	if not _validate_server_url():
		return
	var name := name_edit.text.strip_edges()
	if name == "":
		name = "Host"
	Multiplayer.create_room("coop" if mode_selector.selected == 1 else "pvp", difficulty_selector.selected, name, available_wheels[wheel_selector.selected])
	status.text = "Creazione stanza…"


func _join() -> void:
	if not _validate_server_url():
		return
	var code := code_edit.text.strip_edges().to_upper()
	if code.length() != 6:
		_error("Il codice stanza deve avere 6 caratteri.")
		return
	var name := name_edit.text.strip_edges()
	if name == "":
		name = "Giocatore"
	Multiplayer.join_room(code, name, available_wheels[wheel_selector.selected])
	status.text = "Connessione alla stanza…"


func _render() -> void:
	var in_room := Multiplayer.room_code != ""
	room_panel.visible = in_room
	ready_btn.visible = in_room
	start_btn.visible = in_room and Multiplayer.is_host
	create_btn.set_enabled(not in_room)
	join_btn.set_enabled(not in_room)
	name_edit.editable = not in_room
	code_edit.editable = not in_room
	wheel_selector.disabled = in_room
	difficulty_selector.disabled = in_room
	mode_selector.disabled = in_room
	if web_inputs_ready:
		JavaScriptBridge.eval("window.crazytoryWebInput && crazytoryWebInput.setEnabled(%s)" % str(not in_room).to_lower())
	for ch in players_box.get_children():
		players_box.remove_child(ch)
		ch.queue_free()
	if not in_room:
		return
	status.text = "Stanza %s · %s · Difficoltà %s" % [Multiplayer.room_code, "Co-op" if Multiplayer.mode == "coop" else "PvP", GameData.STAKES[Multiplayer.difficulty]["n"]]
	for id in Multiplayer.players:
		var p: Dictionary = Multiplayer.players[id]
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", Style.box(Color("#374244"), Style.GOLD if bool(p.get("host", false)) else Style.LINE, 0, 8, 2, Style.SHADOW, 10, 6))
		var h := HBoxContainer.new()
		row.add_child(h)
		h.add_child(Style.label(str(p.get("name", "Giocatore")), 16, Style.TXT, true))
		var mid := Control.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(mid)
		var wheel: String = GameData.wheel(str(p.get("wheel", "normal")))["n"]
		h.add_child(Style.label(wheel, 13, Style.MUTED))
		h.add_child(Style.label("Host" if p.get("host", false) else ("Pronto" if p.get("ready", false) else "In attesa"), 13, Style.GREEN if p.get("ready", false) else Style.GOLD, true))
		players_box.add_child(row)
	var me: Dictionary = Multiplayer.players.get(Multiplayer.own_id, {})
	ready_btn.text = "Pronto ✓" if bool(me.get("ready", false)) else "Pronto"


func _started() -> void:
	start_game.emit({"mode": Multiplayer.mode, "difficulty": Multiplayer.difficulty, "players": Multiplayer.players, "host": Multiplayer.is_host})


func _error(reason: String) -> void:
	status.text = "Errore: " + reason
	status.add_theme_color_override("font_color", Style.RED)


func _validate_server_url() -> bool:
	return true


func _back() -> void:
	Multiplayer.leave()
	back.emit()
