extends Area2D

signal collected

const CRATE_TEX := preload("res://assets/generated/loot_crate.png")

@export var loot_value: int = 12
@export var label_text: String = "物资箱"

var _taken := false


func _ready() -> void:
	monitoring = true
	collision_layer = 0
	collision_mask = 1
	_ensure_shape(22.0)
	var sprite := Sprite2D.new()
	sprite.texture = CRATE_TEX
	sprite.scale = Vector2(0.04, 0.04)
	add_child(sprite)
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
