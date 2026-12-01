class_name CollectionScreen
extends Control
## Collezione: tutti i jolly e tutti i potenziamenti. Passa sopra o tocca una carta per leggerla.

signal back

var tab := 0
var grid: GridContainer
var tab_buttons: Array = []
var count_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for m in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + m, 20)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 500
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)

	col.add_child(Style.title("Collezione"))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	col.add_child(tabs)
	for i in 3:
		var b := Style.big(["Jolly", "Potenz.", "Carte"][i], Style.PANEL, 18, 46)
		b.pressed.connect(_set_tab.bind(i))
		tabs.add_child(b)
		tab_buttons.append(b)

	count_label = Style.label("", 15, Style.MUTED)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(count_label)

	var scroll := FlickScroll.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 14
	col.add_child(scroll)
	var sm := MarginContainer.new()
	sm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sm.add_theme_constant_override("margin_top", 16)
	sm.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(sm)
	grid = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 14)
	sm.add_child(grid)

	var back_btn := Style.big("Indietro", Style.RED, 20, 52)
	back_btn.pressed.connect(func() -> void: back.emit())
	col.add_child(back_btn)

	_set_tab(0)


func _set_tab(i: int) -> void:
	tab = i
	for j in tab_buttons.size():
		var b: PixelButton = tab_buttons[j]
		b.bg = Style.ORANGE if j == i else Style.PANEL
		b.shadow_col = b.bg.darkened(0.45)
		b.apply()
	for ch in grid.get_children():
		grid.remove_child(ch)
		ch.queue_free()
	var cards: Array = []
	if i == 0:
		var unlocked := 0
		for j in GameData.all_jokers():
			if SaveData.is_joker_unlocked(j):
				unlocked += 1
				cards.append(GameData.joker_card(j))
			else:
				cards.append(GameData.locked_joker_card(j, SaveData.joker_progress(j)))
		count_label.text = "%d/%d jolly sbloccati" % [unlocked, cards.size()]
	elif i == 1:
		for u in GameData.UPGRADES:
			cards.append(GameData.upgrade_card(u))
		for k in GameData.KEYS:
			cards.append(GameData.seg_card(k))
		count_label.text = "%d potenziamenti" % cards.size()
	else:
		for c in GameData.CONSUMABLES:
			cards.append(GameData.cons_card(c["id"]))
		count_label.text = "%d consumabili: carte di briscola e arcani" % cards.size()
	for c in cards:
		grid.add_child(CardSlot.make(c, {"caption": c["name"]}))
