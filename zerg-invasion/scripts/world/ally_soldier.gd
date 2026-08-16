extends CharacterBody2D

const BULLET_SCENE := preload("res://scenes/combat/bullet.tscn")
const SPEED := 195.0
const SHOT_RANGE := 280.0
const INTERVAL := 0.16
const DAMAGE := 18

var _cd := 0.0
var _sprite: Sprite2D
var _aim_dir: Vector2 = Vector2.RIGHT
var _sprite_base_scale: Vector2 = Vector2(0.12, 0.12)
var _bob_t := 0.0


func _ready() -> void:
	add_to_group("allies")
	collision_layer = 0
	collision_mask = 8
	motion_mode = MOTION_MODE_FLOATING
	_sprite = Sprite2D.new()
	_sprite.texture = preload("res://assets/generated/npc_ally.png")
	_sprite.scale = _sprite_base_scale
	add_child(_sprite)
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	col.shape = shape
	add_child(col)


func _physics_process(delta: float) -> void:
	var target := _nearest_enemy()
	if target == null:
		velocity = Vector2.ZERO
		_update_move_bob(delta, false)
		move_and_slide()
		return
	var to_enemy := target.global_position - global_position
	var distance := to_enemy.length()
	if distance > 4.0:
		_aim_dir = to_enemy / distance
		_face_dir(_aim_dir)
	if distance > SHOT_RANGE * 0.4:
		velocity = _aim_dir * SPEED
		_update_move_bob(delta, true)
	else:
		velocity = Vector2.ZERO
		_update_move_bob(delta, false)
	move_and_slide()
	_cd = maxf(0.0, _cd - delta)
	if _cd <= 0.0 and distance <= SHOT_RANGE:
		_cd = INTERVAL
		_shoot()


func _face_dir(dir: Vector2) -> void:
	if _sprite and absf(dir.x) > 0.05:
		_sprite.flip_h = dir.x < 0.0


func _update_move_bob(delta: float, moving: bool) -> void:
	if _sprite == null:
		return
	if moving:
		_bob_t += delta * 10.0
		var bob := 1.0 + sin(_bob_t) * 0.05
		_sprite.scale = Vector2(_sprite_base_scale.x * bob, _sprite_base_scale.y * (2.0 - bob))
	else:
		_bob_t = 0.0
		_sprite.scale = _sprite_base_scale


func _shoot() -> void:
	var bullet := BULLET_SCENE.instantiate()
	bullet.global_position = global_position + _aim_dir * 16.0
	bullet.global_rotation = _aim_dir.angle()
	if bullet.has_method("setup"):
		bullet.setup(760.0, DAMAGE)
	get_tree().current_scene.add_child(bullet)
	CombatSfx.play("rifle", global_position, randf_range(0.95, 1.05), -6.0)
	if _sprite:
		var origin := _sprite.position
		var tw := create_tween()
		tw.tween_property(_sprite, "position", origin - _aim_dir * 4.0, 0.04)
		tw.tween_property(_sprite, "position", origin, 0.06)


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
