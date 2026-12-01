class_name NewGameScreen
extends Control
## Scelta della ruota (come i mazzi di Balatro) e della difficoltà (come le stake).

signal start(wheel_id: String, stake: int)
signal back

var wheel_idx := 0
var stake_sel := 0
var wheel_row: HBoxContainer
var wheel_name: Label
var wheel_desc: Label
var stake_row: HBoxContainer
var stake_name: Label
var stake_desc: Label
var play_btn: PixelButton
var overlay: Overlay


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for m in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + m, 20)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)
	var scroll := FlickScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 14
	root.add_child(scroll)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 500
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)

	col.add_child(Style.title("Nuova partita"))

	col.add_child(Style.section("Scegli la ruota"))
	wheel_row = HBoxContainer.new()
	wheel_row.alignment = BoxContainer.ALIGNMENT_CENTER
	wheel_row.add_theme_constant_override("separation", 8)
	var wm := MarginContainer.new()
	wm.add_theme_constant_override("margin_top", 16)
	wm.add_theme_constant_override("margin_bottom", 8)
	wm.add_child(wheel_row)
	col.add_child(wm)
	for i in GameData.WHEELS.size():
		var w: Dictionary = GameData.WHEELS[i]
		var data := GameData.wheel_card(w)
		if not SaveData.is_wheel_unlocked(w):
			var locked_desc := "Vinci una partita con qualsiasi ruota."
			match str(w.get("unlock", "")):
				"normal_CH_6":
					locked_desc = "La Ruota normale deve avere complessivamente almeno 6 Cash Hunt."
				"normal_CF_10":
					locked_desc = "La Ruota normale deve avere complessivamente almeno 10 Coin Flip."
			data = {
				"emblem": "lock", "name": "???", "desc": locked_desc,
				"tag": "Bloccata", "tag_col": Color("#9fb3b5"), "tint": Color("#3a4446"),
			}
		var c := Card.make(data, Vector2(108, 148))
		c.selectable = false
		c.clicked.connect(_pick_wheel.bind(i))
		wheel_row.add_child(c)
	var wp := _info_panel()
	wheel_name = wp[1]
	wheel_desc = wp[2]
	col.add_child(wp[0])

	col.add_child(Style.section("Difficoltà"))
	stake_row = HBoxContainer.new()
	stake_row.add_theme_constant_override("separation", 6)
	col.add_child(stake_row)
	var sp := _info_panel()
	stake_name = sp[1]
	stake_desc = sp[2]
	col.add_child(sp[0])

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	root.add_child(footer)
	play_btn = Style.big("Gioca", Style.CYAN, 26, 64)
	play_btn.pressed.connect(_on_play)
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(play_btn)
	var back_btn := Style.big("Indietro", Style.RED, 20, 50)
	back_btn.pressed.connect(func() -> void: back.emit())
	back_btn.custom_minimum_size.x = 150
	footer.add_child(back_btn)

	overlay = Overlay.new()
	add_child(overlay)

	stake_sel = SaveData.unlocked_stake(GameData.WHEELS[0]["id"])
	_refresh()


func _info_panel() -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Style.LINE, 4, 10, 3, Style.SHADOW, 14, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var t := Style.label("", 22, Style.GOLD, true)
	v.add_child(t)
	var d := Style.label("", 16, Style.TXT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(450, 60)
	v.add_child(d)
	return [p, t, d]


func _pick_wheel(i: int) -> void:
	var w: Dictionary = GameData.WHEELS[i]
	if not SaveData.is_wheel_unlocked(w):
		wheel_name.text = "Ruota bloccata"
		match str(w.get("unlock", "")):
			"normal_CH_6":
				wheel_desc.text = "La tua Ruota normale deve avere almeno 6 Cash Hunt complessivi. Con i 2 iniziali ne bastano altri 4."
			"normal_CF_10":
				wheel_desc.text = "La tua Ruota normale deve avere almeno 10 Coin Flip complessivi. Con i 4 iniziali ne bastano altri 6."
			_:
				wheel_desc.text = "Vinci una partita con qualsiasi ruota per sbloccarla in modo permanente."
		return
	wheel_idx = i
	stake_sel = mini(stake_sel, SaveData.unlocked_stake(GameData.WHEELS[wheel_idx]["id"]))
	_refresh()


func _pick_stake(i: int) -> void:
	var unlocked := SaveData.unlocked_stake(GameData.WHEELS[wheel_idx]["id"])
	if i > unlocked:
		stake_name.text = GameData.STAKES[i]["n"]
		stake_desc.text = "Bloccata: vinci una partita a difficoltà %s con questa ruota per sbloccarla." % GameData.STAKES[i - 1]["n"]
		return
	stake_sel = i
	_refresh()


func _refresh() -> void:
	var w: Dictionary = GameData.WHEELS[wheel_idx]
	for i in wheel_row.get_child_count():
		(wheel_row.get_child(i) as Card).highlight = i == wheel_idx
		wheel_row.get_child(i).queue_redraw()
	wheel_name.text = w["n"]
	wheel_desc.text = w["d"]

	var unlocked := SaveData.unlocked_stake(w["id"])
	for ch in stake_row.get_children():
		stake_row.remove_child(ch)
		ch.queue_free()
	for i in GameData.STAKES.size():
		var locked := i > unlocked
		var b := PixelButton.make("", {
			"bg": Style.CYAN if i == stake_sel else Style.PANEL, "border": Color.WHITE if i == stake_sel else Style.LINE,
			"depth": 4, "radius": 8, "custom_minimum_size": Vector2(0, 76), "size_flags_horizontal": Control.SIZE_EXPAND_FILL,
		})
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 2)
		var e := EmblemView.make("lock" if locked else "stake_%d" % i, 36.0)
		e.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(e)
		var l := Style.label(GameData.STAKES[i]["n"], 12, Style.MUTED if locked else Style.TXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
		b.add_child(v)
		b.pressed.connect(_pick_stake.bind(i))
		if locked:
			b.modulate = Color(1, 1, 1, 0.6)
		stake_row.add_child(b)

	stake_name.text = "Difficoltà %s" % GameData.STAKES[stake_sel]["n"]
	var lines: Array = []
	for i in range(1, stake_sel + 1):
		lines.append("• " + GameData.STAKES[i]["d"])
	stake_desc.text = "\n".join(lines) if not lines.is_empty() else GameData.STAKES[0]["d"]


func _on_play() -> void:
	if not SaveData.is_wheel_unlocked(GameData.WHEELS[wheel_idx]):
		return
	if SaveData.has_run():
		_confirm()
	else:
		start.emit(GameData.WHEELS[wheel_idx]["id"], stake_sel)


func _confirm() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(Style.title("Attenzione"))
	v.add_child(Style.wrapped("Hai una partita in corso. Iniziarne una nuova la cancellerà.", 17))
	var ok := Style.big("Nuova partita", Style.RED, 20, 54)
	ok.pressed.connect(func() -> void: start.emit(GameData.WHEELS[wheel_idx]["id"], stake_sel))
	v.add_child(ok)
	var no := Style.big("Annulla", Style.CYAN, 20, 54)
	no.pressed.connect(overlay.close)
	v.add_child(no)
	overlay.show_content(v)
