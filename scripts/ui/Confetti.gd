class_name Confetti
extends Control
## Coriandoli pixel per festeggiare un round vinto.

const COLS := ["#fe5f55", "#eac058", "#29d3ff", "#7dff6b", "#ff8a3d", "#ff7ad9", "#ffffff"]

var parts: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)


func burst(origin: Vector2, n: int = 90) -> void:
	for i in n:
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		var sp := randf_range(260.0, 620.0)
		parts.append({
			"p": origin, "v": Vector2(cos(a), sin(a)) * sp, "r": randf() * TAU, "vr": randf_range(-9.0, 9.0),
			"c": Color(COLS.pick_random()), "s": randf_range(6.0, 11.0), "life": randf_range(1.4, 2.4),
		})
	set_process(true)


func _process(delta: float) -> void:
	for p in parts:
		p["v"] = Vector2(p["v"].x * (1.0 - 0.6 * delta), p["v"].y + 900.0 * delta)
		p["p"] += p["v"] * delta
		p["r"] += p["vr"] * delta
		p["life"] -= delta
	parts = parts.filter(func(p) -> bool: return p["life"] > 0.0)
	queue_redraw()
	if parts.is_empty():
		set_process(false)


func _draw() -> void:
	for p in parts:
		draw_set_transform(p["p"], p["r"], Vector2.ONE)
		var col: Color = p["c"]
		col.a = clampf(p["life"], 0.0, 1.0)
		draw_rect(Rect2(-p["s"] / 2.0, -p["s"] * 0.3, p["s"], p["s"] * 0.6), col)
