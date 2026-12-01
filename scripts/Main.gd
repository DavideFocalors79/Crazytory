extends Control
## Radice dell'app: sfondo animato, effetto CRT, tooltip e cambio schermata con dissolvenza.

var screen: Control
var holder: Control
var fade: ColorRect
var busy := false


func _ready() -> void:
	_fit_window()
	theme = Style.make_theme()
	_build_background()
	holder = Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(holder)
	add_child(TipLayer.new())
	_build_top_layers()
	if OS.has_feature("web") and _is_cycles_test_url():
		_start_cycles_test()
	else:
		_menu_now()


func _is_cycles_test_url() -> bool:
	return str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('test') || ''")).to_lower() == "cycles"


func _start_cycles_test() -> void:
	var gs := GameState.new()
	gs.new_run("normal", 0)
	gs.jokers = ["cycles", "emergency_brake"]
	gs.money = 20
	gs.chips = 24
	gs.start = 24
	gs.top = {"1": 10}
	SaveData.save_run(gs)
	_swap(_make_game(gs))


## Su telefono mantiene il layout verticale originale. Su desktop allarga la
## finestra nativa e scala l'intera UI: il browser desktop usa lo spazio senza
## comprimere l'interfaccia in una colonna da cellulare.
func _fit_window() -> void:
	if not _is_desktop():
		return
	var win := get_window()
	if OS.has_feature("web"):
		win.content_scale_factor = float(JavaScriptBridge.eval(
			"Math.min(1.5, Math.max(1.08, innerHeight / 800 * 1.5))"
		))
		return
	win.content_scale_factor = 1.5
	if win.mode != Window.MODE_WINDOWED or DisplayServer.get_name() == "headless":
		return
	var usable := DisplayServer.screen_get_usable_rect()
	win.size = Vector2i(mini(1280, usable.size.x - 80), mini(800, usable.size.y - 80))
	win.position = usable.position + (usable.size - win.size) / 2


func _is_desktop() -> bool:
	return Style.is_desktop()


func _build_background() -> void:
	var bg := ColorRect.new()
	bg.color = Style.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/swirl.gdshader")
	bg.material = m
	add_child(bg)


func _build_top_layers() -> void:
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 90
	add_child(fade_layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.modulate.a = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_layer.add_child(fade)

	var crt_layer := CanvasLayer.new()
	crt_layer.layer = 100
	add_child(crt_layer)
	var fx := ColorRect.new()
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/crt.gdshader")
	fx.material = m
	crt_layer.add_child(fx)


## Cambia schermata con una breve dissolvenza al nero.
func go(factory: Callable) -> void:
	if busy:
		return
	busy = true
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(fade, "modulate:a", 1.0, 0.16)
	await t.finished
	_swap(factory.call())
	var t2 := create_tween()
	t2.tween_property(fade, "modulate:a", 0.0, 0.2)
	await t2.finished
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false


func _swap(next: Control) -> void:
	if screen != null:
		holder.remove_child(screen)
		screen.queue_free()
	screen = next
	holder.add_child(screen)


func _menu_now() -> void:
	_swap(_make_menu())


func _make_menu() -> Control:
	var m := MenuScreen.new()
	m.play.connect(func() -> void: go(_make_new_game))
	m.resume.connect(_resume)
	m.collection.connect(func() -> void: go(_make_collection))
	m.settings.connect(func() -> void: go(_make_settings))
	m.open_multiplayer.connect(func() -> void: go(_make_multiplayer))
	m.quit.connect(func() -> void: get_tree().quit())
	return m


func _make_new_game() -> Control:
	var s := NewGameScreen.new()
	s.start.connect(_start_run)
	s.back.connect(func() -> void: go(_make_menu))
	return s


func _make_collection() -> Control:
	var s := CollectionScreen.new()
	s.back.connect(func() -> void: go(_make_menu))
	return s


func _make_settings() -> Control:
	var s := SettingsScreen.new()
	s.back.connect(func() -> void: go(_make_menu))
	return s


func _make_multiplayer() -> Control:
	var s := MultiplayerScreen.new()
	s.back.connect(func() -> void: go(_make_menu))
	s.start_game.connect(_start_multiplayer_game)
	return s


func _start_multiplayer_game(snapshot: Dictionary) -> void:
	var players: Dictionary = snapshot["players"]
	var self_data: Dictionary = players.get(Multiplayer.own_id, {})
	var wheel_id := str(self_data.get("wheel", Multiplayer._saved_wheel()))
	var gs := GameState.new()
	gs.new_run(wheel_id, int(snapshot["difficulty"]))
	var g := GameScreen.new()
	g.pending = gs
	g.multiplayer_snapshot = snapshot
	g.exit_menu.connect(func() -> void:
		Multiplayer.leave()
		go(_make_menu))
	g.play_again.connect(_start_run)
	go(func() -> Control: return g)


func _start_run(wheel_id: String, stake: int) -> void:
	var gs := GameState.new()
	gs.new_run(wheel_id, stake)
	SaveData.save_run(gs)
	go(_make_game.bind(gs))


func _resume() -> void:
	var gs := SaveData.load_run()
	if gs == null:
		return
	go(_make_game.bind(gs))


func _make_game(gs: GameState) -> Control:
	var g := GameScreen.new()
	g.pending = gs
	g.exit_menu.connect(func() -> void: go(_make_menu))
	g.play_again.connect(_start_run)
	return g
