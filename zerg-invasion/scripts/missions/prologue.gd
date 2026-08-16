extends "res://scripts/missions/mission_common.gd"

var _rally_ready := false


func _ready() -> void:
	var half := Vector2(720, 980)
	setup_world(half, Color(0.16, 0.16, 0.2))
	MapKitLib.add_ruin(self, Vector2(-220, 280))
	MapKitLib.add_ruin(self, Vector2(240, 40))
	MapKitLib.add_ruin(self, Vector2(-80, -240))
	MapKitLib.add_ruin(self, Vector2(180, -520))
	MapKitLib.add_ruin(self, Vector2(-300, -700))
	MapKitLib.add_lamp(self, Vector2(0, 420), 1.0, 2.8)
	MapKitLib.add_lamp(self, Vector2(40, -20), 0.7, 2.4)
	MapKitLib.add_lamp(self, Vector2(-40, -480), 1.3, 3.0)

	var spawn := Vector2(0, 720)
	if GameState.prologue_checkpoint >= 1:
		spawn = Vector2(0, 40)
	if GameState.prologue_checkpoint >= 2:
		spawn = Vector2(0, -620)
	spawn_player(spawn)
	player.override_weapon = "none" if GameState.prologue_checkpoint < 1 else "pistol"
	player.apply_loadout()
	hud.set_title("九区外围 · 夜袭")
	hud.set_hint("WASD 移动  鼠标瞄准  F 手电  跟着灯光走")
	hud.set_objective("跟着灯光往北跑。不要硬刚虫潮。")
	hud.set_loot(0, 0, 0, GameState.get_carry())

	MapKitLib.add_zerg(self, Vector2(-160, 500), true, false)
	MapKitLib.add_zerg(self, Vector2(210, 180), true, false)
	MapKitLib.add_zerg(self, Vector2(-40, -80), true, false)
	MapKitLib.add_zerg(self, Vector2(120, -360), true, false)
	MapKitLib.add_zerg(self, Vector2(-180, -560), true, true)

	if GameState.prologue_checkpoint < 1:
		var gun := add_pickup(Vector2(0, 20))
		gun.picked.connect(_on_pistol)
	var npc := add_npc(Vector2(0, -760), "按 E 靠近接应")
	npc.interacted.connect(_on_rally)

	dialogue.play([
		"夜袭把街区吞了。",
		"别开枪——你还没有枪。跟着灯光跑。",
		"F 开关手电。灯在哪，路就在哪。",
	])


func _on_pistol() -> void:
	GameState.prologue_checkpoint = maxi(GameState.prologue_checkpoint, 1)
	GameState.weapon_id = "pistol"
	GameState.ammo = maxi(GameState.ammo, 12)
	GameState.save_game()
	player.override_weapon = "pistol"
	player.grant_weapon("pistol")
	hud.set_objective("有手枪了。省着打，继续往北，找接应灯光。")
	hud.set_ammo(GameState.ammo)


func _on_rally() -> void:
	if _ended:
		return
	GameState.prologue_checkpoint = 2
	GameState.save_game()
	_rally_ready = true
	dialogue.finished.connect(_join, CONNECT_ONE_SHOT)
	dialogue.play([
		"士兵：还能走？跟我回营地。",
		"抗虫联盟九区缺后勤。你愿意加入，就有编制、有口粮。",
		"不当英雄。先活着把物资运回来。",
	])


func _join() -> void:
	GameState.join_army()
	hud.show_result("你成为后勤保障员\n按 E 进入九区营地")
	_ended = true


func _on_player_died() -> void:
	if _ended:
		return
	_ended = true
	if dialogue and dialogue.has_method("close"):
		dialogue.close()
	hud.show_result("被虫潮吞没\n按 E 从检查点再来")


func _on_result_continue() -> void:
	if _rally_ready or GameState.joined_army:
		go_hub()
	else:
		get_tree().reload_current_scene()
