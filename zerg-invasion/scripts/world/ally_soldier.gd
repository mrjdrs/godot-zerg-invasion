extends CharacterBody2D

const BULLET_SCENE := preload("res://scenes/combat/bullet.tscn")
const SPEED := 195.0
const SHOT_RANGE := 280.0
const INTERVAL := 0.16
const DAMAGE := 18

var _cd := 0.0


func _ready() -> void:
	add_to_group("allies")
	collision_layer = 0
	collision_mask = 8
	motion_mode = MOTION_MODE_FLOATING
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(-10, -16), Vector2(10, -16), Vector2(10, 16), Vector2(-10, 16)])
	body.color = Color(0.32, 0.42, 0.26)
	add_child(body)
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	var target := _nearest_enemy()
	if target == null:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var to_enemy := target.global_position - global_position
	var distance := to_enemy.length()
	if distance > 4.0:
		rotation = to_enemy.angle()
	if distance > SHOT_RANGE * 0.4:
		velocity = to_enemy / distance * SPEED
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	_cd = maxf(0.0, _cd - delta)
	if _cd <= 0.0 and distance <= SHOT_RANGE:
		_cd = INTERVAL
		_shoot()


func _shoot() -> void:
	var bullet := BULLET_SCENE.instantiate()
	bullet.global_position = global_position + Vector2.RIGHT.rotated(rotation) * 16.0
	bullet.global_rotation = rotation
	if bullet.has_method("setup"):
		bullet.setup(760.0, DAMAGE)
	get_tree().current_scene.add_child(bullet)


func _nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var d := global_position.distance_squared_to(enemy.global_position)
		if d < best_d:
			best_d = d
			best = enemy
	return best
