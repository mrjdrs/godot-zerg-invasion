extends CharacterBody2D

const LIGHT_COOKIE := preload("res://assets/generated/light_cookie.png")
const BULLET_SCENE := preload("res://scenes/combat/bullet.tscn")
const HURT_IFRAME := 0.45
const HEAL_AMOUNT := 30
const WEAPONS := {
	"none": {"interval": 0.0, "damage": 0, "speed": 0.0, "muzzle": 12.0},
	"stick": {"interval": 0.55, "damage": 7, "speed": 0.0, "muzzle": 18.0, "melee": true, "range": 48.0},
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
var _stick_fx: Polygon2D
var _stick_flash := 0.0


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
	_ensure_stick_fx()
	if _stick_fx:
		_stick_fx.visible = weapon_id == "stick"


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
	_stick_flash = maxf(0.0, _stick_flash - delta)
	if _stick_fx and weapon_id == "stick":
		_stick_fx.color = Color(0.55, 0.38, 0.18, 0.95 if _stick_flash > 0.0 else 0.35)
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
	if bool(spec.get("melee", false)):
		_melee(spec)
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


func _melee(spec: Dictionary) -> void:
	_fire_cd = float(spec["interval"])
	_stick_flash = 0.14
	var space := get_world_2d().direct_space_state
	var circle := CircleShape2D.new()
	circle.radius = float(spec.get("range", 48.0))
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = circle
	params.transform = Transform2D(0.0, _muzzle.global_position)
	params.collision_mask = 2
	params.collide_with_bodies = true
	params.collide_with_areas = false
	params.exclude = [get_rid()]
	var facing := Vector2.RIGHT.rotated(global_rotation)
	for hit in space.intersect_shape(params, 8):
		var collider := hit.get("collider") as Node
		if collider == null or not collider.is_in_group("enemies"):
			continue
		var to_enemy: Vector2 = collider.global_position - global_position
		if to_enemy.length_squared() > 4.0 and facing.dot(to_enemy.normalized()) < 0.12:
			continue
		if collider.has_method("take_damage"):
			collider.take_damage(int(spec["damage"]))
		if collider is Node2D:
			(collider as Node2D).global_position += facing * 26.0


func _ensure_stick_fx() -> void:
	if _stick_fx != null:
		return
	_stick_fx = Polygon2D.new()
	_stick_fx.polygon = PackedVector2Array([Vector2(10, -3), Vector2(48, -2), Vector2(48, 2), Vector2(10, 3)])
	_stick_fx.color = Color(0.55, 0.38, 0.18, 0.35)
	_stick_fx.visible = false
	add_child(_stick_fx)


func take_damage(amount: int) -> void:
	if _dead or _hurt_cd > 0.0:
		return
	_hurt_cd = HURT_IFRAME
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	if health <= 0:
		_dead = true
		died.emit()


func revive(amount: int) -> void:
	_dead = false
	health = clampi(amount, 1, max_health)
	_hurt_cd = 0.8
	health_changed.emit(health, max_health)


func set_invulnerable(seconds: float) -> void:
	_hurt_cd = maxf(_hurt_cd, seconds)


func grant_weapon(id: String) -> void:
	weapon_id = id
	GameState.weapon_id = id
	if id == "pistol" and GameState.ammo < 12:
		GameState.ammo = 12
	ammo_changed.emit(GameState.ammo)
	_apply_loadout()


func is_dead() -> bool:
	return _dead
