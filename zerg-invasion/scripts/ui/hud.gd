extends CanvasLayer

@onready var _health_bar: ProgressBar = $Root/HealthBar
@onready var _health_label: Label = $Root/HealthLabel
@onready var _wave_label: Label = $Root/WaveLabel
@onready var _remain_label: Label = $Root/RemainLabel
@onready var _title_label: Label = $Root/TitleLabel
@onready var _result_panel: ColorRect = $Root/ResultPanel
@onready var _result_label: Label = $Root/ResultPanel/ResultLabel


func _ready() -> void:
	_title_label.text = "九区外围 · 虫潮来袭"
	_result_panel.visible = false


func setup(hp: int, max_hp: int) -> void:
	_result_panel.visible = false
	set_health(hp, max_hp)
	set_wave(1, 3)
	set_remaining(0)


func set_health(hp: int, max_hp: int) -> void:
	_health_bar.max_value = max_hp
	_health_bar.value = hp
	_health_label.text = "生命 %d / %d" % [hp, max_hp]


func set_wave(current: int, total: int) -> void:
	_wave_label.text = "波次 %d / %d" % [current, total]


func set_remaining(count: int) -> void:
	_remain_label.text = "剩余虫族 %d" % count


func show_result(won: bool) -> void:
	_result_panel.visible = true
	_result_label.text = "九区守住了\n按 R 重新开始" if won else "小队覆灭\n按 R 重新开始"
