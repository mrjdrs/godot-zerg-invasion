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
@export var hub_mode: bool = false

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _muzzle: Marker2D = $Muzzle
@onready var _body_light: PointLight2D = $BodyLight
@onready var _flashlight: PointLight2D = $Flashlight

var max_health: int = 80
var health: int = 80
var move_speed: float = 200.0
var weapon_id: String = "none"
var flashlight_on: bool = true
var aim_dir: Vector2 = Vector2.RIGHT
var _fire_cd := 0.0
var _hurt_cd := 0.0
var _dead := false
var _muzzle_dist := 14.0
var _sprite_base_scale: Vector2 = Vector2.ONE
var _bob_t := 0.0


func _ready() -> void:
	add_to_group("player")
	# Guard against oversized scene overrides (opaque character plates ~1k–1.5k px).
	if _sprite.scale.x > 0.2 or _sprite.scale.y > 0.2:
		_sprite.scale = Vector2(0.08, 0.08)
	_sprite_base_scale = _sprite.scale
	_body_light.texture = LIGHT_COOKIE
	_flashlight.texture = LIGHT_COOKIE
	_apply_loadout()
	health = max_health
	health_changed.emit(health, max_health)
	ammo_changed.emit(GameState.ammo)
	if hub_mode:
		flashlight_on = false
		_body_light.enabled = false
		_flashlight.enabled = false
	else:
		_apply_flashlight()


func apply_loadout() -> void:
	_apply_loadout()


func _apply_loadout() -> void:
	weapon_id = override_weapon if override_weapon != "" else GameState.weapon_id
	max_health = GameState.get_max_health()
	move_speed = GameState.get_speed()
	if weapon_id == "none":
		_muzzle_dist = 12.0
	else:
		var spec: Dictionary = WEAPONS.get(weapon_id, WEAPONS["pistol"])
		_muzzle_dist = float(spec["muzzle"])
	_muzzle.position = aim_dir * _muzzle_dist


func _physics_process(delta: float) -> void:
	_hurt_cd = maxf(0.0, _hurt_cd - delta)
	if _dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if not hub_mode and Input.is_action_just_pressed("flashlight"):
		flashlight_on = not flashlight_on
		_apply_flashlight()
		flashlight_changed.emit(flashlight_on)

	if not hub_mode and Input.is_action_just_pressed("heal"):
		_try_heal()

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := move_speed
	if RunSession.active and RunSession.is_overweight():
		speed *= 0.72
	velocity = direction * speed
	_update_facing()
	_update_move_bob(delta, direction.length() > 0.1)
	move_and_slide()

	if hub_mode:
		return

	_fire_cd = maxf(0.0, _fire_cd - delta)
	if Input.is_action_pressed("fire") and _fire_cd <= 0.0:
		_shoot()


func _update_facing() -> void:
	var to_mouse := get_global_mouse_position() - global_position
	if to_mouse.length_squared() > 4.0:
		aim_dir = to_mouse.normalized()
	# Body stays upright; only aim gear follows the mouse (top-down feel).
	_muzzle.position = aim_dir * _muzzle_dist
	_muzzle.rotation = aim_dir.angle()
	_flashlight.position = aim_dir * 36.0
	if absf(aim_dir.x) > 0.05:
		_sprite.flip_h = aim_dir.x < 0.0


func _update_move_bob(delta: float, moving: bool) -> void:
	if moving:
		_bob_t += delta * 10.0
		var bob := 1.0 + sin(_bob_t) * 0.05
		_sprite.scale = Vector2(_sprite_base_scale.x * bob, _sprite_base_scale.y * (2.0 - bob))
	else:
		_bob_t = 0.0
		_sprite.scale = _sprite_base_scale


func get_aim_direction() -> Vector2:
	return aim_dir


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
	bullet.global_rotation = aim_dir.angle()
	if bullet.has_method("setup"):
		bullet.setup(float(spec["speed"]), int(spec["damage"]))
	get_tree().current_scene.add_child(bullet)
	GameState.report_shot(global_position)
	ammo_changed.emit(GameState.ammo)
	_play_gun_feedback(weapon_id == "rifle")


func _play_gun_feedback(is_rifle: bool) -> void:
	CombatSfx.play("rifle" if is_rifle else "gunshot", global_position, randf_range(0.94, 1.06), -2.0)
	CombatFx.spawn("muzzle_flash", _muzzle.global_position, aim_dir.angle(), 0.03, 0.1)
	_punch_sprite(-aim_dir * 5.0, 0.08)


func _melee(spec: Dictionary) -> void:
	_fire_cd = float(spec["interval"])
	CombatSfx.play("melee_swing", global_position, randf_range(0.92, 1.08), -4.0)
	CombatFx.spawn("melee_slash", global_position + aim_dir * 28.0, aim_dir.angle(), 0.04, 0.12)
	_punch_sprite(aim_dir * 8.0, 0.1)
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
	var facing := aim_dir
	var hit_any := false
	for hit in space.intersect_shape(params, 8):
		var collider := hit.get("collider") as Node
		if collider == null or not collider.is_in_group("enemies"):
			continue
		var to_enemy: Vector2 = collider.global_position - global_position
		if to_enemy.length_squared() > 4.0 and facing.dot(to_enemy.normalized()) < 0.12:
			continue
		hit_any = true
		if collider.has_method("take_damage"):
			collider.take_damage(int(spec["damage"]))
		if collider is Node2D:
			(collider as Node2D).global_position += facing * 26.0
	if hit_any:
		CombatSfx.play("hit", global_position, randf_range(0.9, 1.1), -1.0)
		CombatFx.spawn("hit_impact", global_position + aim_dir * 36.0, aim_dir.angle(), 0.035, 0.12)


func _punch_sprite(offset: Vector2, duration: float) -> void:
	var tw := create_tween()
	var origin := Vector2.ZERO
	tw.tween_property(_sprite, "position", origin + offset, duration * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite, "position", origin, duration * 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func take_damage(amount: int) -> void:
	if _dead or _hurt_cd > 0.0:
		return
	_hurt_cd = HURT_IFRAME
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	CombatSfx.play("player_hurt", global_position, randf_range(0.95, 1.05), -1.0)
	CombatFx.spawn("hit_impact", global_position, 0.0, 0.03, 0.12)
	_flash_hurt()
	if health <= 0:
		_dead = true
		died.emit()


func _flash_hurt() -> void:
	var tw := create_tween()
	_sprite.modulate = Color(1.0, 0.35, 0.35)
	tw.tween_property(_sprite, "modulate", Color.WHITE, 0.18)


func revive(amount: int) -> void:
	_dead = false
	health = clampi(amount, 1, max_health)
	_hurt_cd = 0.8
	_sprite.modulate = Color.WHITE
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
