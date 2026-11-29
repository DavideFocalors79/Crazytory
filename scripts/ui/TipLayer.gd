class_name TipLayer
extends CanvasLayer
## Fumetto con nome e descrizione che segue la carta sotto il cursore (o selezionata).

var bubble: PanelContainer
var title_label: Label
var desc_label: Label
var tag_panel: PanelContainer
var tag_label: Label
var owner_card: Card = null


func _ready() -> void:
	layer = 60
	add_to_group("tips")
	bubble = PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.custom_minimum_size = Vector2(230, 0)
	bubble.add_theme_stylebox_override("panel", Style.box(Color("#1e2b2d"), Color("#dfe7e9"), 5, 10, 3, Style.SHADOW, 12, 10))
	bubble.visible = false
	add_child(bubble)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(v)
	title_label = Style.label("", 20, Style.TXT, true)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.custom_minimum_size.x = 204
	v.add_child(title_label)
	desc_label = Style.label("", 15, Color("#c8d4d6"))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.custom_minimum_size.x = 204
	v.add_child(desc_label)
	tag_panel = PanelContainer.new()
	tag_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tag_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_label = Style.label("", 13, Color.WHITE, true)
	tag_panel.add_child(tag_label)
	v.add_child(tag_panel)
	set_process(false)


func show_for(card: Card) -> void:
	owner_card = card
	title_label.text = str(card.data.get("name", ""))
	desc_label.text = str(card.data.get("desc", ""))
	desc_label.visible = desc_label.text != ""
	var col: Color = card.data.get("tag_col", Style.MUTED)
	tag_label.text = str(card.data.get("tag", ""))
	tag_panel.visible = tag_label.text != ""
	tag_panel.add_theme_stylebox_override("panel", Style.box(col, Style.LINE, 0, 6, 0, Style.SHADOW, 8, 2))
	bubble.reset_size()
	bubble.visible = true
	set_process(true)
	_place()


func hide_for(card: Card) -> void:
	if owner_card == card:
		owner_card = null
		bubble.visible = false
		set_process(false)


func _process(_delta: float) -> void:
	if owner_card == null or not is_instance_valid(owner_card) or not owner_card.is_visible_in_tree():
		owner_card = null
		bubble.visible = false
		set_process(false)
		return
	_place()


func _place() -> void:
	var r := owner_card.get_global_rect()
	var vp := get_viewport().get_visible_rect().size
	var sz := bubble.size
	var x := clampf(r.position.x + r.size.x / 2.0 - sz.x / 2.0, 6.0, maxf(6.0, vp.x - sz.x - 6.0))
	var y := r.position.y - sz.y - 18.0
	if y < 6.0:
		y = r.end.y + 12.0
	bubble.position = Vector2(x, y)
