extends CharacterBody2D

const SPEED := 155.0
const IDLE_SPEED := 28.0
const MAX_HEALTH := 30
const MELEE_DAMAGE := 8
const MELEE_RANGE := 42.0
const MELEE_COOLDOWN := 0.7
const SMELL_RANGE := 70.0
const SHOT_HEAR_RANGE := 380.0

signal died

var health: int = MAX_HEALTH
var alert_mode: bool = false
var alerted: bool = true
var _melee_cd := 0.0
var _player: Node2D
var _wander_dir := Vector2.RIGHT
var _wander_t := 0.0
var _sprite: Sprite2D
var _sprite_base_scale: Vector2 = Vector2.ONE
var _bob_t := 0.0
var _dying := false
var _base_modulate := Color.WHITE


func configure_alert(use_alert: bool, starts_alerted: bool) -> void:
	alert_mode = use_alert
	alerted = starts_alerted or not use_alert
	_base_modulate = Color.WHITE if alerted else Color(0.45, 0.35, 0.4)
	modulate = _base_modulate


func _ready() -> void:
	add_to_group("enemies")
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if _sprite:
		_sprite_base_scale = _sprite.scale
	_player = get_tree().get_first_node_in_group("player") as Node2D
	_wander_dir = Vector2.from_angle(randf() * TAU)
	if not alert_mode:
		alerted = true
	_base_modulate = Color(0.45, 0.35, 0.4) if alert_mode and not alerted else Color.WHITE
	modulate = _base_modulate


func _physics_process(delta: float) -> void:
	if _dying:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if _player.has_method("is_dead") and _player.is_dead():
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var to_player := _player.global_position - global_position
	var distance := to_player.length()
	_update_alert(to_player, distance)

	if not alerted:
		_wander_t -= delta
		if _wander_t <= 0.0:
			_wander_t = randf_range(0.8, 1.8)
			_wander_dir = Vector2.from_angle(randf() * TAU)
		velocity = _wander_dir * IDLE_SPEED
		_face_dir(_wander_dir)
		_update_move_bob(delta, true)
		move_and_slide()
		return

	if distance > 4.0:
		var direction := to_player / distance
		velocity = direction * SPEED
		_face_dir(direction)
		_update_move_bob(delta, true)
	else:
		velocity = Vector2.ZERO
		_update_move_bob(delta, false)
	move_and_slide()

	_melee_cd = maxf(0.0, _melee_cd - delta)
	if distance <= MELEE_RANGE and _melee_cd <= 0.0:
		_melee_cd = MELEE_COOLDOWN
		_play_attack(to_player.normalized() if distance > 0.01 else Vector2.RIGHT)
		if _player.has_method("take_damage"):
			_player.take_damage(MELEE_DAMAGE)


func _face_dir(dir: Vector2) -> void:
	# Top-down readable facing: flip only, no body spin.
	if _sprite and absf(dir.x) > 0.05:
		_sprite.flip_h = dir.x < 0.0


func _update_move_bob(delta: float, moving: bool) -> void:
	if _sprite == null:
		return
	if moving:
		_bob_t += delta * 12.0
		var bob := 1.0 + sin(_bob_t) * 0.07
		_sprite.scale = Vector2(_sprite_base_scale.x * bob, _sprite_base_scale.y * (2.0 - bob))
	else:
		_bob_t = 0.0
		_sprite.scale = _sprite_base_scale


func _play_attack(dir: Vector2) -> void:
	CombatSfx.play("zerg_attack", global_position, randf_range(0.9, 1.15), -2.0)
	CombatFx.spawn("melee_slash", global_position + dir * 18.0, dir.angle(), 0.035, 0.12)
	if _sprite == null:
		return
	var origin := _sprite.position
	var tw := create_tween()
	tw.tween_property(_sprite, "position", origin + dir * 10.0, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite, "position", origin, 0.12)


func _update_alert(to_player: Vector2, distance: float) -> void:
	if alerted or not alert_mode:
		return
	if distance <= SMELL_RANGE:
		_set_alerted()
		return
	if GameState.shot_recent(900) and global_position.distance_to(GameState.last_shot_pos) <= SHOT_HEAR_RANGE:
		_set_alerted()
		return
	if _player.get("flashlight_on") == true and distance < 240.0:
		var facing := _player_aim_dir()
		if facing.dot(to_player.normalized()) > 0.35:
			_set_alerted()


func _player_aim_dir() -> Vector2:
	if _player.has_method("get_aim_direction"):
		return _player.get_aim_direction()
	var aim = _player.get("aim_dir")
	if aim is Vector2 and (aim as Vector2).length_squared() > 0.01:
		return (aim as Vector2).normalized()
	return Vector2.RIGHT.rotated(_player.rotation)


func _set_alerted() -> void:
	alerted = true
	_base_modulate = Color.WHITE
	modulate = _base_modulate


func take_damage(amount: int) -> void:
	if _dying:
		return
	_set_alerted()
	health = maxi(0, health - amount)
	CombatSfx.play("hit", global_position, randf_range(0.85, 1.15), -1.0)
	CombatFx.spawn("hit_impact", global_position, randf() * TAU, 0.035, 0.12)
	_flash_hurt()
	if health <= 0:
		_die()


func _flash_hurt() -> void:
	var tw := create_tween()
	modulate = Color(1.0, 0.25, 0.25)
	tw.tween_property(self, "modulate", _base_modulate, 0.14)


func _die() -> void:
	_dying = true
	remove_from_group("enemies")
	died.emit()
	CombatSfx.play("zerg_death", global_position, randf_range(0.9, 1.1), 0.0)
	CombatFx.spawn("zerg_death", global_position, 0.0, 0.05, 0.28)
	collision_layer = 0
	collision_mask = 0
	var tw := create_tween()
	if _sprite:
		tw.tween_property(_sprite, "scale", _sprite_base_scale * Vector2(1.25, 0.55), 0.12)
		tw.parallel().tween_property(self, "modulate", Color(0.35, 0.05, 0.05, 0.0), 0.28)
	else:
		tw.tween_property(self, "modulate", Color(1, 1, 1, 0), 0.25)
	tw.tween_callback(queue_free)
