extends CharacterBody2D

const SPEED := 155.0
const MAX_HEALTH := 30
const MELEE_DAMAGE := 8
const MELEE_RANGE := 42.0
const MELEE_COOLDOWN := 0.7

signal died

var health: int = MAX_HEALTH
var _melee_cd := 0.0
var _player: Node2D


func _ready() -> void:
	add_to_group("enemies")
	_player = get_tree().get_first_node_in_group("player") as Node2D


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


func take_damage(amount: int) -> void:
	health = maxi(0, health - amount)
	if health <= 0:
		died.emit()
		queue_free()
