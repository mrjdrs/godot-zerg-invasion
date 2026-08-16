extends Area2D

signal picked

@export var weapon_id: String = "pistol"
@export var prompt: String = "按 E 拾取手枪"


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 20.0
	col.shape = shape
	add_child(col)
	var label := Label.new()
	label.text = prompt
	label.position = Vector2(-48, -36)
	label.add_theme_font_size_override("font_size", 13)
	add_child(label)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if body.has_method("grant_weapon"):
		body.grant_weapon(weapon_id)
	picked.emit()
	queue_free()
