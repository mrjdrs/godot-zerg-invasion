extends CanvasLayer

signal result_continue

var _health_bar: ProgressBar
var _health_label: Label
var _ammo_label: Label
var _obj_label: Label
var _loot_label: Label
var _hint_label: Label
var _result: ColorRect
var _result_label: Label
var _title: Label


func _ready() -> void:
	layer = 20
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_title = _label(root, Vector2(24, 16), 20, "任务")
	_health_bar = ProgressBar.new()
	_health_bar.position = Vector2(24, 48)
	_health_bar.size = Vector2(260, 16)
	_health_bar.show_percentage = false
	_health_bar.modulate = Color(0.35, 0.85, 0.4)
	root.add_child(_health_bar)
	_health_label = _label(root, Vector2(24, 68), 14, "生命")
	_ammo_label = _label(root, Vector2(24, 90), 14, "弹药")
	_obj_label = _label(root, Vector2(24, 114), 16, "目标")
	_loot_label = _label(root, Vector2(24, 138), 14, "物资")
	_hint_label = _label(root, Vector2(24, 164), 13, "F 手电  E 交互  Q 医药")

	_result = ColorRect.new()
	_result.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result.color = Color(0, 0, 0, 0.72)
	_result.visible = false
	_result.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_result)
	_result_label = Label.new()
	_result_label.set_anchors_preset(Control.PRESET_CENTER)
	_result_label.offset_left = -280
	_result_label.offset_right = 280
	_result_label.offset_top = -80
	_result_label.offset_bottom = 80
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_result_label.add_theme_font_size_override("font_size", 28)
	_result.add_child(_result_label)


func _label(parent: Node, pos: Vector2, size: int, text: String) -> Label:
	var lab := Label.new()
	lab.position = pos
	lab.text = text
	lab.add_theme_font_size_override("font_size", size)
	lab.add_theme_color_override("font_outline_color", Color.BLACK)
	lab.add_theme_constant_override("outline_size", 5)
	parent.add_child(lab)
	return lab


func set_title(text: String) -> void:
	_title.text = text


func set_health(hp: int, max_hp: int) -> void:
	_health_bar.max_value = max_hp
	_health_bar.value = hp
	_health_label.text = "生命 %d / %d" % [hp, max_hp]


func set_ammo(amount: int) -> void:
	_ammo_label.text = "5.56×%d 发" % amount


func set_ammo_text(text: String) -> void:
	_ammo_label.text = text


func set_objective(text: String) -> void:
	_obj_label.text = text


func set_loot(count: int, quota: int, value: int, carry: int) -> void:
	var heavy := "  超重减速" if count > carry else ""
	_loot_label.text = "物资 %d/%d  价值 %d  负重 %d/%d%s" % [count, quota, value, count, carry, heavy]


func set_hint(text: String) -> void:
	_hint_label.text = text


func show_result(text: String) -> void:
	_result_label.text = text
	_result.visible = true


func is_result_visible() -> bool:
	return _result.visible


func _unhandled_input(event: InputEvent) -> void:
	if _result.visible and event.is_action_pressed("interact"):
		result_continue.emit()
	if _result.visible and event.is_action_pressed("restart"):
		result_continue.emit()
