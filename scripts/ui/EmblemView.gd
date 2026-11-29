class_name EmblemView
extends Control
## Piccolo controllo che mostra un emblema (es. il gettone della difficoltà).

var id := ""
var px := 32.0


static func make(emblem_id: String, size_px: float = 32.0) -> EmblemView:
	var e := EmblemView.new()
	e.id = emblem_id
	e.px = size_px
	e.custom_minimum_size = Vector2(size_px, size_px)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e


func set_id(new_id: String) -> void:
	id = new_id
	queue_redraw()


func _draw() -> void:
	Emblem.paint(self, id, size / 2.0, minf(size.x, size.y) * 0.46)
