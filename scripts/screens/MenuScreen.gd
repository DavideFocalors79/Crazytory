class_name MenuScreen
extends Control
## Menu principale: Nuova partita, Continua, Collezione, Esci.

signal play
signal resume
signal collection
signal settings
signal open_multiplayer
signal quit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 380
	col.add_theme_constant_override("separation", 14)
	center.add_child(col)

	col.add_child(Logo.new())

	# ventaglio di carte dietro ai pulsanti
	var fan := Control.new()
	fan.custom_minimum_size = Vector2(380, 190)
	col.add_child(fan)
	var ids := ["lucky", "hat", "coin"]
	for i in 3:
		var c := Card.make(GameData.joker_card(GameData.joker(ids[i])), Vector2(104, 140))
		c.interactive = false
		c.wobble = true
		c.phase = i * 1.3
		c.base_rot = (i - 1) * 11.0
		c.position = Vector2(38 + i * 100, 26 + (14 if i != 1 else 0))
		fan.add_child(c)

	var has_save := SaveData.has_run()
	var cont := Style.big("Continua", Style.GREEN, 24, 60)
	cont.set_enabled(has_save)
	cont.pressed.connect(func() -> void: resume.emit())
	col.add_child(cont)
	if has_save:
		var sub := Style.label(SaveData.run_summary(), 14, Style.MUTED)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(sub)

	var new_game := Style.big("Nuova partita", Style.CYAN, 26, 68)
	new_game.pressed.connect(func() -> void: play.emit())
	col.add_child(new_game)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var coll := Style.big("Collezione", Style.ORANGE, 20, 56)
	coll.pressed.connect(func() -> void: collection.emit())
	row.add_child(coll)
	var quit_btn := Style.big("Esci", Style.RED, 20, 56)
	quit_btn.pressed.connect(func() -> void: quit.emit())
	row.add_child(quit_btn)

	var settings_btn := Style.big("Impostazioni", Style.PANEL, 18, 48)
	settings_btn.pressed.connect(func() -> void: settings.emit())
	col.add_child(settings_btn)
	var mp_btn := Style.big("Multiplayer", Style.PURPLE, 18, 48)
	mp_btn.pressed.connect(func() -> void: open_multiplayer.emit())
	col.add_child(mp_btn)

	var ver := Style.label("Crazytory · prototipo", 13, Style.MUTED)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.add_theme_constant_override("line_spacing", 0)
	col.add_child(ver)
