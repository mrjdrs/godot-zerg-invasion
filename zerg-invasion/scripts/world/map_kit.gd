class_name MapKit
extends RefCounted

const RUIN_SCENE := preload("res://scenes/arena/ruin.tscn")
const ZERG_SCENE := preload("res://scenes/enemies/zergling.tscn")
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const LIGHT_COOKIE := preload("res://assets/generated/light_cookie.png")
const GROUND_TEX := preload("res://assets/generated/ground.png")


static func add_ground(parent: Node, size: Vector2) -> void:
	var ground := Sprite2D.new()
	ground.name = "Ground"
	ground.texture = GROUND_TEX
	ground.region_enabled = true
	ground.region_rect = Rect2(Vector2.ZERO, size)
	ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	parent.add_child(ground)


static func add_bounds(parent: Node, half: Vector2) -> void:
	_add_wall(parent, Vector2(0.0, -half.y - 20.0), Vector2(half.x * 2.0 + 80.0, 40.0))
	_add_wall(parent, Vector2(0.0, half.y + 20.0), Vector2(half.x * 2.0 + 80.0, 40.0))
	_add_wall(parent, Vector2(-half.x - 20.0, 0.0), Vector2(40.0, half.y * 2.0 + 80.0))
	_add_wall(parent, Vector2(half.x + 20.0, 0.0), Vector2(40.0, half.y * 2.0 + 80.0))


static func _add_wall(parent: Node, pos: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	body.add_to_group("world")
	body.position = pos
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


static func add_ruin(parent: Node, pos: Vector2) -> Node:
	var ruin := RUIN_SCENE.instantiate()
	parent.add_child(ruin)
	ruin.global_position = pos
	return ruin


static func add_lamp(parent: Node, pos: Vector2, energy: float = 1.0, scale: float = 3.2) -> PointLight2D:
	var light := PointLight2D.new()
	light.position = pos
	light.texture = LIGHT_COOKIE
	light.energy = energy
	light.texture_scale = scale
	light.color = Color(1.0, 0.88, 0.7)
	light.shadow_enabled = true
	parent.add_child(light)
	return light


static func add_modulate(parent: Node, color: Color) -> CanvasModulate:
	var modulate := CanvasModulate.new()
	modulate.color = color
	parent.add_child(modulate)
	return modulate


static func add_player(parent: Node, pos: Vector2) -> Node:
	var player := PLAYER_SCENE.instantiate()
	parent.add_child(player)
	player.global_position = pos
	return player


static func add_zerg(parent: Node, pos: Vector2, alert_mode: bool = true, starts_alerted: bool = false) -> Node:
	var zerg := ZERG_SCENE.instantiate()
	parent.add_child(zerg)
	zerg.global_position = pos
	if zerg.has_method("configure_alert"):
		zerg.configure_alert(alert_mode, starts_alerted)
	return zerg
