extends "res://scripts/missions/mission_common.gd"

const ALLY_SCRIPT := preload("res://scripts/world/ally_soldier.gd")

var _phase := "scavenge"
var _pair_alive := 0
var _swarm_time := 0.0
var _rescue_started := false
var _rally_ready := false
var _fight_started := false


func _ready() -> void:
	var half := Vector2(720, 720)
	setup_world(half, Color(0.16, 0.16, 0.2), MapKitLib.GROUND_RUINS)
	MapKitLib.add_room(self, Vector2(0, 80), Vector2(200, 160), ["n", "s"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(-220, -80), Vector2(130, 110), ["e"], MapKitLib.WALL_TEX)
	MapKitLib.add_room(self, Vector2(220, -120), Vector2(130, 110), ["w"], MapKitLib.WALL_TEX)
	MapKitLib.add_blocker(self, Vector2(-40, -200), MapKitLib.WALL_TEX, 0.18, Vector2(120, 48))
	MapKitLib.add_ruin(self, Vector2(-220, 220))
	MapKitLib.add_ruin(self, Vector2(240, 40))
	MapKitLib.add_ruin(self, Vector2(180, -360))
	MapKitLib.add_lamp(self, Vector2(0, 280), 1.0, 2.8)
	MapKitLib.add_lamp(self, Vector2(40, 20), 0.7, 2.4)
	MapKitLib.add_lamp(self, Vector2(-40, -280), 1.1, 2.8)

	var spawn := Vector2(0, 420)
	if GameState.prologue_checkpoint >= 1:
		spawn = Vector2(0, 20)
	if GameState.prologue_checkpoint >= 2:
		spawn = Vector2(0, -40)
	spawn_player(spawn)
	player.override_weapon = "stick"
	player.apply_loadout()
	hud.set_title("九区外围 · 夜袭")
	hud.set_hint("WASD 移动  鼠标瞄准挥棒  F 手电  E 交互")
	hud.set_ammo_text("木棒 · 左键挥打")
	hud.set_loot(0, 1, 0, GameState.get_carry())

	if GameState.prologue_checkpoint >= 2:
		_phase = "rescue"
		_spawn_rally()
		dialogue.play(["士兵：还能走？跟我们回营地。", "抗虫联盟九区缺后勤。愿意加入，就有编制、有口粮。"])
		return

	if GameState.prologue_checkpoint >= 1:
		_phase = "pause"
		hud.set_objective("两只虫子打下来了。先喘口气。")
		dialogue.play(["打下来了。木棒都裂了。", "别停太久——外面还有动静。"])
		dialogue.finished.connect(_start_swarm, CONNECT_ONE_SHOT)
		return

	RunSession.begin("prologue", 1)
	hud.set_objective("翻民居里的口粮和工具。有虫子就用木棒打。")
	var crate_a := add_crate(Vector2(-90, 60), 8, "口粮")
	var crate_b := add_crate(Vector2(110, -40), 8, "工具")
	crate_a.connect("collected", _on_scavenge)
	crate_b.connect("collected", _on_scavenge)
	dialogue.play([
		"街区被夜袭撕开了。你只有一根木棒。",
		"先翻能吃的、能用的。左键挥打，F 开关手电。",
		"灯在哪，路就在哪。别出声太久。",
	])


func _process(delta: float) -> void:
	if _ended or player == null:
		return
	if _phase == "scavenge" and not _fight_started and player.global_position.y < 120.0:
		_start_fight()
	if _phase == "swarm" and not _rescue_started:
		_swarm_time += delta
		if _swarm_time >= 3.6 or player.health <= 28:
			_begin_rescue()


func _on_scavenge() -> void:
	if _fight_started or _phase != "scavenge":
		return
	_start_fight()


func _start_fight() -> void:
	if _fight_started:
		return
	_fight_started = true
	_phase = "fight"
	hud.set_objective("两只虫子盯上你了。用木棒打。会很费力。")
	dialogue.play(["两只。只有两只——打得过。", "挥棒。别让它们围上来。"])
	_pair_alive = 0
	for pos in [Vector2(-210, 20), Vector2(230, -30)]:
		var zerg: Node = MapKitLib.add_zerg(self, pos, false, true)
		zerg.died.connect(_on_pair_died)
		_pair_alive += 1


func _on_pair_died() -> void:
	_pair_alive = maxi(0, _pair_alive - 1)
	if _pair_alive > 0 or _phase != "fight":
		return
	GameState.prologue_checkpoint = maxi(GameState.prologue_checkpoint, 1)
	GameState.save_game()
	_phase = "pause"
	hud.set_objective("打下来了。先喘口气。")
	dialogue.play(["打下来了。胳膊在抖。", "还没完——北面有更多脚步。"])
	dialogue.finished.connect(_start_swarm, CONNECT_ONE_SHOT)


func _start_swarm() -> void:
	if _phase == "swarm" or _rescue_started:
		return
	_phase = "swarm"
	_swarm_time = 0.0
	hud.set_objective("虫潮来了。撑住——不要停。")
	dialogue.play(["太多了。木棒不够。"])
	var points := [
		Vector2(-520, 80), Vector2(520, 40), Vector2(-360, -280), Vector2(360, -260),
		Vector2(-200, 360), Vector2(220, 340), Vector2(0, -480), Vector2(-480, -120),
		Vector2(480, -80), Vector2(40, 480),
	]
	for pos in points:
		MapKitLib.add_zerg(self, pos + Vector2(randf_range(-24, 24), randf_range(-24, 24)), false, true)


func _begin_rescue() -> void:
	if _rescue_started:
		return
	_rescue_started = true
	_phase = "rescue"
	if player.has_method("is_dead") and player.is_dead() and player.has_method("revive"):
		player.revive(24)
	if player.has_method("set_invulnerable"):
		player.set_invulnerable(8.0)
	GameState.prologue_checkpoint = 2
	GameState.save_game()
	hud.set_objective("军队小队到了。靠近带队士兵。")
	for pos in [Vector2(-70, 380), Vector2(70, 400), Vector2(0, 460)]:
		var ally: Node = ALLY_SCRIPT.new()
		add_child(ally)
		ally.global_position = pos
	_spawn_rally()
	dialogue.play(["枪声。人的枪声。", "士兵：趴下！九区接应到了！"])


func _spawn_rally() -> void:
	var npc := add_npc(Vector2(0, -80), "按 E 跟小队回营")
	npc.interacted.connect(_on_rally)


func _on_rally() -> void:
	if _ended or _rally_ready:
		return
	GameState.prologue_checkpoint = 2
	GameState.save_game()
	_rally_ready = true
	if RunSession.active:
		RunSession.abort_to_hub()
	dialogue.finished.connect(_join, CONNECT_ONE_SHOT)
	dialogue.play([
		"士兵：还能走？跟我们回营地。",
		"抗虫联盟九区缺后勤。你愿意加入，就有编制、有口粮。",
		"不当英雄。枪和药由军需发，听班长的令。先活着把东西运回来。",
	])


func _join() -> void:
	GameState.join_army()
	hud.show_result("你成为后勤保障员\n制式手枪已按编制发放\n按 E 进入九区营地")
	_ended = true


func _on_player_died() -> void:
	if _ended:
		return
	if _phase == "swarm" or _phase == "rescue":
		_begin_rescue()
		return
	_ended = true
	if dialogue and dialogue.has_method("close"):
		dialogue.close()
	hud.show_result("被虫子咬死\n按 E 从检查点再来")


func _on_result_continue() -> void:
	if _rally_ready or GameState.joined_army:
		go_hub()
	else:
		get_tree().reload_current_scene()
