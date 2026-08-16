extends Area2D

signal interacted

@export var prompt: String = "按 E 交谈"
var _inside := false
var _label: Label


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 36.0
	col.shape = shape
	add_child(col)
	body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			_inside = true
			if _label:
				_label.visible = true
	)
	body_exited.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			_inside = false
			if _label:
				_label.visible = false
	)
	_label = Label.new()
	_label.name = "Prompt"
	_label.text = prompt
	_label.position = Vector2(-48, -42)
	_label.add_theme_font_size_override("font_size", 13)
	_label.visible = false
	add_child(_label)


func _process(_delta: float) -> void:
	if _inside and Input.is_action_just_pressed("interact"):
		interacted.emit()
