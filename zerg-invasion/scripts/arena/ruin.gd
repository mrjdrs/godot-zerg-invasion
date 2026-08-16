extends StaticBody2D


func _ready() -> void:
	add_to_group("world")
	var occluder := $LightOccluder2D as LightOccluder2D
	if occluder.occluder == null:
		var polygon := OccluderPolygon2D.new()
		polygon.polygon = PackedVector2Array([
			Vector2(-48, -48),
			Vector2(48, -48),
			Vector2(48, 48),
			Vector2(-48, 48),
		])
		occluder.occluder = polygon
