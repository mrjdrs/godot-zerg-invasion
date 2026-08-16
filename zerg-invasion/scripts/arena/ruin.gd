extends StaticBody2D


func _ready() -> void:
	add_to_group("world")
	# Low rubble only — do not cast light shadows that black out the map.
	var occluder := get_node_or_null("LightOccluder2D") as LightOccluder2D
	if occluder != null:
		occluder.queue_free()
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null:
		sprite.scale = Vector2(0.14, 0.14)
		sprite.z_index = 1
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null and col.shape is RectangleShape2D:
		(col.shape as RectangleShape2D).size = Vector2(56, 56)
