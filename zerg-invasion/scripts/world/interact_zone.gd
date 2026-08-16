extends Area2D

signal interacted

@export var prompt: String = "按 E 交谈"
var _inside := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 28.0
	col.shape = shape
	add_child(col)
	body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			_inside = true
	)
	body_exited.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			_inside = false
	)
	var label := Label.new()
	label.name = "Prompt"
	label.text = prompt
	label.position = Vector2(-40, -40)
	label.add_theme_font_size_override("font_size", 13)
	add_child(label)


func _process(_delta: float) -> void:
	if _inside and Input.is_action_just_pressed("interact"):
		interacted.emit()
