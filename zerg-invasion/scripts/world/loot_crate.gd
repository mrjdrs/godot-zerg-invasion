extends Area2D

signal collected

@export var loot_value: int = 12
@export var label_text: String = "物资箱"

var _taken := false


func _ready() -> void:
	monitoring = true
	collision_layer = 0
	collision_mask = 1
	_ensure_shape(22.0)
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([Vector2(-12, -10), Vector2(12, -10), Vector2(12, 10), Vector2(-12, 10)])
	poly.color = Color(0.62, 0.48, 0.22)
	add_child(poly)
	body_entered.connect(_on_body_entered)
	var label := Label.new()
	label.text = label_text
	label.position = Vector2(-28, -36)
	label.add_theme_font_size_override("font_size", 12)
	add_child(label)


func _ensure_shape(radius: float) -> void:
	if get_node_or_null("CollisionShape2D") != null:
		return
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	col.shape = shape
	add_child(col)


func _on_body_entered(body: Node) -> void:
	if _taken or not body.is_in_group("player"):
		return
	_taken = true
	RunSession.add_loot(loot_value)
	collected.emit()
	queue_free()
