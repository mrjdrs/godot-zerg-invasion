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


func configure_alert(use_alert: bool, starts_alerted: bool) -> void:
	alert_mode = use_alert
	alerted = starts_alerted or not use_alert
	modulate = Color.WHITE if alerted else Color(0.45, 0.35, 0.4)


func _ready() -> void:
	add_to_group("enemies")
	_player = get_tree().get_first_node_in_group("player") as Node2D
	_wander_dir = Vector2.from_angle(randf() * TAU)
	if not alert_mode:
		alerted = true
	modulate = Color(0.45, 0.35, 0.4) if alert_mode and not alerted else Color.WHITE


func _physics_process(delta: float) -> void:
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
		rotation = _wander_dir.angle()
		move_and_slide()
		return

	if distance > 4.0:
		var direction := to_player / distance
		velocity = direction * SPEED
		rotation = direction.angle()
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	_melee_cd = maxf(0.0, _melee_cd - delta)
	if distance <= MELEE_RANGE and _melee_cd <= 0.0:
		_melee_cd = MELEE_COOLDOWN
		if _player.has_method("take_damage"):
			_player.take_damage(MELEE_DAMAGE)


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
		var facing := Vector2.RIGHT.rotated(_player.rotation)
		if facing.dot(to_player.normalized()) > 0.35:
			_set_alerted()


func _set_alerted() -> void:
	alerted = true
	modulate = Color.WHITE


func take_damage(amount: int) -> void:
	_set_alerted()
	health = maxi(0, health - amount)
	if health <= 0:
		died.emit()
		queue_free()
