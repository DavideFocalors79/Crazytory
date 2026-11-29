class_name Logo
extends VBoxContainer
## Titolo "CRAZY TORY": le lettere ondeggiano una per una, come il logo di Balatro.

const COLS := ["#fe5f55", "#eac058", "#29d3ff", "#7dff6b", "#ff8a3d", "#ff7ad9"]

var letters: Array = []
var t := 0.0


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", -8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n := 0
	for word in ["CRAZY", "TORY"]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 2)
		add_child(row)
		for ch in word:
			var l := Style.label(ch, 92, Color(COLS[n % COLS.size()]), true)
			l.add_theme_color_override("font_outline_color", Style.LINE)
			l.add_theme_constant_override("outline_size", 14)
			l.add_theme_color_override("font_shadow_color", Style.SHADOW)
			l.add_theme_constant_override("shadow_offset_y", 8)
			l.add_theme_constant_override("shadow_offset_x", 0)
			l.resized.connect(_pivot.bind(l))
			row.add_child(l)
			letters.append(l)
			n += 1


func _pivot(l: Label) -> void:
	l.pivot_offset = l.size / 2.0


func _process(delta: float) -> void:
	t += delta
	for i in letters.size():
		var l: Label = letters[i]
		l.rotation = sin(t * 1.8 + i * 0.7) * 0.07
		var s := 1.0 + sin(t * 2.4 + i * 0.9) * 0.04
		l.scale = Vector2(s, s)
