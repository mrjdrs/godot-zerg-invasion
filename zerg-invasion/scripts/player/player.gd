extends CharacterBody2D

const LIGHT_COOKIE := preload("res://assets/generated/light_cookie.png")
const BULLET_SCENE := preload("res://scenes/combat/bullet.tscn")
const HURT_IFRAME := 0.45
const HEAL_AMOUNT := 30
const WEAPONS := {
	"none": {"interval": 0.0, "damage": 0, "speed": 0.0, "muzzle": 12.0},
	"pistol": {"interval": 0.38, "damage": 10, "speed": 620.0, "muzzle": 14.0},
	"rifle": {"interval": 0.15, "damage": 12, "speed": 720.0, "muzzle": 12.0},
}

signal health_changed(current: int, maximum: int)
signal ammo_changed(current: int)
signal died
signal flashlight_changed(enabled: bool)

@export var override_weapon: String = ""

@onready var _muzzle: Marker2D = $Muzzle
@onready var _body_light: PointLight2D = $BodyLight
@onready var _flashlight: PointLight2D = $Flashlight

var max_health: int = 80
var health: int = 80
var move_speed: float = 200.0
var weapon_id: String = "none"
var flashlight_on: bool = true
var _fire_cd := 0.0
var _hurt_cd := 0.0
var _dead := false


func _ready() -> void:
	add_to_group("player")
	_body_light.texture = LIGHT_COOKIE
	_flashlight.texture = LIGHT_COOKIE
	_apply_loadout()
	health = max_health
	health_changed.emit(health, max_health)
	ammo_changed.emit(GameState.ammo)
	_apply_flashlight()


func apply_loadout() -> void:
	_apply_loadout()


func _apply_loadout() -> void:
	weapon_id = override_weapon if override_weapon != "" else GameState.weapon_id
	max_health = GameState.get_max_health()
	move_speed = GameState.get_speed()
	if weapon_id == "none":
		_muzzle.position = Vector2(12, 0)
	else:
		var spec: Dictionary = WEAPONS.get(weapon_id, WEAPONS["pistol"])
		_muzzle.position = Vector2(spec["muzzle"], 0.0)


func _physics_process(delta: float) -> void:
	_hurt_cd = maxf(0.0, _hurt_cd - delta)
	if _dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if Input.is_action_just_pressed("flashlight"):
		flashlight_on = not flashlight_on
		_apply_flashlight()
		flashlight_changed.emit(flashlight_on)

	if Input.is_action_just_pressed("heal"):
		_try_heal()

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := move_speed
	if RunSession.active and RunSession.is_overweight():
		speed *= 0.72
	velocity = direction * speed
	look_at(get_global_mouse_position())
	move_and_slide()

	_fire_cd = maxf(0.0, _fire_cd - delta)
	if Input.is_action_pressed("fire") and _fire_cd <= 0.0:
		_shoot()


func _apply_flashlight() -> void:
	_flashlight.enabled = flashlight_on
	_flashlight.energy = 2.0 if flashlight_on else 0.0
	_body_light.energy = 1.1 if flashlight_on else 0.55


func _try_heal() -> void:
	if _dead or health >= max_health:
		return
	if not GameState.use_medkit():
		return
	health = mini(max_health, health + HEAL_AMOUNT)
	health_changed.emit(health, max_health)


func _shoot() -> void:
	if weapon_id == "none" or not WEAPONS.has(weapon_id):
		return
	var spec: Dictionary = WEAPONS[weapon_id]
	if int(spec["damage"]) <= 0:
		return
	if not GameState.spend_ammo(1):
		return
	_fire_cd = float(spec["interval"])
	var bullet := BULLET_SCENE.instantiate()
	bullet.global_position = _muzzle.global_position
	bullet.global_rotation = global_rotation
	if bullet.has_method("setup"):
		bullet.setup(float(spec["speed"]), int(spec["damage"]))
	get_tree().current_scene.add_child(bullet)
	GameState.report_shot(global_position)
	ammo_changed.emit(GameState.ammo)


func take_damage(amount: int) -> void:
	if _dead or _hurt_cd > 0.0:
		return
	_hurt_cd = HURT_IFRAME
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	if health <= 0:
		_dead = true
		died.emit()


func grant_weapon(id: String) -> void:
	weapon_id = id
	GameState.weapon_id = id
	if id == "pistol" and GameState.ammo < 12:
		GameState.ammo = 12
	ammo_changed.emit(GameState.ammo)
	_apply_loadout()


func is_dead() -> bool:
	return _dead
