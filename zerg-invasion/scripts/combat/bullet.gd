extends Area2D

var speed: float = 720.0
var damage: int = 12
var _age := 0.0
const LIFETIME := 1.2


func setup(shot_speed: float, shot_damage: int) -> void:
	speed = shot_speed
	damage = shot_damage


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += Vector2.RIGHT.rotated(rotation) * speed * delta
	_age += delta
	if _age >= LIFETIME:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("enemies") and body.has_method("take_damage"):
		body.take_damage(damage)
		queue_free()
	elif body.is_in_group("world"):
		queue_free()
