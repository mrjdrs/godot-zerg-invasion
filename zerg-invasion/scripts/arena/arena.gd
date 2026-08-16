extends Node2D

const WAVE_COUNTS := [4, 8, 12]
const WAVE_DELAY := 1.6
const ZERGLING_SCENE := preload("res://scenes/enemies/zergling.tscn")

@onready var _player: CharacterBody2D = $Player
@onready var _hud: CanvasLayer = $HUD
@onready var _spawn_points: Node2D = $SpawnPoints
@onready var _enemies: Node2D = $Enemies

var _wave_index := 0
var _alive := 0
var _game_over := false
var _wave_pending := false


func _ready() -> void:
	var cookie := preload("res://assets/generated/light_cookie.png")
	$Lamp1/Light.texture = cookie
	$Lamp2/Light.texture = cookie
	_player.health_changed.connect(_on_player_health_changed)
	_player.died.connect(_on_player_died)
	_hud.setup(_player.health, _player.max_health)
	get_tree().create_timer(0.8).timeout.connect(_start_wave, CONNECT_ONE_SHOT)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()


func _start_wave() -> void:
	_wave_pending = false
	if _game_over:
		return
	if _wave_index >= WAVE_COUNTS.size():
		_game_over = true
		_hud.show_result(true)
		return
	var count: int = WAVE_COUNTS[_wave_index]
	_wave_index += 1
	_hud.set_wave(_wave_index, WAVE_COUNTS.size())
	_spawn_wave(count)


func _spawn_wave(count: int) -> void:
	var points := _spawn_points.get_children()
	if points.is_empty():
		return
	_alive = 0
	for i in count:
		var spawn := points[i % points.size()] as Node2D
		var zerg := ZERGLING_SCENE.instantiate() as Node2D
		_enemies.add_child(zerg)
		zerg.global_position = spawn.global_position + Vector2(randf_range(-28.0, 28.0), randf_range(-28.0, 28.0))
		zerg.died.connect(_on_zerg_died)
		_alive += 1
	_hud.set_remaining(_alive)


func _on_zerg_died() -> void:
	call_deferred("_refresh_alive")


func _refresh_alive() -> void:
	_alive = 0
	for child in _enemies.get_children():
		if not is_instance_valid(child) or child.is_queued_for_deletion():
			continue
		if child.is_in_group("enemies"):
			_alive += 1
	_hud.set_remaining(_alive)
	if _alive == 0 and not _game_over and not _wave_pending:
		_wave_pending = true
		get_tree().create_timer(WAVE_DELAY).timeout.connect(_start_wave, CONNECT_ONE_SHOT)


func _on_player_health_changed(current: int, maximum: int) -> void:
	_hud.set_health(current, maximum)


func _on_player_died() -> void:
	_game_over = true
	_hud.show_result(false)
