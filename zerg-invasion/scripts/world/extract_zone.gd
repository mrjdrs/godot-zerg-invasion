extends Area2D

signal extracted

@export var hint: String = "撤离点"

var _player_inside := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 48.0
	col.shape = shape
	add_child(col)
	body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			_player_inside = true
	)
	body_exited.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			_player_inside = false
	)
	var label := Label.new()
	label.text = hint
	label.position = Vector2(-36, -42)
	label.add_theme_font_size_override("font_size", 14)
	add_child(label)


func _process(_delta: float) -> void:
	if _player_inside and Input.is_action_just_pressed("interact") and RunSession.can_extract():
		extracted.emit()
