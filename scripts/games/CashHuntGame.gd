class_name CashHuntGame
extends VBoxContainer
## Cash Hunt: 108 premi che si rimescolano, poi scegli dove colpire.

const DIST := [[2, 10], [5, 22], [8, 20], [10, 18], [15, 12], [25, 10], [50, 8], [100, 5], [200, 2], [500, 1]]

const CELL_BG := Color("#4a5759")


class Cell extends Control:
	signal picked(index: int)
	var index := 0
	var value := 0
	var mode := "value"  # value | target | hit | miss

	func _init() -> void:
		custom_minimum_size = Vector2(30, 30)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and mode == "target":
			picked.emit(index)

	func _draw() -> void:
		var hit := mode == "hit"
		draw_style_box(Style.box(Style.PINK if hit else CELL_BG, Style.LINE, 0, 3, 1, Style.SHADOW, 0, 0), Rect2(Vector2.ZERO, size))
		if mode == "target":
			SegIcon.paint(self, "CH", size / 2.0, 20.0, Style.TXT)
			return
		var f := Style.font(true)
		var s := str(value)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var col := Color.WHITE if hit else Style.GOLD
		draw_string(f, Vector2((size.x - w) / 2.0, size.y / 2.0 + (f.get_ascent(12) - f.get_descent(12)) / 2.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)


var _cells: Array = []
var _hint: Label


func run(_gs: GameState) -> int:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)
	add_child(Style.title("Cash Hunt", "CH"))
	_hint = Style.wrapped("Memorizza: si rimescolano!", 16)
	add_child(_hint)

	var values: Array = []
	for d in DIST:
		for i in d[1]:
			values.append(d[0])
	values.shuffle()

	var grid := GridContainer.new()
	grid.columns = 12
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(grid)
	for i in values.size():
		var c := Cell.new()
		c.index = i
		c.value = values[i]
		_cells.append(c)
		grid.add_child(c)

	await Style.sleep(self, 1.8)
	for k in 7:
		values.shuffle()
		_refresh(values)
		await Style.sleep(self, 0.25)

	_hint.text = "Scegli un simbolo da colpire."
	for c in _cells:
		c.mode = "target"
		c.queue_redraw()
	var idx: int = await _wait_pick()
	for j in _cells.size():
		var c: Cell = _cells[j]
		c.value = values[j]
		c.mode = "hit" if j == idx else "miss"
		c.modulate.a = 1.0 if j == idx else 0.5
		c.queue_redraw()
	_hint.text = "Hai colpito %d×" % values[idx]

	var ok := Style.cta("Continua")
	add_child(ok)
	await ok.pressed
	return values[idx]


func _refresh(values: Array) -> void:
	for i in _cells.size():
		_cells[i].value = values[i]
		_cells[i].queue_redraw()


func _wait_pick() -> int:
	var result := [-1]
	for c in _cells:
		c.picked.connect(func(i: int) -> void: result[0] = i)
	while result[0] < 0:
		await get_tree().process_frame
	return result[0]
