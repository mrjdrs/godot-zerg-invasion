extends "res://scripts/missions/mission_common.gd"

const WAVE_COUNTS := [6, 10]
var _holding := false
var _wave := 0
var _alive := 0
var _enemies: Node2D


func _ready() -> void:
	var half := Vector2(900, 800)
	setup_world(half, Color(0.13, 0.13, 0.17), MapKitLib.GROUND_TEX)
	MapKitLib.add_room(self, Vector2(0, 0), Vector2(220, 180), ["n", "s", "e", "w"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(-360, -220), Vector2(150, 120), ["e", "s"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(360, 180), Vector2(150, 120), ["w", "n"], MapKitLib.WALL_TEX)
	MapKitLib.add_wall_run(self, Vector2(-120, 360), Vector2(120, 360), [Vector2(0, 360)], 130.0)
	MapKitLib.add_blocker(self, Vector2(-200, 80), MapKitLib.WALL_TEX, 0.18, Vector2(120, 48))
	MapKitLib.add_blocker(self, Vector2(220, -60), MapKitLib.WALL_TEX, 0.18, Vector2(120, 48))
	MapKitLib.add_ruin(self, Vector2(-280, -180))
	MapKitLib.add_ruin(self, Vector2(320, 140))
	MapKitLib.add_ruin(self, Vector2(420, -340))
	MapKitLib.add_lamp(self, Vector2(-200, -80), 0.7, 3.0)
	MapKitLib.add_lamp(self, Vector2(260, 80), 0.6, 2.8)

	RunSession.begin("trial", 1)
	spawn_player(Vector2(0, 0))
	player.override_weapon = "rifle"
	player.apply_loadout()
	var brief := GameState.get_briefing()
	hud.set_title(str(brief.get("title", "夜间紧急搜寻")))
	hud.set_objective(str(brief.get("objective", "把最后一箱物资送到南侧撤离灯，然后断后。")))
	hud.set_ammo(GameState.ammo)
	hud.set_loot(0, 1, 0, GameState.get_carry())

	_enemies = Node2D.new()
	_enemies.name = "Enemies"
	add_child(_enemies)
	add_crate(Vector2(-360, -220), 20, str(brief.get("crate", "最后一箱")))
	add_extract(Vector2(0, 560))

	play_lines(brief.get("field_lines", [
		"队长：这票变了。虫潮截道。",
		"你留下断后。步枪给你。灯不能灭。",
		"把箱子送到撤离点，再挡住两波。",
	]))


func _on_extracted() -> void:
	if _holding or _ended:
		return
	if not RunSession.can_extract():
		return
	_holding = true
	hud.set_objective("守住撤离灯。击退虫潮。")
	_start_wave()


func _start_wave() -> void:
	if _wave >= WAVE_COUNTS.size():
		_win()
		return
	var count: int = WAVE_COUNTS[_wave]
	_wave += 1
	hud.set_objective("守住撤离灯 · 第 %d / %d 波" % [_wave, WAVE_COUNTS.size()])
	var points := [Vector2(-700, 200), Vector2(700, 200), Vector2(-400, -500), Vector2(400, -500), Vector2(0, -650)]
	_alive = 0
	for i in count:
		var zerg: Node = MapKitLib.add_zerg(_enemies, points[i % points.size()] + Vector2(randf_range(-30, 30), randf_range(-30, 30)), false, true)
		zerg.died.connect(_on_zerg_died)
		_alive += 1


func _on_zerg_died() -> void:
	call_deferred("_refresh")


func _refresh() -> void:
	_alive = 0
	for child in _enemies.get_children():
		if is_instance_valid(child) and not child.is_queued_for_deletion():
			_alive += 1
	if _alive == 0 and _holding and not _ended:
		get_tree().create_timer(1.2).timeout.connect(_start_wave, CONNECT_ONE_SHOT)


func _win() -> void:
	if _ended:
		return
	_ended = true
	if dialogue and dialogue.has_method("close"):
		dialogue.close()
	RunSession.succeed()
	GameState.complete_trial()
	hud.show_result("九区守住了这一夜\n你进入火力组\n前线 332 小队失联……\n按 E 回营")


func _on_player_died() -> void:
	if _ended:
		return
	_ended = true
	if RunSession.active:
		RunSession.fail_downed()
	hud.show_result("断后失败\n日常进度保留，可再打试炼\n按 E 回营")
