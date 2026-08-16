extends CharacterBody2D

const SPEED := 220.0
const FIRE_INTERVAL := 0.15
const MAX_HEALTH := 100
const HURT_IFRAME := 0.45
const BULLET_SCENE := preload("res://scenes/combat/bullet.tscn")
const LIGHT_COOKIE := preload("res://assets/generated/light_cookie.png")

signal health_changed(current: int, maximum: int)
signal died

@onready var _muzzle: Marker2D = $Muzzle

var health: int = MAX_HEALTH
var _fire_cd := 0.0
var _hurt_cd := 0.0
var _dead := false


func _ready() -> void:
	add_to_group("player")
	$BodyLight.texture = LIGHT_COOKIE
	$Flashlight.texture = LIGHT_COOKIE
	health_changed.emit(health, MAX_HEALTH)


func _physics_process(delta: float) -> void:
	_hurt_cd = maxf(0.0, _hurt_cd - delta)
	if _dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * SPEED
	look_at(get_global_mouse_position())
	move_and_slide()

	_fire_cd = maxf(0.0, _fire_cd - delta)
	if Input.is_action_pressed("fire") and _fire_cd <= 0.0:
		_shoot()


func _shoot() -> void:
	_fire_cd = FIRE_INTERVAL
	var bullet := BULLET_SCENE.instantiate()
	bullet.global_position = _muzzle.global_position
	bullet.global_rotation = global_rotation
	get_tree().current_scene.add_child(bullet)


func take_damage(amount: int) -> void:
	if _dead or _hurt_cd > 0.0:
		return
	_hurt_cd = HURT_IFRAME
	health = maxi(0, health - amount)
	health_changed.emit(health, MAX_HEALTH)
	if health <= 0:
		_dead = true
		died.emit()


func is_dead() -> bool:
	return _dead
