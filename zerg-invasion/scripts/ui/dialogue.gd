extends CanvasLayer

signal finished

var _panel: ColorRect
var _label: Label
var _lines: Array[String] = []
var _index := 0
var _busy := false


func _ready() -> void:
	layer = 40
	_panel = ColorRect.new()
	_panel.color = Color(0.02, 0.03, 0.04, 0.88)
	_panel.position = Vector2(80, 480)
	_panel.size = Vector2(1120, 200)
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	_label = Label.new()
	_label.position = Vector2(24, 20)
	_label.size = Vector2(1070, 140)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 20)
	_panel.add_child(_label)
	var hint := Label.new()
	hint.text = "空格 / 左键 继续"
	hint.position = Vector2(24, 164)
	hint.add_theme_font_size_override("font_size", 14)
	_panel.add_child(hint)


func play(lines: Array) -> void:
	_lines.clear()
	for line in lines:
		_lines.append(str(line))
	_index = 0
	_busy = true
	_panel.visible = true
	var viewport := get_viewport()
	if viewport:
		viewport.gui_release_focus()
	_show_current()


func is_open() -> bool:
	return _busy


func close() -> void:
	var was_busy := _busy
	_busy = false
	_panel.visible = false
	_lines.clear()
	_index = 0
	if was_busy:
		finished.emit()


func _show_current() -> void:
	if _index >= _lines.size():
		_busy = false
		_panel.visible = false
		finished.emit()
		return
	_label.text = _lines[_index]


func _input(event: InputEvent) -> void:
	if not _busy:
		return
	if not _is_advance_event(event):
		return
	_index += 1
	_show_current()
	get_viewport().set_input_as_handled()


func _is_advance_event(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	var mouse := event as InputEventMouseButton
	if mouse and mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
		return true
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		return true
	return false
