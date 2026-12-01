class_name SettingsScreen
extends Control
## Impostazioni divise in sezioni. Per aggiungerne una basta aggiungere una voce a `_sections`.

signal back

var tabs: VBoxContainer
var content: PanelContainer
var content_holder: VBoxContainer
var tab_buttons: Dictionary = {}
var active := "general"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var root := VBoxContainer.new()
	root.custom_minimum_size.x = 500
	root.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)
	root.add_child(Style.title("Impostazioni"))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root.add_child(body)

	tabs = VBoxContainer.new()
	tabs.custom_minimum_size.x = 150
	tabs.add_theme_constant_override("separation", 10)
	body.add_child(tabs)

	content = PanelContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Style.GOLD, 4, 12, 3, Style.SHADOW, 18, 14))
	body.add_child(content)
	content_holder = VBoxContainer.new()
	content_holder.add_theme_constant_override("separation", 14)
	content.add_child(content_holder)

	_build_tabs()
	_show(active)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	root.add_child(bottom)
	var reset := Style.big("Ripristina audio", Style.ORANGE, 16, 50)
	reset.pressed.connect(_reset_audio)
	bottom.add_child(reset)
	var close := Style.big("Indietro", Style.RED, 20, 50)
	close.pressed.connect(func() -> void: back.emit())
	bottom.add_child(close)


## (chiave, etichetta). Aggiungi qui le sezioni future senza cambiare il layout.
func _sections() -> Array:
	return [
		{"key": "general", "label": "Generale", "builder": _build_general},
		{"key": "music", "label": "Musica", "builder": _build_music},
	]


func _build_tabs() -> void:
	for section in _sections():
		var b := Style.big(section["label"], Style.PANEL, 16, 48)
		b.pressed.connect(_show.bind(section["key"]))
		tabs.add_child(b)
		tab_buttons[section["key"]] = b


func _show(key: String) -> void:
	active = key
	for id in tab_buttons:
		var b: PixelButton = tab_buttons[id]
		b.bg = Style.CYAN if id == key else Style.PANEL
		b.shadow_col = b.bg.darkened(0.45)
		b.apply()
	for ch in content_holder.get_children():
		content_holder.remove_child(ch)
		ch.queue_free()
	for section in _sections():
		if section["key"] == key:
			section["builder"].call()
			return


func _heading(text: String, desc: String = "") -> void:
	content_holder.add_child(Style.drop_shadow(Style.label(text, 28, Style.GOLD, true), 3))
	if desc != "":
		var d := Style.wrapped(desc, 15, Style.MUTED)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		content_holder.add_child(d)


func _toggle_row(text: String, desc: String, value: bool, changed: Callable) -> CheckButton:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Style.RAISED, Style.LINE, 0, 10, 2, Style.SHADOW, 12, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Style.label(text, 18, Style.TXT, true))
	var dl := Style.label(desc, 14, Style.MUTED)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dl)
	var toggle := CheckButton.new()
	toggle.button_pressed = value
	toggle.toggled.connect(changed)
	toggle.custom_minimum_size.x = 56
	h.add_child(toggle)
	content_holder.add_child(p)
	return toggle


func _slider_row(text: String, desc: String, value: float, changed: Callable) -> HSlider:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Style.RAISED, Style.LINE, 0, 10, 2, Style.SHADOW, 12, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(Style.label(text, 18, Style.TXT, true))
	var dl := Style.label(desc, 14, Style.MUTED)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dl)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.value = roundi(value * 100.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(slider)
	var amount := Style.label("%d%%" % roundi(slider.value), 16, Style.GOLD, true)
	amount.custom_minimum_size.x = 52
	h.add_child(amount)
	slider.value_changed.connect(func(v: float) -> void:
		amount.text = "%d%%" % roundi(v)
		changed.call(v / 100.0))
	content_holder.add_child(p)
	return slider


func _build_general() -> void:
	var audio := Style.audio()
	_heading("Generale", "Effetti dell'interfaccia e del gioco.")
	_toggle_row("Effetti sonori", "Pulsanti, ruota, moneta, bonus, shop e vittorie.", audio.sfx_enabled, audio.set_sfx_enabled)
	_slider_row("Volume effetti", "Il volume dei suoni brevi, separato dalla musica.", audio.sfx_volume, audio.set_sfx_volume)
	_note("Le altre categorie appariranno qui quando aggiungeremo nuove opzioni.")


func _build_music() -> void:
	var audio := Style.audio()
	_heading("Musica", "Musica di sottofondo, separata dagli effetti sonori.")
	_toggle_row("Musica di sottofondo", "Si ripete automaticamente durante menu e partita.", audio.music_enabled, audio.set_music_enabled)
	_music_picker(audio)
	_slider_row("Volume musica", "Il volume del brano di sottofondo.", audio.music_volume, audio.set_music_volume)
	var status := "Mancante: audio/music/background.ogg"
	if audio.music_available:
		status = "%d brani disponibili" % audio.tracks.size()
	_note(status)


func _music_picker(audio: Node) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Style.RAISED, Style.LINE, 0, 10, 2, Style.SHADOW, 12, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(Style.label("Brano", 18, Style.TXT, true))
	v.add_child(Style.label("Scorri i file presenti nella cartella audio/music.", 14, Style.MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if audio.tracks.is_empty():
		row.add_child(Style.label("Nessun brano", 16, Style.MUTED, true))
	else:
		var prev := PixelButton.make("<", {"bg": Style.PANEL, "depth": 2, "font_px": 18, "custom_minimum_size": Vector2(46, 42)})
		var name := PixelButton.make(audio.track_name(audio.selected_track), {"bg": Style.CYAN, "depth": 2, "font_px": 14})
		name.custom_minimum_size.x = 150
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.set_enabled(audio.tracks.size() > 1)
		var next := PixelButton.make(">", {"bg": Style.PANEL, "depth": 2, "font_px": 18, "custom_minimum_size": Vector2(46, 42)})
		var select_track := func(delta: int) -> void:
			var idx := posmod(audio.track_index() + delta, audio.tracks.size())
			audio.set_track(idx)
			name.text = audio.track_name(audio.tracks[idx])
		prev.pressed.connect(func() -> void: select_track.call(-1))
		next.pressed.connect(func() -> void: select_track.call(1))
		name.pressed.connect(func() -> void:
			if audio.tracks.size() > 1:
				select_track.call(1))
		row.add_child(prev)
		row.add_child(name)
		row.add_child(next)
	v.add_child(row)
	content_holder.add_child(p)


func _note(text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Color("#172326"), Style.LINE, 0, 10, 2, Style.SHADOW, 12, 8))
	var l := Style.wrapped(text, 14, Style.MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	p.add_child(l)
	content_holder.add_child(p)


func _reset_audio() -> void:
	var audio := Style.audio()
	audio.set_music_enabled(true)
	audio.set_music_volume(0.65)
	audio.set_sfx_enabled(true)
	audio.set_sfx_volume(0.75)
	_show(active)
